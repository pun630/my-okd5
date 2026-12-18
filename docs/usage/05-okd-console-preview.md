# 05 · OKD 5 Console preview ที่เชื่อม Kind

หน้า Console ใช้โปรแกรม Console จาก OKD 5 release จริง แต่ API ที่อ่านข้อมูลคือ Kind Kubernetes. ใช้ศึกษาหน้าตาและรายการทรัพยากรพื้นฐาน เช่น Pods, Deployments, Services, Events และ Logs ได้

Image ที่ใช้อยู่คือ `quay.io/okd/scos-content@sha256:c11bc3c060ac5a3a531103f036edb3c1bd6ec20b3a475228363e8806dfffc601` จาก OKD `5.0.0-okd-scos.10` ซึ่งเป็น `linux/amd64`; Docker Desktop บน M4 รัน Image นี้แบบ emulation. Source Console รุ่น `release-5.0` ดูได้ที่ [openshift/console](https://github.com/openshift/console/tree/release-5.0)

> **ภาพประกอบ:** ยังไม่มีภาพจับหน้าจอจริงของ Console ในชุดนี้ เพราะระบบไม่อนุมัติการควบคุม Browser. ภาพ Diagram ด้านล่างแสดงการเชื่อมต่อเท่านั้น ไม่ใช่ภาพหน้าจอหรือหน้า Console จำลอง

## เปิด Console

จาก Terminal ที่ `~/Desktop/OKD5`:

```sh
./console status
./console start
```

เมื่อขึ้น `HTTP status: 200` ให้เปิด [http://127.0.0.1:9000](http://127.0.0.1:9000). ถ้าไม่เปิด ให้ตรวจ Kind ก่อนด้วย `./okd lab status`. Console มีการตั้ง `user-auth=disabled` สำหรับ Lab นี้ และใช้ ServiceAccount สิทธิ์อ่านข้อมูล; เปิดบริการเฉพาะ Loopback `127.0.0.1` เท่านั้น

ถ้าขึ้นหน้าว่างหรือข้อมูลไม่โหลด:

1. ตรวจ `./console status` และ `docker logs --tail 80 okd5-console`
2. ตรวจ Node ว่า `Ready` ด้วย `./okd lab status`
3. หาก Token หมดอายุ ให้รัน `./console start` เพื่อสร้าง Token 24 ชั่วโมงชุดใหม่

```sh
./console stop       # หยุดเฉพาะ Console; ข้อมูล Kind ไม่ถูกลบ
./console start      # เปิด Console ใหม่
```

## อ่าน Overview และ Workloads

เมนูชื่อและตำแหน่งอาจต่างเล็กน้อยตาม Console build. ให้เลือก Cluster/Project หรือ Namespace ที่ต้องการดู แล้วเปิดรายการทรัพยากรที่รองรับ:

| รายการบนหน้า | ความหมาย | ใช้ตรวจอะไร |
|---|---|---|
| Namespace / Project | ขอบเขตแยกทรัพยากรในคลัสเตอร์ | เลือก `development`, `staging`, `monitoring` หรือ `observability` |
| Node | เครื่องที่รัน Pods; ที่นี่เป็น Node เดียวของ Kind | ดู `Ready`, เวอร์ชัน Kubernetes และทรัพยากรของ Node |
| Pod | หน่วยรัน Container ที่เล็กที่สุดใน Kubernetes | ดูสถานะ, Ready, อายุ, Restart count, Container และ Logs |
| Deployment | ตัวควบคุมจำนวนสำเนาแอปที่ต้องการ | เปรียบเทียบ Desired/Available replicas และดู rollout |
| ReplicaSet | ตัวที่ Deployment ใช้คุมจำนวน Pods รุ่นหนึ่ง | ตรวจสอบว่าทำไม Pod ถูกสร้างหรือเปลี่ยนรุ่น |
| Service | ชื่อเครือข่ายคงที่ที่ชี้ไปยัง Pods ตาม Selector | ตรวจ Port และดูว่ามี Pods เป็น Backend หรือไม่ |
| DaemonSet | คำสั่งให้มี Pod ประจำแต่ละ Node | ใน Lab ใช้กับ `node-exporter` และ `fluent-bit` |
| ConfigMap | การตั้งค่าที่ไม่ใช่รหัสลับ | ใช้เก็บ config ของ Fluent Bit |
| ServiceAccount | ตัวตนที่ Pod/โปรแกรมใช้เรียก Kubernetes API | Console ใช้ `okd-console-reader` แบบอ่านอย่างเดียว |
| Events | บันทึกเหตุการณ์ เช่น Scheduled, Pulled, Started, Failed | อ่าน Reason, Message, Object และเวลาเพื่อหาสาเหตุ |

ใน `development` และ `staging` มี Deployment `frontend`, `checkout-api`, `order-api` และ `traffic-generator`. ค่า `1/1` ในคอลัมน์ Ready ของ Pod หมายถึง Container พร้อมตาม Readiness probe; `Running` อย่างเดียวไม่รับประกันว่า Endpoint ของแอปตอบถูกต้อง

## เปิด Pod, Logs และ Events

1. เลือก Namespace เช่น `development`.
2. เปิด Workloads แล้วเลือก Pods.
3. คลิก Pod ของ `checkout-api` หรือ `frontend`.
4. ตรวจ Ready, Restarts, Node และ Events.
5. เปิด Logs เพื่ออ่าน `stdout/stderr` ของ Container.

| ค่าในรายละเอียด Pod | ความหมาย |
|---|---|
| Name | ชื่อ Pod; ส่วนท้ายมักเป็นรหัสที่ Deployment สร้างให้ |
| Status | ขั้นตอนปัจจุบัน เช่น Pending, Running, Failed |
| Ready | จำนวน Container ที่ผ่าน Readiness เทียบกับทั้งหมด เช่น `1/1` |
| Restarts | จำนวนครั้งที่ Container เริ่มใหม่; ค่าสูงขึ้นอาจบอกปัญหา |
| Node | Node ที่จัด Pod ไปรัน |
| IP | ที่อยู่ภายในเครือข่าย Pod ของคลัสเตอร์ |
| Events | คำอธิบายจาก Scheduler, Kubelet หรือ Controller |
| Logs | ข้อความที่โปรแกรมพิมพ์ออกมา; ไม่ใช่ Logs จากทุก Container ในเครื่อง |

Console มีสิทธิ์ `get/list/watch` สำหรับทรัพยากรที่ระบุใน Role และอ่าน `pods/log` ได้ แต่ไม่มีสิทธิ์สร้างหรือแก้ Deployment และไม่มีสิทธิ์อ่าน Secrets. เมนูที่ต้องใช้ OAuth, OpenShift Routes, Operators, Console plugins หรือสิทธิ์แบบ Cluster Admin อาจเปิดไม่ได้

## Services และ Topology

Service เช่น `frontend` จับคู่ Pod ผ่าน Selector และเปิดพอร์ตภายในคลัสเตอร์. ใน Lab ตัวอย่าง Service ใช้ NodePort: Development frontend อยู่ที่ `127.0.0.1:30080`, Staging อยู่ที่ `127.0.0.1:30083`.

Topology/Observe แบบ OpenShift ต้องอาศัยข้อมูลหรือ Plug-in เพิ่ม. บน Kind อาจไม่แสดงแผนผังหรือ Metrics แบบเดียวกับ OKD จริง. Console log มีการเรียก OpenShift `ConsolePlugin` ซึ่งคลัสเตอร์นี้ไม่มี จึงไม่ควรใช้หน้านี้เป็นหลักฐานว่า Observe/Topology ของ OKD ใช้ได้

![แผนภาพเชื่อมแอปบน Kind เข้ากับ Metrics และ Logs](screenshots/lab-data-flow.svg)

## สิ่งที่ได้และสิ่งที่ยังไม่มี

**ใช้ได้:** ทดลองหน้า Console จาก OKD 5, เลือกดู Namespace, Nodes, Pods, Deployments, Services, Events และ Logs โดยอ่านข้อมูลจาก Kind.

**ยังไม่มี:** OKD Cluster จริง, OAuth, OpenShift Routes, Operators, OperatorHub, Cluster Observability Operator, Thanos/Observe ของ OKD และสิทธิ์แก้ไขทรัพยากร. สถานะ Console ที่พอร์ต 9000 ไม่ได้แปลว่าติดตั้ง OKD สำเร็จ
