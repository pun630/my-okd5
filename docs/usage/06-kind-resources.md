# 06 · Kind และทรัพยากร Kubernetes ที่เห็นใน Console

Kind สร้าง Kubernetes cluster สำหรับทดสอบใน Docker. Lab นี้มี Node เดียวชื่อ `okd5-lab-control-plane` และ Kubernetes เวอร์ชันที่ตรวจล่าสุดคือ v1.37.0 บน ARM64. **Kind ไม่ใช่ OKD** แม้จะใช้ชื่อโปรเจกต์ `okd5-lab`

> **ภาพประกอบ:** ไม่มีภาพจับหน้าจอจริงของ Kind CLI/Console ในชุดนี้. ใช้คำสั่งต่อไปนี้เพื่อดูข้อมูลจริง และเปิด [หน้า Console preview](http://127.0.0.1:9000) เพื่อสำรวจรายการในหน้าจอ

## ตรวจ Context และ Node

ใช้ kubeconfig ของโปรเจกต์โดยระบุเต็มทุกครั้ง เพื่อไม่สั่งกับ Cluster อื่น:

```sh
kubectl --kubeconfig .okd-local/kind/kubeconfig \
  --context kind-okd5-lab get nodes -o wide

kubectl --kubeconfig .okd-local/kind/kubeconfig \
  --context kind-okd5-lab get namespaces
```

ดู Pods, Deployments และ Services ทุก Namespace:

```sh
kubectl --kubeconfig .okd-local/kind/kubeconfig \
  --context kind-okd5-lab get deployments,pods,services -A
```

## ทรัพยากรพื้นฐานบนหน้า Kubernetes

| Resource | ชื่อในเมนู/API | ความหมายและหน้าที่ |
|---|---|---|
| Cluster | `okd5-lab` | ชุด Kubernetes API, control plane และ Node สำหรับทดลอง |
| Node | `okd5-lab-control-plane` | เครื่อง Linux container ที่รัน Pods และส่วนประกอบ Kubernetes; ไม่ใช่ Mac host |
| Namespace | `development`, `staging`, `monitoring`, `observability` | แยกขอบเขตชื่อและสิทธิ์ของทรัพยากรภายใน Cluster |
| Deployment | `frontend`, `checkout-api`, `order-api`, `traffic-generator` | กำหนดรุ่น Image และจำนวน Pod ที่ต้องการ พร้อมสร้าง ReplicaSet |
| ReplicaSet | รหัสที่ผูกกับ Deployment | ดูแลจำนวน Pod ของ Deployment รุ่นหนึ่ง; มักไม่ต้องแก้โดยตรง |
| Pod | เช่น `frontend-...` | ที่อยู่รัน Container หนึ่งชุด; มีสถานะ, IP, Node, Restart และ Logs |
| Service | เช่น `frontend` | ชื่อและ Port ภายใน Cluster ที่ส่งต่อไปยัง Pods ที่ตรงกับ Selector |
| NodePort | `30080`–`30085` | พอร์ตเปิดจากเครื่องผ่าน Kind node ให้เข้าถึงแอปตัวอย่างแต่ละตัว |
| DaemonSet | `node-exporter`, `fluent-bit` | สร้าง Pod เก็บข้อมูลประจำ Node; ตอนนี้มีหนึ่ง Node จึงมีหนึ่ง Pod ต่อ DaemonSet |
| ConfigMap | `fluent-bit-config` | ตั้งค่าการอ่านและส่ง Logs โดยไม่เก็บรหัสผ่าน |
| Secret | `openobserve-credentials` | เก็บ Credential ภายใน Cluster; Console ไม่มีสิทธิ์อ่าน Secret นี้ |
| ServiceAccount | `fluent-bit`, `kube-state-metrics`, `okd-console-reader` | ตัวตนของโปรแกรมที่ต้องเรียก Kubernetes API |
| ClusterRole | เช่น `okd-console-reader` | ระบุสิทธิ์ที่อนุญาตในระดับ Cluster เช่น get/list/watch |
| ClusterRoleBinding | ผูก Role เข้ากับ ServiceAccount | ทำให้โปรแกรมได้สิทธิ์ตาม Role ที่ผูก; ตรวจทานสิทธิ์ก่อนเปลี่ยน |
| Event | บันทึกเหตุการณ์ของ Object | บอกเหตุผลและเวลา เช่น Scheduling, Image pull หรือ Readiness failure |

คำว่า **resource** ใน Console หมายถึง Object ของ Kubernetes. ค่า CPU/RAM/Disk เป็นทรัพยากรประมวลผลของ Node หรือ Container; ใช้คนละความหมาย

## ทรัพยากรที่เมนูอาจแสดงเพิ่ม

Console มีสิทธิ์อ่าน Object เพิ่มเติมบางชนิด แม้ Lab นี้ยังไม่ได้สร้าง Object เหล่านั้น. หน้าเมนูที่ว่างจึงอาจเป็นเพราะไม่มีทรัพยากรชนิดนั้นใน Kind

| Resource | ความหมาย | สถานะใน Lab |
|---|---|---|
| StatefulSet | จัดการแอปที่ต้องการชื่อ/ตัวตนของ Pod คงที่และลำดับการเริ่ม | ไม่มีแอปตัวอย่างที่ใช้ StatefulSet |
| Job / CronJob | รันงานให้จบครั้งเดียว หรือรันตามตารางเวลา | ไม่ได้ติดตั้งใน Namespace ของแอป |
| PersistentVolumeClaim (PVC) | คำขอพื้นที่จัดเก็บข้อมูลจาก Cluster | แอปตัวอย่างไม่มี PVC; ข้อมูล Grafana/OpenObserve เก็บใน Docker volumes |
| PersistentVolume (PV) | พื้นที่จัดเก็บที่ Cluster จัดสรรให้ PVC | จะมีเมื่อมี PVC ขอพื้นที่และ Provisioner สร้างให้ |
| ResourceQuota | จำกัดจำนวนทรัพยากรที่ Namespace ใช้ได้ | ไม่มี Quota ที่กำหนดเองใน Lab |
| LimitRange | ตั้งค่า Request/Limit เริ่มต้นหรือขอบเขตของ Container ใน Namespace | ไม่ได้กำหนดใน Lab |
| Ingress | กฎส่ง HTTP/HTTPS จากทางเข้า Cluster ไปยัง Service | ตัวอย่างนี้ใช้ NodePort แทน Ingress |
| NetworkPolicy | กฎอนุญาต/ปฏิเสธการเชื่อมต่อระหว่าง Pods | ไม่มี Policy ที่กำหนดเองใน Lab |
| HorizontalPodAutoscaler (HPA) | ปรับจำนวน Replicas ตาม Metrics | Lab นี้ใช้จำนวน Replica คงที่และไม่ได้ตั้ง HPA |

## วิธีแปลสถานะ

- `Ready`: Node พร้อมรับ Workload.
- `Running`: Pod ทำงานอยู่; ตรวจ `Ready` เพิ่มเพื่อทราบว่า Probe ผ่านหรือไม่.
- `1/1`: มี Container หนึ่งตัว และพร้อมหนึ่งตัว.
- `RESTARTS`: จำนวนครั้งที่ Container เริ่มใหม่; ตรวจ Events และ Logs หากเพิ่มขึ้น.
- `Desired/Available`: จำนวน Pod ที่ Deployment ต้องการเทียบกับจำนวนที่พร้อม.
- Service `Endpoints`: Pod ที่ตรงกับ Selector และพร้อมรับ Traffic.
- `Labels` และ `Selector`: ป้ายกำกับกับเงื่อนไขที่ใช้ให้ Service/Deployment หา Pod ที่สัมพันธ์กัน.
- Readiness probe: ตัดสินว่า Pod พร้อมรับคำขอหรือไม่.
- Liveness probe: ตรวจว่า Container ยังทำงานและควรเริ่มใหม่หรือไม่.

## ดูสาเหตุของ Pod ที่ผิดปกติ

1. เปิด Pod และจด Namespace, ชื่อ Pod กับจำนวน Restarts.
2. อ่าน **Events** จากเวลาใกล้เหตุการณ์ เช่น `FailedScheduling`, `ImagePullBackOff` หรือ Probe failed.
3. เปิด **Logs** ของ Container ที่เกี่ยวข้อง.
4. เปิด Deployment แล้วเทียบ Desired replicas กับ Available replicas.
5. ตรวจ Service ว่ามี Endpoint ที่พร้อมหรือไม่.
6. เทียบเวลาเดียวกันกับ Grafana/Prometheus และ OpenObserve.

```sh
kubectl --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab \
  -n development describe pod <ชื่อ-pod>

kubectl --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab \
  -n development logs <ชื่อ-pod>
```

แทน `<ชื่อ-pod>` ด้วยชื่อจริงที่เห็นในหน้า Pods; อย่าพิมพ์วงเล็บมุมตามตัวอย่าง

## ความต่างจาก OKD

Kind มี Kubernetes API และ Objects มาตรฐาน แต่ไม่มี OKD control plane, OpenShift Routes, OAuth, Operators, OperatorHub, Cluster Observability Operator หรือ Thanos. ใช้หน้านี้เรียน Kubernetes workloads และ Console UI; ใช้หน้า Observe ของ OKD เมื่อเชื่อมกับ Cluster OKD จริงเท่านั้น
