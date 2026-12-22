#!/bin/sh
# Dumps the database as SQL insert statements into /backups.
# A dump identical to the most recent one is discarded,
# and only the newest $KEEP dumps are retained.
set -eu

export PGPASSWORD="$POSTGRES_PASSWORD"
tmp=/backups/.current.tmp

pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --inserts --no-owner --no-privileges > "$tmp"

# pg_dump writes \restrict/\unrestrict lines with a random key on every run,
# so these lines are excluded from the comparison.
strip_keys() { sed '/^\\\(un\)\{0,1\}restrict /d' "$1"; }

latest=$(ls -t /backups/*.sql 2>/dev/null | head -1 || true)
if [ -n "$latest" ] && [ "$(strip_keys "$tmp")" = "$(strip_keys "$latest")" ]; then
  rm "$tmp"
  echo "Backup: unchanged since $latest, skipped"
else
  target="/backups/$(date +%F_%H%M%S)_accounting.sql"
  mv "$tmp" "$target"
  echo "Backup: written to $target"
fi

ls -t /backups/*.sql | tail -n +"$((KEEP + 1))" | xargs -r rm -f
