# คู่มือ Monitoring

## แหล่งข้อมูล

| ตัวชี้วัด/ข้อมูล | ผู้เก็บ | ขอบเขต |
| --- | --- | --- |
| HTTP requests, status, latency histogram | แอป demo / Prometheus | 6 แอปใน development/staging |
| Deployment, Pod, restart, node state | kube-state-metrics / Prometheus | Kind cluster |
| CPU, memory, filesystem, network ของ node | Node Exporter / Prometheus | Linux VM node ของ Kind |
| DNS metrics | CoreDNS / Prometheus | CoreDNS ใน Kind |
| สถานะ HTTP ของ Grafana, Prometheus, Perses, OpenObserve | Blackbox Exporter / Prometheus | บริการใน Docker Compose |
| app logs | Fluent Bit / OpenObserve | Pod logs ใน development/staging |
| probe logs | Compose Fluent Bit / OpenObserve | probe gateway |

## เช็กสุขภาพ

ใน Prometheus ให้ค้น:

~~~promql
up
~~~

ค่าของ scrape target ที่พร้อมคือ 1; ค่า 0 แปลว่า Prometheus รู้จัก target แต่ดึงข้อมูลไม่ได้ Target ที่ไม่เคย scrape จะยังไม่มี series

ตรวจอัตรา error:

~~~promql
100 * sum by(namespace, application) (rate(http_server_requests_total{job="kind-apps",status=~"5.."}[5m]))
/ clamp_min(sum by(namespace, application) (rate(http_server_requests_total{job="kind-apps"}[5m])), 1e-9)
~~~

ตรวจ Ready replicas:

~~~promql
kube_deployment_status_replicas_ready{namespace=~"development|staging"}
~~~

ตรวจ Prometheus monitoring tools:

~~~promql
probe_success{job="lab-http"}
~~~

## Alert rules

Prometheus rule file มี alert สำหรับ app HTTP 5xx, P95 latency, Deployment ที่ไม่มี replica พร้อม และ scrape target down เปิดดูได้ที่ Prometheus → Alerts การแจ้งเตือนเหล่านี้เป็นตัวอย่างใน local lab ไม่มี Alertmanager หรือการส่งแจ้งเตือนภายนอก

## Dashboard

Grafana Operations Overview เรียงจาก Dev ไป Infra, Network และ Monitoring หน้า Perses Developer · Application Health เน้น request rate, 5xx, P95, rollout พร้อม และ Pod restarts

ตัวแปร Dashboard ใช้กรอง cluster/namespace/application/service/node เฉพาะการแสดงผล ไม่ใช่ระบบควบคุม access; อย่าเปิดบริการนี้ให้ผู้ใช้ภายนอกโดยไม่เพิ่ม authentication และ network controls
