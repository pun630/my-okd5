# คู่มือผู้ใช้

## เริ่มตรวจเหตุขัดข้อง

1. เปิด Grafana Dashboard Lab · Operations Overview
2. เลือก Namespace และ Application ที่ต้องการดู
3. เริ่มจากความพร้อมของแอป, อัตรา 5xx และ latency P95
4. ถัดไปตรวจ Ready/Desired replicas, Pod restart และ resource ของ node
5. ถ้าแอปมี error ให้เปิด OpenObserve stream okd5_app_logs แล้วกรอง namespace/application/status

แผงจะแสดงข้อมูลจาก scrape จริง หากเพิ่งเริ่ม Lab ให้รออย่างน้อย 1–2 รอบ scrape (15–30 วินาที) และให้ traffic generator สร้าง sample ก่อน

## เปิดหน้าแอป

- Dev: http://127.0.0.1:30080
- Staging: http://127.0.0.1:30083
- Prometheus Targets: http://127.0.0.1:9090/targets
- Perses: http://127.0.0.1:3380
- OpenObserve: http://127.0.0.1:5080

เปิด Grafana Dashboard ได้ด้วย `./okd dashboard` ส่วน Kind ไม่มี OpenShift Web Console; `./okd console` เปิดได้เฉพาะเมื่อ VM OKD เดิมมี Console Route ซึ่งตอนนี้ยังไม่มี

## Deploy แอปตัวอย่าง

`./okd lab start` สร้าง Kind cluster หากยังไม่มี และ deploy แอปทั้ง development/staging ให้ครบ หากต้องการ apply manifest ซ้ำหลังแก้ YAML:

~~~sh
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab apply -f kubernetes/apps.yaml
~~~

ถ้าแก้ Python app ให้ build และ load image ก่อน แล้วค่อย restart deployment:

~~~sh
docker build --platform=linux/arm64 -t okd5-demo:dev apps/demo
kind load docker-image --name okd5-lab okd5-demo:dev
./okd lab restart development checkout-api
~~~

ใน OpenObserve เลือก **Logs** แล้วเลือก stream `okd5_app_logs` กำหนดช่วงเวลา เช่น **Past 15 Minutes** จากนั้น Run query; แต่ละ record มี namespace, application, route, status และ duration_ms

## ทดลอง incident ที่ปลอดภัย

ทำให้ checkout-api ใน development ตอบ 500:

~~~sh
./okd lab fault development checkout-api 500
~~~

เปิดหน้า frontend แล้วดู 5xx/latency และ log จากนั้นคืนค่า:

~~~sh
./okd lab fault development checkout-api normal
~~~

โหมดอื่น:

- slow: เพิ่มเวลาตอบ 1.5 วินาที
- unavailable: ตอบ HTTP 503
- dns: จำลอง DNS lookup ที่ไม่พบ upstream แล้วตอบ 502
- normal: คืนสภาพปกติ

fault ใช้เฉพาะ demo app, ไม่แตะ cluster หรือ service อื่น

## ตรวจด้วย oc

คำสั่งนี้ใช้ context Kind ที่สร้างโดย Lab:

~~~sh
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab get nodes
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab get pods -A
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab get deployments -n development
oc --kubeconfig .okd-local/kind/kubeconfig --context kind-okd5-lab get deployments -n staging
~~~

เปลี่ยนจำนวน replica หรือ restart ได้ด้วย CLI:

~~~sh
./okd lab scale development frontend 0
./okd lab scale development frontend 1
./okd lab restart development frontend
~~~

Scale จำกัดไว้ที่ 0 หรือ 1 replica เพื่อรักษาทรัพยากรบนเครื่อง 16 GiB

## PromQL ตัวอย่าง

~~~promql
sum by (namespace, application) (rate(http_server_requests_total{job="kind-apps"}[5m]))
~~~

~~~promql
sum by (namespace, application) (rate(http_server_requests_total{job="kind-apps",status=~"5.."}[5m]))
~~~

~~~promql
histogram_quantile(0.95, sum by (le, namespace, application) (rate(http_server_request_duration_seconds_bucket{job="kind-apps"}[5m])))
~~~

ถ้า query ว่าง ให้เปิด Prometheus → Status → Targets แล้วตรวจ job kind-apps, kind-kube-state-metrics และ kind-node-exporter ก่อน
