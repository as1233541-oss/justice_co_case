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

## What comes next
Task 2 adds the Riverpod cart and checkout.
