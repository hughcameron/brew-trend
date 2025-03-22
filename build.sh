
mkdir -p /tmp/brew_trend

curl -s --etag-compare /tmp/brew_trend/cask.etag.txt --etag-save /tmp/brew_trend/cask.etag.txt 'https://formulae.brew.sh/api/cask.json' -o '/tmp/brew_trend/cask.json'
curl -s --etag-compare /tmp/brew_trend/formula.etag.txt --etag-save /tmp/brew_trend/formula.etag.txt 'https://formulae.brew.sh/api/formula.json' -o '/tmp/brew_trend/formula.json'
curl -s --etag-compare /tmp/brew_trend/cask_30d.etag.txt --etag-save /tmp/brew_trend/cask_30d.etag.txt 'https://formulae.brew.sh/api/analytics/cask-install/homebrew-cask/30d.json' -o '/tmp/brew_trend/cask_30d.json'
curl -s --etag-compare /tmp/brew_trend/cask_90d.etag.txt --etag-save /tmp/brew_trend/cask_90d.etag.txt 'https://formulae.brew.sh/api/analytics/cask-install/homebrew-cask/90d.json' -o '/tmp/brew_trend/cask_90d.json'
curl -s --etag-compare /tmp/brew_trend/formula_30d.etag.txt --etag-save /tmp/brew_trend/formula_30d.etag.txt 'https://formulae.brew.sh/api/analytics/install-on-request/homebrew-core/30d.json' -o '/tmp/brew_trend/formula_30d.json'
curl -s --etag-compare /tmp/brew_trend/formula_90d.etag.txt --etag-save /tmp/brew_trend/formula_90d.etag.txt 'https://formulae.brew.sh/api/analytics/install-on-request/homebrew-core/90d.json' -o '/tmp/brew_trend/formula_90d.json'

term='csv'

echo "SET VARIABLE search_term = $term;" > /tmp/brew_trend/term.sql

cat /tmp/brew_trend/term.sql trending.sql > /tmp/brew_trend/query.sql

duckdb -f /tmp/brew_trend/query.sql
