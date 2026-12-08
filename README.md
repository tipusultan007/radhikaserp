# Radhikas Trade International — ERP

Laravel 13 ERP for a trading business: multi-warehouse stock with batches, repackaging, POS and sales, purchases, expenses, salaries and double-entry accounting. Two Flutter apps share the `/api` endpoints:

- `radhikas_admin_app/`: staff app (sales, stock, reports)
- `radhikas_customer_app/`: customer ordering app

## Documentation

Full documentation is in [`docs/`](docs/README.md):

| Doc | Contents |
|---|---|
| [docs/README.md](docs/README.md) | Overview, tech stack, repository layout, local setup, production |
| [docs/BACKEND.md](docs/BACKEND.md) | Modules, data model, sale/stock/accounting flows, routes, services, commands |
| [docs/MOBILE-APPS.md](docs/MOBILE-APPS.md) | The two Flutter apps |
| [docs/KNOWN-ISSUES.md](docs/KNOWN-ISSUES.md) | Open issues and planned improvements |

## Quick start

Requires PHP 8.4.1 or newer, Composer, Node and MySQL/MariaDB.

```bash
composer install
npm install && npm run build
cp .env.example .env && php artisan key:generate
php artisan migrate --seed
```

Run the tests (they use the `radhikas_test` database and refuse any other):

```bash
php artisan test
```
