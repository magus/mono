#!/bin/bash

# Usage
# ./restore-database.sh <backup dir>
#
# Restore a backup (schema.sql, migrations.sql, data.sql) into an EMPTY database
#
# - start hasura once first, it creates the `hdb_catalog` schema
# - everything runs in one transaction, any error stops it and leaves the database empty
# - refuses to run when the database already has tables

set -euo pipefail

DIR=${1:?"usage: ./restore-database.sh <backup dir>"}
CONTAINER=${CONTAINER:-"dokku.postgres.hasura-db"}
DATABASE=${DATABASE:-"hasura_db"}

log() {
  printf '[%s][%s] %s\n' "$(date "+%Y-%m-%dT%H:%M:%S")" "$0" "$@"
}

query() {
  docker exec -i "$CONTAINER" psql -X -U postgres -d "$DATABASE" -v ON_ERROR_STOP=1 "$@"
}

# pg_dump is newer than the postgres 11 server and writes lines it does not understand
clean() {
  sed -E '/^SET transaction_timeout = 0;$/d; /^\\(un)?restrict /d' "$1"
}

for file in schema.sql migrations.sql data.sql; do
  if [ ! -s "$DIR/$file" ]; then
    log "🚨 $DIR/$file is missing or empty"
    exit 1
  fi
done

if [ "$(query -Atc "SELECT count(*) FROM pg_namespace WHERE nspname = 'hdb_catalog'")" != "1" ]; then
  log "🚨 start hasura once before restoring"
  exit 1
fi

if [ "$(query -Atc "SELECT count(*) FROM pg_tables WHERE schemaname = 'public'")" != "0" ]; then
  log "🚨 $DATABASE already has tables, only restore into an empty database"
  exit 1
fi

log "Restoring $DIR into $DATABASE"
{
  clean "$DIR/schema.sql"
  clean "$DIR/migrations.sql"
  clean "$DIR/data.sql"
} | query -1 -q -o /dev/null

query -c "ANALYZE"
query -Atc "SELECT count(*) || ' items' FROM \"dcsseeds_scrapePlayers_item\""
query -Atc "SELECT count(*) || ' migrations recorded' FROM hdb_catalog.schema_migrations"

log "✅ Restored, now run \`hasura migrate status\`, only migrations newer than the backup should be missing"
