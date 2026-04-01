-- Load analytics data and build install metrics

CREATE OR REPLACE TABLE brew_analytics AS
SELECT *
FROM read_json(
    [
        'sources/cask_30d.json',
        'sources/cask_90d.json',
        'sources/formula_30d.json',
        'sources/formula_90d.json'
    ],
    filename = TRUE,
    columns = {
        category: 'VARCHAR',
        total_items: 'BIGINT',
        start_date: 'DATE',
        end_date: 'DATE',
        total_count: 'BIGINT',
        formulae: 'JSON'
    }
);

CREATE OR REPLACE TABLE categories AS
WITH item_array AS (
    SELECT
        start_date,
        end_date,
        CASE
            WHEN category = 'cask_install' THEN 'cask'
            WHEN category = 'formula_install_on_request' THEN 'formula'
        END AS category,
        CONCAT('d', REGEXP_EXTRACT(filename, '(\d+)d.json', 1)) AS days,
        formulae ->> '$.*[*]' AS item_group
    FROM brew_analytics
),
items AS (
    SELECT
        category,
        start_date,
        end_date,
        days,
        UNNEST(item_group) AS item
    FROM item_array
)
SELECT
    category,
    start_date,
    end_date,
    days,
    CASE
        WHEN category = 'cask' THEN item ->> '$.cask'
        WHEN category = 'formula' THEN item ->> '$.formula'
    END AS name,
    CAST(REPLACE(item ->> '$.count', ',', '') AS INTEGER) AS installs
FROM items;

CREATE OR REPLACE TABLE installs AS
WITH install_counts AS (
    SELECT
        category,
        name,
        days,
        installs
    FROM categories
)
PIVOT install_counts ON days USING SUM(installs);

CREATE OR REPLACE TABLE measures AS
SELECT
    *,
    IFNULL(d30 / 30, 0) AS d30_avg,
    IFNULL(d90 / 90, 0) AS d90_avg,
    d30_avg / d90_avg AS trend_change
FROM installs;
