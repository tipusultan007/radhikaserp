# Known Issues, Risks & Improvement Ideas

Found while reading the code (2026-12-08). Nothing here has been fixed yet. Severity: 🔴 high · 🟠 medium · 🟢 low.

## A. Security

| # | Sev | Issue | Where |
|---|---|---|---|
| A1 | ✅ fixed 2026-12-08 | `GeminiService::TOOL_PERMISSIONS` maps each tool to the permissions it needs. The model only sees allowed tools, every call is checked again before it runs, saving the key needs `manage users`, and chat is limited to 30 requests/min. Original issue: **AI assistant had no permission checks.** `/ai/*` routes only need `auth`, and `GeminiService` runs write tools (create sale, expense, purchase, salary payment, balance transfer, backup) and lets the user save the API key, all without checking the user's Spatie permissions. A Cashier could pay salaries through the chat. | `routes/web.php` (`ai` group), `Services/GeminiService.php`, `AiChatController@saveApiKey` |
| A2 | 🔴 | **FCM topic `customer_{id}` can be guessed.** FCM topics are subscribed on the client, so anyone holding the app can subscribe to another customer's topic and receive their due/order pushes. Use per-device tokens (store an `fcm_token` per customer) for personal messages; keep topics for broadcasts only. | `CustomerAlertNotification`, customer app `auth_controller.dart` |
| A3 | ✅ fixed 2026-12-08 | `api-login` rate limiter (5/min per account+IP, 20/min per IP); tokens expire after 90 days (`SANCTUM_EXPIRATION`); `sanctum:prune-expired` runs daily. Original issue: no `throttle` on `POST /api/admin/login` and `/api/customer/login` (brute force). Sanctum tokens never expire (`expiration => null`). | `routes/api.php`, `config/sanctum.php` |
| A4 | ✅ fixed 2026-12-08 | New `manage backups` permission (migration grants it to Admin and any role with `manage users`). Restore needs the user's password, takes a `pre_restore_*` safety backup first, only reads files inside the backup folder (it used to accept any server path), and is limited to 5 requests/min. Original issue: DB restore/upload was guarded only by `manage users`. Consider a separate `manage backups` permission, password re-confirmation, and an automatic backup before each restore. | `routes/web.php`, `BackupController@restore` |
| A5 | 🟢 | Public statement PDF (`customer-statement/{customer}/pdf`) is protected by `hasValidSignature()` and the short URL by a token with an expiry: OK. Just keep link lifetimes short. | `CustomerController@publicStatementPdf` |
| A6 | 🟢 | `APP_DEBUG=true` in `.env`: make sure production has `false`. | `.env` |
| A7 | 🟠 | **Public self-registration is open.** `GET/POST /register` (guest) creates a user and logs them in. The user has no role, so permission middleware blocks most pages, but anyone can create accounts. Remove the routes or restrict them to admins. | `routes/auth.php`, `RegisteredUserController` |
| A8 | 🟢 | Password reset, email verification and confirm-password routes exist, but their views (`auth.forgot-password`, `auth.reset-password`, `auth.verify-email`, `auth.confirm-password`) do not, so those URLs return a 500. Add the views or drop the routes. | `routes/auth.php` |

## B. Data integrity / accounting

| # | Sev | Issue |
|---|---|---|
| B1 | ✅ fixed 2026-12-08 | All sale logic now lives in `App\Services\SaleService` (web, admin API, customer API, AI, Steadfast webhook and sync). Bugs fixed on the way: **web edit posted revenue and advance twice** (79 unbalanced journals and ৳40.8 lakh of extra revenue in the local data; repair with `sales:repair-journals`); edit/delete didn't return quantities to batches; admin app edit/delete/un-dispatch skipped the stock-cache update (stock taken twice on edit); edit turned wallet and later bank payments into one cash payment; overpayment journals didn't balance; **the customer app trusted prices sent by the phone**; AI sales used a different accounting layout; promotional sales counted as customer due in the recalculation; `customers:recalculate-balances` used its own outdated formula. |
| B2 | 🔴 | `Customer::recalculateBalances()` **parses `journals.notes`** (`INV-…`, `Payment for POS Sale …`, `'Opening Balance'`) to decide what to count. Editing a note or changing the wording breaks balances. Link journals with proper columns (`sale_id` / `customer_id` / `kind`) instead. |
| B3 | 🟠 partly fixed | Sales now refresh balances from the ledger after every change; payments and settlements still adjust them by hand. Original issue: `total_due` / `wallet_balance` are stored caches updated by hand in each flow, which is why `CustomerDueAuditService` was needed. Long-term: compute from the ledger (AR + Customer Advance per customer), or update them only through one service. |
| B4 | 🟠 | **System accounts are looked up by name** with `firstOrCreate(['name'=>…])`. Renaming an account in the UI silently creates a duplicate. The seeder creates `Inventory`, but the code uses `Inventory (Raw)` / `Inventory (Finished)`. Add a `code`/`system_key` column to `chart_of_accounts`. |
| B5 | 🟠 | **Negative stock / zero-cost COGS**: when batches run out, `consumeStockForSale` lets the latest batch go negative with `cost_per_unit 0` (or creates one), which understates COGS. Decide on a policy (block the sale, or use last known cost). |
| B6 | 🟠 | Steadfast `dispatchSale()` (an external HTTP call) runs **inside the DB transaction** in `SaleController@store`. A slow courier API holds row locks; a rollback after a successful courier call leaves an orphan consignment. Dispatch after commit, through a queued job. |
| B7 | 🟢 | Journal numbers use `Str::random(6)`: not sequential, and collisions are possible. Use a sequence per prefix and year. |
| B8 | 🟢 | `created_by => auth()->id() ?? 1` everywhere: actions without a user are silently credited to user #1. |

