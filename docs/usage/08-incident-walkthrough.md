# 08 · ตัวอย่างไล่เหตุ 5xx จากแอปไปถึง Logs

ตัวอย่างนี้ทดลองกับแอปจำลองใน Namespace `development`. ไม่กระทบบริการจริงหรือ OKD Cluster

## 1. ทำให้แอปตัวอย่างตอบ 500

```sh
cd ~/Desktop/OKD5
./okd lab fault development checkout-api 500
```

ปล่อยให้ Traffic generator สร้างคำขอ แล้วรออย่างน้อยหนึ่งรอบ scrape. โปรเจกต์ตั้ง Scrape interval ของ `kind-apps` ที่ 15 วินาที; การเปลี่ยนกราฟอาจต้องรอ 15–30 วินาที

## 2. ดูผลกระทบใน Grafana หรือ Perses

เลือก Namespace `development`, Application `checkout-api` และ Time range ที่ครอบคลุมตอนสั่ง Fault. ตรวจ HTTP 5xx, Request rate, P95 และ Ready replicas

![ภาพหน้าจอจริง Grafana Operations Overview สำหรับดูผลกระทบของแอป](screenshots/grafana-overview.png)

กราฟว่างให้ตรวจ Time range และ Prometheus Targets ก่อน. Target `UP` เพียงยืนยันว่า Metrics endpoint อ่านได้ ไม่ได้หมายความว่าคำขอของแอปตอบ 2xx

## 3. ตรวจ Metrics ใน Prometheus

เปิด Prometheus Query แล้วรัน:

```promql
sum by (namespace, application) (
  rate(http_server_requests_total{job="kind-apps", status=~"5.."}[5m])
)
```

ผลแสดงอัตราคำขอ 5xx แยกตาม Namespace และแอป. เปรียบเทียบ Labels และช่วงเวลาเดียวกับ Grafana

## 4. หา Record ใน OpenObserve

เลือก Logs → Stream `okd5_app_logs`, ตั้ง Time range ครอบคลุมเวลาทดลอง, ล้างเงื่อนไขเดิม แล้วกด **Run query**. ตรวจ `application=checkout-api`, `namespace=development`, `status=500`, `route` และ `duration_ms`

![ภาพหน้าจอจริง Record รายละเอียดจาก OpenObserve](screenshots/openobserve-expanded-record.png)

ถ้าผลว่าง ให้ตรวจว่า Fluent Bit Pod เป็น Running และดู Logs ของ Collector. Stream `lab_http` เป็น Probe Logs ไม่ใช่ Application Logs

## 5. คืนแอปสู่ปกติ

```sh
./okd lab fault development checkout-api normal
```

รอ scrape รอบใหม่ แล้วตรวจว่า 5xx ลดลง. ข้อมูล Metrics/Logs ที่เก็บไปแล้วอาจคงอยู่จนหมด Retention ซึ่งเป็นพฤติกรรมปกติ

## บทบาทของแต่ละเครื่องมือในเหตุการณ์

| เครื่องมือ | ใช้ตอบคำถาม |
|---|---|
| Grafana | แอปหรือผู้ใช้ได้รับผลกระทบเท่าใดในช่วงเวลาใด |
| Perses | ทีม Dev เห็น Rate, Error, Latency และ Replicas อย่างไร |
| Prometheus | Metric/Target ใดมีค่าผิดปกติและ Labels ระบุแอปไหน |
| OpenObserve | Log record ใดบันทึก Status, Route และรายละเอียดคำขอ |
| Console preview / Kind | Pod, Deployment, Event หรือ Restart ใดสัมพันธ์กับเหตุ |
| Fluent Bit | Collector อ่าน/ส่ง Logs ได้หรือไม่ |
