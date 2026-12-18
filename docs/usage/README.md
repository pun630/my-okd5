# คู่มือใช้งาน Local OKD 5 Console Preview และ Observability Lab

คู่มือภาษาไทยฉบับรวมสำหรับเปิด Lab, ทดลองหน้า Console, ดูสถานะแอป, อ่าน Metrics และค้น Logs ครอบคลุม Docker Desktop, Kind, OKD 5 Console preview, Grafana, Prometheus, Perses, Fluent Bit และ OpenObserve

> **ขอบเขตสำคัญ:** เครื่องนี้รัน Kubernetes บน Kind ไม่ใช่ OKD Cluster. หน้าเว็บที่พอร์ต 9000 ใช้ Console binary จาก OKD 5 release จริง แต่เชื่อมกับ Kind เพื่อให้ทดลองเมนูและอ่านทรัพยากร Kubernetes ได้ จึงไม่มีฟังก์ชันเฉพาะ OpenShift ที่ต้องพึ่งคลัสเตอร์ OKD จริง

## ตรวจสถานะล่าสุด

ตรวจจากเครื่องเมื่อ 18 ธันวาคม 2026:

- Kind cluster `okd5-lab`: Node `okd5-lab-control-plane` เป็น `Ready` บน ARM64
- OKD 5 Console preview: Container ทำงาน และ `http://127.0.0.1:9000` ตอบ HTTP 200
- Prometheus, Grafana, Perses, OpenObserve และ Fluent Bit: Container ทำงาน
- Prometheus: 25/25 Targets เป็น `UP` ตอนตรวจ; รวมแอปตัวอย่าง 6 Targets
- แอปตัวอย่างอยู่ใน Namespace `development` และ `staging`
- OKD VM เดิมไม่ได้ทำงานใน Lab นี้ และข้อมูลปัจจุบันไม่ได้มาจากคลัสเตอร์ OKD จริง

## สารบัญ

1. [เริ่มและหยุด Lab](00-เริ่มต้น.md)
2. [Grafana: Developer Quick View และ Operations Overview](01-grafana.md)
3. [Prometheus: Targets และ PromQL](02-prometheus.md)
4. [Perses: Developer Dashboard](03-perses.md)
5. [OpenObserve: ค้น Logs](04-openobserve.md)
6. [OKD 5 Console preview](05-okd-console-preview.md)
7. [Kind และทรัพยากร Kubernetes](06-kind-resources.md)
8. [Docker Desktop และ Fluent Bit](07-docker-fluentbit.md)
9. [ตัวอย่างไล่เหตุขัดข้องตั้งแต่แอปถึง Logs](08-incident-walkthrough.md)

## เปิดใช้งานแบบเร็ว

เปิด Terminal ในโฟลเดอร์โปรเจกต์ แล้วรัน:

```sh
cd ~/Desktop/OKD5
./okd doctor
./okd lab start
./okd lab status
./console start
```

เมื่อสถานะพร้อม ให้เปิด URL ในตาราง:

| เครื่องมือ | URL ในเครื่อง | ใช้ดูอะไร |
|---|---|---|
| Grafana | [Developer Quick View](http://127.0.0.1:3300/d/developer-quick-view) · [Operations Overview](http://127.0.0.1:3300/d/lab-operations-overview) | Viewer แบบอ่านอย่างเดียวเปิดได้โดยไม่ต้อง Login ที่ localhost; เริ่มจากสถานะแอปแล้วไล่ต่อ Node, Network และการเก็บข้อมูล |
| Prometheus | [127.0.0.1:9090](http://127.0.0.1:9090/targets) | Targets, Metrics และ PromQL |
| Perses | [127.0.0.1:3380](http://127.0.0.1:3380/projects/okd5-lab/dashboards/developer-operations) | Dashboard สำหรับดูสุขภาพแอปฝั่ง Dev |
| OpenObserve | [127.0.0.1:5080](http://127.0.0.1:5080) | Logs ใน Stream `okd5_app_logs` |
| OKD 5 Console preview | [127.0.0.1:9000](http://127.0.0.1:9000) | สำรวจเมนูและอ่าน Kubernetes resources บน Kind |

## ภาพและขอบเขตของหลักฐาน

ภาพ Grafana ในคู่มือนี้เป็นหน้า Operations Overview ที่บันทึกจากเว็บจริงเมื่อ 17 ธันวาคม 2026; Developer Quick View เป็นหน้าใหม่ที่อธิบายไว้แต่ยังไม่มีภาพ Capture จริง. ภาพ Prometheus, Perses และ OpenObserve เป็นภาพจากเว็บจริงที่บันทึกไว้ในโปรเจกต์. สถานะบริการและ Kubernetes ที่ระบุด้านบนตรวจซ้ำจากเครื่องเมื่อ 18 ธันวาคม 2026. แผนภาพ Data flow เป็นภาพอธิบายเส้นทางข้อมูล ไม่ใช่ภาพหน้าจอโปรแกรม

ยังไม่มีภาพจับหน้าจอจริงของหน้า Console, Docker Desktop, Kind CLI และ Fluent Bit ในชุดไฟล์นี้ เนื่องจากระบบไม่อนุมัติการควบคุม Browser/แอปในรอบนี้ จึงไม่ได้วาดหน้าจอเลียนแบบหรืออ้างภาพคำสั่งเป็นภาพหน้าจอจริง. แต่ละส่วนระบุภาพที่ขาดไว้ตรงหัวข้อ และอธิบายขั้นตอนด้วยคำสั่งที่ใช้ได้จริง

## เส้นทางข้อมูล

![แผนภาพเส้นทาง Metrics และ Logs ใน Lab; เป็นแผนภาพ ไม่ใช่ภาพจับหน้าจอ](screenshots/lab-data-flow.svg)

## กติกาการอ่าน Dashboard

- ตัวเลขหรือกราฟว่างหมายถึงไม่มี Sample ในขอบเขตและช่วงเวลาที่เลือก ไม่ได้แปลว่าเป็นศูนย์เสมอไป
- `UP` หมายถึง Prometheus อ่าน Endpoint ได้รอบล่าสุด ไม่ได้ยืนยันว่าแอปทำงานถูกต้องทุกกรณี
- CPU, RAM และ Disk ของ Node exporter เป็นค่าจาก Linux node ของ Kind ไม่ใช่สถิติฮาร์ดแวร์ macOS โดยตรง
- Prometheus เก็บ Metrics; OpenObserve เก็บ Logs. ต้องตรวจคนละหน้าจอและเทียบเวลาเดียวกัน
- URL ทั้งหมด bind เฉพาะ `127.0.0.1` เพื่อเปิดบนเครื่องนี้
