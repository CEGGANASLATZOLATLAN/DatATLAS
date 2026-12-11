#!/usr/bin/env bash
cd "$(dirname "$0")"

for ad in site gateway soap grpc; do
  dosya=".calisma/$ad.pid"
  if [ -f "$dosya" ]; then
    pid=$(cat "$dosya")
    pkill -P "$pid" 2>/dev/null
    kill "$pid" 2>/dev/null && echo "$ad kapandı"
    rm -f "$dosya"
  fi
done

for port in 5173 3000 8001 50051; do
  kalan=$(lsof -ti tcp:"$port" 2>/dev/null)
  [ -n "$kalan" ] && kill $kalan 2>/dev/null && echo ":$port üzerindeki süreç kapandı"
done

docker compose stop >/dev/null 2>&1 && echo "Veritabanı durdu"
echo "Sistem kapalı."
