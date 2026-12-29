# El Tradicional

Online store and back-office panel for a bakery in Tena, Ecuador.

**Live site:** https://voidholic.github.io/el-tradicional/
(mirror: https://el-tradicional-angular.netlify.app)

It started as the final project of a Platform Development course. Payments and
invoices are simulated: no card is charged, and nothing is sent to the tax
authority. The site itself is in Spanish.

## Who it is for

- **Customers** browse the catalog, fill a basket, place an order and pay
  (simulated), and keep an account with their orders, favorites and usual basket.
- **Bakery staff** use the panel at `/admin` to run the business: orders,
  products, recipes, production, inventory, purchases, supplier payments,
  invoices, accounting, staff and payroll. It requires a staff account.

## Stack

| Part | Technology | Folder |
|---|---|---|
| Store and panel | Angular 22 (standalone components, signals), TypeScript | [`angular/`](angular/) |
| API used by the site | Supabase Edge Function (Deno, TypeScript) | [`supabase/functions/api/`](supabase/functions/api/) |
| Database | PostgreSQL on Supabase: constraints, triggers and SQL functions | [`supabase/migrations/`](supabase/migrations/), [`bd/`](bd/) |
| Separate REST API | Node.js, Express 5, Prisma 7 | [`backend/`](backend/) |
| Shop notices | Cloud Firestore | [`firebase/`](firebase/) |
| CI and hosting | GitHub Actions, GitHub Pages, Netlify, Render | [`.github/workflows/`](.github/workflows/) |

```
Browser ──► Angular site ──► Edge Function (Supabase) ──► PostgreSQL
```

## Technical highlights

- **Business rules live in the database.** SQL functions and triggers handle
  validation, lot-based inventory, costing (first-expired, FIFO, LIFO and
  average), accounting entries and the audit log.
- **Permissions are checked on the server.** Every panel route checks the
  caller's permission again in the database; hiding a tab is not the protection.
- **The store tolerates a slow API.** If the catalog does not answer within
  4 seconds, the site uses a copy bundled with the build.
- **Sign-in** uses bcrypt password hashes and signed tokens (HS256), which the
  browser keeps encrypted in `sessionStorage`.

## Run it locally

You need Node.js 24. This runs the site against the **published API**, so
please do not place test orders with it:

```sh
git clone https://github.com/voidholic/el-tradicional.git
cd el-tradicional/angular
npm ci
npm start        # http://localhost:4200
```

To run the database and API locally too, with Docker, follow
[`angular/README.md`](angular/README.md) (in Spanish). No production keys are
needed.

## Tests

```sh
cd angular && npm test -- --watch=false     # unit tests (Vitest)
```

```sh
cd backend && npm ci && npm run generar && npm run probar   # API tests on an in-memory PostgreSQL
```

GitHub Actions runs both on every push, and publishes the site to GitHub Pages
from `main`. Browser tests, including accessibility checks with axe-core, are in
[`angular/pruebas/`](angular/pruebas/) and need the local setup.

The free hosting tiers go to sleep: the Express API can take about a minute to
answer its first request, and Supabase pauses after a week without use.

## Author

Built by Efraín Brito, using Claude Code as a coding assistant.
