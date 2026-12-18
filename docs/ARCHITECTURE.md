# สถาปัตยกรรม

Lab นี้แบ่งเป็น 3 ส่วน: แอปตัวอย่างใน Kind, metrics/log collection และหน้าดูข้อมูลใน Docker Compose

~~~mermaid
flowchart LR
  subgraph K[Kind บน Docker Desktop · Kubernetes ARM64]
    F[frontend] --> C[checkout-api] --> O[order-api]
    T[traffic generator] --> F
    T --> C
    T --> O
    KSM[kube-state-metrics]
    NE[node-exporter]
    DNS[CoreDNS metrics]
    FB[Fluent Bit]
    F --> FB
    C --> FB
    O --> FB
  end
  subgraph D[Docker Compose]
    P[Prometheus]
    G[Grafana]
    PE[Perses]
    OO[OpenObserve]
    BB[Blackbox exporter]
    GW[Probe gateway]
  end
  F -. /metrics via NodePort .-> P
  C -. /metrics via NodePort .-> P
  O -. /metrics via NodePort .-> P
  KSM -. NodePort .-> P
  NE -. NodePort .-> P
  DNS -. NodePort .-> P
  FB -. Fluent Bit HTTP .-> OO
  G --> P
  PE --> P
  P --> BB
  BB --> GW
  GW --> G
  GW --> PE
  GW --> OO
  GW --> P
~~~

## แอปตัวอย่าง

- Namespaces: development และ staging
- ในแต่ละ namespace มี frontend, checkout-api และ order-api อย่างละ 1 replica พร้อม traffic generator
- แอปเปิด /healthz, /readyz และ /metrics; metric HTTP และ histogram เก็บใน process ของแอป
- ชุดคำสั่ง lab fault เปลี่ยนพฤติกรรมของแอปตัวอย่างเพื่อฝึกดู error, latency และ alert
- แอปและ NodePort มีไว้สาธิตการทำงาน ไม่มีข้อมูลผู้ใช้หรือระบบองค์กร

## เส้นทาง metrics

Prometheus ใน Compose scrape แอป, kube-state-metrics, Node Exporter, CoreDNS, Fluent Bit และสถานะ HTTP ของเครื่องมือใน Lab ผ่าน NodePort ที่ bind บน loopback ของ Mac ตัว exporter ของ Node แสดงทรัพยากรของ node container Kind จึงไม่ใช่ตัวแทนฮาร์ดแวร์ macOS โดยตรง

Grafana และ Perses ใช้ Prometheus ตัวเดียวกัน Dashboard จะแสดง no data เมื่อ target ยังไม่ขึ้นหรือยังไม่มี sample พอ

## เส้นทาง logs

Fluent Bit DaemonSet อ่าน container logs ของ development/staging จาก Kind node แล้วส่ง JSON ผ่าน HTTP Basic Auth ไป OpenObserve stream okd5_app_logs ข้อมูลเก็บใน volume ของ OpenObserve โดยตั้ง retention 7 วัน ส่วน Docker Compose Fluent Bit เดิมเก็บ log ของ probe ใน stream lab_http แยกต่างหาก

## พอร์ต

พอร์ตเปิดบน 127.0.0.1 เท่านั้น:

| พอร์ต | บริการ |
| --- | --- |
| 30080–30082 | แอป development: frontend, checkout-api, order-api |
| 30083–30085 | แอป staging: frontend, checkout-api, order-api |
| 30090 | kube-state-metrics |
| 30091 | Node Exporter |
| 30092 | CoreDNS metrics |
| 30093 | Fluent Bit metrics |
| 3300 | Grafana |
| 3380 | Perses |
| 5080 | OpenObserve |
| 9090 | Prometheus |
