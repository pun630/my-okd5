#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$repo_dir"

cluster_name=okd5-lab
context="kind-${cluster_name}"
node_container="${cluster_name}-control-plane"
kind_kubeconfig="$repo_dir/.okd-local/kind/kubeconfig"
compose=(docker compose --project-name okd5 -f compose.yaml)

say() { printf '%s\n' "$*"; }
fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

require_docker() {
  command -v docker >/dev/null 2>&1 || fail "Docker Desktop CLI was not found."
  if ! docker info >/dev/null 2>&1; then
    if [[ "$(uname -s)" == Darwin ]]; then
      say "Starting Docker Desktop..."
      open -a Docker || true
      for _ in {1..90}; do
        docker info >/dev/null 2>&1 && return 0
        sleep 2
      done
    fi
    fail "Docker Engine is not ready. Open Docker Desktop and retry."
  fi
}

require_env() {
  [[ -r .env.openobserve ]] || fail "Missing .env.openobserve. Copy .env.openobserve.example, set local credentials, then retry."
}

wait_http() {
  local label=$1 url=$2
  for _ in {1..60}; do
    if curl --silent --show-error --fail --max-time 2 "$url" >/dev/null 2>&1; then
      say "Ready: $label"
      return 0
    fi
    sleep 2
  done
  fail "$label did not become ready at $url"
}

monitoring_start() {
  require_docker
  require_env
  "${compose[@]}" up -d
  wait_http Prometheus http://127.0.0.1:9090/-/ready
  curl --silent --show-error --fail --max-time 3 -X POST http://127.0.0.1:9090/-/reload >/dev/null || true
  wait_http Grafana http://127.0.0.1:3300/api/health
  wait_http Perses http://127.0.0.1:3380/api/v1/health
  wait_http OpenObserve http://127.0.0.1:5080/healthz
  say "Monitoring services are running."
}

kind_exists() {
  kind get clusters 2>/dev/null | grep -Fxq "$cluster_name"
}

oc_lab() {
  oc --kubeconfig "$kind_kubeconfig" --context "$context" "$@"
}

wait_for_kubernetes_api() {
  for _ in {1..60}; do
    if oc_lab --request-timeout=5s get nodes >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
  done
  fail "Kind Kubernetes API did not become ready within 120 seconds. Check: ./okd lab status"
}

kind_start_node_if_stopped() {
  if docker container inspect "$node_container" >/dev/null 2>&1; then
    local state
    state=$(docker inspect -f '{{.State.Running}}' "$node_container")
    if [[ "$state" != true ]]; then
      docker start "$node_container" >/dev/null
    fi
  fi
}

deploy_apps() {
  command -v kind >/dev/null 2>&1 || fail "kind is required. Install with: brew install kind"
  command -v oc >/dev/null 2>&1 || fail "oc is required. Install with: brew install openshift-cli"
  require_docker
  require_env
  monitoring_start
  mkdir -p "$(dirname "$kind_kubeconfig")"

  if ! kind_exists; then
    say "Creating the one-node ARM64 Kind cluster..."
    kind create cluster --name "$cluster_name" --config kind/cluster.yaml --kubeconfig "$kind_kubeconfig" --wait 120s
  else
    kind_start_node_if_stopped
    kind export kubeconfig --name "$cluster_name" --kubeconfig "$kind_kubeconfig" >/dev/null
    say "Reusing existing Kind cluster: $cluster_name"
  fi
  chmod 600 "$kind_kubeconfig"

  wait_for_kubernetes_api
  oc_lab wait --for=condition=Ready nodes --all --timeout=120s

  docker build --platform=linux/arm64 -t okd5-demo:dev apps/demo
  kind load docker-image --name "$cluster_name" okd5-demo:dev

  oc_lab apply -f kubernetes/apps.yaml
  oc_lab apply -f kubernetes/metrics.yaml
  oc_lab create namespace observability --dry-run=client -o yaml | oc_lab apply -f - >/dev/null
  oc_lab create secret generic openobserve-credentials -n observability --from-env-file=.env.openobserve --dry-run=client -o yaml | oc_lab apply -f - >/dev/null
  oc_lab apply -f kubernetes/fluent-bit.yaml

  for namespace in development staging; do
    for app in frontend checkout-api order-api traffic-generator; do
      oc_lab -n "$namespace" rollout status "deployment/$app" --timeout=120s
    done
  done
  oc_lab -n monitoring rollout status deployment/kube-state-metrics --timeout=120s
  oc_lab -n monitoring rollout status daemonset/node-exporter --timeout=120s
  oc_lab -n observability rollout status daemonset/fluent-bit --timeout=120s
  say "Kind cluster and demo workloads are ready."
  say "Development frontend: http://127.0.0.1:30080/"
  say "Staging frontend:     http://127.0.0.1:30083/"
}

