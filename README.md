# Mini Social Network API

A Dockerized **Rails 8 API-only** backend for a small Facebook-like social network:
users sign up, post, comment, send friend requests and read a feed of their friends' posts.
There is no frontend; use the Postman collection, Insomnia or curl.

> **Status:** project setup, the database, authentication (sign up, sign in, sign out), posts and comments are done.
> The other endpoints, seeded accounts and the Postman collection come next.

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

## API

### Conventions

| Topic | Rule |
|---|---|
| Base URL | `http://localhost:3000/api/v1` |
| Format | JSON in, JSON out (`Content-Type: application/json`) |
| Authentication | `Authorization: Bearer <token>` on every endpoint except sign up and sign in |
| Authorization | Pundit policies in `app/policies` decide what a signed-in user may do. A refused action returns `403`. |
| Response shape | Every response goes through a serializer (`jsonapi-serializer`), so bodies follow the [JSON:API](https://jsonapi.org) format: `data`, `included`. IDs are strings. |
| Related records | Sent in the top-level `included` array (e.g. the user of a new session, the author of a post or comment) |
| Errors | Every error response uses the same shape (see below), produced by an `ErrorSerializer` |

**Error shape**

```json
{
  "errors": [
    {
      "status": "422",
      "title": "Unprocessable Content",
      "detail": "Email has already been taken",
      "source": { "pointer": "/data/attributes/email" }
    }
  ]
}
```

`source` appears only for validation errors on a specific field. A request with several problems gets one error object per problem.

**Status codes**

| Status | When |
|---|---|
| `201 Created` | Account, session, post or comment created |
| `204 No Content` | Signed out |
| `400 Bad Request` | Required body key missing (e.g. no `"user"` object), or the body is not valid JSON |
| `401 Unauthorized` | No token, unknown token, signed-out token, or wrong email/password |
| `403 Forbidden` | Signed in, but a policy does not allow the action (e.g. commenting on a stranger's post) |
| `404 Not Found` | The record in the URL does not exist |
| `422 Unprocessable Content` | Validation failure |

### Endpoints

| # | Requirement | Method | Path | Auth |
|---|---|---|---|---|
| 1 | Sign up | `POST` | `/users` | public |
| 2 | Sign in | `POST` | `/session` | public |
| 3 | Sign out | `DELETE` | `/session` | token |
| 4 | Create a post | `POST` | `/posts` | token |
| 5 | Comment on a post | `POST` | `/posts/:post_id/comments` | token |

All paths are relative to `/api/v1`.

#### 1. Sign up: `POST /users`

Body:

```json
{ "user": { "name": "Sara Ali", "email": "sara@example.com", "password": "password123" } }
```

`201 Created`: the new user (sign in afterwards to get a token). Any other field sent is ignored.

```json
{
  "data": {
    "id": "6",
    "type": "user",
    "attributes": { "name": "Sara Ali", "email": "sara@example.com", "created_at": "2026-12-02T10:00:00.000Z" }
  }
}
```

Errors: `400` no `user` object · `422` blank name, invalid or taken email, password missing or shorter than 8 characters (one error object per problem).

#### 2. Sign in: `POST /session`

Body:

```json
{ "email": "sara@example.com", "password": "password123" }
```

`201 Created`: a new session. `token` is shown **only in this response**; send it as `Authorization: Bearer <token>`.
Each sign-in creates its own session, so several devices can be signed in at once.

```json
{
  "data": {
    "id": "12",
    "type": "session",
    "attributes": { "token": "q3Xv9...", "created_at": "2026-12-02T10:01:00.000Z" },
    "relationships": { "user": { "data": { "id": "6", "type": "user" } } }
  },
  "included": [
    { "id": "6", "type": "user", "attributes": { "name": "Sara Ali", "email": "sara@example.com", "created_at": "..." } }
  ]
}
```

Errors: `401` wrong email or password (the message does not say which one was wrong).

#### 3. Sign out: `DELETE /session`

Deletes the session that belongs to the token in the `Authorization` header. Other devices stay signed in.

`204 No Content`. Errors: `401` missing or already-invalid token. Using the same token afterwards returns `401`.

#### 4. Create a post: `POST /posts`

Body:

```json
{ "post": { "body": "Hello from Sara!" } }
```

`201 Created`: the new post, with its author in `included`. The author is **always the signed-in user**; a `user_id` in the body is ignored.

```json
{
  "data": {
    "id": "21",
    "type": "post",
    "attributes": { "body": "Hello from Sara!", "created_at": "2026-12-03T09:00:00.000Z", "updated_at": "2026-12-03T09:00:00.000Z" },
    "relationships": { "user": { "data": { "id": "6", "type": "user" } } }
  },
  "included": [
    { "id": "6", "type": "user", "attributes": { "name": "Sara Ali", "email": "sara@example.com", "created_at": "..." } }
  ]
}
```

Errors: `400` no `post` object · `401` · `422` blank body or longer than 5000 characters.

#### 5. Comment on a post: `POST /posts/:post_id/comments`

Body:

```json
{ "comment": { "body": "Nice post!" } }
```

Allowed only on **your own posts** or **a friend's posts**. The author is always the signed-in user.

`201 Created`: the new comment, with its author in `included`.

```json
{
  "data": {
    "id": "40",
    "type": "comment",
    "attributes": { "body": "Nice post!", "created_at": "2026-12-03T09:05:00.000Z", "updated_at": "2026-12-03T09:05:00.000Z" },
    "relationships": {
      "post": { "data": { "id": "21", "type": "post" } },
      "user": { "data": { "id": "7", "type": "user" } }
    }
  },
  "included": [
    { "id": "7", "type": "user", "attributes": { "name": "Omar Hassan", "email": "omar@example.com", "created_at": "..." } }
  ]
}
```

Errors: `400` no `comment` object · `401` · `403` the post's author is not you and not your friend · `404` post not found · `422` blank body or longer than 1000 characters.

The checks run in this order: signed in (`401`) → post exists (`404`) → `CommentPolicy` allows it (`403`) → body shape (`400`) → validations (`422`).
So someone who may not comment gets `403`, whatever body they sent.

---

## Design decisions

| Topic | Chosen | Alternatives considered | Why |
|---|---|---|---|
| Friendships | `friend_requests` (history + status) **and** `friendships` (two rows per pair) | Only `friend_requests` with `accepted` meaning friends; or one `friendships` row per pair | Two rows make "my friends" a plain `WHERE user_id = me`, so the feed query and the "are we friends?" check stay simple and indexed. The cost is two rows per friendship, written together in one transaction. |
| One pending request per pair | Unique partial index on `LEAST/GREATEST` of the two ids, `WHERE status = 0` | Model validation only | Validations can lose a race (two requests at the same moment). The database index cannot. |
| Status column | Integer Rails enum | PostgreSQL native enum, string column | Same approach as the primer; small and indexable; readable in Ruby (`request.pending?`). |
| Sign-in token | Random token; only its SHA-256 digest is stored in `sessions` | JWT with a denylist; storing the raw token | Sign out simply deletes the row, so the old token stops working immediately. A JWT is valid until it expires, so sign-out would need a denylist table anyway. Hashing the token means a database leak does not leak usable tokens. SHA-256 (not bcrypt) is enough because the token is long and random, and it lets us look the token up directly. |
| Passwords | `has_secure_password` (bcrypt) | Hand-rolled hashing | bcrypt is slow on purpose and salted; Rails' built-in is well tested. |
| Sign-up response | The new user only; the client signs in next | Return a token too (sign up = signed in) | Keeps "create an account" and "create a session" as two separate actions, as the requirements list them. |
| Token lifetime | No expiry; a token works until sign out | `expires_at` column (e.g. 30 days) | Not required. Sign out already revokes a token immediately. Expiry is a possible improvement. |
| Serializer | `jsonapi-serializer` | `alba`, `blueprinter` | Used in the primer. JSON:API gives a standard shape for data, related records (`included`) and errors. |
| Errors | One JSON:API-style `errors` array, rendered by `ErrorSerializer`, set up once in `ApplicationController` | `{ "error": "..." }` strings per controller | Every endpoint answers the same way, and the requirement says every JSON response goes through a serializer. |
| User search | `pg_trgm` GIN indexes on `name` and `email` | Plain `ILIKE` with no index | A normal B-tree index cannot help `ILIKE '%text%'`; a trigram index can. |
| Database rules | Enforced twice: model validations (clear error messages) and database constraints (`NOT NULL`, foreign keys, unique indexes, checks) | Validations only | Constraints still hold if two requests arrive at once or data is written outside the models. |
| Authorization | Pundit policies, deny by default (`ApplicationPolicy` returns `false` for everything) | Checks written inside each controller | The requirements ask for Pundit. Every rule lives in one place per model (`PostPolicy`, `CommentPolicy`), and a new action is refused until a rule allows it. |
| Forgotten authorization | An `after_action` raises if an action neither calls `authorize` nor `policy_scope` | Trust each controller to remember | A missing check fails loudly in development instead of silently letting requests through. Sign up, sign in and sign out opt out explicitly. |
| Post / comment author | Always `current_user`, set by the controller; strong params accept only `body` | Accept `user_id` from the body | A client cannot post or comment as someone else. |
| Policy before body | The comment policy runs before the body is read | Validate the body first | A user who may not comment gets `403` whatever they send, so the error never hints at what a valid body looks like. |
| 403 messages | One message per policy rule in `config/locales/en.yml` | One generic "Forbidden" | The client gets a clear reason ("You can only comment on your own posts or a friend's posts"). |
