# TaskFlow Shop

A Flutter shopping app for TaskFlow Software: a responsive product catalogue, a
Riverpod cart and checkout, offline order history with a sync queue, and a test
suite. All products and orders are generated sample data; no payment is taken.

## Test evidence (read this first)

### 1. A deliberately broken totals calculation: test fails, then passes
**The bug.** In `lib/models/cart_totals.dart` the `+ 50` that rounds the tax to the
nearest cent is removed, so the tax is cut off instead of rounded:

```diff
-    final tax = (subtotal * PricingRules.taxPercent + 50) ~/ 100;
+    final tax = (subtotal * PricingRules.taxPercent) ~/ 100;
```

**What the bug changes** (worked out by hand from the test data, not a log):

| Test in `test/totals_provider_test.dart` | Correct code | With the bug |
|---|---|---|
| sample cart below $50: tax in cents | 400 | 399 |
| sample cart below $50: total in cents | 5996 | 5995 |
| sample cart above $50: tax in cents | 480 | 479 |
| sample cart above $50: total in cents | 6476 | 6475 |

**Real test output** (written here by `dart tool/regression_demo.dart`):

<!-- regression:start -->
Not captured yet. Run `dart tool/regression_demo.dart` from the project root; it
replaces this text with the real failing and passing output.
<!-- regression:end -->

### 2. Integration test: catalogue to confirmed order
The integration test is **`integration_test/catalogue_to_order_test.dart`** (not in
`test/`). It runs the real app screens and real Hive storage on a device or
emulator, in this order: catalogue, product detail, add to cart, cart (quantity 2,
total $49.19), checkout form, place order, confirmation, order history with a
"Pending sync" badge and an offline banner. Only the product list and the network
status are faked.

**Real run result** (written here by `dart tool/run_integration_test.dart <device id>`):

<!-- integration:start -->
Not recorded yet. Run `dart tool/run_integration_test.dart <device id>` (see
`flutter devices`); it replaces this text with the real result.
<!-- integration:end -->

## How to run
Requirements: Flutter 3.22 or newer.

```bash
flutter create .          # once: generates android/ and ios/
flutter pub get
flutter run
```
Product images load from the internet (picsum.photos). Without a connection a
placeholder icon is shown instead. Android release builds need the INTERNET
permission: run `dart tool/add_internet_permission.dart` once after `flutter create .`.

## Tests
```bash
flutter test                                                              # unit + widget tests, no device needed
flutter test integration_test/catalogue_to_order_test.dart -d <device id>  # full flow on a device or emulator
```
The integration test does not run in a web browser because it uses Hive files.

| File | Kind | What it checks |
|---|---|---|
| `test/catalogue_grid_test.dart` | widget | grid shows 2 columns at 360 dp, 4 at 800 dp, 5 at 1100 dp; no overflow, also with 1.6x text; search and category filter |
| `test/cart_quantity_test.dart` | widget | plus and minus change the quantity and the totals instantly; remove; plus is disabled at the stock limit |
| `test/checkout_validation_test.dart` | widget | empty cart disables "Place order" and shows a hint; an invalid address shows field errors and places nothing |
| `test/totals_provider_test.dart` | unit | subtotal, tax and shipping for sample carts, including the $50.00 boundary |
| `test/cart_provider_test.dart`, `test/checkout_form_provider_test.dart` | unit | cart rules (stock cap, removal) and form validation |
| `test/order_placement_test.dart` | unit (providers + fakes) | order saved locally, empty cart / invalid address / double submit guards, sync queue |
| `test/widget_test.dart` | unit | column breakpoints and the generated sample data |
| `integration_test/catalogue_to_order_test.dart` | **integration** | the full catalogue-to-order flow described above |

Tests use fakes from `test/support/fakes.dart`: a fake product list instead of the
JSON asset, a fake network status, and product addresses that never resolve, so
nothing touches the internet.

## Screenshots
Phone (360 dp wide, 2 columns):

![Catalogue on a phone](docs/screenshots/phone.png)

Tablet (800 dp wide, 4 columns):

![Catalogue on a tablet](docs/screenshots/tablet.png)

## Sample data generator
`assets/data/products.json` (48 products: id, name, category, price, stock,
image) is created by a script and committed together with it:

```bash
python3 tool/generate_products.py
```
The random seed is fixed, so rerunning gives the same file. To change the
catalogue, edit `CATALOGUE` or `SEED` in the script and run it again.

## How the layout works
| Available width | Columns | Typical device |
|---|---|---|
| under 600 dp | 2 | phone |
| 600 to 899 dp | 4 | tablet, portrait |
| 900 dp and up | 5 | tablet, landscape |

- `LayoutBuilder` gives the width the grid really has; `columnsForWidth()` in `lib/utils/responsive.dart` turns it into a column count.
- `MediaQuery` gives the screen width (page padding 12 or 20 dp) and the user's text scale.
- The grid is a `GridView.builder`, so only visible cards are built.
- **No overflow by design:** the grid gives every card an exact height (`mainAxisExtent`): a 4:3 image plus a text area that grows with the text scale (capped at 1.6x). Names are limited to 2 lines with an ellipsis.
- The category chips sit in a `Wrap`, so they flow onto more lines instead of overflowing.
- `ProductCard`, `StockBadge`, `FilterBar` and `Product` have `const` constructors.

