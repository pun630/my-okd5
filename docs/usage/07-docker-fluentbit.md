# 07 · Docker Desktop, Containers และ Fluent Bit

Docker Desktop เป็น Runtime ที่ใช้รัน Compose services และ Kind node. ไม่ได้ติดตั้ง OKD ให้เอง และหน้ารายการ Containers/Images ของ Docker Desktop เป็นเครื่องมือจัดการ Container ไม่ใช่หน้า Kubernetes Dashboard

> **ภาพประกอบ:** ไม่มีภาพจับหน้าจอ Docker Desktop หรือ Fluent Bit ในชุดไฟล์นี้. ตารางด้านล่างมาจาก `docker compose ps` และค่าที่อ่านจากไฟล์ Compose ของโปรเจกต์ ไม่ใช่ภาพ UI

## คำที่เห็นใน Docker Desktop

| รายการ | คืออะไร | ใช้ทำอะไรใน Lab |
|---|---|---|
| Image | แม่แบบระบบไฟล์และโปรแกรมสำหรับเริ่ม Container | เช่น `grafana/grafana`, `prom/prometheus`, `openobserve/openobserve`, Console image |
| Container | ตัวโปรแกรมที่กำลังหรือเคยทำงานจาก Image | เปิด/หยุด/อ่าน Logs ของ Service แต่การลบ Container อาจหยุด Lab |
| Volume | พื้นที่ข้อมูลถาวรแยกจาก Container | เก็บ Dashboard, Prometheus TSDB, Perses state, OpenObserve data และ Fluent Bit state |
| Network | เครือข่ายที่ Container ใช้ติดต่อกัน | Compose network เชื่อม Prometheus, Grafana, Perses, OpenObserve และ exporters |
| Port mapping | พอร์ตจาก Mac ไปยังพอร์ตใน Container | เช่น `127.0.0.1:3300 → Grafana:3000` |
| Logs | stdout/stderr ของ Container | ดูเหตุขัดข้องของ Service; ไม่ใช่ Log ของแอปใน Pod โดยอัตโนมัติ |
| CPU / Memory | การใช้ทรัพยากรของ Container | ช่วยจำกัดและดูการใช้ทรัพยากรของ Lab |

## Services ที่รันอยู่

| Service | พอร์ตบน Mac | หน้าที่ |
|---|---:|---|
| Grafana | `3300` | แสดง Dashboard |
| Prometheus | `9090` | อ่านและเก็บ Metrics |
| Perses | `3380` | แสดง Developer Dashboard |
| OpenObserve | `5080` | เก็บและค้น Logs |
| Fluent Bit | ไม่มี Host port | อ่าน Logs แล้วส่งเข้า OpenObserve; Metrics ภายในที่พอร์ต 2020 |
| Blackbox exporter | ไม่มี Host port | ตรวจ HTTP endpoint และแปลงผลเป็น Metrics ให้ Prometheus |
| Probe gateway | ไม่มี Host port | เส้นทางภายใน Compose สำหรับตรวจสถานะ Web services |
| `okd5-console` | `9000` | OKD 5 Console preview เชื่อม Kubernetes API ของ Kind |
| `okd5-lab-control-plane` | ภายใน Kind | Node เดียวของ Kind cluster |

ทุกหน้า Web ของ Lab bind เฉพาะ `127.0.0.1`. พอร์ตภายใน เช่น `2020`, `9115` ไม่ได้เปิดรับจากเครือข่าย Mac โดยตรง

## ข้อมูลถาวรและการหยุดอย่างปลอดภัย

Compose volumes ที่เก็บข้อมูลได้แก่ `grafana_data`, `prometheus_data`, `perses_data`, `openobserve_data`, `probe_logs` และ `fluent_bit_data`. ข้อมูล Kubernetes ของ Kind เก็บใน Node container

```sh
./okd monitoring stop   # หยุด Compose services; เก็บ volume ไว้
./okd lab stop          # หยุด Compose services และ Kind node; เก็บข้อมูลไว้
./okd lab start         # เปิดบริการและใช้ Kind cluster เดิม
./okd disk-usage        # ดูพื้นที่โฟลเดอร์โปรเจกต์และ Docker
```

อย่ากด **Delete volume**, **Factory reset**, **Prune all** หรือ Remove Kind node ถ้าต้องการเก็บ Dashboard, Metrics, Logs และสถานะ Cluster. การหยุด Service ไม่ได้ลบข้อมูล

## Fluent Bit ทำงานอย่างไร

Fluent Bit เป็นตัวรวบรวมและส่ง Logs ที่ทำงานเป็น DaemonSet ภายใน Kind. ไม่มีหน้าเว็บสำหรับเปิดดู Log; ใช้สถานะ Pod/Logs ของมันใน Kubernetes แล้วอ่านผลที่ OpenObserve

1. **Input / tail:** อ่านไฟล์ Container logs ของ Namespace `development` และ `staging` จาก Node.
2. **Parser / CRI:** แยกโครงสร้างบรรทัด Log จาก Container Runtime.
3. **Kubernetes filter:** เติม Metadata เช่น Namespace, Pod และ Container จาก Kubernetes API.
4. **Buffer:** พักข้อมูลชั่วคราวและจำกัด Backlog เพื่อควบคุมการใช้ Disk/Memory.
5. **HTTP output:** ส่ง JSON ไป OpenObserve Stream `okd5_app_logs` โดยใช้ Credential จาก Secret.

ตรวจ Pod Fluent Bit:

```sh
kubectl --kubeconfig .okd-local/kind/kubeconfig \
  --context kind-okd5-lab -n observability get pods
```

ตรวจ Logs ของ Collector:

```sh
kubectl --kubeconfig .okd-local/kind/kubeconfig \
  --context kind-okd5-lab -n observability logs daemonset/fluent-bit --tail=80
```

ถ้า OpenObserve ว่าง ให้ตรวจ Pod Fluent Bit, Log ของ Collector, ช่วงเวลา และ Stream `okd5_app_logs` ก่อนเปลี่ยนค่าการส่ง

## องค์ประกอบช่วยเก็บ Metrics

- **node-exporter:** เปิด Metrics ระดับ Node ให้ Prometheus; ใน Kind หมายถึง Linux node container.
- **kube-state-metrics:** แปลงสถานะ Kubernetes objects เช่น Deployment/Pod เป็น Metrics.
- **CoreDNS exporter:** เปิด Metrics ด้าน DNS ของ Cluster.
- **Blackbox exporter:** ทดลอง HTTP/DNS probe จากมุมมองของระบบ Monitoring.
- **Probe gateway:** รับ Probe request ภายใน Compose และเขียนผลสำหรับการรวบรวม Logs/Metrics.
