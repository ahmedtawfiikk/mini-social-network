# Mini Social Network API

A Dockerized **Rails 8 API-only** backend for a small Facebook-like social network:
users sign up, post, comment, send friend requests and read a feed of their friends' posts.
There is no frontend; use the Postman collection, Insomnia or curl.

> **Status:** project setup is done: Rails 8 API-only app, PostgreSQL and Docker Compose.
> The database, the endpoints, seeded accounts and the Postman collection are added in the next sections.

**Stack:** Ruby 3.4 · Rails 8.1 (API-only) · PostgreSQL 17 · Docker Compose

---

## Getting started

**Requirement:** Docker Desktop (or Docker Engine with Compose v2). Nothing else:
Ruby, Rails and PostgreSQL all run inside containers.

```bash
docker compose up --build
```

The API listens on <http://localhost:3000> (health check: `GET /up` returns `200`).
The first start takes a few minutes: it builds the image, installs the gems and creates the database.

| Command | What it does |
|---|---|
| `docker compose up --build` | Build the image and start the API and PostgreSQL |
| `docker compose down` | Stop everything (the database is kept) |
| `docker compose down -v` | Stop everything and delete the database volume |
| `docker compose exec web bin/rails c` | Open a Rails console |
| `docker compose logs -f web` | Follow the API logs |

**Configuration:** every setting and secret comes from environment variables.
`docker-compose.yml` has development defaults, so no `.env` file is needed to start.
To override a value, copy `.env.example` to `.env` (git-ignored) and edit it.
