# 01 · Grafana: Operations Overview

Grafana คือหน้า Dashboard รวม Metrics จาก Prometheus. หน้า **Developer · Application Quick View** แสดงแอป, HTTP error, latency และ Pod ก่อน; ลิงก์ด้านบนพาไป Console preview, OpenObserve Logs, Prometheus Targets และ Perses. ใช้ **Operations Overview** เมื่อต้องการไล่ต่อด้าน Node, Network และ Monitoring

## ขั้นที่ 1: เปิด Dashboard และเลือกขอบเขต

เปิด [Developer · Application Quick View](http://127.0.0.1:3300/d/developer-quick-view). หน้า Dashboard ให้สิทธิ์ Viewer แบบอ่านอย่างเดียวโดยไม่ต้อง Login ที่ localhost; ใช้ตัวกรองและกดลิงก์ได้. หากต้องการแก้ไข ให้ Login ด้วยบัญชี admin เดิม. เปิด [Operations Overview](http://127.0.0.1:3300/d/lab-operations-overview) เพื่อดูรายละเอียด Infra/Network

## ขั้นที่ 1ก: อ่าน Developer Quick View

หน้า Quick View กรองข้อมูลด้วย Cluster, Namespace และ Application ที่แถบด้านบน. กดเส้นกราฟเพื่ออ่านค่า ณ เวลานั้น; ใช้เมนูลิงก์ด้านบนหรือข้อความเริ่มต้นในหน้าเพื่อเปิด Console, Logs และ Dashboard เครื่องมืออื่น. ข้อมูล Metrics เป็นข้อมูลจริงจากแอปตัวอย่างบน Kind ไม่ใช่ OKD Cluster

หน้า Quick View เรียงการ์ดไว้ดังนี้: **Replicas พร้อม (%)**, **Ready Pods**, **คำขอ HTTP/วินาที**, **HTTP 5xx**, และ **P95 เวลาตอบ**. กราฟด้านล่างแสดง HTTP errors กับ P50/P95/P99; แผงท้ายช่วยไล่ Container restarts, Pending Pods, CrashLoopBackOff/OOMKilled และ CPU/RAM ของแอป. ถ้าไม่มีข้อผิดพลาด เส้น HTTP errors จะแสดงค่าใกล้ศูนย์

กดลิงก์ใน Dashboard เพื่อเปิด OKD Console preview ที่อ่าน Kind, OpenObserve Logs, Prometheus Targets, Perses Developer Dashboard หรือ Operations Overview ฉบับเต็ม. ภาพหน้าจอจริงที่แนบด้านล่างเป็น Operations Overview; ยังไม่มีภาพ Capture ของหน้า Quick View ใหม่นี้

## ขั้นที่ 1ข: อ่าน Operations Overview ฉบับเต็ม

![ภาพหน้าจอจริงของ Grafana Operations Overview](screenshots/grafana-overview.png)

| ตัวกรองใน Operations Overview | ความหมาย |
|---|---|
| ชื่อ Dashboard | ชุดแผงที่กำลังเปิด; ที่นี่คือ Operations Overview |
| Data source | Prometheus ซึ่งเป็นแหล่ง Metrics ของ Lab |
| Cluster | เลือกข้อมูล Cluster/Kind ที่ต้องการกรอง |
| Namespace | จำกัดแผงให้ `development` หรือ `staging` |
| Application | เลือก `frontend`, `checkout-api` หรือ `order-api` |
| Time range | ช่วงเวลาที่ Query ใช้ เช่น Last 30 minutes |
| Refresh | โหลดข้อมูลซ้ำตามรอบ หรือกดเพื่อ Refresh ทันที |
| Info icon | คำอธิบายความหมายและข้อจำกัดของ Panel |

เปลี่ยนตัวกรองแล้วรอให้ Panel โหลดใหม่. ถ้าช่วงเวลาที่เลือกไม่มี Samples อาจเห็น `No data` แม้แอปจะกำลังทำงาน

## ขั้นที่ 2: ดูผลกระทบฝั่งแอป

![ภาพหน้าจอจริงของแผง Dev ใน Grafana](screenshots/grafana-overview.png)

| Panel / ค่า | คืออะไร | วิธีอ่าน |
|---|---|---|
| App availability / `up` | ผลการ scrape endpoint | `1` หมายถึงอ่าน Metrics ได้; ไม่ใช่ Health check ทุกเส้นทาง |
| Request rate | จำนวนคำขอต่อวินาที | เปรียบเทียบกับช่วงก่อนหน้าหรือช่วงที่เกิดปัญหา |
| HTTP 5xx | สัดส่วนหรือจำนวนคำขอที่ Server ตอบผิด | ถ้าเพิ่ม ให้เทียบเวลาและเปิด Logs |
| P95 latency | เวลาไม่เกินที่ 95% ของคำขอตอบกลับ | หน่วยแสดงเป็น ms; ค่าสูงคือผู้ใช้บางส่วนรอนาน |
| Ready replicas | จำนวนสำเนา Pod ที่พร้อมเทียบกับจำนวนที่ต้องการ | ค่าต่ำกว่า Desired อาจทำให้รับงานได้น้อยลง |
| Pod restarts | จำนวนเริ่มใหม่ของ Container | ถ้าเพิ่ม ให้ตรวจ Pod Events และ Logs |

## ขั้นที่ 3: ดู Node และ Network

![ภาพหน้าจอจริงของแผง Infra และ Network](screenshots/grafana-infra-network.png)

| Panel / ค่า | แหล่งข้อมูลและความหมาย |
|---|---|
| CPU | `node-exporter`; การใช้ CPU ของ Linux Kind node |
| RAM | `node-exporter`; การใช้ Memory ของ Linux Kind node |
| Disk | `node-exporter`; Filesystem ที่มองเห็นจาก Kind node |
| DNS | Metrics จาก CoreDNS / HTTP probe ตาม Query ของ Dashboard |
| Network/HTTP probe | ผลการทดสอบ Endpoint และ traffic ที่ Lab สร้าง |
| Threshold / สี | สีหรือเส้นเกณฑ์เตือนสำหรับอ่านค่า; ไม่ได้ยืนยัน Alert ถูกส่งออกนอกเครื่อง |

ค่าของ Node exporter มาจาก Linux container ของ Kind ไม่ใช่กราฟฮาร์ดแวร์ macOS โดยตรง. DNS/HTTP probe เป็นของ Lab นี้ ไม่ใช่เครือข่ายองค์กร

## ขั้นที่ 4: ตรวจระบบ Monitoring

![ภาพหน้าจอจริงของแผง Monitoring Health](screenshots/grafana-monitoring-health.png)

แผงนี้ใช้ตอบว่า Prometheus อ่านข้อมูลจากแหล่งหลักได้หรือไม่ และ Fluent Bit ส่ง Logs หรือไม่. `Target UP` หมายถึง scrape ผ่าน; ถ้า App panel ยังไม่มีข้อมูล ให้ตรวจ Namespace/Application, ช่วงเวลา และ Prometheus Targets เพิ่ม

## ไล่เหตุผิดปกติต่อ

1. จด Namespace, Application และช่วงเวลาที่กราฟผิดปกติ.
2. เปิด Prometheus Targets เพื่อตรวจแหล่ง Metrics.
3. เปิด OpenObserve Stream `okd5_app_logs` แล้วค้นช่วงเวลาเดียวกัน.
4. กลับมาดู P95, 5xx, replicas และ restarts.

กราฟใช้ข้อมูลที่ Lab เก็บจริงจากแอปตัวอย่างใน Kind. Dashboard นี้ยังไม่ได้ต่อ Thanos หรือ Prometheus ของ OKD จริง
