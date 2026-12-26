#!/bin/bash

# Usage
# ./prune-job-logs.sh
#
# Hasura saves every cron run and its full reply, forever, and the community edition has no cleanup.
# Delete finished runs older than KEEP_DAYS, their saved replies are deleted with them (on delete cascade).
# This only touches the job history in `hdb_catalog`, never the `public` schema.

KEEP_DAYS=14

TZ=${TZ:-"America/Los_Angeles"}

log() {
  printf '[%s][%s] %s\n' "$(date "+%Y-%m-%dT%H:%M:%S")" "$0" "$@"
}

log "Pruning hasura cron runs older than $KEEP_DAYS days"

/usr/bin/docker exec -i dokku.postgres.hasura-db psql -U postgres -d hasura_db -X -v ON_ERROR_STOP=1 <<SQL
SET lock_timeout = '5s';
SET statement_timeout = '60s';
DELETE FROM hdb_catalog.hdb_cron_events
WHERE status IN ('delivered', 'error', 'dead')
  AND scheduled_time < now() - interval '$KEEP_DAYS days';
SQL
