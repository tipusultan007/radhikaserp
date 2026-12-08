# Radhikas ERP

Laravel 13 ERP (multi-warehouse, batches, repackaging, POS, double-entry accounting) + two Flutter apps (`radhikas_admin_app`, `radhikas_customer_app`) sharing `/api`.

Read `docs/` before exploring code:
- `docs/README.md`: overview, setup, environment
- `docs/BACKEND.md`: modules, data model, sale/stock/accounting flows, routes, services, commands
- `docs/MOBILE-APPS.md`: Flutter apps
- `docs/KNOWN-ISSUES.md`: open issues and planned improvements

Rules of thumb:
- Change stock only by writing `inventory_transactions` (an observer updates the `warehouse_stocks` / `current_stock` caches).
- All sale logic goes through `App\Services\SaleService`; never write sale journals, payments or stock movements for a sale anywhere else.
- Tests: `D:\wamp\bin\php\php8.5.0\php.exe artisan test` (uses the `radhikas_test` MySQL database).
- System chart-of-accounts entries are looked up by **name**.
- New permissions go in `RolesAndPermissionsSeeder` and must guard both the web and API routes.
- CLI PHP must be ≥ 8.4.1.
