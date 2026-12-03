#!/bin/bash
# =============================================================
#  GSP005 - Hello Node Kubernetes (Google Cloud Skills Boost)
#  Credit : Jutapen
#  GitHub : https://github.com/Jutapen
#
#  Jalankan di Cloud Shell dengan akun student lab:
#    curl -fsSL https://raw.githubusercontent.com/Jutapen/GSP005/main/gsp005.sh | bash
# =============================================================
set -eo pipefail

# ----- Warna (nonaktif kalau output bukan terminal) -----
if [ -t 1 ]; then
  TTY=1
  C_INFO=$'\033[38;5;51m'; C_OK=$'\033[38;5;82m'; C_WARN=$'\033[38;5;220m'
  C_ERR=$'\033[38;5;196m'; C_DIM=$'\033[38;5;245m'; C_PINK=$'\033[38;5;213m'
  C_RST=$'\033[0m'
  GRAD=($'\033[38;5;51m' $'\033[38;5;45m' $'\033[38;5;39m' $'\033[38;5;33m' $'\033[38;5;27m')
else
  TTY=0
  C_INFO=""; C_OK=""; C_WARN=""; C_ERR=""; C_DIM=""; C_PINK=""; C_RST=""
  GRAD=("" "" "" "" "")
fi

info() { printf '%s[INFO]%s %s\n' "$C_INFO" "$C_RST" "$*"; }
ok()   { printf '%s[ OK ]%s %s\n' "$C_OK" "$C_RST" "$*"; }
warn() { printf '%s[WARN]%s %s\n' "$C_WARN" "$C_RST" "$*"; }
err()  { printf '%s[ERR ]%s %s\n' "$C_ERR" "$C_RST" "$*" >&2; }
step() { printf '\n%s==> %s%s\n' "$C_INFO" "$*" "$C_RST"; }

# Semua input dibaca dari /dev/tty supaya tetap jalan lewat "curl | bash"
pause() {
  printf '\n%s>>> %s%s\n' "$C_WARN" "$*" "$C_RST"
  read -r -p "    Tekan ENTER setelah selesai klik Check my progress... " _ </dev/tty || true
}

ask() { # ask NAMA_VARIABEL "pertanyaan"
  local __v="$1" __p="$2" __a=""
  while [ -z "$__a" ]; do
    read -r -p "$__p" __a </dev/tty || { err "Tidak ada terminal untuk input. Set variabel $__v lalu jalankan ulang."; exit 1; }
  done
  printf -v "$__v" '%s' "$__a"
}

