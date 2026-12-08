# Flutter Apps

Both apps live in the repo root. They were separate repos (`tipusultan007/radhikas_admin_app` and `tipusultan007/radhikas_merchant_app`) and were merged in with full history on 2026-12-08. They have the same setup: Flutter (Dart ^3.9.2), **GetX** (`GetMaterialApp`, `Get.to/offAll`, snackbars, `.tr`), `http`, `shared_preferences` for the token, Firebase Messaging. Neither app has a repository/model layer: **screens call `ApiService` directly and work on raw `Map` JSON**.

## Common: `lib/services/api_service.dart`
- `static const baseUrl = 'https://erp.radhikastradeintl.com/api'` (swap to the commented LAN URL `http://192.168.0.101:8000/api` for local testing; emulator → `10.0.2.2`).
- Adds `Authorization: Bearer <token>` from `SharedPreferences('token')`.
- On **401**: clears the token and stored user data, then sends the user back to `LoginScreen` with a "Session Expired" snackbar.
- Admin app adds `put`, `delete`, `patch`, `postMultipart` (Laravel `_method: PUT` spoofing for image uploads).

---

## 1. Admin app — `radhikas_admin_app/`
- Package `com.radhikas.admin.radhikas_admin_app`, version `1.0.0+1`.
- Extra deps: `dropdown_search`, `fl_chart`, `image_picker`, `cached_network_image`, `share_plus`, `url_launcher`, `path_provider`, `badges`.
- Design tokens: `DESIGN.md` ("Verdant Trade Systems", green primary `#006e1c`) → `lib/theme/app_theme.dart`.
- Login → `POST /api/admin/login` (email + password, User + Sanctum). `controllers/auth_controller.dart` holds the session.
- Push: `services/notification_service.dart` subscribes to FCM topic **`admins`**.

### Structure
```
lib/
  main.dart                    # Firebase init, GetMaterialApp → SplashScreen
  controllers/auth_controller.dart
  services/api_service.dart, notification_service.dart
  theme/app_theme.dart
  widgets/app_drawer.dart      # main navigation
  widgets/whatsapp_share_modal.dart  # share invoice/statement via wa.me
  widgets/exit_dialog.dart
  screens/…                    # ~55 screens (below)
```

### Screens → API
| Area | Screens | Endpoints (`/api/admin/…`) |
|---|---|---|
| Dashboard | `dashboard_screen` | `dashboard` |
| Sales | `sales_screen`, `sale_create_screen` (1.4k lines), `sale_details_screen` (1.4k), `sale_edit_screen` | `sales`, `sales/{id}`, `sales/{id}/delivery-status`, `sales/{id}/pdf`, `sales/{id}/payments`, `sale-payments/{id}` |
| Customers | `customers_screen`, `customer_details_screen` (ledger, statement), `customer_form_screen` | `customers…`, `districts` |
| Suppliers | `suppliers_screen`, `supplier_details_screen` (1.7k) | `suppliers…` |
| Products | `products_screen`, `product_details_screen`, `units_screen` | `products` (multipart), `product-variants`, `generate-sku`, `units` |
| Purchases | `purchases_screen`, `purchase_create/edit/details_screen` | `purchases…`, `purchase-form-data` |
| *Imports (legacy)* | `imports_screen`, `import_create/edit/details_screen` | `imports…`, `import-form-data`: **these routes no longer exist on the backend** |
| Repackaging | `repackaging_screen`, `repackaging_create/edit/details_screen` | `repackaging…`, `repackaging-form-data`, `repackaging/stock-check` |
| Stock | `stock_transfers_screen`, `transfer_create/edit/details_screen`, `stock_adjustments_screen`, `adjustment_create/edit_screen`, `warehouses_screen` | `stock-transfers…`, `stock-adjustments…`, `warehouses` |
| Money | `expenses_screen`, `expense_form_screen`, `expense_categories_screen`, `investments_screen`, `settlements_screen`, `journals_screen` | `expenses…`, `expense-categories…`, `investments…`, `settlements…`, `journals` |
| Accounting / reports | `chart_of_accounts_screen`, `cashbook_screen`, `balance_sheet_screen`, `reports_screen`, `reports/*` | `accounting/*`, `reports/*` |
| Other | `notifications_screen` (incl. broadcast), `activity_logs_screen` | `notifications`, `broadcast-notification`, `activity-logs` |

The app **does not check permissions**: every menu item shows for every user, and the backend returns 403 when a user isn't allowed.

---

## 2. Customer app — `radhikas_customer_app/`
- Package `com.radhikas.customer.radhikas_customer_app`, version `1.0.0+1`.
- **Bengali by default** (`locale: bn_BD`), English available; strings in `lib/utils/translations.dart` (~250 keys, GetX `.tr`).
- `flutter_native_splash` for the splash screen.
- Login: `POST /api/customer/login` (**phone** + password; passwords generated with `customer:generate-passwords`).
- Push: on login subscribes to FCM topics `customer_{id}` and `promotions`; unsubscribes on logout. Background handler in `main.dart`.

### Screens → API (`/api/customer/…`)
| Screen | Purpose | Endpoint |
|---|---|---|
| `dashboard_screen` | summary: dues, recent orders | `dues`, `orders` |
| `products_screen` | catalogue + cart → place order | `products`, `POST orders` |
| `orders_screen`, `invoice_screen` | order list and invoice view | `orders`, `orders/{id}` |
| `payments_screen` | payment history | `payments` |
| `ledger_screen` | account statement | `ledger` |
| `monthly_target_screen` | target scheme progress and bonus | `monthly-target` |
| `notifications_screen` | inbox | `notifications`, `notifications/mark-read` |
| `profile_screen` | profile, language, change password | `/user`, `change-password` |

Orders placed in the app (`CustomerApiController@storeOrder`) check the credit limit, create a `Sale` with `source = 'customer'` and status `pending` (or `accepted` for Steadfast), post the sale journal, and notify admins (`NewOrderNotification`). After that they follow the normal sale/delivery flow.

---

## 3. Build & run
```powershell
cd radhikas_admin_app   # or radhikas_customer_app
flutter pub get
flutter run             # pick device
flutter build apk --release
```
- Firebase: `android/app/google-services.json` is present for both apps. iOS needs `GoogleService-Info.plist` (check before an iOS build).
- Before a release build, confirm `ApiService.baseUrl` points to production.
- Release signing config: check `android/app/build.gradle(.kts)` (not documented here).
