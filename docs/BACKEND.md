# Backend (Laravel) Reference

## 1. Module map

Each module = web controller + Blade folder + (usually) an `/api/admin/*` twin in `Api/AdminApiController.php`.

| Module | Web controller | Views | Notes |
|---|---|---|---|
| Dashboard | `RoutingController@index` | `index.blade.php` | permission `view dashboard` |
| Units | `UnitController` | `units/` | hierarchical units (`units.parent_id`), e.g. kg → g |
| Products / Variants | `ProductController`, `ProductVariantController` | `products/`, `product_variants/` | variant = sellable pack size; has retail + dealer prices, `current_stock` cache, `price_histories` |
| Warehouses | `WarehouseController` | `warehouses/` | users belong to a warehouse |
| Suppliers | `SupplierController` | `suppliers/` | ledger, purchases, payments |
| Purchases (formerly "imports") | `PurchaseController` | `purchases/` | `purchase_type` + cost breakdown; creates **Batches** + stock-in |
| Batches | `BatchController` | `batches/` | cost per unit, `remaining_qty`, per warehouse + variant |
| Repackaging | `RepackagingController` | `repackaging/` | consumes raw (inputs) → produces variants (outputs) + adjustments (wastage) |
| Stock transfers | `StockTransferController` | `stock_transfers/` | status draft → sent → received |
| Stock adjustments | `StockAdjustmentController` | `stock_adjustments/` | needs approval (`approve stock adjustments`) |
| Stock reconciliation / verification | `StockReconciliationController`, `StockVerificationController` | `stock_reconciliation/`, `stock_verification/` | uses `StockReconciliationService` (ledger vs batches, physical audit) |
| Inventory ledger | `InventoryTransactionController` | `inventory_transactions/` | every stock movement |
| Sales / POS | `SaleController`, `SalePaymentController` | `sales/`, `pos/` (list + grid POS) | invoice, print, PDF, export, Steadfast sync |
| Customers | `CustomerController` | `customers/` | ledger, statement PDF + short URL + WhatsApp share, due audit modal, credit limit |
| Customer targets & bonuses | `CustomerTargetController` | `customer_targets/` | monthly target schemes per customer, bonus disbursal → journal |
| Due settlement | `DueSettlementController` | — | receive customer payments / pay suppliers |
| Accounting | `CoaController`, `JournalController`, `BalanceTransferController` | `accounting/` | chart of accounts, manual journals, transfers between cash/bank accounts |
| Expenses | `ExpenseController`, `ExpenseCategoryController` | `expenses/` | categories are hierarchical and map to a COA account |
| Investments | `InvestmentController` | `investments/` | owner equity in/out |
| Salary / HR | `SalaryController` | `salary/` | salary fields on `users`, `salary_payments` → journal |
| Reports | `ReportController`, `SalesReportController`, `InventoryReportController`, `ProductionReportController` | `reports/` | |
| Users / Roles | `UserController`, `RoleController` | `users/`, `roles/` | Spatie |
| Notifications | `NotificationController`, `NotificationBroadcastController` | `notifications/` | DB notifications + FCM broadcast + manual due reminders |
| Settings | `SettingController` | `settings/` | key/value `settings` table (`Setting::get/set`), credit-limit toggles, Gemini key/model |
| Backups | `BackupController` | `backups/` | `DatabaseBackupService` create/download/restore/delete |
| AI assistant | `AiChatController` | `layouts/shared/ai-chat-widget.blade.php` | `GeminiService` with function-calling tools (see §6) |
| Activity log | `ActivityLogController` | `activity_logs/` | filled by `LogsActivity` trait |

## 2. Data model (core tables)

