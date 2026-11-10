---
status: accepted
---

# PostgreSQL with synchronous SQLAlchemy 2.0 and Alembic migrations

Binds: `be`.

The backend stores its data in PostgreSQL. It accesses it through SQLAlchemy 2.0 in synchronous mode (`Session`, driver `psycopg` v3), and evolves the schema with Alembic migrations that live in the `be` repo. Endpoints that use the database are plain `def` functions, which FastAPI runs in its threadpool. We chose synchronous over async because this is a small CRUD app: the sync API is simpler to write, to test and to wire into Alembic. If async is ever needed, `psycopg` v3 supports it without a driver change.

Request and response validation stays with Pydantic, which FastAPI already brings (ADR-0001). ORM models never leave the API: every response is a Pydantic schema.

## Considered Options

- SQLModel: one class for ORM and schema, but it couples the API contract to the table layout.
- Async SQLAlchemy (`AsyncSession` + `asyncpg`): more throughput under heavy concurrent I/O, at the cost of explicit loading everywhere, an async Alembic env and async test fixtures.
- SQLite: no server to run, but a different dialect from any realistic production database.
