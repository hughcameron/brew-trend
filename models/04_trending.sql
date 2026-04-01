-- Search corpus and rank by trending + relevance + popularity
LOAD fts;

SET VARIABLE search_term = 'csv';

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
