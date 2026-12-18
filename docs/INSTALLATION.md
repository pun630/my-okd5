# ติดตั้งและเริ่มใช้งาน

## ความต้องการ

- Mac Apple Silicon, Docker Desktop และ internet สำหรับดาวน์โหลด image ในการติดตั้งครั้งแรก
- Docker Desktop มีหน่วยความจำ 8 GiB ตามค่าปัจจุบันของเครื่องนี้; Lab จำกัด memory ของ Compose และแต่ละ Pod ไว้
- CLI kind และ oc; เครื่องนี้ติดตั้งไว้แล้ว ตรวจด้วย ./okd doctor
- มีพื้นที่ว่างหลาย GB สำหรับ Kind node image และ Kubernetes; VM OKD เดิมใช้พื้นที่แยกและยังคงเก็บไว้

## ตั้งค่า OpenObserve

ไฟล์จริง .env.openobserve ถูก ignore โดย Git เพื่อเก็บรหัสผ่านเฉพาะเครื่อง ถ้า clone ใหม่ ให้ทำ:

~~~sh
cp .env.openobserve.example .env.openobserve
open -e .env.openobserve
~~~

เปลี่ยนค่า ZO_ROOT_USER_EMAIL และ ZO_ROOT_USER_PASSWORD ก่อนเริ่ม โดยใช้รหัสผ่านเฉพาะที่คาดเดายาก อย่าใส่รหัสนี้ใน Git, screenshot หรือแชท ถ้า OpenObserve มี data volume เดิมแล้ว ให้ใช้บัญชีเดิมที่สร้างตอนเริ่มใช้ volume ครั้งแรก

## เริ่มระบบทั้งหมด

จากโฟลเดอร์ OKD5:

~~~sh
./okd doctor
./okd lab start
~~~

ครั้งแรกจะทำตามลำดับ: เริ่ม Docker Compose monitoring, สร้าง Kind cluster หนึ่ง ARM64 node หากยังไม่มี, build image แอปในเครื่อง, load image เข้า cluster, deploy แอป/exporter/collector และรอ rollout

credential ของ Kind ถูกเก็บใน `.okd-local/kind/kubeconfig` แยกจาก kubeconfig ของ OKD เดิมที่ `.okd-local/qemu/kubeconfig` และ kubeconfig ส่วนตัว

รอให้คำสั่งแสดง cluster/workloads ready จากนั้นลอง:

~~~sh
curl -fsS http://127.0.0.1:30080/healthz
curl -fsS http://127.0.0.1:30081/metrics
~~~

เปิด Grafana ที่ http://127.0.0.1:3300 และ Dashboard Lab · Operations Overview ใช้ credential ของ Grafana ที่มีอยู่ OpenObserve เปิดที่ http://127.0.0.1:5080 ใช้ค่าที่เก็บใน .env.openobserve

เปิดหน้า Grafana โดยตรงได้ด้วย `./okd dashboard` คำสั่งจะเริ่ม monitoring ถ้ายังไม่พร้อม แล้วเปิด URL ใน Browser

เปิดหน้า Grafana โดยตรงได้ด้วย `./okd dashboard` คำสั่งจะเริ่ม monitoring ถ้ายังไม่พร้อม แล้วเปิด URL ใน Browser

## เปิดและหยุดภายหลัง

~~~sh
./okd lab start
./okd lab stop
~~~

คำสั่ง stop สั่งหยุด Compose และ Kind node แบบปกติ; volumes และข้อมูล cluster ยังอยู่ การเปิดครั้งถัดไปใช้ cluster/volume เดิม

หากต้องการหยุดแค่ monitoring แต่เก็บ Kind cluster ที่ทำงานอยู่:

~~~sh
./okd monitoring stop
./okd monitoring start
~~~

## เชื่อม OKD จริง

Kind เป็น Kubernetes lab สำหรับฝึก ไม่ใช่ OKD การเชื่อม OKD จริงต้องมี cluster ที่สมบูรณ์, credentials และสิทธิ์อ่าน metrics แยกต่างหาก ให้ใช้ OpenShift Observe ต่อไป และสร้าง Prometheus-compatible datasource ของ Thanos ใน Grafana ตามเอกสารเฉพาะขององค์กร ห้ามนำ token หรือ kubeconfig เข้า Git
