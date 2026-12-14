#!/bin/bash
set -e
mkdir -p /music /data

export RCLONE_CONFIG_R2_TYPE=s3
export RCLONE_CONFIG_R2_PROVIDER=Cloudflare
export RCLONE_CONFIG_R2_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}"
export RCLONE_CONFIG_R2_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}"
export RCLONE_CONFIG_R2_ENDPOINT="${R2_ENDPOINT}"
export RCLONE_CONFIG_R2_ACL=private

# Sinkronkan koleksi lagu dari Cloudflare R2 saat startup & tiap 2 menit
rclone sync "r2:${R2_BUCKET}" /music --transfers=4 --checkers=8 || true
(
  while true; do
    sleep 120
    rclone sync "r2:${R2_BUCKET}" /music --transfers=4 --checkers=8 || true
  done
) &

exec /app/navidrome --musicfolder /music --datafolder /data
