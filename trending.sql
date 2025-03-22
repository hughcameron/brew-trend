-- Install and load the Full-Text Search (FTS) extension
INSTALL fts;
LOAD fts;

-- Create a function to normalize values using Min-Max scaling
CREATE OR REPLACE FUNCTION MINMAX(v) AS COALESCE((v - MIN(v) OVER()) / (MAX(v) OVER() - MIN(v) OVER()), 0);

-- Create a table for casks data from JSON file
CREATE OR REPLACE TABLE casks AS
SELECT *
FROM read_json('/tmp/brew_trend/cask.json', format = 'array');

-- Create a table for core formula data from JSON file
CREATE OR REPLACE TABLE core AS
SELECT *
FROM read_json('/tmp/brew_trend/formula.json', format = 'array');

-- Create a corpus table combining casks and core data
CREATE OR REPLACE TABLE corpus AS
SELECT
    'cask' AS category,
    token AS name,
    full_token AS full_name,
    array_to_string(name, ' ') AS aliases,
    array_to_string(old_tokens, ' ') AS old_names,
    "desc" AS description,
    homepage
FROM casks
UNION ALL
SELECT
    'formula' AS category,
    name,
    full_name,
    array_to_string(aliases, ' ') AS aliases,
    array_to_string(oldnames, ' ') AS old_names,
    "desc" AS description,
    homepage
FROM core;

-- Create a Full-Text Search (FTS) index on the corpus table
PRAGMA create_fts_index(
    'corpus',
    'name',
    'name',
    'full_name',
    'aliases',
    'old_names',
    'description',
    'homepage'
);

-- Create a table for brew analytics data from multiple JSON files
CREATE OR REPLACE TABLE brew_analytics AS
SELECT *
FROM read_json(
    [
        '/tmp/brew_trend/cask_30d.json',
        '/tmp/brew_trend/cask_90d.json',
        '/tmp/brew_trend/formula_30d.json',
        '/tmp/brew_trend/formula_90d.json'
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

-- Create a table for categorized items with their install counts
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

-- Create a table for install counts pivoted by days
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

-- Create a table for measures including average installs and trend change
CREATE OR REPLACE TABLE measures AS
SELECT
    *,
    IFNULL(d30 / 30, 0) AS d30_avg,
    IFNULL(d90 / 90, 0) AS d90_avg,
    d30_avg / d90_avg AS trend_change
FROM installs;

-- Perform a search on the corpus using FTS and calculate distances for ranking
WITH search AS (
    SELECT
        *,
        fts_main_corpus.match_bm25(name, getvariable('search_term')) AS score
    FROM corpus
    WHERE score IS NOT NULL
),
results AS (
    SELECT
        *,
        MINMAX(trend_change) AS trend_scaled,
        MINMAX(d30) AS d30_scaled,
        MINMAX(score) AS score_scaled,
        array_distance(
            CAST([trend_scaled, d30_scaled, score_scaled] AS FLOAT[3]),
            CAST([1, 1, 1] AS FLOAT[3])
        ) AS distance
    FROM search
    LEFT JOIN measures ON search.name = measures.name AND search.category = measures.category
)
SELECT
    ROW_NUMBER() OVER (ORDER BY distance ASC) AS id,
    category,
    name,
    description,
    homepage
FROM results;
