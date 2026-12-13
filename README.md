# TaskFlow Shop: responsive catalogue

Task 1 of the TaskFlow shopping app: a product catalogue that reflows from
2 columns on a phone to 4-5 columns on a tablet, with a search field, a
wrapping category filter, and a product detail view. All products are
generated sample data.

## Screenshots
Phone (360 dp wide, 2 columns):

![Catalogue on a phone](docs/screenshots/phone.png)

Tablet (800 dp wide, 4 columns):

![Catalogue on a tablet](docs/screenshots/tablet.png)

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

## Structure
```
lib/
├── main.dart
├── models/product.dart
├── data/product_repository.dart      loads the JSON asset
├── utils/responsive.dart             columnsForWidth()
├── screens/                          catalogue_screen, product_detail_screen
└── widgets/                          product_card, product_image, stock_badge, filter_bar
tool/generate_products.py             sample data generator
assets/data/products.json             generated sample data
test/widget_test.dart                 breakpoint and sample data tests
```

## Tests
```bash
flutter test
```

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

The same cases are covered by `test/order_flow_test.dart`.

### Try it
1. Place an order online: the badge shows "Pending sync" for a moment, then "Synced".
2. Turn on airplane mode, place another order: banner on the history screen, order marked "Pending sync".
3. Close the app, keep airplane mode on, reopen it: the order is still in the history.
4. Turn airplane mode off: the order changes to "Synced" on its own.

### Trade-offs
- `connectivity_plus` says a network is connected, not that the internet works. A failed sync simply leaves the order pending.
- If the Hive file is corrupted at start-up it is deleted and recreated so the app can run; that would lose saved orders.
- There is no retry back-off; a pending order is retried on each trigger.

## Tests (Task 4)
```bash
flutter test                       # unit + widget tests (no device needed)
flutter test integration_test      # full flow; needs a connected device or emulator
```
For the integration test add `-d <device id>` if more than one device is connected
(`flutter devices` lists them). It does not run in a web browser because it uses Hive files.

| File | What it checks |
|---|---|
| `test/catalogue_grid_test.dart` | grid shows 2 columns at 360 dp, 4 at 800 dp, 5 at 1100 dp; no overflow, also with 1.6x text; search and category filter |
| `test/cart_quantity_test.dart` | plus and minus change the quantity and the totals instantly; remove; plus is disabled at the stock limit |
| `test/checkout_validation_test.dart` | empty cart disables "Place order" and shows a hint; an invalid address shows field errors and places nothing |
| `test/totals_provider_test.dart` | subtotal, tax and shipping for sample carts, including the $50.00 boundary |
| `test/order_flow_test.dart` | order saved locally, bad-input guards, sync queue |
| `integration_test/order_flow_test.dart` | catalogue, detail, cart (quantity 2), checkout, confirmed order, history with a pending badge and offline banner |

Tests use fakes from `test/support/fakes.dart`: a fake product list instead of the
JSON asset, a fake network status, and product addresses that never resolve, so
nothing touches the internet.

### A real bug caught by a test
`dart tool/regression_demo.dart` breaks the tax rounding on purpose, records the
failing test run, restores the code, records the passing run, and writes both
logs into this section. Run it once and commit the result.

<!-- regression:start -->
Not captured yet. Run `dart tool/regression_demo.dart` from the project root; it
replaces this text with the real failing and passing output.
<!-- regression:end -->

## What comes next
Task 5 adds the signed release build, measured startup time and the handover package.