status() {
  if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    say "Docker containers:"
    "${compose[@]}" ps --all
    if kind_exists; then
      if docker container inspect "$node_container" >/dev/null 2>&1 && [[ "$(docker inspect -f '{{.State.Running}}' "$node_container")" != true ]]; then
        say "Kind cluster: stopped (run ./okd lab start to resume)"
      elif [[ ! -r "$kind_kubeconfig" ]]; then
        say "Kind cluster exists, but its project kubeconfig is missing (run ./okd lab start to restore it)."
      else
        say "Kind workloads:"
        oc_lab get nodes,pods -A 2>&1 || true
      fi
    else
      say "Kind cluster: not created"
    fi
  else
    say "Docker Engine: stopped"
  fi
}

fault() {
  [[ $# -eq 3 ]] || fail "Usage: ./okd lab fault <development|staging> <frontend|checkout-api|order-api> <normal|500|slow|unavailable|dns>"
  local namespace=$1 app=$2 mode=$3 port
  [[ "$namespace" == development || "$namespace" == staging ]] || fail "Namespace must be development or staging."
  case "$app" in frontend) port=30080 ;; checkout-api) port=30081 ;; order-api) port=30082 ;; *) fail "Unknown demo application: $app" ;; esac
  if [[ "$namespace" == staging ]]; then port=$((port + 3)); fi
  case "$mode" in normal|500|slow|unavailable|dns) ;; *) fail "Unknown scenario: $mode" ;; esac
  curl --silent --show-error --fail --max-time 4 -X POST "http://127.0.0.1:${port}/__lab/fault?mode=${mode}"
  printf '\n'
}