```
units ─┬─< products ─< product_variants ─< price_histories
       └─< product_variants
warehouses ─< warehouse_stocks (warehouse, product?, variant?, stock)   ← cache
           ─< batches (product, variant?, warehouse, purchase?, cost_per_unit, remaining_qty)
           ─< inventory_transactions (type, qty_in, qty_out, batch?, cost, reference morph)  ← source of truth
suppliers ─< purchases ─< purchase_items
customers ─< sales ─< sale_items (variant, batch?, qty, unit_price, total_weight)
                  ─< sale_payments (journal_id)
customers: total_due, wallet_balance (advance), credit_limit, opening_balance(+_date),
           customer_type, district, company, email/password (app login)
repackaging_orders ─< repackaging_inputs / repackaging_outputs / repackaging_adjustments
stock_transfers ─< stock_transfer_items
chart_of_accounts (tree, type asset|liability|equity|income|expense, is_payment_method, opening_balance)
journals (journal_no, date, reference morph, notes) ─< journal_entries (account_id, type debit|credit, amount)
customer_target_schemes ─< customer_target_items (customer, product/variant), ─< customer_bonuses (journal)
expenses, expense_categories, investments, balance_transfers, salary_payments
settings, statement_tokens, ai_chat_messages, activity_logs, notifications, media, personal_access_tokens
roles/permissions (Spatie tables)
```

**Stock caches.** `InventoryTransactionObserver` (on create/update/delete of `inventory_transactions`) increments `warehouse_stocks.stock` and `product_variants.current_stock` by `qty_in - qty_out`. **Always change stock by writing inventory transactions**, never by editing the caches directly. `php artisan stock:sync` rebuilds them.

Inventory transaction `type` values in use: `purchase`, `repack_input`, `repack_output`, `sale`, `transfer_out`, `transfer_in`, `adjustment`.

## 3. Key business flows

### 3.1 Sales: `App\Services\SaleService` (the only place sale logic lives)
Every caller goes through `SaleService`: the web POS/sales screens (`SaleController`), the admin app (`Api/AdminApiController`), the customer app (`Api/CustomerApiController@storeOrder`), the AI assistant (`GeminiService::toolCreateSale`), the Steadfast webhook and `steadfast:sync`. Controllers only validate input, map it to the service, and shape the response (redirects, JSON, SMS, push notifications).

| Method | What it does |
|---|---|
| `create($data, $options)` | Merges repeated lines (same variant and price); resolves prices (`price_mode`: `given`, `catalog` for the customer app, `given_or_catalog` for AI); delivery charge (Steadfast home delivery = ৳20 per started kg); applies the customer's wallet (`use_wallet`); credit-limit check (throws `CreditLimitExceededException`); writes sale, items, payments and journals; Steadfast dispatch (`send_to_courier`); consumes stock if delivered now. |
| `update($sale, $data)` | Rebuilds items, totals, the sale journal and stock. **Existing payments are kept** (their dates, accounts and wallet use). An extra payment while editing = `additional_payment`. To remove a payment, delete it from the payment list. |
| `delete($sale)` | Reverts stock (batches and caches) and deletes journals, payments and items. |
| `changeDeliveryStatus($sale, $status)` | Stamps dispatch/delivery times, books Steadfast on `accepted`, and consumes or returns stock when crossing `dispatched`/`shipped`/`delivered`. |
| `consumeStock` / `revertStock` | FIFO over the warehouse's batches → `inventory_transactions` + COGS. If short: auto-repack from raw, then let the latest batch go negative at cost 0 (policy in KNOWN-ISSUES B5). Revert puts quantities back into the same batches. |
| `rebuildJournals($sale)` | Rebuilds a sale's own journals; used by `sales:repair-journals`. |

**Journals (all balance):**
- Sale journal (reference = Sale): Dr Accounts Receivable (or Promotional Expense) / Cr Sales Revenue; plus Dr COGS / Cr Inventory (Finished) once stock is consumed.
- Payment journal (reference = Customer, note `Payment for POS Sale INV…` or `Payment for Sale INV…`): Dr Cash/Bank and/or Dr Customer Advance / Cr Accounts Receivable.
- Overpayment journal (reference = Customer, note `Overpayment moved to advance for Sale INV…`): Dr AR / Cr Customer Advance for anything paid above the invoice total. Rebuilt on every create/edit.

`sales.paid_amount` = amount applied to the invoice (never more than the total); `due_amount` = the rest.

Tests: `tests/Feature/SaleServiceTest.php` and `SaleEndpointsTest.php` (web, admin API, customer API).

