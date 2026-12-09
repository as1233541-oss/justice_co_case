# ADR 0001: Riverpod for cart, totals and checkout state

Status: Accepted (2026-12-08)

## Context
The cart is used by five screens: the catalogue (badge), product detail
(add to cart), cart, checkout and order confirmation. The totals (subtotal, tax,
shipping) depend on the cart, and the checkout form must keep what the user typed
when they go back to the cart and return. Business rules (stock limit, free
shipping from $50) must be testable without building any widgets.

## Decision
Use **flutter_riverpod 2.6**. State lives in providers, screens only read them:

| Provider | Type | Holds |
|---|---|---|
| `cartProvider` | `NotifierProvider<CartNotifier, List<CartItem>>` | line items, add / quantity / remove rules |
| `totalsProvider` | `Provider<CartTotals>` (derived) | subtotal, tax, shipping, total |
| `cartCountProvider` | `Provider<int>` (derived) | units in the cart, for the badge |
| `checkoutFormProvider` | `NotifierProvider<..., CheckoutFormState>` | address, payment method, validation |
| `lastOrderProvider` | `NotifierProvider<..., OrderConfirmation?>` | the simulated order result |

Money is stored as integer cents, so totals never suffer floating point errors.

## Why Riverpod
- **Derived state is automatic.** `totalsProvider` watches `cartProvider`, so changing a quantity updates the totals instantly with no manual wiring.
- **State outlives screens.** The checkout form values stay in the provider when the screen is popped, which `setState` cannot do.
- **Testable without widgets.** A `ProviderContainer` runs the real cart and totals logic in plain unit tests; no `BuildContext` needed.
- **Compile-time safe.** Providers are ordinary variables; a missing provider is a compile error, not a runtime exception.

## What it costs
- One more dependency and new concepts for the team (`ref.watch` vs `ref.read`, `ConsumerWidget`).
- More files and indirection than `setState` for a small app.
- Riverpod 3 moved some APIs; we pin `^2.6.1` and will migrate on purpose.
- State is in memory only: the cart is lost when the app restarts. Persistence comes with the offline work (Task 3).

## Alternatives rejected
- **`setState` with state lifted into a parent widget.** The cart is needed on many routes, so the state would be passed through constructors everywhere, rules would sit inside widgets, and the checkout form would lose its values when its screen closes.
- **`provider` package with `ChangeNotifier`.** It works, but it is mutable, needs `BuildContext` to read, fails at runtime when a provider is missing, and derived values like totals need extra wiring (`ProxyProvider`).

## How to test it
- **Unit tests** with `ProviderContainer` (in `test/`): `totals_provider_test.dart` checks subtotal, tax and shipping for sample carts, including the $50.00 boundary; `cart_provider_test.dart` checks quantity, stock cap and removal; `checkout_form_provider_test.dart` checks validation, kept values and placing an order.
- **Widget tests** (Task 4): pump a screen inside `ProviderScope`, tap "+", and assert the shown total changes.