## Cart and checkout (Task 2)
Cart, totals and checkout form state live in Riverpod providers; the screens
only read them (no `setState` for this state).

| Provider | What it does |
|---|---|
| `cartProvider` | line items, add / change quantity / remove (stock cap) |
| `totalsProvider` | derived: subtotal, tax (8%), shipping ($5.99, free from $50) |
| `cartCountProvider` | derived: units in the cart (badge) |
| `checkoutFormProvider` | address and payment-method fields, validation |
| `lastOrderProvider` | simulated order confirmation (no payment is taken) |

Flow: product detail, "Add to cart", cart icon (badge), cart screen (quantity
buttons update the totals instantly), checkout form (values are kept when you go
back), "Place order", confirmation. Money is handled in integer cents.

The reasoning is in [docs/adr/0001-riverpod-for-cart-and-checkout-state.md](docs/adr/0001-riverpod-for-cart-and-checkout-state.md).

Tests (`flutter test`): `totals_provider_test.dart` proves subtotal, tax and
shipping for sample carts; `cart_provider_test.dart` and
`checkout_form_provider_test.dart` cover the cart rules and the form.

## Offline order history and sync queue (Task 3)
When an order is confirmed it is saved on the device in a Hive box (`orders`)
with `synced = false`. That list is the sync queue and the order history.

- **History works offline.** Screens read the saved orders, never the network. Restart the app with airplane mode on and the orders are still there.
- **Offline banner.** `connectivity_plus` feeds `isOnlineProvider`; when it is false the order history shows an amber "You are offline" banner.
- **Pending badge.** Every unsynced order shows an orange "Pending sync" pill; synced ones show a green "Synced" pill. The history icon on the catalogue shows how many orders are pending.
- **Sync routine** (`lib/providers/sync_provider.dart`). It sends each pending order, oldest first, to the fake endpoint and marks it synced only when the endpoint accepts it. It runs when an order is placed, when the device comes back online, at app start, and when you tap "Sync now".
- **Fake endpoint** (`lib/data/order_sync_api.dart`). `FakeOrderSyncApi` runs inside the app (about 0.6 s delay) and records the order IDs it accepts, so no server is needed. It rejects empty or zero-value orders. The server icon in the history app bar makes it "go down", so you can see the pending badge while online. To use a real server, implement `OrderSyncApi` with an HTTP POST and return it from `orderSyncApiProvider`.

### Error cases handled
| Case | What happens |
|---|---|
| Empty cart | The "Place order" button is disabled and a red hint explains why. If the order is attempted anyway, `placeOrder()` returns `emptyCart` and nothing is saved. |
| Invalid address | Name (2+ characters), street, city and postal code (3+ characters) are validated. Errors appear under the fields, a snackbar says "Please fix the highlighted address fields", the cart is kept and nothing is saved. |
| Duplicate submit | The button shows a spinner and is disabled while saving, and `placeOrder()` itself refuses a second call (`alreadyPlacing`) until the first finishes. After success the cart is empty, so a later repeat is an empty-cart error. Only one order is ever saved. |
| Local save fails | A snackbar says the order could not be saved; the cart and form are untouched so the customer can try again. |
| No network | The order is saved and queued; a banner and badge show it; it syncs when the connection returns. |
| Server down or rejects | The order stays pending; "Sync now" reports how many failed; it is retried on the next sync. |

The same cases are covered by `test/order_placement_test.dart`.

### Try it
1. Place an order online: the badge shows "Pending sync" for a moment, then "Synced".
2. Turn on airplane mode, place another order: banner on the history screen, order marked "Pending sync".
3. Close the app, keep airplane mode on, reopen it: the order is still in the history.
4. Turn airplane mode off: the order changes to "Synced" on its own.

### Trade-offs
- `connectivity_plus` says a network is connected, not that the internet works. A failed sync simply leaves the order pending.
- If the Hive file is corrupted at start-up it is deleted and recreated so the app can run; that would lose saved orders.
- There is no retry back-off; a pending order is retried on each trigger.

## Structure
```
lib/
├── main.dart                  app entry, Hive init, ProviderScope
├── models/                    product, cart item, totals, checkout form, order
├── data/                      product_repository (JSON asset), order_sync_api (fake endpoint)
├── providers/                 cart, totals, checkout form, order, order history, sync, network
├── repositories/              order_repository (Hive)
├── screens/                   catalogue, product detail, cart, checkout, confirmation, order history
├── utils/                     responsive columns, money, date format
└── widgets/                   product card, cart tile, totals summary, badges, banners
test/                          unit and widget tests (+ support/fakes.dart)
integration_test/              catalogue_to_order_test.dart
tool/                          generate_products.py, regression_demo.dart,
                               run_integration_test.dart, add_internet_permission.dart
docs/adr/                      architecture decision record (Riverpod)
docs/regression/, docs/integration/   saved test logs
assets/data/products.json      generated sample data
```

## What comes next
Task 5 adds the signed release build, measured startup time and the handover package.
