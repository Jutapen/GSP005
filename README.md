# GSP005 - Hello Node Kubernetes

Script otomatis untuk menyelesaikan lab **Hello Node Kubernetes (GSP005)** di Google Cloud Skills Boost lewat Cloud Shell.

**Credit: Jutapen** | GitHub: https://github.com/Jutapen

## Cara pakai (satu baris)

Buka Cloud Shell dengan akun student lab, lalu jalankan:

```bash
curl -fsSL https://raw.githubusercontent.com/Jutapen/GSP005/main/gsp005.sh | bash
```

Kalau ingin membaca isinya dulu sebelum menjalankan:

```bash
curl -fsSL -o gsp005.sh https://raw.githubusercontent.com/Jutapen/GSP005/main/gsp005.sh
cat gsp005.sh
bash gsp005.sh
```

Script mengambil Project ID, region, dan zone otomatis dari environment atau `gcloud config`. Kalau salah satunya kosong, script akan menanyakannya. Isi dengan nilai yang tertera di instruksi lab.

## Langkah manual (GUI)

1. Klik **Start Lab**, lalu **Open Google Cloud console** di jendela Incognito dan login dengan username dan password dari panel **Lab setup and access**.
2. Klik **Activate Cloud Shell** di bagian atas console.
3. Jalankan perintah satu baris di atas.
4. Saat script berhenti setelah Task 5, klik **Check my progress** untuk Task 3 (cluster), Task 4 (pod), dan Task 5 (service), lalu tekan ENTER di Cloud Shell.
5. Setelah script selesai, klik **Check my progress** untuk Task 6 (scale up).
6. Opsional: buka `http://<EXTERNAL-IP>:8080` di browser, atau lihat image di **Artifact Registry** dan cluster di **Kubernetes Engine > Clusters** pada console.

## Yang normal terjadi

- Pembuatan cluster dan build image butuh beberapa menit.
- EXTERNAL-IP service bisa baru muncul setelah beberapa menit. Script menunggu sampai sekitar 10 menit.
- Peringatan (warning) saat cluster dibuat boleh diabaikan, sesuai instruksi lab.
- Script berhenti satu kali setelah Task 5. Jeda ini supaya Check my progress Task 3, 4, dan 5 diklik sebelum scale dan update mengubah deployment.
- Perintah `kubectl edit` di Task 7 dijalankan otomatis lewat `KUBE_EDITOR` dengan `sed`, hasilnya sama dengan mengganti v1 menjadi v2 secara manual.
- Aman dijalankan ulang: repository, cluster, deployment, dan service yang sudah ada dilewati.
- Response akhir yang benar adalah `Hello Kubernetes World!`.

## Disclaimer

Script ini dibuat untuk tujuan edukasi. Repo ini tidak berafiliasi dengan Google. Gunakan hanya dengan akun student lab yang diberikan oleh lab, bukan akun Google Cloud pribadi. Gunakan dengan risiko sendiri dan baca isi script sebelum menjalankannya.

## Lisensi

MIT. Lihat file [LICENSE](LICENSE).
