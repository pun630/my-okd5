#!/usr/bin/env python3
"""Small dependency-free HTTP service for the local Kubernetes observability lab."""

from __future__ import annotations

import json
import os
import socket
import threading
import time
import uuid
from collections import defaultdict
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.error import URLError
from urllib.parse import parse_qs, urlparse
from urllib.request import urlopen


APP = os.environ.get("APP_NAME", "checkout-api")
NAMESPACE = os.environ.get("APP_NAMESPACE", "development")
BACKEND_URL = os.environ.get("BACKEND_URL", "").rstrip("/")
PORT = int(os.environ.get("PORT", "8000"))
BUCKETS = (0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5, 5.0, float("inf"))
LOCK = threading.Lock()
REQUESTS: dict[tuple[str, str, str], int] = defaultdict(int)
DURATION_COUNT: dict[str, int] = defaultdict(int)
DURATION_SUM: dict[str, float] = defaultdict(float)
DURATION_BUCKETS: dict[tuple[str, str], int] = defaultdict(int)
FAULT = {"mode": "normal"}


def _escape(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def _resource_value(filename: str, key: str | None = None) -> float:
    try:
        raw = Path(f"/sys/fs/cgroup/{filename}").read_text(encoding="ascii").strip()
        if key:
            raw = next(line.split()[1] for line in raw.splitlines() if line.startswith(key + " "))
        if raw == "max":
            return 0.0
        return float(raw)
    except (OSError, StopIteration, ValueError, IndexError):
        return 0.0


def _metrics() -> bytes:
    labels = f'cluster="kind-local",namespace="{_escape(NAMESPACE)}",application="{_escape(APP)}",service="{_escape(APP)}"'
    lines = [
        "# HELP http_server_requests_total Total application HTTP requests.",
        "# TYPE http_server_requests_total counter",
    ]
    with LOCK:
        for (route, method, status), value in sorted(REQUESTS.items()):
            lines.append(
                f'http_server_requests_total{{{labels},route="{_escape(route)}",method="{method}",status="{status}"}} {value}'
            )
        lines.extend(
            [
                "# HELP http_server_request_duration_seconds Application request duration in seconds.",
                "# TYPE http_server_request_duration_seconds histogram",
            ]
        )
        for route in sorted(DURATION_COUNT):
            for bound in BUCKETS:
                le = "+Inf" if bound == float("inf") else f"{bound:g}"
                value = DURATION_BUCKETS[(route, f"{bound:g}")]
                if bound == float("inf"):
                    value = DURATION_COUNT[route]
                lines.append(
                    f'http_server_request_duration_seconds_bucket{{{labels},route="{_escape(route)}",le="{le}"}} {value}'
                )
            lines.append(
                f'http_server_request_duration_seconds_sum{{{labels},route="{_escape(route)}"}} {DURATION_SUM[route]:.9f}'
            )
            lines.append(
                f'http_server_request_duration_seconds_count{{{labels},route="{_escape(route)}"}} {DURATION_COUNT[route]}'
            )
    cpu_seconds = _resource_value("cpu.stat", "usage_usec") / 1_000_000
    throttled_seconds = _resource_value("cpu.stat", "throttled_usec") / 1_000_000
    memory_bytes = _resource_value("memory.current")
    memory_limit = _resource_value("memory.max")
    lines.extend(
        [
            "# HELP lab_app_container_cpu_usage_seconds_total CPU time used by this application container.",
            "# TYPE lab_app_container_cpu_usage_seconds_total counter",
            f"lab_app_container_cpu_usage_seconds_total{{{labels}}} {cpu_seconds:.6f}",
            "# HELP lab_app_container_cpu_throttled_seconds_total CPU throttled time for this application container.",
            "# TYPE lab_app_container_cpu_throttled_seconds_total counter",
            f"lab_app_container_cpu_throttled_seconds_total{{{labels}}} {throttled_seconds:.6f}",
            "# HELP lab_app_container_memory_bytes Current memory used by this application container.",
            "# TYPE lab_app_container_memory_bytes gauge",
            f"lab_app_container_memory_bytes{{{labels}}} {memory_bytes:.0f}",
            "# HELP lab_app_container_memory_limit_bytes Memory limit for this application container; zero means unlimited.",
            "# TYPE lab_app_container_memory_limit_bytes gauge",
            f"lab_app_container_memory_limit_bytes{{{labels}}} {memory_limit:.0f}",
            "",
        ]
    )
    return "\n".join(lines).encode()


class Handler(BaseHTTPRequestHandler):
    server_version = "OKD5Lab/1.0"

    def log_message(self, _format: str, *_args: object) -> None:
        return

    def do_GET(self) -> None:  # noqa: N802
        self._serve("GET")

    def do_POST(self) -> None:  # noqa: N802
        self._serve("POST")

    def _serve(self, method: str) -> None:
        parsed = urlparse(self.path)
        route = "/" if parsed.path == "/" else "/api" if parsed.path.startswith("/api/") else "/other"
        measured = parsed.path not in {"/healthz", "/readyz", "/metrics", "/__lab/fault"}
        started = time.perf_counter()
        status = 500
        request_id = str(uuid.uuid4())
        try:
            status, content_type, body = self._dispatch(method, parsed)
            self.send_response(status)
            self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("X-Request-ID", request_id)
            self.end_headers()
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            status = 499
        except Exception as exc:  # keep the demo process alive and expose a real 500
            status = 500
            body = json.dumps({"error": "internal_error", "request_id": request_id}).encode()
            try:
                self.send_response(status)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(body)))
                self.send_header("X-Request-ID", request_id)
                self.end_headers()
                self.wfile.write(body)
            except (BrokenPipeError, ConnectionResetError):
                pass
            self._log(parsed.path, status, time.perf_counter() - started, str(exc))
        finally:
            elapsed = time.perf_counter() - started
            if measured:
                with LOCK:
                    REQUESTS[(route, method, str(status))] += 1
                    DURATION_COUNT[route] += 1
                    DURATION_SUM[route] += elapsed
                    for bound in BUCKETS:
                        if elapsed <= bound:
                            DURATION_BUCKETS[(route, f"{bound:g}")] += 1
            if measured and status != 500:
                self._log(parsed.path, status, elapsed)

    def _dispatch(self, method: str, parsed) -> tuple[int, str, bytes]:
        path = parsed.path
        if path in {"/healthz", "/readyz"}:
            return 200, "application/json", b'{"status":"ok"}'
        if path == "/metrics":
            return 200, "text/plain; version=0.0.4; charset=utf-8", _metrics()
        if path == "/__lab/fault":
            if method == "POST":
                mode = parse_qs(parsed.query).get("mode", [""])[0]
                if mode not in {"normal", "500", "slow", "unavailable", "dns"}:
                    return 400, "application/json", b'{"error":"mode must be normal, 500, slow, unavailable, or dns"}'
                with LOCK:
                    FAULT["mode"] = mode
            with LOCK:
                mode = FAULT["mode"]
            return 200, "application/json", json.dumps({"application": APP, "fault": mode}).encode()
        if method != "GET":
            return 405, "application/json", b'{"error":"method_not_allowed"}'

        with LOCK:
            fault = FAULT["mode"]
        if fault == "slow":
            time.sleep(1.5)
        elif fault == "500":
            return 500, "application/json", b'{"error":"simulated_http_500"}'
        elif fault == "unavailable":
            return 503, "application/json", b'{"error":"simulated_unavailable"}'
        elif fault == "dns":
            try:
                socket.getaddrinfo("missing-upstream.svc.cluster.local", 80)
            except socket.gaierror:
                return 502, "application/json", b'{"error":"simulated_dns_failure"}'

        if BACKEND_URL and path == "/":
            body = f"<!doctype html><html><head><title>{APP}</title></head><body><h1>{APP}</h1><p>Namespace: {NAMESPACE}</p><p>Local OKD5 observability demo</p></body></html>".encode()
            return 200, "text/html; charset=utf-8", body
        if BACKEND_URL and path.startswith("/api/"):
            endpoint = "/api/checkout" if APP == "frontend" else "/api/orders"
            try:
                with urlopen(BACKEND_URL + endpoint, timeout=1.5) as response:
                    body = response.read()
                return 200, "application/json", body
            except (URLError, TimeoutError, OSError):
                return 502, "application/json", b'{"error":"upstream_unavailable"}'
        if APP == "order-api" and path.startswith("/api/"):
            return 200, "application/json", json.dumps({"order_id": "demo-001", "status": "accepted", "namespace": NAMESPACE}).encode()
        return 200, "application/json", json.dumps({"application": APP, "namespace": NAMESPACE, "status": "ok"}).encode()

    def _log(self, path: str, status: int, elapsed: float, error: str | None = None) -> None:
        record = {
            "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            "level": "error" if status >= 500 else "info",
            "message": "http_request",
            "application": APP,
            "namespace": NAMESPACE,
            "route": "/" if path == "/" else "/api" if path.startswith("/api/") else "/other",
            "status": status,
            "duration_ms": round(elapsed * 1000, 3),
        }
        if error:
            record["error"] = error[:160]
        print(json.dumps(record, separators=(",", ":")), flush=True)


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    server.daemon_threads = True
    print(json.dumps({"level": "info", "message": "server_started", "application": APP, "namespace": NAMESPACE, "port": PORT}), flush=True)
    try:
        server.serve_forever(poll_interval=0.25)
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
