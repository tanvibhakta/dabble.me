#!/bin/zsh
# Nightly backup of the home-server journal (HOMESERVER.md). Run by launchd
# (homeserver/com.tanvi.dabble-backup.plist). Writes into DABBLE_BACKUP_DIR,
# a Syncthing folder, so each copy also lands on the Big MacBook Pro.
#   db/      a Postgres dump per night, kept 14 days
#   photos/  a mirror of the photo bucket
#   config/  .env.homeserver and the S3 credentials
set -euo pipefail
export PATH=$HOME/.orbstack/bin:/usr/local/bin:/usr/bin:/bin
cd "$(dirname "$0")/.."
DEST=${DABBLE_BACKUP_DIR:-$HOME/DabbleBackups}
STAMP=$(date +%Y%m%d-%H%M%S)
mkdir -p "$DEST/db" "$DEST/photos" "$DEST/config"

docker compose -f compose.homeserver.yml exec -T db pg_dump -U dabble -Fc dabbleme_development > "$DEST/db/dabble-$STAMP.dump.partial"
mv "$DEST/db/dabble-$STAMP.dump.partial" "$DEST/db/dabble-$STAMP.dump"
find "$DEST/db" -name 'dabble-*.dump' -mtime +14 -delete

set -a; source .env.homeserver; set +a
AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY=$AWS_SECRET_ACCESS_KEY AWS_DEFAULT_REGION=us-east-1 \
  aws --endpoint-url http://127.0.0.1:8333 s3 sync "s3://$AWS_BUCKET" "$DEST/photos" --only-show-errors

cp .env.homeserver .homeserver/s3.json "$DEST/config/"
chmod 600 "$DEST/config/"*
echo "$(date '+%F %T') backup ok: db/dabble-$STAMP.dump" >> "$DEST/backup.log"
