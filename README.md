<h1>
  <img src="brand/logo.svg" width="44" height="44" align="absmiddle" alt=""> Database
</h1>

<p>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="brand/banner.png">
    <img src="brand/banner.gif" width="800" alt="Database, the PostgreSQL schema behind Daily Coding Problem: psql lists the columns of the problem, study plan and scheduled job tables.">
  </picture>
</p>

<p>
  <a href="init.sql"><img src="https://img.shields.io/badge/PostgreSQL-schema-DDD7F4?style=flat-square&labelColor=211B42&logo=postgresql&logoColor=DDD7F4" alt="PostgreSQL schema"></a>
  <a href="compose.yml"><img src="https://img.shields.io/badge/Docker-run-DDD7F4?style=flat-square&labelColor=211B42&logo=docker&logoColor=DDD7F4" alt="Runs in Docker"></a>
  <a href=".flox/env/manifest.toml"><img src="https://img.shields.io/badge/Flox-dev%20env-DDD7F4?style=flat-square&labelColor=211B42" alt="Checked with Flox"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/PolyForm%20Shield%201.0.0-license-DDD7F4?style=flat-square&labelColor=211B42" alt="PolyForm Shield 1.0.0 license"></a>
</p>

This is the PostgreSQL database.

## Docker

Create the docker network `DCP`:

```bash
docker network create dcp
```

Create a `.env` file next to `compose.yml` with the database password (it is not committed):

```bash
POSTGRES_PASSWORD=<choose a password>
```

Start the docker container (it publishes port 9998 on 127.0.0.1 only):

```bash
docker compose down -v && docker compose up
```

## Tests

The checks use a throwaway PostgreSQL 17 that listens on 127.0.0.1 and is deleted afterwards. They need
[Flox](https://flox.dev) and [Bellows](https://github.com/cinderwood-labs/bellows). After committing, run:

```bash
bellows verify --repository daily-coding-problem/database --base origin/main --profile local
```

## License

This project is ©, Nicholas Adamou.

It is free software, and may be redistributed under the terms specified in the [LICENSE] file.

[license]: LICENSE
