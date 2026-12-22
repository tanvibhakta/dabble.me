#!/bin/zsh
# Writes the secrets files on the server. Safe to re-run: it never overwrites existing ones.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .homeserver
H=tanvis-macbook-pro.tailc36453.ts.net
if [[ ! -f .env.homeserver ]]; then
  S3_SECRET=$(openssl rand -hex 24)
  cat > .env.homeserver <<ENV
RAILS_ENV=development
WEB_CONCURRENCY=1
DATABASE_URL=postgres://dabble:dabble@db:5432/dabbleme_development
REDIS_URL=redis://redis:6379/0
MAIN_DOMAIN=$H
SMTP_DOMAIN=$H
SECRET_KEY_BASE=$(openssl rand -hex 64)
DEVISE_SECRET_KEY=$(openssl rand -hex 64)
AWS_ACCESS_KEY_ID=dabble
AWS_SECRET_ACCESS_KEY=$S3_SECRET
AWS_BUCKET=dabble
AWS_ENDPOINT=http://s3:8333
AWS_PUBLIC_ENDPOINT=https://$H
WRITE_AS_HOME=1
# OPENAI_API_KEY=
# PROMPT_MODEL=gpt-6.3-astra
EXTRA_HOSTS=$H,tanvis-macbook-pro.local,tanvis-macbook-pro,100.74.173.13,192.168.0.107
ENV
  cat > .homeserver/s3.json <<JSON
{"identities":[
  {"name":"dabble","credentials":[{"accessKey":"dabble","secretKey":"$S3_SECRET"}],"actions":["Admin","Read","List","Tagging","Write"]},
  {"name":"anonymous","actions":["Read"]}
]}
JSON
  chmod 600 .env.homeserver .homeserver/s3.json
fi
git status --short
