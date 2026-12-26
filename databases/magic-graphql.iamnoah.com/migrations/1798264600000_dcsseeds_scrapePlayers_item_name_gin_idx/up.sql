-- the index from 1675647458516 was lost when the database was restored on 2023-05-01
-- the backup did not include the pg_trgm extension, so creating the index failed
--
-- blocks saving items while it builds, reads keep working
-- cancels itself and changes nothing if it can't start in 5s or finish in 120s
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '120s';

CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE INDEX IF NOT EXISTS dcsseeds_scrapePlayers_item_name_gin_idx ON "public"."dcsseeds_scrapePlayers_item"
USING GIN ((name) gin_trgm_ops);

SET LOCAL lock_timeout = DEFAULT;
SET LOCAL statement_timeout = DEFAULT;