### 3.2 Delivery status
Statuses: `pending, accepted, processing, dispatched, delivered, cancelled` (plus Steadfast-mapped ones via `SteadfastService::mapDeliveryStatus`). Updated from the UI, `PATCH /api/admin/sales/{id}/delivery-status`, the Steadfast webhook, and the `steadfast:sync` command. Stock is consumed when the order moves to delivered (`StockReconciliationService::processUnconsumedDeliveredSales` catches missed ones).

### 3.3 Purchase
Creates `purchases` + `purchase_items`, a `Batch` per line (cost incl. cost breakdown), `inventory_transactions` type `purchase`, and journals using *Inventory (Raw)* / *Inventory (Finished)* vs *Accounts Payable* (or the payment account).

### 3.4 Repackaging
Inputs consume raw batches (`repack_input`), outputs create new variant batches (`repack_output`) with `unit_cost` = input cost + expenses / output qty; adjustments record wastage. Journals move *Inventory (Raw)* → *Inventory (Finished)*, plus *Repackaging Expenses* paid from Cash.

### 3.5 Customer balances
- `customers.total_due` and `wallet_balance` are **stored caches**. `SaleService` refreshes them with `recalculateBalances()` after every sale change. Payments and settlements (`SalePaymentController`, `DueSettlementController`) still adjust them directly.
- `Customer::recalculateBalances()` rebuilds them from opening balance + sales − AR credits from journals ± advance movements. It relies partly on parsing `INV-…` and `Payment for POS Sale …` out of `journals.notes`.
- `CustomerDueAuditService` finds and fixes drift between the stored value and the recomputed one (UI: customers → due audit modal). Command: `customers:recalculate-balances`.

### 3.6 Settlements / payments
`DueSettlementController` (web) and `/api/admin/settlements/*`: receive a customer payment (Dr Cash/Bank, Cr AR, extra goes to Customer Advance) or pay a supplier (Dr AP, Cr Cash/Bank). Payments can be edited or deleted.

### 3.7 Customer targets
`CustomerTargetService`: progress = delivered sales qty of target products in the scheme period → eligibility → `disburseBonus()` creates a `CustomerBonus` + journal (credit to the customer, usually as advance). The customer app shows this under "Monthly Target".

### 3.8 Chart of accounts by name
Code finds system accounts by **name** (`firstOrCreate(['name' => …])`): Cash, Bank, Accounts Receivable, Accounts Payable, Customer Advance, Sales Revenue, Cost of Goods Sold, Inventory (Raw), Inventory (Finished), Promotional Expense, Repackaging Expenses, Operational Expenses, Owner Equity. **Renaming one of these in the UI breaks the flows.** Payment methods are accounts with `is_payment_method = true`.

## 4. Routes

### Web (`routes/web.php`)
- Public: `customer-statement/{customer}/pdf`, `s/{token}` (statement short URL).
- Everything else is under `auth`, grouped by `permission:<action> <module>` middleware (`view/create/edit/delete` + special ones: `approve stock adjustments`, `update transfer status`, `settle customer dues`, `settle supplier payables`, `print sales`, `export sales/customers`, `manage roles/users/salaries/chart of accounts`, `view … reports`).
- Catch-all `{first}/{second?}` routes in `RoutingController` serve theme demo pages (`resources/views/ui`, `forms`, `tables` …): theme leftovers.

### API (`routes/api.php`)
| Group | Auth | Endpoints |
|---|---|---|
| Public | none | `POST /admin/login`, `POST /customer/login`, `GET /dealers`, `GET /dealers/districts`, `POST /webhooks/steadfast` |
| `/api/admin/*` | `auth:sanctum` (User) + Spatie permission per route | dashboard, notifications (+broadcast), payment-methods, activity-logs, units, products, product-variants (+generate-sku), districts, customers (+ledger/sales/payments/statement), customer-targets (+disburse), suppliers (+purchases/payments/ledger), warehouses, purchases (+form-data), sales (+delivery-status, pdf, payments), sale-payments, expense-categories, expenses, settlements (pay-customer, pay-supplier, payments), stock-transfers (+status), stock-adjustments (+status), repackaging (+form-data, stock-check), investments, journals, reports (sales daily/monthly, stock summary, warehouse stocks, cashbook), accounting (chart-of-accounts, cashbook, balance-sheet) |
| `/api/customer/*` | `auth:sanctum` (Customer) | products, orders (create/list/show), payments, dues, ledger, change-password, monthly-target, notifications (+mark-read) |

