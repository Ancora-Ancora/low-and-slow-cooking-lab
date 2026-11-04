---
status: accepted
---

# React + Vite single-page app for the frontend

Binds: `fe`.

The frontend (`low-and-slow-cooking-lab-fe`) is a single-page app written in TypeScript with React and built with Vite. It has no server-side code: all server logic lives in the backend, so the boundary between the two repos is the HTTP API alone. We rejected Next.js because its own server layer would overlap with the backend and blur that boundary.
