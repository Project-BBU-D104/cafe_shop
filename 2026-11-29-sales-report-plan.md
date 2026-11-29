# Live Sales Report Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a presenter record a payment, reopen Today’s Sales Report, and show the change in sales, paid orders, units sold, and the newest receipt.

**Architecture:** Laravel reads the same paid-order summaries and item snapshots that checkout writes. Flutter fetches one report when the existing Sales Report screen opens or its filter changes. The API owns currency, shop-local time, grouping and totals.

**Tech Stack:** Laravel 13, PHP 8.3, BCMath, Sanctum, Flutter, GetX, intl, PHPUnit and flutter_test.

**Spec:** The demo requirements from the conversation are recorded below. See [project roles](md_docs/FLUTTER_ARCHITECTURE.md) and [v1 API conventions](md_docs/API_V1.md).

## Global Constraints

- Show Today by default and allow an inclusive custom date range. Use the authenticated shop’s timezone, currency and data.
- Show total sales after discounts, paid order count, average order value, ranked variants and a newest-first sales list. Keep the first version chart-free.
- Use the final amount charged, including checkout tax, for total sales and receipt amounts. Label the best-seller amount **Item subtotal** because item snapshots contain the price before order-level discounts and tax.
- Treat shop-wide sales as management data, following the project role guide. Owners, admins and managers may view the report. A manager can perform the entire demo using one login.
- Use the existing schema, payment workflow, report route, HTTP client and English/Khmer localization. For each review checkpoint, commit only after explicit user approval per repository guidance.

## Review Focus

1. An order opened yesterday and paid at local midnight belongs to the new day. The next midnight is outside the range.
2. Multiple items, discounts, tax and a fully discounted order must preserve the receipt total and count each paid order once.
3. Another shop’s sales, unauthorized roles, unpaid orders and cancelled orders must stay out of every section.
4. Renamed or deleted menu variants must keep the names and prices recorded on old receipts.
5. An empty day, a failed fetch or a late response from an earlier filter must never display misleading totals.

---

## Task 1 — Serve the shop’s paid sales and best sellers

**Files:** Create `laravel_api/app/Http/Controllers/Api/V1/SalesReportController.php`, `laravel_api/app/Http/Requests/SalesReportRequest.php` and `laravel_api/tests/Feature/Api/V1/SalesReportApiTest.php`. Modify `laravel_api/routes/api.php` and `md_docs/API_V1.md`. Use `OrderService::pay` and `OrdersApiTest` as checkout and fixture references.

**Interface:** `GET /api/v1/reports/sales` accepts either no dates (Today) or both `from` and `to` as shop-local `YYYY-MM-DD`. Return HTTP 200 with this shape. Money is a two-decimal string. Payment timestamps include the shop’s UTC offset.

```json
{"data":{"from":"2026-11-29","to":"2026-11-29","currency":"USD",
  "summary":{"total_sales":"2.50","paid_order_count":1,"average_order_value":"2.50"},
  "best_sellers":[{"product_name":"Latte","variant_name":"Hot","quantity":1,"item_subtotal":"2.50"}],
  "sales":[{"order_number":"BB-EXAMPLE","paid_at":"2026-11-29T09:00:00+07:00","payment_method":"cash","amount_paid":"2.50"}]}}
```

- [ ] Write `test_report_reconciles_with_checkout`. Pay for two $2.50 hot lattes and one $1.00 tea on one order with a $1.00 discount and 10% tax. Add one fully discounted $1.00 tea order. Assert the newest sale is the second order and the original receipt shows cash and $5.50. Check both product rows and summary:

  ```php
  $response->assertJsonPath('data.summary.total_sales', '5.50')
      ->assertJsonPath('data.summary.paid_order_count', 2)
      ->assertJsonPath('data.summary.average_order_value', '2.75')
      ->assertJsonPath('data.best_sellers.0.product_name', 'Latte')
      ->assertJsonPath('data.best_sellers.0.quantity', 2)
      ->assertJsonPath('data.best_sellers.0.item_subtotal', '5.00')
      ->assertJsonPath('data.best_sellers.1.item_subtotal', '2.00');
  ```

