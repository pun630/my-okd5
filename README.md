# Local Kubernetes Observability Lab

> **สถานะ:** Grafana, Prometheus, Perses และ OpenObserve รันบน Docker Desktop ได้ในเครื่องนี้ ส่วน Kubernetes สำหรับแอปตัวอย่างใช้ **Kind บน ARM64** เพื่อให้เหมาะกับ Apple M4 โปรเจกต์นี้ไม่ได้เรียก Kind ว่า OKD

## เปิด Lab

เปิด Docker Desktop แล้วรันจากโฟลเดอร์โปรเจกต์:

~~~sh
./okd doctor
./okd lab start
~~~

คำสั่งเริ่มบริการสังเกตการณ์ สร้างหรือเปิด Kind cluster หนึ่ง node สร้าง image แอปตัวอย่างในเครื่อง และติดตั้งแอป Dev/Staging พร้อม metric และ log collector ถ้าเป็นการติดตั้งครั้งแรก Docker จะดาวน์โหลด image ที่จำเป็น ใช้เวลาตามความเร็วเครือข่าย

| บริการ | ที่อยู่บนเครื่องนี้ | ใช้ดู |
| --- | --- | --- |
| Grafana | [Developer · Application Quick View](http://127.0.0.1:3300/d/developer-quick-view) · [Operations Overview](http://127.0.0.1:3300/d/lab-operations-overview) | ดูแบบ Viewer ได้โดยไม่ต้อง Login เฉพาะ localhost; มีตัวกรองและลิงก์ไป Console, Logs, Prometheus และ Perses |
| Prometheus | [http://127.0.0.1:9090](http://127.0.0.1:9090) | Targets, metrics และ alert rules |
| Perses | [Developer · Application Health](http://127.0.0.1:3380/projects/okd5-lab/dashboards/developer-operations) | Dashboard สำหรับทีม Dev |
| OpenObserve | [http://127.0.0.1:5080](http://127.0.0.1:5080) | Log stream okd5_app_logs |
| OKD 5 Console preview | [http://127.0.0.1:9000](http://127.0.0.1:9000) | Console binary จาก OKD 5 release เชื่อม Kind ด้วยสิทธิ์อ่านอย่างเดียว |
| แอป Dev | [http://127.0.0.1:30080](http://127.0.0.1:30080) | หน้า Frontend ตัวอย่าง |
| แอป Staging | [http://127.0.0.1:30083](http://127.0.0.1:30083) | หน้า Frontend ตัวอย่างอีก namespace |

`./console start` เปิด Console และติดตั้งตัวตรวจ Token ของ macOS ที่ตรวจทุก 15 นาที แล้วสร้าง Token ใหม่เมื่อเหลืออายุต่ำกว่า 2 ชั่วโมง. Console ใช้ CA ของ Kind เพื่อตรวจ TLS ตามปกติและ bind เฉพาะ `127.0.0.1:9000`. `./console status` ตรวจหน้า Dashboard, Kubernetes API, Prometheus API, CA ที่ mount และตัวต่ออายุ. ใช้ `./console renew` เพื่อหมุน Token ทันที และ `./console stop` เพื่อหยุด Console พร้อมปิดตัวตรวจอัตโนมัติ. Token ใช้ ServiceAccount สิทธิ์ get/list/watch ซึ่งไม่มีสิทธิ์อ่าน Secrets หรือแก้ทรัพยากร. หน้านี้เป็น Console จาก OKD 5 ที่เชื่อมกับ Kind จึงไม่มี OpenShift OAuth, Route, Operator, Topology และ Observe แบบคลัสเตอร์ OKD เต็มรูปแบบ

Dashboard Grafana เปิดเป็น Viewer แบบอ่านอย่างเดียวโดยไม่ต้อง Login ที่ localhost; ใช้ตัวกรองและกดลิงก์ไปเครื่องมืออื่นได้. หากต้องการแก้ Dashboard ให้ใช้บัญชี admin เดิม. Volume ใหม่ใช้ admin / admin เป็นค่าเริ่มต้นและควรเปลี่ยนรหัสผ่านทันที

Kind ใช้ kubeconfig แยกของโปรเจกต์ที่ `.okd-local/kind/kubeconfig`; สคริปต์เรียกไฟล์นี้โดยตรงและไม่ใช้ kubeconfig ส่วนตัวของคลัสเตอร์อื่น

## ใช้ Dashboard และทดลองเหตุขัดข้อง

มี namespace development และ staging แต่ละอันมี frontend, checkout-api, order-api และตัวสร้าง traffic เบา ๆ (รอบละประมาณ 10 วินาที) Grafana แสดงสถานะแอป, 5xx, latency P95, Pod/Deployment, CPU/RAM, Node, DNS/network และสถานะ targets ตาม metric ที่เก็บได้จริง

ทดลองทำให้ checkout-api ตอบ 500 แล้วคืนค่าปกติ:

~~~sh
./okd lab fault development checkout-api 500
./okd lab fault development checkout-api normal
~~~

โหมดที่รองรับ: normal, 500, slow, unavailable, dns ใช้เฉพาะแอปตัวอย่างใน Lab นี้

## คำสั่งที่ใช้บ่อย

~~~sh
./okd lab status                 # สถานะ Kind และ workload
./okd monitoring status          # สถานะบริการ monitoring
./okd monitoring logs            # log ของชุด monitoring
./okd dashboard                  # เปิด Developer Quick View ใน Grafana
./okd backup /path/to/okd5-backup.qcow2  # สำรอง QCOW2 ของ OKD เดิม
./okd lab restart development frontend
./okd lab scale development frontend 0
./okd lab scale development frontend 1
./okd monitoring stop            # หยุดบริการ monitoring แต่เก็บข้อมูล
./okd lab stop                   # หยุด monitoring และ Kind node โดยไม่ลบข้อมูล
./okd lab start                  # เปิดกลับ
./okd disk-usage                 # ดูพื้นที่โปรเจกต์และ Docker
./okd cleanup                    # ตรวจไฟล์ชั่วคราว (dry run)
~~~

## ความปลอดภัยและข้อมูล

- บริการ bind เฉพาะ 127.0.0.1; เป็น Lab สำหรับเครื่องนี้ ไม่ได้เปิดให้เครือข่ายภายนอก
- รหัส OpenObserve อยู่ใน .env.openobserve และ Kubernetes Secret ใน cluster ไฟล์นี้ถูก ignore โดย Git ห้าม commit หรือส่งรหัสผ่านออกไป
- Prometheus เก็บไม่เกิน 5 วันหรือ 2 GB; OpenObserve ตั้ง retention 7 วัน; Fluent Bit จำกัด backlog 64 MB
- ./okd lab stop ไม่ลบ volume, image หรือ VM disk; ห้ามใช้ docker system prune เพื่อแก้ปัญหาพื้นที่ เพราะ Docker ใช้ร่วมกับโปรเจกต์อื่น

## OKD 5 เดิม

VM OKD เดิมและ Recovery Disks ถูกลบออกจากโปรเจกต์ตามคำขอคืนพื้นที่ ไฟล์ kubeconfig และไฟล์ติดตั้งบางส่วนยังอยู่ใน `.okd-local` ส่วน Console preview ปัจจุบันใช้ Kind สำหรับสำรวจหน้าจอและทรัพยากร Kubernetes เท่านั้น

Kind Lab เป็นทางเลือกสำหรับเรียนรู้ Kubernetes, Dev/Staging, metrics และ logs ในเครื่อง เป็น Kubernetes จริงสำหรับการทดลอง แต่ **ไม่ใช่ OKD/OpenShift** และไม่มี OpenShift Console, Route, Operator หรือ Thanos ของคลัสเตอร์จริง เก็บหน้า Observe ของ OKD ไว้ใช้เมื่อเชื่อมกับคลัสเตอร์ OKD ที่พร้อมใช้งาน

ดูคู่มือเพิ่มเติม:

- [คู่มือ Observability แบบมีภาพทีละขั้นตอน](docs/usage/README.md)
- [สถาปัตยกรรม](docs/ARCHITECTURE.md)
- [ติดตั้งและเริ่มใช้งาน](docs/INSTALLATION.md)
- [คู่มือผู้ใช้](docs/USER_GUIDE.md)
- [คู่มือ Monitoring](docs/MONITORING_GUIDE.md)
- [แก้ปัญหา](docs/TROUBLESHOOTING.md)
- [การใช้ RAM, CPU และพื้นที่](docs/RESOURCE_USAGE.md)
- [บันทึกสถานะ OKD เดิม](docs/OKD_STATUS.md)
