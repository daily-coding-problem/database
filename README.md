# Database

[![License: PolyForm Shield 1.0.0](https://img.shields.io/badge/License-PolyForm%20Shield%201.0.0-blue.svg)](https://polyformproject.org/licenses/shield/1.0.0/)

![Docker](https://img.shields.io/badge/-Docker-2496ED?style=flat-square&logo=Docker&logoColor=white)
![Linux](https://img.shields.io/badge/-Linux-FCC624?style=flat-square&logo=linux&logoColor=black)
![PostgreSQL](https://img.shields.io/badge/-PostgreSQL-336791?style=flat-square&logo=postgresql&logoColor=white)
![Supabase](https://img.shields.io/badge/-Supabase-3ECF8E?style=flat-square&logo=supabase&logoColor=white)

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