## C. Backend code quality

| # | Sev | Issue |
|---|---|---|
| C1 | 🟠 | `Api/AdminApiController.php` is **4,700 lines / ~100 methods**; `GeminiService` is 2,200 lines; `SaleController` 1,500. Split them per module (`Api/Admin/SaleController`, …) and move logic into services. |
| C2 | 🟠 | Validation is inline in controllers; `app/Http/Requests` is barely used. Share FormRequests between web and API. |
| C3 | ✅ fixed 2026-12-08 | The duplicated expense-categories and expenses block in `routes/api.php` was removed. |
| C4 | ✅ fixed 2026-12-08 | Theme demo views (`apps/`, `charts/`, `email/`, `error/`, `extended/`, `forms/`, `icons/`, `layouts-eg/`, `maps/`, `pages/`, `tables/`, `task/`, `ui/`, unused layouts and auth variants) and the catch-all `{any}` routes that rendered any view by URL were removed. `.kilo/` and `radhikas-erp.zip` are gitignored local files, not in the repo. |
| C5 | ✅ fixed 2026-12-08 | Steadfast `createOrder` default URL no longer has a leading space; it is trimmed the same way as in the status sync. |
| C6 | 🟠 started | 19 feature tests now cover sales (the service, web, and both APIs) on a separate `radhikas_test` MySQL database. Still missing: payments, settlements, purchases, repackaging. Original issue: **almost no tests** (only one feature test). Add feature tests for sale create/edit/delete, payment, and recalculation first: they protect the money. |
| C7 | 🟢 | Most models use `$guarded = []`-style mass assignment; review for API endpoints that pass `$request->all()`. |
| C8 | 🟢 | CLI PHP is 8.3 but the lock file needs ≥ 8.4.1, so `artisan` fails locally until PATH is fixed. |

## D. Admin app (Flutter)

| # | Sev | Issue |
|---|---|---|
| D1 | 🟠 | **Dead "Imports" screens** (`imports_screen`, `import_create/edit/details_screen`) call `/admin/imports*`, which no longer exist (renamed to purchases). Remove them. |
| D2 | 🟠 | **No permission awareness**: the drawer and buttons show everything, and users hit 403s. Return the user's permissions at login and hide what they can't use. |
| D3 | 🟠 | No model/repository layer: screens parse raw JSON maps, and several are 1,000–1,700 lines. Introduce models plus per-module GetX controllers/services. |
| D4 | 🟢 | `baseUrl` is hard-coded; switching to a LAN URL means editing code. Use `--dart-define` flavours (dev/prod). |
| D5 | 🟢 | No HTTP timeout or offline handling in `ApiService`; errors are mostly shown as raw messages. Both login screens show "Invalid credentials" for any non-200 response, including the new 429 "too many attempts" (show the server `message` instead). |

## E. Customer app (Flutter)

| # | Sev | Issue |
|---|---|---|
| E1 | 🔴 | See A2 (topic privacy). |
| E2 | 🟢 | Same `baseUrl`, timeout and model-layer points as D3–D5. |
| E3 | 🟢 | Possible features: order cancellation before dispatch, Steadfast tracking link on orders, payment submission (bKash/Nagad reference upload), statement PDF download, reorder. |

## F. Ops

- Commit the large uncommitted change set (including both Flutter apps, which are untracked) before new work.
- Make sure the production cron runs `schedule:run` and a queue worker is running; otherwise due reminders and Steadfast sync stop silently.
- Keep off-server copies of database backups (the backup service stores them on the same server).

## Suggested order

1. A1, A2, A3 (security quick wins)
2. ~~B1 + C6: extract `SaleService` with tests~~ done. Next: run `sales:repair-journals` on production (backup first), then move payments/settlements onto the same pattern
3. B2 / B4: proper journal links and system-account keys
4. D1, D2, then app refactors and new features
