# Radhikas Trade International — ERP Documentation

Start here when picking up work on this project.

| Doc | What's in it |
|---|---|
| [README.md](README.md) (this file) | System overview, tech stack, repo layout, local setup, deployment notes |
| [BACKEND.md](BACKEND.md) | Laravel app: modules, data model, business flows (sale, stock, accounting), routes/API, services, commands, permissions |
| [MOBILE-APPS.md](MOBILE-APPS.md) | Flutter **Admin app** and **Customer app**: structure, screens, API usage, push notifications, build |
| [KNOWN-ISSUES.md](KNOWN-ISSUES.md) | Issues, risks and improvement ideas found during analysis (input for the next discussion) |
| [../project-outline.md](../project-outline.md) | Original functional spec (business requirements, written before the build) |

---

## 1. What the system is

A **multi-warehouse import + repackaging + batch-tracking + POS + light-manufacturing ERP** for a trading company (Bangladesh, currency ৳ BDT).

Business in one line: buy raw goods in bulk (imports/local purchases) → store per warehouse in **batches** → **repackage** bulk stock into sellable **variants** (1kg, 500g…) → sell to **customers/dealers** via POS, admin app or the customer app → deliver (own delivery, bus/train, or **Steadfast** courier) → track **dues/advances** and keep a **double-entry ledger**.

Three clients share one Laravel backend + one MySQL database:

```
                ┌───────────────────────────────┐
 Browser ──────▶│  Laravel 13 web (Blade, session│
 (staff)        │  auth, Spatie permissions)     │
                │                                │──▶ MySQL (radhikas)
 Admin app ────▶│  /api/admin/*  (Sanctum, User) │──▶ Firebase FCM (push)
 (Flutter)      │                                │──▶ Steadfast courier API + webhook
 Customer app ─▶│  /api/customer/* (Sanctum,     │──▶ Bulk SMS gateway
 (Flutter)      │   Customer model)              │──▶ Google Gemini (AI assistant)
 WordPress ────▶│  /api/dealers (public)         │
 plugin         └───────────────────────────────┘
```

## 2. Tech stack

| Layer | Tech |
|---|---|
| Backend | PHP **≥ 8.4.1** (composer.lock requires it), Laravel **13**, MySQL |
| Auth | Web: session login/logout only (`AuthenticatedSessionController`; no self-registration or password reset, admins manage users). API: **Sanctum** tokens — `User` for admin app, `Customer` (extends `Authenticatable`) for customer app |
| Authorization | `spatie/laravel-permission` v8 — roles: Admin, Manager, Cashier, Warehouse Staff, Accountant |
| Media | `spatie/laravel-medialibrary` (custom path generator `app/Support/CustomPathGenerator.php`) |
| PDF | `barryvdh/laravel-dompdf` (invoices, customer statements) |
| Push | `kreait/laravel-firebase` → FCM **topics** |
| Frontend | Blade + Vite, admin theme (vertical/horizontal layouts in `resources/views/layouts`) |
| Queue / cache / session | `database` drivers |
| Mobile | Flutter (Dart SDK ^3.9.2), **GetX** for state/navigation, `http`, `shared_preferences`, Firebase Messaging |

## 3. Repository layout

```
app/
  Console/Commands/     # import:old-*, dues:send-reminders, steadfast:sync, recalcs
  Http/Controllers/     # web (Blade) controllers, one per module
  Http/Controllers/Api/ # AdminApiController (huge), CustomerApiController, Auth, Dealer, Webhook, Accounting, Unit
  Models/               # 39 Eloquent models (most use $guarded)
  Notifications/        # Admin/Customer alert + NewOrder (DB + FCM)
  Observers/            # InventoryTransactionObserver → keeps stock caches in sync
  Services/             # Steadfast, Sms, Gemini (AI), Backup, StockReconciliation, CustomerTarget, CustomerDueAudit
  Traits/LogsActivity   # writes activity_logs on model events
database/migrations     # 90+ migrations (dated 2026_*)
database/seeders        # Roles/permissions, Chart of accounts, Units, Districts, test data
resources/views/        # one folder per module (sales, pos, customers, accounting, reports, …)
routes/web.php          # staff web UI (permission-guarded groups)
routes/api.php          # /api/admin/*, /api/customer/*, public dealer + webhook
routes/console.php      # scheduler
radhikas_admin_app/     # Flutter staff app
radhikas_customer_app/  # Flutter customer/dealer app (Bengali default)
wordpress-plugin/       # "radhikas-dealers-widget" — shows dealers list from /api/dealers
storage/certs/          # (untracked) certificates — do not commit
.kilo/worktrees/        # leftovers from another AI tool; not part of the app
```

## 4. Local setup (Windows / WAMP)

1. **PHP 8.4+ is required.** The `php` on PATH is currently 8.3.28, so `php artisan …` fails with a composer platform-check error. WAMP already has PHP 8.5 at `D:\wamp\bin\php\php8.5.0\php.exe`: put that folder first on PATH, or call it directly (`D:\wamp\bin\php\php8.5.0\php.exe artisan …`).
2. Steps:
   ```powershell
   composer install
   copy .env.example .env   # then fill DB_*, keys
   php artisan key:generate
   php artisan migrate --seed
   npm install
   npm run build            # or: composer run dev  (serve + queue + logs + vite)
   ```
3. Environment keys you need (see `config/services.php`):
   - `DB_*` — MySQL database `radhikas` (`OLD_DB_DATABASE` is used by the `import:old-*` commands for the legacy system)
   - `FIREBASE_CREDENTIALS=config/<service-account>.json` (git-ignored via `config/*.json`)
   - `STEADFAST_API_KEY`, `STEADFAST_SECRET_KEY`, `STEADFAST_WEBHOOK_TOKEN`, optional `STEADFAST_BASE_URL`
   - `BULK_SMS_API_URL`, `BULK_SMS_API_KEY`, `BULK_SMS_SENDER_ID`
   - `GEMINI_API_KEY`, `GEMINI_MODEL` (can also be saved from the UI into the `settings` table)
4. Scheduler (`routes/console.php`) — run `php artisan schedule:work` locally, cron `schedule:run` in production:
   - `dues:send-reminders` daily 09:00
   - `steadfast:sync` every 30 minutes
5. Queue: `php artisan queue:work` (notifications may be queued).

## 5. Production

- API base used by both apps: `https://erp.radhikastradeintl.com/api` (hard-coded in each app's `lib/services/api_service.dart`; a commented LAN URL `http://192.168.0.101:8000/api` is for local testing).
- Steadfast webhook: `POST /api/webhooks/steadfast` (token-checked against `STEADFAST_WEBHOOK_TOKEN`).
- Public customer statement links: `GET /customer-statement/{customer}/pdf` and short URL `GET /s/{token}` (`statement_tokens` table, with expiry and access count).
- Database backups: Settings → Backups (`BackupController` / `DatabaseBackupService`), stored on the server and downloadable/restorable from the UI.

## 6. Git

One repository holds the backend and both Flutter apps. On 2026-12-08 the app repos were merged in with their full history (merge commits `55af61d` and `29b681e`). Each app's own `.gitignore` still applies inside its folder: `local.properties`, the customer app's `google-services.json`, `build/` and `.dart_tool/` stay local-only.
