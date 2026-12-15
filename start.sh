#!/bin/bash
set -e
mkdir -p /music /data

export RCLONE_CONFIG_R2_TYPE=s3
export RCLONE_CONFIG_R2_PROVIDER=Cloudflare
export RCLONE_CONFIG_R2_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}"
export RCLONE_CONFIG_R2_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}"
export RCLONE_CONFIG_R2_ENDPOINT="${R2_ENDPOINT}"
export RCLONE_CONFIG_R2_ACL=private

BACKUP_DEST="r2:${R2_BUCKET}/_navidrome_data_backup"

# 1. AUTO-RESTORE /data: Pulihkan database & pengaturan dari R2 jika kontainer habis kereset
if [ ! -f "/data/navidrome.db" ]; then
  echo "[Backup-Sync] navidrome.db tidak ditemukan. Mengecek backup di R2..."
  if rclone lsf "${BACKUP_DEST}/navidrome.db" >/dev/null 2>&1; then
    echo "[Backup-Sync] Backup ditemukan! Memulihkan folder /data dari R2..."
    rclone copy "${BACKUP_DEST}" /data --transfers=4 || true
    echo "[Backup-Sync] Pemulihan /data selesai!"
  else
    echo "[Backup-Sync] Belum ada backup di R2. Memulai dengan database baru."
  fi
fi

# 2. Sinkronkan koleksi lagu dari Cloudflare R2 saat startup & tiap 2 menit (abaikan folder backup)
rclone sync "r2:${R2_BUCKET}" /music --exclude "_navidrome_data_backup/**" --transfers=4 --checkers=8 || true
(
  while true; do
    sleep 120
    rclone sync "r2:${R2_BUCKET}" /music --exclude "_navidrome_data_backup/**" --transfers=4 --checkers=8 || true
  done
) &

# 3. AUTO-BACKUP /data: Cadangkan database, playlist & token ListenBrainz ke R2 tiap 6 jam
(
  sleep 120
  while true; do
    echo "[Backup-Sync] Memulai backup /data ke Cloudflare R2..."
    rclone sync /data "${BACKUP_DEST}" \
      --exclude "cache/**" \
      --exclude "*.tmp" \
      --transfers=4 || true
    echo "[Backup-Sync] Backup /data ke R2 selesai pada $(date)"
    sleep 21600
  done
) &

exec /app/navidrome --musicfolder /music --datafolder /data
