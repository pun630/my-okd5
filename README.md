# OKD 5 · Observability Lab

ชุดนี้รัน Grafana, Perses, Prometheus และ OpenObserve บน Docker Desktop ของ Mac โดยใช้การตรวจ HTTP และ Log ที่เกิดในเครื่อง

## เปิดใช้งาน

เปิด Docker Desktop แล้วรัน `docker compose up -d` จากโฟลเดอร์นี้ หากยังไม่มีไฟล์ `.env.openobserve` ให้คัดลอกจาก `.env.openobserve.example` และตั้งรหัสผ่านเฉพาะของตัวเองก่อนเปิดครั้งแรก รหัสผ่านต้องมีตัวพิมพ์เล็ก ตัวพิมพ์ใหญ่ ตัวเลข และอักขระพิเศษ

| เครื่องมือ | เปิดจาก Mac | ใช้งาน |
| --- | --- | --- |
| Grafana | [Lab · Operations Overview](http://127.0.0.1:3300/d/lab-operations-overview) | ใช้บัญชี Grafana เดิม ดูสถานะ HTTP, 5xx และ P95 ก่อนดู RAM และการเก็บข้อมูล |
| Perses | [Lab · Operations Overview](http://127.0.0.1:3380/projects/okd5-lab/dashboards/operations-overview) | ใช้ Dashboard จาก Prometheus ตัวเดียวกับ Grafana |
| OpenObserve | [OpenObserve](http://127.0.0.1:5080/) | ใช้ `ZO_ROOT_USER_EMAIL` และ `ZO_ROOT_USER_PASSWORD` ใน `.env.openobserve` จากนั้นเลือก **Logs → lab_http** |
| Prometheus | [Prometheus](http://127.0.0.1:9090/) | รัน `probe_success{job="lab-http"}` เพื่อดูผลตรวจแต่ละบริการ ค่า `1` คือผ่าน |

## ขอบเขตของข้อมูลใน Lab

Lab เรียก health endpoint ของ Grafana, Perses, OpenObserve และ Prometheus ทุก 30 วินาที แล้วบันทึกสถานะ HTTP และเวลาตอบจากแต่ละคำขอ Fluent Bit ส่ง access log ของคำขอไปยังสตรีม `lab_http` ใน OpenObserve เปิดหน้า **Logs** และเลือกระยะเวลา **Past 15 Minutes** เพื่อดูรายการล่าสุด

หน้า [OKD 5 · Operations Overview](http://127.0.0.1:3300/d/okd5-operations-overview) ใช้ดูแอปและ Node ของคลัสเตอร์ผ่าน OKD Thanos เมื่อเชื่อม datasource แล้ว ส่วนหน้า **Lab · Operations Overview** แสดงเฉพาะบริการที่รันอยู่ใน Docker ของ Mac

ตัวแปร Namespace เป็นตัวกรองการแสดงผลของแถว Dev เท่านั้น ไม่ใช่ขอบเขตความปลอดภัย หากแชร์ Grafana หลายทีม ต้องกำหนดสิทธิ์ที่ Grafana และ datasource/ตัวตนที่ใช้เรียก API ให้ตรงกับผู้ใช้ด้วย

## เชื่อมคลัสเตอร์ OKD จริงภายหลัง

ให้ Grafana ใช้ Prometheus-compatible Query API ของ Thanos Querier จากคลัสเตอร์ พร้อมการยืนยันตัวตนและสิทธิ์อ่าน metrics ที่เหมาะสม สร้าง datasource สำหรับคลัสเตอร์แยกจาก `Prometheus Lab` แล้วเลือก datasource ใหม่นี้บน Dashboard

### ขั้นตอนเชื่อมกับคลัสเตอร์ที่มีอยู่

1. เข้าสู่ OKD console แล้วใช้เมนูผู้ใช้มุมขวาบนเลือก **Copy login command** เพื่อเข้าสู่ระบบด้วย `oc` ใน Terminal
2. ตรวจสอบว่าบัญชีอ่าน metrics ได้ และดึง Thanos route:

   ```sh
   oc auth can-i get namespaces
   oc get route thanos-querier -n openshift-monitoring -o jsonpath='{.spec.host}'
   ```

   บัญชีที่ใช้เรียก Thanos API ต้องมีสิทธิ์ `cluster-monitoring-view` หรือสิทธิ์เทียบเท่า
3. ใน Grafana ไปที่ **Connections → Add new connection → Prometheus** แล้วสร้าง datasource ใหม่ชื่อ `OKD 5 Thanos` ใส่ URL เป็น `https://<Thanos route host>`
4. ในส่วน **HTTP headers** เพิ่ม Header `Authorization` และ Value `Bearer <token>` โดยดึง token จาก `oc whoami -t` ใน Terminal ของเครื่อง แล้วใส่ลง Grafana เอง อย่าวาง token ในไฟล์โปรเจกต์หรือแชท
5. กด **Save & test** แล้วกลับ Dashboard เลือก `OKD 5 Thanos` จากตัวแปร **แหล่งข้อมูล**

ถ้าแผงของแอปยังไม่มีข้อมูล ผู้ดูแลคลัสเตอร์ต้องเปิด User Workload Monitoring และแอปต้องเปิด metrics endpoint พร้อม ServiceMonitor/PodMonitor ที่เก็บ metric ที่ Dashboard ใช้ เช่น `http_server_request_duration_seconds_bucket` ส่วน metric ของแพลตฟอร์มและแอปไม่จำเป็นต้องมาพร้อมกัน

ควรเก็บหน้า **Observe** ของ OKD ไว้สำหรับตรวจ Metrics, Targets และ Alerting ตามสิทธิ์ของผู้ใช้ แล้วใช้ Grafana dashboard นี้เป็นหน้าเริ่มต้นภาพรวมตามลำดับ Dev → Infra → Network

## หยุด Lab

รัน `docker compose stop` เพื่อหยุด containers โดยเก็บข้อมูลไว้ใน volumes แล้วใช้ `docker compose up -d` เพื่อเปิดอีกครั้ง

## OKD Single Node บน Mac เครื่องนี้

ตรวจสถานะ VM และ Kubernetes API ด้วยคำสั่งนี้:

```sh
./okd status
```

ชุดติดตั้งในเครื่องนี้เป็น OKD 5.0.9 แบบ AMD64 ที่จำลอง CPU ผ่าน QEMU เพราะ VM ARM64 ของ VMware Fusion ใช้กับแพ็กเกจคลัสเตอร์ชุดนี้ไม่ได้ ไฟล์ตั้งค่า QEMU ที่เตรียมไว้จัดสรร RAM 12 GiB ซึ่งต่ำกว่าขั้นต่ำของ OKD 5 Single Node ที่ระบุ 4 vCPU, RAM 16 GiB และดิสก์ 120 GB [ข้อกำหนด OKD 5 Single Node](https://docs.okd.io/5.0/installing/installing_sno/install-sno-preparing-to-install-sno.html)

Mac เครื่องนี้มี RAM รวม 16 GiB จึงไม่เหลือทรัพยากรให้ macOS หากแบ่ง RAM ขั้นต่ำทั้งหมดให้ VM และการจำลอง AMD64 ผ่าน QEMU อาจทำงานช้า สำหรับคลัสเตอร์ OKD 5 ที่พร้อมใช้งาน ให้ใช้เครื่องหรือ VM AMD64 ที่จัดสรรทรัพยากรขั้นต่ำให้ Node ได้ครบ แล้วชี้ `KUBECONFIG` ไปยังไฟล์ของคลัสเตอร์:

```sh
KUBECONFIG=/path/to/kubeconfig ./okd get nodes
```

เมื่อเชื่อมคลัสเตอร์จริงแล้วจึงตั้งค่า Thanos datasource ให้ Grafana/Perses ตามหัวข้อก่อนหน้า ส่วน Grafana, Prometheus, Perses และ OpenObserve ใน Docker ของ Mac ยังใช้ดูข้อมูล Lab ในเครื่องได้ตามปกติ

ชุดทดลองใน `.okd-local/qemu` มีไฟล์ Ignition, ISO และดิสก์ VM ขนาดขยายตามการใช้งาน 125 GB เตรียมไว้แล้ว แต่ยังไม่ใช่คลัสเตอร์ที่ใช้งานได้จนกว่า `./okd get nodes` จะแสดง Node สถานะ `Ready`

ดูความคืบหน้าของ ISO ใน `.okd-local/qemu/iso-download.log` และ Log บูตของ VM ใน `.okd-local/qemu/console.log` ใน OpenObserve สตรีม `okd_bootstrap` เก็บสถานะจริงของบริการติดตั้งที่อ่านจาก VM

```sh
./okd get nodes
./okd get clusterversion
./okd get co
```

สคริปต์ `./okd` เรียก `oc` ที่ติดตั้งไว้พร้อม kubeconfig ของ VM โดยไม่ต้องเพิ่ม `oc` ลงใน `PATH` หรือเขียนทับ kubeconfig ส่วนตัว เมื่อ `./okd get nodes` แสดง `Ready` จึงเริ่มสร้าง Thanos datasource ให้ Grafana และ Perses
