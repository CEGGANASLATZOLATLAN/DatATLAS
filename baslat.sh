#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
mkdir -p .calisma

bekle_port() {
  for _ in $(seq 1 60); do
    nc -z localhost "$1" 2>/dev/null && return 0
    sleep 1
  done
  echo "  $2 açılmadı, kayıt: .calisma/$3.log"
  exit 1
}

calistir() {
  local ad=$1; shift
  if [ -f ".calisma/$ad.pid" ] && kill -0 "$(cat ".calisma/$ad.pid")" 2>/dev/null; then
    echo "  $ad zaten açık"
    return
  fi
  nohup "$@" > ".calisma/$ad.log" 2>&1 &
  echo $! > ".calisma/$ad.pid"
}

if ! docker info >/dev/null 2>&1; then
  echo "Docker açılıyor..."
  open -a Docker
  until docker info >/dev/null 2>&1; do sleep 2; done
fi

echo "Veritabanı başlıyor..."
docker compose up -d >/dev/null
until [ "$(docker inspect -f '{{.State.Health.Status}}' datatlas-db 2>/dev/null)" = "healthy" ]; do sleep 1; done
echo "  hazır, :5432"

echo "Tahmin servisi (gRPC) başlıyor..."
calistir grpc python3 services/grpc-tahmin/sunucu.py
bekle_port 50051 "Tahmin servisi" grpc
echo "  hazır, :50051"

echo "Rapor servisi (SOAP) başlıyor..."
calistir soap npm --prefix services run soap
bekle_port 8001 "Rapor servisi" soap
echo "  hazır, :8001"

echo "Gateway başlıyor..."
calistir gateway npm --prefix services run gateway
bekle_port 3000 "Gateway" gateway
echo "  hazır, :3000"

echo "Site başlıyor..."
calistir site npm --prefix frontend run dev
bekle_port 5173 "Site" site
echo "  hazır, http://localhost:5173"

open http://localhost:5173
echo "Her şey açık. Kapatmak için: ./durdur.sh"
