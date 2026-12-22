# Dabble Me on the home server

This fork runs on the Intel MacBook Pro home server for Tanvi's personal journal. It's reachable only on her tailnet, at https://tanvis-macbook-pro.tailc36453.ts.net.

## What runs

`compose.homeserver.yml` starts five containers on OrbStack:

| Service | What it is |
|---|---|
| `web` | Rails (development mode), on 127.0.0.1:3000 |
| `worker` | Sidekiq, for photo processing and other jobs |
| `db` | Postgres 18 |
| `redis` | Redis, for Sidekiq |
| `s3` | SeaweedFS, an S3-compatible store for photos, on 127.0.0.1:8333 |

`tailscale serve` publishes HTTPS on the tailnet: `/` goes to web, and `/dabble` goes to the photo bucket. Nothing listens on the LAN.

## Fork-only changes

- `WRITE_AS_HOME=1`: the home page is the Write page, and signed-out visitors go to sign-in.
- "Generate a prompt" on the Write page (`PromptGenerator`): asks `PROMPT_MODEL` (default `gpt-6.3-astra`) for one prompt. Needs `OPENAI_API_KEY`. It sends no journal text. Its instructions and examples live in `config/prompt_generator/`.
- `config/initializers/zz_homeserver.rb`: points S3 at SeaweedFS, allows the tailnet host names, and writes email to `tmp/mails` instead of sending it.

## Commands (on the server, in ~/Code/dabble.me)

```sh
homeserver/setup.sh                                   # first time: writes .env.homeserver and .homeserver/s3.json
docker compose -f compose.homeserver.yml up -d        # start or update
docker compose -f compose.homeserver.yml logs -f web  # logs
docker compose -f compose.homeserver.yml down -v      # remove everything, journal included
homeserver/backup.sh                                  # what the nightly backup runs
```

The account is set to PRO in the Rails console. Sign in with "Use password instead".
