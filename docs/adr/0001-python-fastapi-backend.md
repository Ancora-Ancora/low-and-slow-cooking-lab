---
status: accepted
---

# Python + FastAPI for the backend

Binds: `be`.

The backend (`low-and-slow-cooking-lab-be`) is written in Python with FastAPI. We chose it over TypeScript + Fastify, which would have let fe and be share one language and contract types directly. We accepted that trade-off: FastAPI generates an OpenAPI schema from the code, so the FE↔BE contract stays machine-readable even though the two repos use different languages.

## Considered Options

- TypeScript + Node + Fastify: one language across fe and be; rejected in favour of Python.
- Java/Kotlin + Spring Boot, C# + ASP.NET Core: heavier than a small CRUD app needs.
