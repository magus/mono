-- changes made directly on the live database that were never saved as migrations
-- already live, recorded there with `hasura migrate apply --skip-execution`
-- safe to run again, does nothing when the changes are already in place

ALTER TABLE "public"."dcsseeds_scrapePlayers_item" ADD COLUMN IF NOT EXISTS "gold" integer NOT NULL DEFAULT 0;

-- addMorgue.js saves items using this constraint by name
DO $do$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'dcsseeds_scrapePlayers_item_name_branchName_level_seed_morgue_f') THEN
    ALTER TABLE "public"."dcsseeds_scrapePlayers_item"
      ADD CONSTRAINT "dcsseeds_scrapePlayers_item_name_branchName_level_seed_morgue_f"
      UNIQUE ("name", "branchName", "level", "seed", "morgue", "fullVersion");
  END IF;
END
$do$;

ALTER TABLE "public"."dcsseeds_scrapePlayers_item"
  DROP CONSTRAINT IF EXISTS "dcsseeds_scrapePlayers_item_name_branchName_level_morgue_seed_f";

CREATE OR REPLACE FUNCTION public."dcsseeds_scrapePlayers_item_search_name"(search_name text)
 RETURNS SETOF "dcsseeds_scrapePlayers_item"
 LANGUAGE sql
 STABLE
AS $function$
    SELECT
      DISTINCT ON ("branch_order", "level", "seed", "version")
      "timestamp",
      "name",
      "branchName",
      "level",
      "location",
      "fullVersion",
      "seed",
      "version",
      "morgue",
      "id",
      "playerId",
      "gold"
    FROM
      (
        SELECT
          *
        FROM
          "public"."dcsseeds_scrapePlayers_item"
        WHERE
          (
            ("public"."dcsseeds_scrapePlayers_item"."name") ILIKE (search_name)
          )
      ) AS "_root.base"
      LEFT OUTER JOIN LATERAL (
        SELECT
          "_root.or.branch.base"."order" AS "branch_order"
        FROM
          (
            SELECT
              *
            FROM
              "public"."dcsseeds_scrapePlayers_branch_level"
            WHERE
              (("_root.base"."branchName") = ("name"))
              AND (("_root.base"."level") = ("level"))
            LIMIT
              1
          ) AS "_root.or.branch.base"
      ) AS "_root.or.branch" ON ('true')
    ORDER BY
      "branch_order" ASC NULLS LAST,
      "level" ASC NULLS FIRST
$function$;

CREATE OR REPLACE FUNCTION public."dcsseeds_scrapePlayers_items_version_seed"(input_seed text, input_version text)
 RETURNS SETOF "dcsseeds_scrapePlayers_item"
 LANGUAGE sql
 STABLE
AS $function$
    SELECT
      DISTINCT ON ("name", "branch_order", "level") "timestamp",
      "name",
      "branchName",
      "level",
      "location",
      "fullVersion",
      "seed",
      "version",
      "morgue",
      "id",
      "playerId",
      "gold"
    FROM
      (
        SELECT
          DISTINCT ON ("name") *
        FROM
          (
            SELECT
              *
            FROM
              "public"."dcsseeds_scrapePlayers_item"
            WHERE
              (
                (
                  "public"."dcsseeds_scrapePlayers_item"."seed" = input_seed
                )
                AND (
                  "public"."dcsseeds_scrapePlayers_item"."version" = input_version
                )
              )
          ) AS "_root.base"
          LEFT OUTER JOIN LATERAL (
            SELECT
              "_root.or.branch.base"."order" AS "branch_order"
            FROM
              (
                SELECT
                  *
                FROM
                  "public"."dcsseeds_scrapePlayers_branch_level"
                WHERE
                  (("_root.base"."branchName") = ("name"))
                LIMIT
                  1
              ) AS "_root.or.branch.base"
          ) AS "_root.or.branch" ON ('true')
        ORDER BY
          "name" ASC NULLS LAST
      ) AS "distinct_on_name"
    ORDER BY
      "branch_order" ASC NULLS LAST,
      "level" ASC NULLS FIRST
$function$;
