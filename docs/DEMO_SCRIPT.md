# Demo recording: shot list (2 to 3 minutes)

Record the app on an emulator or phone, using the **release APK**.
Options: Android Studio's emulator "Record screen" button, or
`adb shell screenrecord /sdcard/demo.mp4` (stops after 3 minutes), then `adb pull /sdcard/demo.mp4`.
Say what you are doing out loud, or add short captions.

| Time | Show |
|---|---|
| 0:00 | Launch the app from the home screen (cold start). Catalogue grid, 2 columns on the phone. |
| 0:20 | Type in the search box, tap a category chip, clear them. If you can, show the tablet emulator with 4-5 columns. |
| 0:45 | Open a product, tap "Add to cart" twice (once on two different products). |
| 1:05 | Cart: change a quantity, watch subtotal, tax, shipping and total update. Show the free-shipping hint. |
| 1:30 | Checkout: press "Place order" with an empty address (errors appear), then fill it in and place the order. Confirmation screen. |
| 2:00 | Turn on airplane mode. Place another order. Open Order history: offline banner and "Pending sync" badge. |
| 2:30 | Close the app and reopen it (still offline): the orders are still there. Turn airplane mode off: the badge changes to "Synced". |
| 2:50 | Stop recording. |

Upload the video (GitHub release asset, unlisted YouTube or Google Drive with link
sharing on) and paste the link in the README section "Signed APK and demo recording".