- [ ] Write `test_report_uses_shop_payment_day`. Freeze Today in Asia/Phnom_Penh on Nov 29, 2026. Create orders earlier and set payment instants at Nov 28 16:59:59, Nov 28 17:00:00, Nov 29 16:59:59 and Nov 29 17:00:00 UTC. Assert Today includes only the middle two, latest first. An explicit Nov 28–29 range includes the first three. Assert missing partner, impossible date and reversed range each return 422.
- [ ] Write `test_report_is_scoped_and_role_gated`. Assert guest 401, cashier 403 and owner/admin/manager 200. Seed only foreign paid, local unpaid and local cancelled sales in range. Assert `summary == {total_sales: "0.00", paid_order_count: 0, average_order_value: "0.00"}` and both lists are empty.
- [ ] Write `test_best_sellers_use_item_snapshots`. Pay for two differently named variants, rename one and delete the other. Assert both original names, quantities and subtotals survive. Include a tie to verify alphabetical product then variant ordering.
- [ ] From `laravel_api/`, run `php artisan test --compact --filter=SalesReportApiTest`. Expect failures on the missing report route.
- [ ] Register the route under the existing management middleware. Implement `SalesReportRequest::rules(): array` and `SalesReportController::__invoke(SalesReportRequest $request): JsonResponse`. Convert local start and the day after local end to UTC. Read the shop’s paid, non-cancelled orders in that half-open interval, newest `paid_at` then highest order ID first. Eager-load their items. The order summary is updated in the same transaction as its full payment. Aggregate each order once and items separately by the pair of snapshot names. Sum exact decimals and round the nonnegative average half-up to cents. Sort sellers by quantity descending, then the two names ascending. Return all matching sales for this demo-sized shop.
- [ ] Move the sales endpoint into the implemented section of `md_docs/API_V1.md`. Document access, filters, money definitions and the example above. The separate best-sellers endpoint in the roadmap is outside this demo.
- [ ] Run `vendor/bin/pint --dirty --format agent` and `php artisan test --compact` from `laravel_api/`. Expect the report and existing checkout tests to pass. Review checkpoint: `feat: report paid sales by shop and payment date`.

## Task 2 — Replace sample invoices with the live report

**Files:** Modify `frontend/lib/screen/report/sale_report/sales_report_screen.dart`, `frontend/lib/localization/en_us.dart` and `frontend/lib/localization/km_kh.dart`. Create `frontend/lib/services/main_service/sales_report_service.dart` and `frontend/test/sales_report_screen_test.dart`. Keep the existing `AppRoutes.saleReport` entry and Report tab navigation.

**Interfaces:** `SalesReportService.fetch({String? from, String? to}) → Future<Map<String, dynamic>>` calls the Task 1 endpoint through `ApiService.get` and returns the inner `data` map. Allow `SalesReportScreen({super.key, SalesReportService? service})` for widget tests. The screen owns the selected range and current request.

- [ ] Write widget tests with a fake service that records date arguments. In `today shows a checkout and reopening fetches again`, return the example above, pop the screen, record a second sale in the fake and reopen. Assert the first call omitted dates, the second fetched again, and the new receipt, count and quantity are visible. Run at phone width and check `expect(tester.takeException(), isNull)`.
- [ ] In `custom dates and Today select the correct response`, pick Nov 27–29 and assert `expect(fake.calls.last, ('2026-11-27', '2026-11-29'))`. Switch to Today before the custom request finishes. Complete Today, then the older request. Assert `expect(find.text('BB-OLD'), findsNothing)`. Cancelling the picker leaves the filter and call count unchanged.
- [ ] In `empty and failed reports have distinct states`, return empty arrays and zero totals, then fail on refresh. Assert the empty message appears only after success. Tap Retry and assert the returned receipt appears. In `cashier sees a management access message`, set the stored user role to cashier and assert `expect(fake.calls, isEmpty)`.
- [ ] From `frontend/`, run `flutter test --no-pub test/sales_report_screen_test.dart`. Expect the missing service or screen injection point to fail first.
- [ ] Implement `SalesReportService.fetch` with `reports/sales` and encoded date query parameters for custom ranges. Replace the screen’s hard-coded invoices, fixed October dates, chart and sample-data controls. Keep the app bar. Show Today, custom date range, refresh/retry, the three summary values, ranked best sellers and newest-first sales. Use the returned currency code and the timestamp’s supplied shop-local wall time even if the device is elsewhere. Translate new visible strings in both locales. Read the current role using the existing staff screen pattern. For other roles show the access message before fetching.
- [ ] Fetch on each new screen entry. Use the selected request’s future with `FutureBuilder` or an equivalent request identity check. Show loading while a new range is pending. Support both desktop refresh and the project’s pull-to-refresh interaction on short or empty lists.
- [ ] Run `flutter test --no-pub` and `flutter build web --no-pub` from `frontend/`. Expect all tests to pass and the Chrome build to succeed.
- [ ] Rehearse in Chrome against a demo database. As manager, note Today’s total, paid count and one variant’s quantity. Order and pay for one more of that variant. Reopen the report and verify the total increased by the actual receipt amount, count and quantity each increased by one, and the newest row matches the receipt number and method. Review checkpoint: `feat: show live sales in the Flutter report`.
