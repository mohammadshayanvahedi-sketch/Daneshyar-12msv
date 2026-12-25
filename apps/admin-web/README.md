# Daneshyar Admin Web — v10 UI scaffold

A first Next.js App Router shell for the planned Persian RTL school administration portal.

## Run locally

```bash
npm install
npm run dev
```

Open `http://localhost:3000`.

## Current scope

- Responsive RTL dashboard shell.
- Initial module navigation and visual cards.
- Explicit preview state; no real school data is displayed.

## Not implemented yet

- Authentication, school switching backed by an API, RBAC, teacher CRUD, attendance CRUD, reports from a server, and PostgreSQL connectivity.
- Do not connect this UI directly to a database. All future data access must go through the authenticated NestJS API described in `../../docs/api/initial-contract.md`.
