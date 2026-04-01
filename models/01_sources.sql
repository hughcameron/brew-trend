-- Load raw Homebrew metadata from JSON into tables
-- Extensions are auto-installed on first use in DuckDB 1.0+

INSTALL fts;

CREATE OR REPLACE TABLE casks AS
SELECT *
FROM read_json('sources/cask.json', format = 'array');

CREATE OR REPLACE TABLE core AS
SELECT *
FROM read_json('sources/formula.json', format = 'array');
