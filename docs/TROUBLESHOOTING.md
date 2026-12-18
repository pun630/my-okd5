# แก้ปัญหา

## Docker ยังไม่พร้อม

เปิด Docker Desktop แล้วรัน:

~~~sh
docker info
./okd doctor
./okd lab start
~~~

ถ้า image download ล้มเหลวจาก timeout ให้รัน ./okd lab start ซ้ำได้ จะใช้ image ที่ดาวน์โหลดครบแล้วต่อ หลีกเลี่ยง docker system prune และอย่าลบ volume เพราะ Docker เก็บข้อมูลของโปรเจกต์อื่นร่วมกัน

## Port ถูกใช้งาน

สคริปต์ doctor แสดงพอร์ตที่ชน เปิด Terminal แล้วตรวจเฉพาะพอร์ตที่รายงานว่า in use:

~~~sh
lsof -nP -iTCP:3300 -sTCP:LISTEN
~~~

เปลี่ยน port mapping ใน compose.yaml หรือ kind/cluster.yaml ให้ตรงกันทั้ง host mappings และ Prometheus scrape targets ก่อนเริ่มใหม่

## Pod ติด Pending หรือ ImagePullBackOff

~~~sh
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab get pods -A
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab describe pod -n development POD_NAME
~~~

ตรวจว่า Kind node พร้อม, Docker build สำเร็จ และ image okd5-demo:dev ถูก load เข้า Kind หาก registry ดาวน์โหลด image ไม่สำเร็จ ให้รอเครือข่ายพร้อมแล้วรัน ./okd lab start อีกครั้ง

## Dashboard ไม่มีข้อมูล

1. เปิด Prometheus /targets และดูว่า kind-apps, kind-kube-state-metrics, kind-node-exporter, kind-coredns และ kind-logs เป็น UP
2. รออย่างน้อย 30 วินาทีหลังเริ่ม cluster
3. ลองเปิดหน้า frontend เพื่อให้มี request metrics
4. ตรวจว่าเลือกช่วงเวลาและ namespace ถูกต้อง
5. ถ้า target down ตรวจ NodePort 30080–30093 และ container Kind

## OpenObserve ไม่มี log

~~~sh
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab -n observability logs daemonset/fluent-bit --tail=100
~~~

ตรวจว่า credentials secret ถูกสร้างจาก .env.openobserve และ stream okd5_app_logs ถูกเลือกใน OpenObserve อย่าแสดงค่ารหัสผ่านใน log หรือคำสั่งที่แชร์

## Grafana เข้าระบบไม่ได้

บัญชีและรหัสผ่าน Grafana ถูกเก็บใน volume grafana_data; การ recreate container ไม่ได้ reset รหัสผ่าน ถ้าเคยเปลี่ยนรหัส ให้ใช้ข้อมูลเดิม ห้ามลบ volume เพื่อรีเซ็ตเพราะจะลบข้อมูล dashboard/user

## Perses เปิดได้แต่ไม่มี dashboard

ตรวจ Compose logs:

~~~sh
./okd monitoring logs perses
~~~

แล้วตรวจ perses/provisioning/developer.yaml และ Prometheus datasource ที่ provision ไว้ หากแก้ไฟล์ ให้ restart Perses ด้วย docker compose --project-name okd5 -f compose.yaml restart perses

## หยุด/เริ่มใหม่

~~~sh
./okd lab stop
./okd lab start
~~~

คำสั่งเก็บ volume และ Kind data ไว้ หากต้องหยุดแค่ monitoring ใช้ ./okd monitoring stop อย่าใช้ ./okd stop เว้นแต่ต้องการสั่งหยุด VM OKD เดิม