case "${1:-}" in
  monitoring)
    case "${2:-status}" in
      start) monitoring_start ;;
      stop) require_docker; "${compose[@]}" stop ;;
      status) require_docker; "${compose[@]}" ps --all ;;
      logs) require_docker; shift 2 || true; "${compose[@]}" logs --tail=100 "$@" ;;
      *) fail "Usage: ./okd monitoring {start|stop|status|logs}" ;;
    esac
    ;;
  lab)
    case "${2:-status}" in
      start|deploy) deploy_apps ;;
      stop)
        require_docker
        "${compose[@]}" stop
        if docker container inspect "$node_container" >/dev/null 2>&1; then
          docker stop --time 60 "$node_container" >/dev/null
          say "Kind node stopped cleanly; its cluster data remains in the node container."
        else
          say "Kind node is already stopped."
        fi
        ;;
      status) status ;;
      fault) shift 2; fault "$@" ;;
      restart)
        [[ $# -eq 4 ]] || fail "Usage: ./okd lab restart <development|staging> <frontend|checkout-api|order-api>"
        namespace=$3 app=$4
        [[ "$namespace" == development || "$namespace" == staging ]] || fail "Namespace must be development or staging."
        [[ "$app" == frontend || "$app" == checkout-api || "$app" == order-api ]] || fail "Unknown demo application: $app"
        oc_lab -n "$namespace" rollout restart "deployment/$app"
        oc_lab -n "$namespace" rollout status "deployment/$app" --timeout=120s
        ;;
      scale)
        [[ $# -eq 5 ]] || fail "Usage: ./okd lab scale <development|staging> <frontend|checkout-api|order-api> <0|1>"
        namespace=$3 app=$4 replicas=$5
        [[ "$namespace" == development || "$namespace" == staging ]] || fail "Namespace must be development or staging."
        [[ "$app" == frontend || "$app" == checkout-api || "$app" == order-api ]] || fail "Unknown demo application: $app"
        [[ "$replicas" == 0 || "$replicas" == 1 ]] || fail "Only 0 or 1 replica is allowed in this safe demo."
        oc_lab -n "$namespace" scale "deployment/$app" --replicas="$replicas"
        ;;
      *) fail "Usage: ./okd lab {start|deploy|stop|status|fault|restart|scale}" ;;
    esac
    ;;
  doctor)
    say "Host: $(uname -m) / $(sysctl -n hw.ncpu 2>/dev/null || getconf _NPROCESSORS_ONLN) CPUs"
    if [[ "$(uname -s)" == Darwin ]]; then
      bytes=$(sysctl -n hw.memsize)
      say "RAM: $((bytes / 1073741824)) GiB"
      sysctl vm.swapusage
      df -h "$repo_dir" | tail -1
    fi
    for tool in docker kind oc qemu-img; do command -v "$tool" || true; done
    if command -v lsof >/dev/null 2>&1; then
      for port in 9090 3300 3380 5080 30080 30081 30082 30083 30084 30085 30090 30091 30092 30093; do
        if lsof -nP -iTCP:"$port" -sTCP:LISTEN -t >/dev/null 2>&1; then say "Port $port: in use"; else say "Port $port: available"; fi
      done
    fi
    docker info --format 'Docker Desktop: {{.Architecture}}, {{.NCPU}} CPUs, {{.MemTotal}} bytes memory' 2>&1 || true
    ;;
  disk-usage)
    du -sh "$repo_dir" "$repo_dir/.okd-local" 2>/dev/null || true
    if command -v qemu-img >/dev/null 2>&1 && [[ -f .okd-local/qemu/okd5.qcow2 ]]; then
      qemu-img info .okd-local/qemu/okd5.qcow2 | sed -n '1,8p'
    fi
    docker system df 2>&1 || true
    ;;
  logs)
    require_docker
    shift
    "${compose[@]}" logs --tail=100 "$@"
    ;;
  console)
    if [[ -r .okd-local/qemu/kubeconfig ]] && host=$(oc --kubeconfig .okd-local/qemu/kubeconfig --request-timeout=5s get route console -n openshift-console -o jsonpath='{.spec.host}' 2>/dev/null); then
      [[ -n "$host" ]] || fail "The OpenShift console route is not available."
      open "https://$host"
    else
      say "No OpenShift Web Console route is available on the local Kind lab."
      say "Use Grafana, Perses, OpenObserve, and the oc CLI for this Kubernetes lab."
    fi
    ;;
  dashboard)
    require_docker
    if ! curl --silent --fail --max-time 2 http://127.0.0.1:3300/api/health >/dev/null 2>&1; then
      monitoring_start
    fi
    open "http://127.0.0.1:3300/d/developer-quick-view"
    ;;
  backup)
    [[ $# -eq 2 ]] || fail "Usage: ./okd backup <destination.qcow2> (the VM is about 125 GiB virtual; choose a location with enough free space)"
    [[ ! -e "$2" ]] || fail "Destination already exists; refusing to overwrite it."
    [[ -f .okd-local/qemu/okd5.qcow2 ]] || fail "OKD VM disk was not found."
    if [[ -s .okd-local/qemu/qemu.pid ]]; then
      pid=$(cat .okd-local/qemu/qemu.pid)
      vm_process=$(ps -p "$pid" -o comm= 2>/dev/null || true)
      [[ "$vm_process" != *qemu-system-x86_64* ]] || fail "Stop the OKD VM cleanly before backing it up."
    fi
    command -v qemu-img >/dev/null 2>&1 || fail "qemu-img was not found."
    destination_dir=$(dirname -- "$2")
    source_kb=$(du -k .okd-local/qemu/okd5.qcow2 | awk '{print $1}')
    free_kb=$(df -k "$destination_dir" | tail -1 | awk '{print $4}')
    (( free_kb > source_kb + 1048576 )) || fail "Destination has too little free space for a safe QCOW2 backup (need current disk allocation plus 1 GiB)."
    qemu-img convert -p -c -O qcow2 .okd-local/qemu/okd5.qcow2 "$2"
    chmod 600 "$2"
    qemu-img check -f qcow2 "$2"
    ;;
  cleanup)
    if [[ "${2:-}" != --apply ]]; then
      say "Dry run only. Safe project candidates are *.tmp and *.partial under .okd-local/qemu."
      find .okd-local/qemu -maxdepth 1 -type f \( -name '*.tmp' -o -name '*.partial' \) -print 2>/dev/null || true
      say "No Docker image, Docker volume, kubeconfig, SSH key, or VM disk will be removed."
      say "Run ./okd cleanup --apply to remove only those listed temporary files."
    else
      find .okd-local/qemu -maxdepth 1 -type f \( -name '*.tmp' -o -name '*.partial' \) -print -delete 2>/dev/null || true
      say "Removed safe temporary project files only."
    fi
    ;;
  *) fail "Unknown local-lab command: ${1:-}" ;;
esac
