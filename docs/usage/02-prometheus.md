# 02 · Prometheus: Target health และ PromQL

Prometheus อ่าน Metrics จาก Target ตามรอบเวลาและเก็บเป็น time series. หน้านี้ใช้ตรวจว่าอ่านข้อมูลได้ก่อนวิเคราะห์ตัวเลข

## ขั้นที่ 1: ตรวจ Target health

เปิด [Prometheus → Status → Target health](http://127.0.0.1:9090/targets). ขณะตรวจล่าสุดใน Lab มี 25/25 Targets เป็น `UP`; กลุ่ม `kind-apps` มี 6 Targets สำหรับสามแอปในสอง Namespace

![ภาพหน้าจอจริงหน้า Prometheus Targets](screenshots/prometheus-targets.png)

| รายการที่เห็นใน Target | ความหมาย |
|---|---|
| Job | กลุ่มงานที่รวบรวม Target ชนิดเดียวกัน เช่น `kind-apps` |
| Endpoint | URL ที่ Prometheus เข้าไปอ่าน Metrics |
| State / Health | `UP` หมายถึง scrape รอบล่าสุดสำเร็จ; `DOWN` คืออ่านไม่สำเร็จ |
| Labels | ป้าย `cluster`, `namespace`, `application`, `job` ใช้แบ่งข้อมูล |
| Last scrape | เวลาที่ Prometheus อ่าน Endpoint รอบล่าสุด |
| Scrape duration | เวลาที่ใช้ในการ scrape รอบนั้น |
| Last error | ข้อความสาเหตุเมื่อ scrape ไม่สำเร็จ |

Target `UP` ไม่ได้หมายความว่า User flow ทั้งหมดถูกต้อง; เป็นเพียงการยืนยันว่าปลายทาง Metrics ตอบ

## ขั้นที่ 2: Query `up`

เปิด [Prometheus Query](http://127.0.0.1:9090/query). ใส่ `up` ในช่อง Expression แล้วกด **Execute**

![ภาพหน้าจอจริง Query up บน Prometheus](screenshots/prometheus-query-up.png)

| ส่วนบนหน้า Query | ความหมาย |
|---|---|
| Expression | ช่องเขียน PromQL |
| Execute | สั่งประเมิน Query ณ เวลาที่เลือก |
| Table | แสดง Labels และค่าปัจจุบันเป็นตาราง |
| Graph | แสดงค่าเปลี่ยนตามเวลา |
| Evaluation time | เวลาอ้างอิงที่ใช้คำนวณ Instant query |
| Result series | จำนวน time series ที่ตรงกับ Query |
| Label set | ป้ายกำกับที่บอกว่าแต่ละ Series เป็นของ Job/Target ใด |

ค่า `up` เป็น `1` เมื่อ scrape ผ่าน และ `0` เมื่อ Prometheus รู้จัก Target แต่ scrape ไม่ผ่าน. ถ้าไม่มี Series ให้กลับไปหน้า Targets ตรวจว่าได้ตั้ง Target และเลือกช่วงเวลาถูกต้องหรือไม่

## ขั้นที่ 3: แยก Metrics ของแอป

![ภาพหน้าจอจริง Query ของแอปบน Kind](screenshots/prometheus-query-app.png)

คัดลอก Query ที่ต้องการลง Expression:

```promql
up{job="kind-apps"}
```

อัตราคำขอต่อวินาที แยกตาม Namespace และ Application:

```promql
sum by (namespace, application) (
  rate(http_server_requests_total{job="kind-apps"}[5m])
)
```

คำขอ HTTP 5xx:

```promql
sum by (namespace, application) (
  rate(http_server_requests_total{job="kind-apps", status=~"5.."}[5m])
)
```

ค่า P95 latency เป็นมิลลิวินาที:

```promql
histogram_quantile(
  0.95,
  sum by (le, namespace, application) (
    rate(http_server_request_duration_seconds_bucket{job="kind-apps"}[5m])
  )
) * 1000
```

Metric histogram ต้นทางนับหน่วยวินาที; คูณ `1000` เพื่อแปลงเป็น ms. ตัวเลือก `[5m]` เป็นหน้าต่างคำนวณ Rate ไม่ใช่ช่วงเวลาทั้งหมดของหน้า

## องค์ประกอบของ Metric

| คำ | ความหมาย |
|---|---|
| Metric name | ชื่อค่าที่บันทึก เช่น `http_server_requests_total` |
| Sample | ค่า Metric ณ เวลาใดเวลาหนึ่ง |
| Time series | ค่าเดียวกันต่อเนื่องตามเวลา โดยแยกตาม Labels |
| Label | มิติข้อมูล เช่น `namespace="development"` |
| `rate()` | ประมาณอัตราการเพิ่มของ Counter ต่อวินาทีในช่วงที่กำหนด |
| Histogram bucket | ถังสะสมช่วงเวลา ใช้คำนวณ quantile เช่น P95 |
| PromQL | ภาษาสำหรับเลือกและคำนวณ Prometheus time series |

ถ้า Query ว่าง ให้ตรวจชื่อ Metric/Label, เลือก Table หรือ Graph ให้เหมาะ, ขยาย Time range และตรวจ Target health ก่อนแก้ Dashboard
