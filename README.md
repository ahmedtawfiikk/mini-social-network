# Mini Social Network API

A Dockerized **Rails 8 API-only** backend for a small Facebook-like social network:
users sign up, post, comment, send friend requests and read a feed of their friends' posts.
There is no frontend; use the Postman collection, Insomnia or curl.

> **Status:** project setup and the database are done: Docker Compose, the PostgreSQL tables with their
> constraints and indexes, and the models. The endpoints, seeded accounts and the Postman collection come next.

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

---

## Database schema

### ER diagram

```mermaid
erDiagram
    users ||--o{ sessions : "signs in with"
    users ||--o{ posts : "writes"
    users ||--o{ comments : "writes"
    posts ||--o{ comments : "has"
    users ||--o{ friend_requests : "sends (sender_id)"
    users ||--o{ friend_requests : "receives (receiver_id)"
    users ||--o{ friendships : "owns (user_id)"
    users ||--o{ friendships : "is the friend in (friend_id)"

    users {
        bigint id PK
        string name "NOT NULL"
        string email "NOT NULL, UNIQUE, stored lower-case"
        string password_digest "NOT NULL, bcrypt hash"
        datetime created_at
        datetime updated_at
    }
    sessions {
        bigint id PK
        bigint user_id FK "NOT NULL"
        string token_digest "NOT NULL, UNIQUE, SHA-256 of the token"
        datetime created_at
        datetime updated_at
    }
    posts {
        bigint id PK
        bigint user_id FK "NOT NULL, author"
        text body "NOT NULL"
        datetime created_at
        datetime updated_at
    }
    comments {
        bigint id PK
        bigint post_id FK "NOT NULL"
        bigint user_id FK "NOT NULL, author"
        text body "NOT NULL"
        datetime created_at
        datetime updated_at
    }
    friend_requests {
        bigint id PK
        bigint sender_id FK "NOT NULL, references users"
        bigint receiver_id FK "NOT NULL, references users"
        integer status "NOT NULL, default 0 (pending)"
        datetime created_at
        datetime updated_at
    }
    friendships {
        bigint id PK
        bigint user_id FK "NOT NULL"
        bigint friend_id FK "NOT NULL, references users"
        datetime created_at
        datetime updated_at
    }
```

### Tables, constraints and indexes

**`users`**

| Column | Type | Rules |
|---|---|---|
| `id` | bigint | primary key |
| `name` | string | `NOT NULL`, 1–100 characters |
| `email` | string | `NOT NULL`, valid format, unique; trimmed and lower-cased before saving |
| `password_digest` | string | `NOT NULL`; bcrypt hash written by `has_secure_password` (password: 8–72 characters) |
| `created_at`, `updated_at` | datetime | `NOT NULL` |

Indexes: unique `(email)` · GIN trigram indexes on `name` and `email` (`pg_trgm`) for the partial, case-insensitive user search.

**`sessions`** — one row per signed-in device / token

| Column | Type | Rules |
|---|---|---|
| `id` | bigint | primary key |
| `user_id` | bigint | `NOT NULL`, foreign key → `users` |
| `token_digest` | string | `NOT NULL`, unique; SHA-256 of the token (the raw token is never stored) |
| `created_at`, `updated_at` | datetime | `NOT NULL` |

Indexes: `(user_id)` · unique `(token_digest)`.

**`posts`**

| Column | Type | Rules |
|---|---|---|
| `id` | bigint | primary key |
| `user_id` | bigint | `NOT NULL`, foreign key → `users` (the author) |
| `body` | text | `NOT NULL`, 1–5000 characters |
| `created_at`, `updated_at` | datetime | `NOT NULL` |

Indexes: `(user_id, created_at)` — serves both the feed (posts of many users, newest first) and a user's own posts. It also covers the foreign key, so no separate `(user_id)` index.

**`comments`**

| Column | Type | Rules |
|---|---|---|
| `id` | bigint | primary key |
| `post_id` | bigint | `NOT NULL`, foreign key → `posts` |
| `user_id` | bigint | `NOT NULL`, foreign key → `users` (the author) |
| `body` | text | `NOT NULL`, 1–1000 characters |
| `created_at`, `updated_at` | datetime | `NOT NULL` |

Indexes: `(post_id, created_at)` — loads a post's comments already in creation order · `(user_id)`.

**`friend_requests`**

| Column | Type | Rules |
|---|---|---|
| `id` | bigint | primary key |
| `sender_id` | bigint | `NOT NULL`, foreign key → `users` |
| `receiver_id` | bigint | `NOT NULL`, foreign key → `users` |
| `status` | integer | `NOT NULL`, default `0`; Rails enum `pending: 0, accepted: 1, rejected: 2` |
| `created_at`, `updated_at` | datetime | `NOT NULL` |

Constraints and indexes:

- `CHECK (sender_id <> receiver_id)` — no request to yourself.
- Unique partial index on `(LEAST(sender_id, receiver_id), GREATEST(sender_id, receiver_id)) WHERE status = 0` —
  at most **one pending request per pair of users, in either direction**, even if two requests arrive at the same moment.
- `(receiver_id, status)` — incoming pending requests · `(sender_id, status)` — outgoing pending requests.

Accepted and rejected requests are kept as history. After a rejection, a new request may be sent
(the requirement only blocks a request while one is *pending*).

**`friendships`** — two rows per friendship: `(A, B)` and `(B, A)`

| Column | Type | Rules |
|---|---|---|
| `id` | bigint | primary key |
| `user_id` | bigint | `NOT NULL`, foreign key → `users` |
| `friend_id` | bigint | `NOT NULL`, foreign key → `users` |
| `created_at`, `updated_at` | datetime | `NOT NULL` |

Constraints and indexes: unique `(user_id, friend_id)` · `CHECK (user_id <> friend_id)` · `(friend_id)`.

Both rows are created together, inside one database transaction, when a request is accepted.

---

## Design decisions

| Topic | Chosen | Alternatives considered | Why |
|---|---|---|---|
| Friendships | `friend_requests` (history + status) **and** `friendships` (two rows per pair) | Only `friend_requests` with `accepted` meaning friends; or one `friendships` row per pair | Two rows make "my friends" a plain `WHERE user_id = me`, so the feed query and the "are we friends?" check stay simple and indexed. The cost is two rows per friendship, written together in one transaction. |
| One pending request per pair | Unique partial index on `LEAST/GREATEST` of the two ids, `WHERE status = 0` | Model validation only | Validations can lose a race (two requests at the same moment). The database index cannot. |
| Status column | Integer Rails enum | PostgreSQL native enum, string column | Same approach as the primer; small and indexable; readable in Ruby (`request.pending?`). |
| Sign-in tokens | Only a SHA-256 digest of each token is stored in `sessions` | Store the raw token | A database leak does not leak usable tokens. |
| User search | `pg_trgm` GIN indexes on `name` and `email` | Plain `ILIKE` with no index | A normal B-tree index cannot help `ILIKE '%text%'`; a trigram index can. |
| Database rules | Enforced twice: model validations (clear error messages) and database constraints (`NOT NULL`, foreign keys, unique indexes, checks) | Validations only | Constraints still hold if two requests arrive at once or data is written outside the models. |
