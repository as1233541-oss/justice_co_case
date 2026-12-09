// Derived state: subtotal, tax and shipping are recomputed from the cart
// whenever it changes. Nothing here is stored or set by hand.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_totals.dart';
import 'cart_provider.dart';

final totalsProvider = Provider<CartTotals>(
  (ref) => CartTotals.fromItems(ref.watch(cartProvider)),
);
