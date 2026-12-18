# สถานะ VM OKD 5 เดิม

เอกสารนี้แยกสถานะของ OKD เดิมออกจาก Kind Lab

- Mac: Apple M4 / ARM64, 10 CPU, RAM 16 GiB
- VM เดิม: OKD 5 payload เป็น AMD64, QEMU TCG, 6 vCPU, 16 GiB guest RAM
- VM disk: qcow2 อยู่ที่ .okd-local/qemu/okd5.qcow2; virtual size 125 GiB, allocated size ประมาณ 40 GiB
- สถานะปัจจุบัน: VM หยุดอย่างปลอดภัย; ไม่ได้ลบดิสก์หรือ kubeconfig
- ระหว่างกู้คืนพบว่า /etc/kubernetes/kubelet.conf ในดิสก์ไม่ตรงกับไฟล์ที่ MachineConfig คาดไว้ ได้สำรองไฟล์เดิมก่อนซ่อม และตรวจ checksum ของไฟล์ที่ซ่อมแล้วว่าตรงกับ MachineConfig
- หลังซ่อม Kubernetes API กลับมาตอบ /readyz และ node กลับเป็น Ready ชั่วคราว แต่ MachineConfigPool และ ClusterVersion Operator ยัง degraded/stuck ที่ประมาณ 50% ขณะ VM ใช้ CPU สูงและ host swap เพิ่มมาก
- จึงหยุด VM อย่างปลอดภัยและใช้ Kind ARM64 สำหรับ local development/monitoring แทน

**ข้อจำกัด:** Kind เป็น Kubernetes upstream cluster ไม่ใช่ OKD/OpenShift การกู้คืนไฟล์ kubelet เพียงรายการเดียวไม่ได้ทำให้ OKD พร้อมใช้งานทั้งหมด และไม่มีหลักฐานว่า OKD console, Routes, Operators หรือ Thanos ใช้งานได้ในขณะนี้

ตรวจสถานะโดยไม่เริ่ม VM:

~~~sh
./okd status
./okd disk-usage
~~~

อย่าใช้ kill/Force Quit กับ QEMU และอย่าลบ .okd-local/qemu/okd5.qcow2 หากต้องการกลับไปกู้ OKD ให้สำรองพื้นที่และทำ snapshot ก่อนแก้ไขเพิ่มเติม VM ใช้การจำลอง x86_64 บน Apple Silicon จึงอาจช้ามากและกิน swap

## เชื่อม Grafana กับ OKD cluster จริงในอนาคต

ทำขั้นตอนนี้เฉพาะเมื่อมี OKD cluster ที่พร้อม และมีสิทธิ์อ่าน metrics แล้วเท่านั้น Kind Lab ในเครื่องนี้ยังไม่มี Thanos endpoint

1. เข้าสู่ OKD Console ของ cluster จริง แล้วใช้เมนูผู้ใช้เลือก **Copy login command** เพื่อ login ด้วย `oc` ใน Terminal
2. ตรวจสิทธิ์และ route ของ Thanos:

   ~~~sh
   oc auth can-i get namespaces
   oc get route thanos-querier -n openshift-monitoring -o jsonpath='{.spec.host}'
   ~~~

   บัญชีที่อ่าน Thanos API ต้องมี `cluster-monitoring-view` หรือสิทธิ์เทียบเท่าตามนโยบายของ cluster
3. ใน Grafana เลือก **Connections → Add new connection → Prometheus** สร้าง datasource เช่น `OKD 5 Thanos` แล้วตั้ง URL เป็น `https://<Thanos route host>`
4. ตั้ง HTTP header `Authorization` เป็น `Bearer <token>` ใน Grafana เอง ใช้ `oc whoami -t` เพื่ออ่าน token ใน Terminal ส่วนตัว ห้ามวาง token ใน repo, screenshot หรือแชท
5. กด **Save & test** และเลือก datasource ใหม่นี้ใน Dashboard

ถ้าต้องการ metrics ของแอปใน project ต้องเปิด User Workload Monitoring และให้แอปเปิด metrics endpoint พร้อม ServiceMonitor/PodMonitor ที่เหมาะสม เก็บหน้า Observe ของ OKD ไว้สำหรับตรวจ Metrics/Targets/Alerting และใช้ Grafana เป็น Operations Overview เพิ่มเติม
