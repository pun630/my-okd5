# 03 · Perses: Developer Dashboard

Perses เป็นเครื่องมือ Dashboard ที่อ่าน Metrics จาก Prometheus. ใน Lab มี Dashboard `Developer · Application Health` สำหรับเริ่มจากสถานะแอปและความผิดปกติที่ผู้ใช้เห็น

## ขั้นที่ 1: เปิด Project และ Dashboard

เปิด [OKD 5 Lab → Developer · Application Health](http://127.0.0.1:3380/projects/okd5-lab/dashboards/developer-operations)

![ภาพหน้าจอจริงของ Perses Developer Dashboard](screenshots/perses-developer-dashboard.png)

| สิ่งที่เห็น | ความหมาย |
|---|---|
| Project breadcrumb | ตำแหน่ง Project ที่เก็บ Dashboard และ datasource |
| Dashboard title | ชื่อชุด Panel ที่เปิดอยู่ |
| Time range | เวลาย้อนหลังที่ Query ของ Panel ใช้ |
| Refresh interval | ความถี่ที่ Dashboard โหลดข้อมูลใหม่ |
| Refresh button | โหลด Dashboard อีกครั้งทันที |
| Panel | กราฟหรือค่าหนึ่งชุด เช่น 5xx หรือ P95 |
| Legend | ชื่อ Series และ Labels ที่อธิบายเส้นกราฟ |
| Unit | หน่วยของค่าที่แสดง เช่น req/s, %, ms หรือ replicas |

## ขั้นที่ 2: อ่าน Panel สำหรับ Dev

1. ตั้ง Time range ให้ครอบคลุมเวลาที่พบเหตุ.
2. เทียบ request rate กับ HTTP 5xx.
3. ดู P95 latency ว่าขยับพร้อม Error หรือไม่.
4. ดู Ready replicas และ Pod restarts เพื่อหาสัญญาณ rollout หรือ Container เริ่มใหม่.

| Panel | ตอบคำถาม |
|---|---|
| Request rate | แอปได้รับคำขอมากน้อยเท่าใดต่อวินาที |
| HTTP 5xx | มีคำขอที่แอปตอบผิดพลาดฝั่ง Server หรือไม่ |
| P95 | 95% ของคำขอตอบภายในเวลากี่ ms |
| Ready replicas | จำนวน Pod ที่พร้อมเทียบกับจำนวนที่ต้องการ |
| Pod restarts | มี Container เริ่มใหม่เพิ่มขึ้นหรือไม่ |

Request rate เพิ่มพร้อม 5xx เพิ่ม: เปิด OpenObserve ค้น Logs เวลาเดียวกัน. P95 เพิ่มแต่ 5xx คงที่: ตรวจ Logs และการใช้ CPU/RAM ของ Pod. Ready replicas ลด: เปิด Console preview หรือใช้ Kubernetes CLI ตรวจ Events

## ขั้นที่ 3: ตรวจแหล่งข้อมูลเมื่อไม่มีกราฟ

Dashboard ใช้ Prometheus datasource ของ Lab นี้ ไม่ได้ต่อ Thanos. ถ้า Panel ไม่มีข้อมูล:

1. เปิด [Prometheus Targets](http://127.0.0.1:9090/targets) และดู Job ของแอป.
2. ตรวจ Time range และตัวกรอง Namespace/Application.
3. ตรวจ Prometheus datasource ของ Perses ว่าชี้ไปยัง Prometheus ใน Compose.
4. ถ้ายังไม่พบ ให้ตรวจ Query ของ Panel ก่อนสร้าง Dashboard ใหม่

## ศัพท์หน้า Perses

**Project** เป็นพื้นที่จัดกลุ่ม Dashboard และการตั้งค่า. **Datasource** เป็นแหล่ง Metrics ที่ Query ไปอ่าน. **Panel** คือองค์ประกอบกราฟ/ตัวเลขหนึ่งชุด. **Legend** ใช้แยกหลาย Series บนกราฟ. **Refresh interval** กำหนดการโหลดซ้ำและไม่เปลี่ยนช่วงเวลาที่กำลังดู

Dashboard นี้อ่าน Metrics จากแอปตัวอย่างบน Kind; การมีชื่อ OKD ใน Project ไม่ได้หมายถึงเชื่อมกับ OKD cluster จริง