typeout() {
  if [ "$TTY" = 1 ]; then
    local s="$1" i
    for ((i=0; i<${#s}; i++)); do printf '%s' "${s:$i:1}"; sleep 0.02; done
    echo
  else
    echo "$1"
  fi
}

main() {
  # Stdin dikosongkan supaya perintah lain tidak menelan isi script saat "curl | bash"
  exec </dev/null

  printf '%s============================================%s\n' "$C_PINK" "$C_RST"
  printf '%s GSP005 - Hello Node Kubernetes%s\n' "$C_PINK" "$C_RST"
  printf '%s Credit: Jutapen | github.com/Jutapen%s\n' "$C_PINK" "$C_RST"
  printf '%s============================================%s\n' "$C_PINK" "$C_RST"

  # ===== Nilai lab: diambil otomatis, ditanya kalau kosong =====
  step "Membaca konfigurasi lab"
  PROJECT_ID="${PROJECT_ID:-${GOOGLE_CLOUD_PROJECT:-${DEVSHELL_PROJECT_ID:-$(gcloud config get-value project 2>/dev/null || true)}}}"
  REGION="${REGION:-$(gcloud config get-value compute/region 2>/dev/null || true)}"
  ZONE="${ZONE:-$(gcloud config get-value compute/zone 2>/dev/null || true)}"

  if [ -z "$PROJECT_ID" ]; then
    warn "Project ID tidak terdeteksi."
    ask PROJECT_ID "    Masukkan Project ID (lihat panel Lab setup and access): "
  fi
  if [ -z "$REGION" ] && [ -n "$ZONE" ]; then REGION="${ZONE%-*}"; fi
  if [ -z "$REGION" ]; then
    warn "Region tidak terdeteksi."
    ask REGION "    Masukkan Region dari instruksi lab (contoh: us-central1): "
  fi
  if [ -z "$ZONE" ]; then
    warn "Zone tidak terdeteksi."
    ask ZONE "    Masukkan Zone dari instruksi lab (contoh: ${REGION}-b): "
  fi

  REPO="my-docker-repo"
  CLUSTER="hello-world"
  NODE_IMAGE="${NODE_IMAGE:-node:22-slim}"
  IMG="$REGION-docker.pkg.dev/$PROJECT_ID/$REPO/hello-node"

  info "Project : $PROJECT_ID"
  info "Region  : $REGION"
  info "Zone    : $ZONE"

  WORKDIR="$HOME/gsp005-lab"
  mkdir -p "$WORKDIR"
  cd "$WORKDIR"

  step "Set project"
  gcloud config set project "$PROJECT_ID"

  # ===== Task 1. Node.js application =====
  step "Task 1: Buat server.js"
  cat > server.js <<'EOF_JS'
var http = require('http');
var handleRequest = function(request, response) {
  response.writeHead(200);
  response.end("Hello World!");
}
var www = http.createServer(handleRequest);
www.listen(8080);
EOF_JS
  node server.js &
  NPID=$!
  sleep 2
  curl -s http://localhost:8080 || true
  echo
  kill "$NPID" 2>/dev/null || true
  wait "$NPID" 2>/dev/null || true
  ok "server.js dibuat dan diuji"

  # ===== Task 2. Docker container image =====
  step "Task 2: Dockerfile dan build hello-node:v1"
  cat > Dockerfile <<EOF_DOCKER
FROM $NODE_IMAGE
EXPOSE 8080
COPY server.js .
CMD ["node", "server.js"]
EOF_DOCKER
  docker build -t hello-node:v1 .

  step "Test container secara lokal"
  OLD=$(docker ps -q --filter "publish=8080")
  if [ -n "$OLD" ]; then docker stop $OLD >/dev/null; fi
  CID=$(docker run -d -p 8080:8080 hello-node:v1)
  echo "$CID"
  for i in 1 2 3 4 5 6 7 8 9 10; do
    if curl -s http://localhost:8080 >/dev/null 2>&1; then break; fi
    sleep 1
  done
  curl http://localhost:8080
  echo
  docker ps
  docker stop "$CID"

  step "Buat repository Artifact Registry dan push v1"
  if ! gcloud artifacts repositories describe "$REPO" --location="$REGION" --project="$PROJECT_ID" >/dev/null 2>&1; then
    gcloud artifacts repositories create "$REPO" \
      --repository-format=docker \
      --location="$REGION" \
      --project="$PROJECT_ID"
  else
    info "Repository $REPO sudah ada, dilewati."
  fi
  gcloud auth configure-docker -q
  docker tag hello-node:v1 "$IMG:v1"
  docker push "$IMG:v1"

  # ===== Task 3. Cluster =====
  step "Task 3: Buat cluster $CLUSTER"
  if ! gcloud container clusters describe "$CLUSTER" --zone "$ZONE" >/dev/null 2>&1; then
    gcloud container clusters create "$CLUSTER" \
      --num-nodes 2 \
      --machine-type e2-medium \
      --zone "$ZONE"
  else
    info "Cluster $CLUSTER sudah ada, dilewati."
    gcloud container clusters get-credentials "$CLUSTER" --zone "$ZONE"
  fi

  # ===== Task 4. Pod =====
  step "Task 4: Buat deployment hello-node"
  if ! kubectl get deployment hello-node >/dev/null 2>&1; then
    kubectl create deployment hello-node --image="$IMG:v1"
  else
    info "Deployment hello-node sudah ada, dilewati."
  fi
  kubectl rollout status deployment/hello-node --timeout=300s
  kubectl get deployments
  kubectl get pods
  kubectl cluster-info
  kubectl config view >/dev/null
  kubectl get events | tail -n 5

  # ===== Task 5. Allow external traffic =====
  step "Task 5: Expose service (LoadBalancer)"
  if ! kubectl get service hello-node >/dev/null 2>&1; then
    kubectl expose deployment hello-node --type="LoadBalancer" --port=8080
  else
    info "Service hello-node sudah ada, dilewati."
  fi
  info "Menunggu EXTERNAL-IP (bisa beberapa menit)..."
  EXTIP=""
  for i in $(seq 1 60); do
    EXTIP=$(kubectl get service hello-node -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)
    if [ -n "$EXTIP" ]; then break; fi
    sleep 10
  done
  kubectl get services
  if [ -z "$EXTIP" ]; then warn "EXTERNAL-IP belum muncul. Cek lagi nanti dengan: kubectl get services"; fi
  ok "EXTERNAL-IP: ${EXTIP:-belum tersedia}"

  pause "Klik Check my progress untuk Task 3 (cluster), Task 4 (pod), dan Task 5 (service) SEKARANG, sebelum scale dan update mengubah deployment."

  # ===== Task 6. Scale up =====
  step "Task 6: Scale ke 4 replika"
  kubectl scale deployment hello-node --replicas=4
  kubectl rollout status deployment/hello-node --timeout=300s
  kubectl get deployment
  kubectl get pods

  # ===== Task 7. Rolling update =====
  step "Task 7: Update server.js, build dan push v2"
  sed -i 's/Hello World!/Hello Kubernetes World!/' server.js
  docker build -t hello-node:v2 .
  docker tag hello-node:v2 "$IMG:v2"
  docker push "$IMG:v2"

  step "Update image deployment ke v2 (kubectl edit deployment hello-node)"
  CURIMG=$(kubectl get deployment hello-node -o jsonpath='{.spec.template.spec.containers[0].image}')
  if [ "$CURIMG" != "$IMG:v2" ]; then
    KUBE_EDITOR="sed -i s/hello-node:v1/hello-node:v2/" kubectl edit deployment hello-node
  else
    info "Deployment sudah memakai v2, dilewati."
  fi
  kubectl get deployments
  kubectl rollout status deployment/hello-node --timeout=300s
  kubectl get deployments
  kubectl get pods

  step "Verifikasi hasil"
  RESULT=""
  if [ -n "$EXTIP" ]; then
    for i in 1 2 3 4 5 6; do
      RESULT=$(curl -s --max-time 5 "http://$EXTIP:8080" || true)
      if [ -n "$RESULT" ]; then break; fi
      sleep 5
    done
  fi
  info "Response: ${RESULT:-belum ada respons}"

  # ===== Penutup =====
  BANNER=(
' ____   ___  _   _ _____ '
'|  _ \ / _ \| \ | | ____|'
'| | | | | | |  \| |  _|  '
'| |_| | |_| | |\  | |___ '
'|____/ \___/|_| \_|_____|'
  )
  echo
  for idx in 0 1 2 3 4; do
    printf '%s%s%s\n' "${GRAD[$idx]}" "${BANNER[$idx]}" "$C_RST"
  done
  echo
  printf '%sLab: Hello Node Kubernetes (GSP005)%s\n\n' "$C_WARN" "$C_RST"
  printf '%s' "$C_OK"
  echo "✔ Task 1: server.js Node.js dibuat dan diuji"
  echo "✔ Task 2: Image hello-node:v1 dibuat dan di-push ke Artifact Registry"
  echo "✔ Task 3: Cluster $CLUSTER (2 x e2-medium, $ZONE) dibuat"
  echo "✔ Task 4: Deployment hello-node berjalan"
  echo "✔ Task 5: Service LoadBalancer diekspos di port 8080"
  echo "✔ Task 6: Deployment di-scale ke 4 replika"
  echo "✔ Task 7: Rolling update ke hello-node:v2"
  printf '%s\n' "$C_RST"
  printf '%sService URL : http://%s:8080%s\n' "$C_INFO" "${EXTIP:-belum-tersedia}" "$C_RST"
  printf '%sResponse    : %s%s\n\n' "$C_INFO" "${RESULT:-belum ada respons}" "$C_RST"
  printf '%s' "$C_PINK"
  typeout "Jangan lupa mampir ke GitHub saya: https://github.com/Jutapen"
  printf '%s' "$C_RST"
  printf '%sCredit: Jutapen%s\n\n' "$C_DIM" "$C_RST"
}

main "$@"; exit $?
