# 04 · OpenObserve: ค้น Logs ของแอป

OpenObserve รับและค้น Logs. ใช้หลังพบ 5xx, Latency สูง หรือ Pod restart เพื่อหาข้อความของเหตุการณ์ ณ เวลาเดียวกัน

## ขั้นที่ 1: เปิด Logs และเลือก Stream

เปิด [OpenObserve](http://127.0.0.1:5080), เลือก **Logs**, แล้วเลือก Stream `okd5_app_logs`

![ภาพหน้าจอจริงหน้าเลือก Log stream ของ OpenObserve](screenshots/openobserve-stream-picker.png)

**Stream** คือกลุ่ม Logs ที่เก็บแยกกัน. เลือก `okd5_app_logs` สำหรับ Logs จากแอปบน Kind. `lab_http` เป็น Log/Probe ที่มาจากการตรวจ HTTP ของ Lab ไม่ใช่ Log ภายในแอป

## ขั้นที่ 2: ตรวจ Stream และช่วงเวลา

![ภาพหน้าจอจริงหลังเลือก Stream okd5_app_logs](screenshots/openobserve-selected-stream.png)

| คำบนหน้า | ความหมาย |
|---|---|
| Organization `default` | พื้นที่จัดเก็บข้อมูลของ OpenObserve instance นี้ |
| Stream | กลุ่ม Log ที่เลือกใช้กับ Query ปัจจุบัน |
| Past 15m / Time range | ช่วงเวลาที่ใช้ค้นหา |
| Query editor | ช่องใส่เงื่อนไขหรือ SQL สำหรับกรอง Records |
| Run query | รัน Query หลังเลือก Stream และช่วงเวลา |
| Refresh | โหลดผลเดิมใหม่ |

ถ้ายังไม่เลือก Stream การกด Run อาจไม่มีข้อมูลให้ค้น. ตรวจชื่อ Stream ก่อนรันทุกครั้ง

## ขั้นที่ 3: รัน Query และอ่านผลลัพธ์

เลือก `Past 15m` หรือช่วงที่ครอบคลุมเหตุ แล้วกด **Run query**. เริ่มจากล้าง Query editor ให้ค้นทุก Record ใน Stream ก่อน

![ภาพหน้าจอจริงของผลค้น Logs ใน OpenObserve](screenshots/openobserve-log-results.png)

| ส่วนผลลัพธ์ | ความหมาย |
|---|---|
| Events / Records | จำนวน Log records ที่ตรงกับ Stream, ช่วงเวลา และ Query |
| Histogram | การกระจายจำนวน Logs ตามเวลาในช่วงที่เลือก |
| Table | รายการ Log ที่ค้นพบ |
| Timestamp | เวลาเกิดเหตุของ Record; ใช้เทียบกับ Dashboard |
| Message | ข้อความหรือ JSON ที่แอปส่งเข้า Log |
| Expand record | เปิดรายละเอียดฟิลด์ทั้งหมดของ Record |

## ขั้นที่ 4: อ่าน Record และกรองคำ

คลิกแถว Log เพื่อขยาย Record. ตัวอย่างฟิลด์จากแอป ได้แก่ `timestamp`, `application`, `namespace`, `route`, `status`, `duration_ms`, `pod` และ `message`

![ภาพหน้าจอจริงของ Record ที่ขยายใน OpenObserve](screenshots/openobserve-expanded-record.png)

| ฟิลด์ | ความหมาย |
|---|---|
| `timestamp` | เวลาเกิดเหตุ ใช้เชื่อมกับ Grafana/Prometheus |
| `application` | ชื่อแอป เช่น `checkout-api` |
| `namespace` | สภาพแวดล้อม `development` หรือ `staging` |
| `route` | เส้นทาง HTTP ที่ถูกร้องขอ |
| `status` | HTTP status; 2xx สำเร็จ, 5xx Server error |
| `duration_ms` | เวลาให้บริการคำขอ หน่วยมิลลิวินาที |
| `pod` | Pod ที่สร้าง Log ถ้าฟิลด์นี้มีอยู่ใน Record |
| `message` | ข้อความรายละเอียดที่โปรแกรมบันทึก |

ตัวอย่างค้นชื่อแอป (หลังเลือก Stream):

```text
match_all('checkout-api')
```

ถ้าผลว่าง ให้ลบเงื่อนไขเดิมด้วยการคลิก Query editor, กด `⌘A`, `Delete`, ตรวจช่วงเวลา และกด Run ใหม่. จำนวน Events เปลี่ยนไปตาม Logs ที่เข้ามา จึงอาจไม่เท่าภาพประกอบ

## เชื่อม Log กลับไปยังกราฟ

จด Timestamp, Namespace, Application และ Status จาก Record. ตั้ง Grafana/Perses ให้อยู่ช่วงเวลาเดียวกัน แล้วตรวจ 5xx, P95, Ready replicas และ restarts. Metrics ตอบว่า “เกิดอะไรเพิ่มขึ้น” ส่วน Logs ช่วยดูข้อความหรือรายละเอียดคำขอ

ข้อมูล Credential สำหรับ OpenObserve อยู่ใน `.env.openobserve` บนเครื่องนี้. อย่าใส่รหัสผ่านหรือ Token ลงใน Screenshot, GitHub หรือคู่มือสาธารณะ
