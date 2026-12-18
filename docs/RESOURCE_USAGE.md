# การใช้ RAM, CPU และพื้นที่

## เพดานที่ตั้งไว้

Docker Desktop บนเครื่องนี้จัดสรร RAM ประมาณ 8 GiB จาก RAM เครื่อง 16 GiB

| ส่วน | memory limit | CPU limit | ขีดจำกัดการเก็บ |
| --- | ---: | ---: | --- |
| Prometheus | 512 MiB | 0.50 | 5 วันหรือ 2 GB |
| Grafana | 384 MiB | 0.50 | ใช้ Docker volume |
| Perses | 512 MiB | 0.50 | ใช้ Docker volume |
| OpenObserve | 1 GiB | 1.00 | 7 วัน |
| Probe gateway + Blackbox | 128 MiB รวม | 0.20 รวม | probe log อยู่ใน volume |
| Compose Fluent Bit | 128 MiB | 0.15 | filesystem backlog จำกัด |
| 6 demo app Pods | 768 MiB รวมตาม limit | 1.50 รวมตาม limit | ไม่มี persistent data |
| kube-state-metrics | 128 MiB | 0.20 | ไม่มี persistent data |
| Node Exporter | 64 MiB | 0.10 | DaemonSet 1 node |
| Kind node / Kubernetes control plane | แปรตามโหลด | แปรตามโหลด | image และ cluster data อยู่ใน Docker Desktop |

ค่าจริงจะต่ำกว่า limits ใน idle; เช็กด้วย docker stats --no-stream และ kubectl top ใช้ Docker Desktop Kubernetes components เพิ่ม RAM ตามภาระงาน

## พื้นที่ดิสก์

- Prometheus จำกัด TSDB ไว้ 2 GB และเก็บไม่เกิน 5 วัน
- OpenObserve ตั้ง retention 7 วัน และเก็บข้อมูลใน Docker volume
- Fluent Bit จำกัด backlog เป็นหลักสิบ MB
- Kind node image และระบบ Kubernetes ใช้พื้นที่เพิ่มตาม image และ cluster data
- VM OKD เดิมยังอยู่ใน .okd-local/qemu; qcow2 มี virtual size 125 GiB แต่ใช้พื้นที่จริงประมาณ 40 GiB ณ เวลาตรวจครั้งล่าสุด ไฟล์นี้เป็นของ VM เดิม ไม่ใช่ cache ที่ลบได้
- Docker images, volumes และ build cache อาจใช้ร่วมกับโปรเจกต์อื่น ห้ามล้างรวมโดยไม่ตรวจเจ้าของก่อน

ตรวจพื้นที่:

~~~sh
./okd disk-usage
df -h .
docker system df
~~~

คำสั่ง cleanup ในโปรเจกต์ทำ dry run ก่อนและลบได้เฉพาะไฟล์ *.tmp กับ *.partial ใน .okd-local/qemu เมื่อระบุ --apply ไม่ลบ VM, secret, image หรือ volume

## ลดการใช้ทรัพยากร

หยุด Lab เมื่อไม่ได้ใช้ด้วย ./okd lab stop ซึ่งเก็บข้อมูลเอาไว้ หากต้องการลดข้อมูลย้อนหลัง แก้ Prometheus retention หรือ OpenObserve retention อย่างระมัดระวังและตรวจขนาด volume ก่อน การลบ Docker volume จะลบข้อมูลถาวร

## Backup และ Restore

### ดิสก์ OKD VM เดิม

หยุด VM อย่างปลอดภัยก่อน แล้วสร้างไฟล์สำรองใหม่โดยไม่เขียนทับไฟล์เดิม:

~~~sh
./okd stop
./okd backup /path/to/okd5-backup.qcow2
qemu-img check /path/to/okd5-backup.qcow2
~~~

คำสั่ง backup ตรวจพื้นที่ปลายทาง, ปฏิเสธไฟล์ปลายทางที่มีอยู่แล้ว, บีบอัดเป็น QCOW2 และตรวจ consistency หลังเขียน

Restore ไปยังไฟล์ใหม่เพื่อรักษาดิสก์ปัจจุบันไว้:

~~~sh
qemu-img check /path/to/okd5-backup.qcow2
qemu-img convert -p -c -O qcow2 /path/to/okd5-backup.qcow2 /path/to/okd5-restored.qcow2
qemu-img check /path/to/okd5-restored.qcow2
qemu-img compare /path/to/okd5-backup.qcow2 /path/to/okd5-restored.qcow2
~~~

ไฟล์ที่ restore ยังไม่ถูกนำไปแทนดิสก์ active อัตโนมัติ ห้ามเขียนทับ `.okd-local/qemu/okd5.qcow2` จนกว่าจะตรวจ backup, ปิด VM และเลือกทำการสลับดิสก์เอง

### ข้อมูล Monitoring Lab

`./okd lab stop` หยุด service โดยเก็บ Docker volumes ไว้ ส่วน workload ของ Kind สร้างใหม่ได้จากไฟล์ YAML ด้วย `./okd lab start`; kubeconfig ของ Kind สร้างใหม่ได้ใน `.okd-local/kind/kubeconfig` ข้อมูล Grafana, Prometheus, Perses และ OpenObserve อยู่ใน volumes แยก เช่น `okd5_grafana_data` และ `okd5_openobserve_data`

หากต้องสำรอง volume ให้หยุด Lab ก่อน ใช้ image `okd5-demo:dev` ซึ่งมีอยู่แล้วเพื่อสร้าง tar archive โดยไม่ดาวน์โหลด helper image เพิ่ม:

~~~sh
backup_dir=/path/to/backup-dir
mkdir -p "$backup_dir"
chmod 700 "$backup_dir"
for volume in okd5_grafana_data okd5_prometheus_data okd5_perses_data okd5_openobserve_data okd5_probe_logs okd5_fluent_bit_data; do
  docker run --rm --entrypoint /bin/sh \
    --user 0:0 \
    --env ARCHIVE_NAME="$volume" \
    --volume "$volume:/source:ro" \
    --volume "$backup_dir:/backup" \
    okd5-demo:dev \
    -c 'tar -czf "/backup/${ARCHIVE_NAME}.tar.gz" -C /source .'
done
~~~


ไฟล์ `.env.openobserve` มีรหัสผ่าน ต้องสำรองแยกในที่ปลอดภัยและตั้ง permission 600; อย่าใส่ใน Git หรือส่งพร้อม archive สาธารณะ ตัวอย่าง restore ไปยัง volumes ใหม่:

~~~sh
for volume in okd5_grafana_data okd5_prometheus_data okd5_perses_data okd5_openobserve_data okd5_probe_logs okd5_fluent_bit_data; do
  restored_volume="okd5_restore_${volume#okd5_}"
  docker volume create "$restored_volume"
  docker run --rm --entrypoint /bin/sh \
    --user 0:0 \
    --env ARCHIVE_NAME="$volume" \
    --volume "$restored_volume:/restore" \
    --volume "$backup_dir:/backup:ro" \
    okd5-demo:dev \
    -c 'tar -xzpf "/backup/${ARCHIVE_NAME}.tar.gz" -C /restore'
done
~~~

จากนั้นให้แก้ชื่อ volume ใน `compose.yaml` เช่น `grafana_data` ใช้ `name: okd5_restore_grafana_data` แล้วเริ่มบริการ วิธีนี้เก็บ volume เดิมไว้จนกว่าจะตรวจการ restore สำเร็จ
