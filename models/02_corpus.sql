-- Build search corpus from casks and formulas, create FTS index
LOAD fts;

CREATE OR REPLACE FUNCTION MINMAX(v) AS
    COALESCE((v - MIN(v) OVER()) / (MAX(v) OVER() - MIN(v) OVER()), 0);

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

PRAGMA create_fts_index(
    'corpus',
    'name',
    'name',
    'full_name',
    'aliases',
    'old_names',
    'description',
    'homepage',
    overwrite = 1
);