Controllers: `AuthController` (login/logout for both), `AdminApiController` (~100 methods), `AccountingApiController`, `UnitApiController`, `CustomerApiController`, `DealerApiController`, `WebhookController`.

## 5. Integrations

| Service | File | Config |
|---|---|---|
| Steadfast courier (packzy) | `Services/SteadfastService.php` — `createOrder`, `dispatchSale`, `checkStatusByCid`, `syncSaleStatus`, `syncPendingSales` | `services.steadfast.*` |
| Bulk SMS | `Services/SmsService::sendSms` (HTTP GET gateway) | `services.bulksms.*` |
| Firebase FCM | `Notifications/*` via kreait; topics `admins`, `customer_{id}`, `promotions` | `FIREBASE_CREDENTIALS` |
| Google Gemini | `Services/GeminiService` | `services.gemini.*` or `settings.gemini_api_key/gemini_model` |
| WordPress | `wordpress-plugin/radhikas-dealers-widget` → `GET /api/dealers` | — |

## 6. AI assistant (Gemini)
`AiChatController` (status, messages, chat, clear, save-api-key) + floating widget. `GeminiService::chat()` sends the history and a list of **function tools** that can **write data**: `create_sale, create_expense, record_customer_payment, create_customer, create_supplier, create_purchase, record_supplier_payment, create_balance_transfer, create_stock_transfer, create_stock_adjustment, pay_employee_salary, create_database_backup` plus read tools (`get_customer_info, get_stock_info, get_daily_sales_summary, get_financial_balances, search_products, search_sales, get_supplier_info, get_employee_info, get_executive_dashboard_summary`). Messages are stored in `ai_chat_messages` (with `actions_taken`).

## 7. Artisan commands

| Command | Purpose |
|---|---|
| `import:old-all --after=YYYY-MM-DD` and `import:old-{customers,products,stocks,sales,customer-payments,expenses,repackaging}` | one-time migration from the legacy DB (`OLD_DB_DATABASE`) |
| `customer:generate-passwords {--force}` | create app login passwords for customers |
| `dues:send-reminders` | daily FCM due reminders (scheduled 09:00) |
| `steadfast:sync {--all}` | pull courier statuses (scheduled every 30 min) |
| `customers:recalculate-balances` | rebuild `total_due` / `wallet_balance` for all customers (uses `Customer::recalculateBalances()`) |
| `sales:repair-journals {--apply} {--details}` | rebuild unbalanced sale journals left by the old web edit bug; dry run unless `--apply` |
| `sales:recalculate-weights` | recompute sale / item weights |
| `stock:sync` | rebuild `warehouse_stocks` / `current_stock` caches |
| `app:test-reports` | ad-hoc report check |

## 8. Seeders
`DatabaseSeeder` → `RolesAndPermissionsSeeder` (roles Admin, Manager, Cashier, Warehouse Staff, Accountant), `ChartOfAccountsSeeder` (Cash, Bank, Inventory, AR, AP, Customer Advance, Owner Equity, Sales Revenue, COGS, Operational Expenses), `UnitSeeder`, `DistrictSeeder`, `AppTestDataSeeder`.

When you add a feature: add permission names to `RolesAndPermissionsSeeder`, protect web + API routes with them, and check the Flutter admin drawer.

## 9. Conventions
- Money: decimals stored in DB; UI shows `৳`.
- Document numbers: `Sale::generateInvoiceNo($date)` → `INV-…`; journals `JNL-XXXXXX` / `PAY-XXXXXX` (random).
- Multi-step writes use `DB::beginTransaction()` / `commit` / `rollBack` in controllers (no service layer for most modules).
- Tests run on a separate MySQL database, **`radhikas_test`** (see `phpunit.xml`; `tests/TestCase.php` refuses any database not ending in `_test`). Run them with `D:\wamp\bin\php\php8.5.0\php.exe artisan test`.
