# Changelog

Every change merged into `main` gets an entry here, newest first. Keep entries short: what changed, and why when it is not obvious.

Entry format:

```markdown
## YYYY-MM-DD — Short title (Author name)

- What changed
- Why, if it is not obvious
```

---

## 2026-12-27 — Test status in the roadmap (Enes Yahya Bodur)

- Roadmap: 22 November was the target date of gate 1, not the day of the two-phone test. The line now says when the code was ready and that the test was finished after the second presentation was prepared.
- Roadmap: the offline and sync conflict tests are marked as done.

## 2026-12-26 — QR invite fix, screenshots and up-to-date documents (Enes Yahya Bodur)

- The QR invite dialog was empty in debug builds (`flutter run`): the QR box now has a fixed size. New test: `test/invite_qr_dialog_test.dart`.
- Screenshots of the app are in `docs/screenshots/`, and the README shows some of them.
- README, roadmap, team notes and `CLAUDE.md` describe the finished app; old to-do lists and notes are removed.
- `docs/Kullanici_Testi.md` and `docs/Surum_Cikarma.md` are removed.

## 2026-12-14 — Receipt branch brought up to date with main (Enes Yahya Bodur)

- `main` (shopping list, chores, QR invites) is merged into the receipt branch. Both sides' texts are kept: 411 English and 214 Turkish texts, no text lost or changed.
- `AddExpenseScreen` keeps the receipt parameters and `onSaved` from the shopping list.
- The group screen keeps the shopping list and chores buttons; the receipt scan button still opens the camera with the group, its members and the signed-in user (`_openReceiptScan`). Without them the check screen hides "Continue to split", so a scanned receipt could not become an expense.
- Checked with Flutter 3.41.1: `flutter analyze` reports no issues and all 238 tests pass.
- `docs/Surum_Cikarma.md`: the phone smoke test also checks the receipt flow from a group, the QR invite, the shopping list and a chore reminder.

## 2026-12-14 — Bought items to expense (Ahmet Anıl Çay)

- Shopping list: "Add as expense" above the bought items opens the expense form in the item split with every bought item that is not an expense yet (prices empty, to be typed in). After saving, the items get the new expense's id (`ShoppingService.linkToExpense`) and show "Bought by … · in expenses", so they are not offered again.
- `AddExpenseScreen` takes an optional `onSaved(expense)`, called for a new expense before the screen closes. Items with amount 0 start with an empty price field.
- Tests: the button only for bought items that are not an expense yet, and the form opening with the right items.

## 2026-12-14 — QR invites (Ahmet Anıl Çay)

- Group screen: a QR button next to the invite code shows the code as a QR code (`InviteQrDialog`). The QR text is `COTAB:K7M2QX`, so other QR codes are not taken for an invite. It is always dark green on white (`qrCodeColor`, `qrBackgroundColor` in `app_theme.dart`), because many cameras cannot read a light code on a dark background.
- Join screen: "Scan QR code" opens the camera (`ScanInviteScreen`, mobile_scanner), fills in the code and joins. A QR code that is not a CoTab invite shows a short message; if the camera cannot be opened the screen says so and the code can still be typed.
- New packages: `qr_flutter`, `mobile_scanner` (both in the roadmap). `inviteCodeToQrText` and `inviteCodeFromQrText` in `invite_code.dart`, with tests.

## 2026-12-14 — Chore schedule and reminders (Ahmet Anıl Çay)

- New chore screen (`ChoresScreen`), opened with the broom icon on the group screen: every chore with how often it repeats, whose turn it is now ("Now: You") with a "Done" button (and "Undo"), and who is next from which day. Press and hold to delete. Pull to refresh.
- Add chore (`AddChoreScreen`): name, repeats every day / 2 days / 3 days / week / 2 weeks, and who takes turns. The order is the order in which people are ticked (numbers 1, 2, 3 show it); everybody is ticked at first. The chore starts today with number 1.
- Rotation (`lib/utils/chore_rotation.dart`): turn k starts `start + k × every_days` days and belongs to `member_order[k % n]`. Days are counted in UTC calendar days, so summer time never shifts a turn. Nothing has to be generated ahead; a `chore_assignments` row (id `choreId_turn`) is saved only when a turn is ticked off, so both phones use the same id.
- Reminders (`NotificationService`, flutter_local_notifications): a local notification at 10:00 on the first day of each of my turns, for the next turns of all my chores (at most 30), skipping done turns. They are planned again after a sync on the home screen and after every change on the chore screen. The app asks for notification permission when the chore screen is opened. Inexact alarms are used, so no extra "exact alarm" permission is needed.
- Android: core library desugaring (required by flutter_local_notifications), `RECEIVE_BOOT_COMPLETED` and the plugin's two receivers in `AndroidManifest.xml`, so reminders survive a restart.
- New packages: `flutter_local_notifications` and `timezone` (the plugin needs a time zone date; the time is passed in UTC). `chores` and `chore_assignments` are now in `SyncService.groupTables`.
- English and Turkish texts. Tests: the two models, rotation (daily, weekly, before the start, summer time, no people), reminders (only my turns, after 10:00, done turns, the limit) and both screens.

## 2026-12-14 — Shared shopping list (Ahmet Anıl Çay)

- Database version 5: new tables `shopping_items`, `chores` and `chore_assignments`. Old databases get them through `onUpgrade`. The chore tables are added in the same version as the shopping list, so the chore schedule does not need another one.
- New `ShoppingItem` model and `ShoppingService` (`lib/services/shopping_service.dart`): add an item, tick it off or put it back (`bought_by`, `bought_at`), and soft-delete it, all with `SyncService.saveRow`, so it works offline. `shopping_items` is in `SyncService.groupTables`.
- Real-time: while the shopping list is open, `ShoppingService.listenToGroup` listens to the group's items in Firestore and saves the changes of the other members to SQLite ("newer wins"), so a new or bought item shows up without refreshing.
- New screen `ShoppingListScreen`, opened with the cart icon on the group screen: "To buy" (oldest first, "Added by Ali") and "Bought" (crossed out, "Bought by Ayşe"). Tap to tick off, press and hold to delete, pull to refresh, "Add item" button with a dialog. New widgets `ShoppingItemTile` and `AddShoppingItemDialog`, helpers in `lib/utils/shopping_list.dart`.
- `expense_id` in `shopping_items` is for the next step: turning a bought item into an expense.
- English and Turkish texts for the new screen.
- Tests: `ShoppingItem` map round trip and column names, name cleaning, sorting, and the screen (empty list, both sections, everything bought, empty name error, cancel).

## 2026-12-12 — Receipt test reports from the phone and a measure set (Enes Yahya Bodur)

- A test APK (`--dart-define=RECEIPT_TEST=true`) shows "Copy test report" on the receipt check screen. After a confirmation it copies the phone's OCR lines with their positions, what the app read and the values the tester checked. Card, approval, tax and phone numbers are replaced with zeros; the photo is not included. The normal APK does not show the button.
- Empty fields, fields that still have a red note and the VAT are saved as unknown and are not scored, so a report copied without checking does not count as right.
- New `tool/add_receipt_report.dart` turns a report into a photo test. The right answers moved from `receipt_photo_test.dart` to `test/fixtures/receipts/photo_answers.json`.
- Photos are in a dev set (rules are written from them) or a measure set (only scored), so the accuracy on receipts the parser has not seen can be reported. Every third new receipt goes to the measure set; all photos of one receipt stay in one set. The 18 photos so far are all in the dev set.
- `readReceiptLines` returns the OCR lines with their corners; the photo screen passes them to the check screen.
- README and the roadmap line of the receipt accuracy task are brought up to date.

## 2026-12-12 — Unreadable item names, quantities and retaking a receipt photo (Enes Yahya Bodur)

- An item name that is only OCR noise ("CtK 3OF") is left empty with "Name could not be read"; a name with some noise or a word between two known words ("ÜLKER CtK 3OF 36", "HAVLC PAKET") is kept with a red "May be misread, check it" note. Units and codes such as "1500G", "4X10" and "CR2032" are not noise. No right name in the test receipts lost its text or got a note.
- The word list no longer changes "HAVLC" to HAVLU: the receipt says HAVUÇ, and the word is now one letter from both.
- A read date more than 30 days ago gets a red note to check the year (the A101 receipt is from 2026, but its faint 6 is read as 5). The photo test now expects the real year, so its date score is 14/18 and not 16/18.
- The number of pieces ("9Adt X *25,00") is kept with the item; the check screen shows "9 × 25,00 ₺" and the item split gets "ÇAY (9 adet)".
- The camera screen shows photo tips, and when the total could not be read the check screen has a "Retake photo" button.
- ML Kit Document Scanner was looked at and not added (Android only, downloads a module on first use, its own screen); see `docs/Fis_Okuma_Dogruluk.md`.

## 2026-12-12 — Receipt store names, discounts and clearer warnings after the second phone test (Enes Yahya Bodur)

- Store name: the row above the owner's name ("ASLI YILDIRIM") is the store, so a receipt photographed under another receipt or label still finds its store (TAVURNA instead of nothing). A second row with the kind of place is added ("EROL USTA PİDE VE GÜVEÇ SALONU"). "TARİHİ" is no longer taken for the date label. Split and misread words are fixed with the word list: "MI VSIM BALIK SOF RAST" → "MEVSİM BALIK SOFRASI", "KOŞEM P|LAL" → "KOŞEM PİLAV", "CANKUR TARAN" → "CANKURTARAN".
- Dates like "06/11/ 2026", quantity rows like "X 14,50 58 00", prices like "K29,50", VAT rates read as X18, 710 or S10, and an item read as 648,08 when the total 640,00 is confirmed by the VAT are now handled.
- An e-invoice item keeps its second row ("(800 gr. + 400 gr.)").
- Discounts are kept apart: items show the printed prices and the check screen shows the discount field, as on the receipt. For the item split the discount is shared out over the items (`shareReceiptDiscount`).
- The check screen shows a red warning box when something was not read, and the notes under the fields are red until the field is filled in.
- Fixes from a Codex review: real names such as "GÜVEN MARKET" are not changed, a branch row is not the store, a big difference is not fixed as look-alike digits, and the discount field does not block the equal split when all items are removed.
- Three new photos (test16-test18) and the phone texts are tests now. On the 18 photos the store is right on 15 (was 10, with 1 wrong) and the date on 16 (was 15).

## 2026-12-11 — Receipt names and empty fields after the phone test (Enes Yahya Bodur)

- A store line that OCR read as noise ("Ngz Rd Hal iteas", "BEY0Gt U PROE ÉTEROL") is no longer shown; the store field stays empty and says the name could not be read. On the 15 real photos the store is right on 10 of 14 and wrong on none (before: 9 right, and the crumpled A101 photos showed noise as the store).
- Known chains (A101, BİM, ŞOK, MİGROS, …) are found with one wrong letter in the top rows or the web address ("ni01 YENI", "al01.com" → A101). The chain list and a list of common receipt words are in the new `lib/utils/receipt_words.dart`.
- New `lib/utils/receipt_text.dart` cleans item names: "650 Kampanyal: Cig Kofte" → "%50 Kampanyalı Çiğ Köfte", "HAVLC pAKET" → "HAVLU PAKET", "0ŞET" → "POŞET", and "Yo10" at the end is removed. The label helpers moved there from the parser.
- Parser fixes found by a Codex review and a noise test with 1,092 damaged receipts: VAT is at most a sixth of the total and can be read from the row above its label; a star read as a digit is fixed in the total and the VAT; GENEL TOPLAM, "TOPLAM KDV DAHİL", İSKONTO and KDV MATRAHI are handled; NUTELLA, KARTON BARDAK, TOPKEK, SAAT PİLİ and SAAT KULESİ are no longer taken for labels; times like "19: 25" and dates like "l5/08/2026" are read; a last price without a name is kept when it matches the total.
- The review screen says why a field is empty: store name not read, date not read (today is chosen), item name not read.
- Tests for each rule; the photo test also checks that no wrong store name is shown. `docs/Fis_Okuma_Dogruluk.md` lists the errors of this round, their causes and fixes.

## 2026-12-11 — Receipt reading fixes from 15 real photos (Enes Yahya Bodur)

- 15 real receipt photos (8 receipts, some photographed several times: turned by 90 degrees, tilted, crumpled, far away, blurry) were read with ML Kit on an emulator. On these photos the total was right on 6 of 15 before and on 14 of 15 now; the items add up to the total on 13 of 15 instead of 1.
- `orderReceiptLines` now takes `OcrLine`s with the four corners of each line and groups rows along the receipt's own direction, so tilted and sideways photos keep each price on the row of its name.
- `parseReceiptText`: OCR-damaged labels are found (TOFLAM, TOPL AM, TOPKDU, KREDT); items are read between the last header row and the first summary row; a name and its price read as two rows are joined; "Adt" and e-invoice "1 Adet x" rows are quantity rows; misread VAT rates (K10, Z10, *10) are removed from names; "900, 00" and "*S4,55" are read; a star read as a digit (`458,00` for `*58,00`) and a single item with a misread kuruş part are fixed with the total; an e-invoice discount is shared out over the items; dates like `20 26`, `15.112026`, `2)25` are read and the time is taken from the row below; the tax office, label rows and bank names are not used as the store.
- The review screen asks to take the photo again (flat, closer, without shadows) when the total could not be read.
- New `tool/receipt_ocr_dump.dart` (development only) saves the OCR lines of photos with their positions; the 15 photos are in `test/fixtures/receipts/ocr/` with card numbers and approval codes replaced by zeros, and `receipt_photo_test.dart` checks them.
- Tests for every new rule; `docs/Fis_Okuma_Dogruluk.md` lists each error, its cause and its fix.

## 2026-12-11 — Receipt parsing, review screen and receipt to expense (Enes Yahya Bodur)

- `lib/utils/receipt_parser.dart`: `parseReceiptText` reads the store name, date (and time), TOPLAM, TOPKDV and the product lines from the raw OCR text of Turkish market receipts; `parseReceiptAmount` reads amounts like `*1.234,56` into kuruş. It never throws; missing fields stay empty. Discount lines are skipped.
- New receipt review screen (`ReceiptReviewScreen`): photo thumbnail, editable store name, date, total and items (edit, delete, add), VAT shown, and a check row that turns red when the items do not add up to the total. "Continue to split" opens the expense form in the item split with the items, title, amount, date and receipt photo filled in (equal split when there are no items).
- The preview screen opens the review after reading the text; the raw text stays in a folded section so it can be copied for accuracy tests. After saving, the receipt screens close back to the group screen, which reloads.
- `AddExpenseScreen` takes optional `initialTitle`, `initialAmount`, `initialDate` and `receiptPath`; `ExpenseService.addExpense` saves `receiptPath`. Expenses with a receipt show a small receipt icon, and the edit form has "View receipt" when the photo is on this phone (`ReceiptPhotoScreen`).
- Fixes after the first real receipt (a fuel receipt) on a phone: quantity rows with a decimal amount and a unit (`10,000 LT x 41,00`, `1,250 KG X 80,00`) are no longer read as items; a plain `KDV` line is read as the VAT when there is no TOPKDV (one line per rate is added up); the store name is only searched above the date and receipt number, so a receipt with its top cut off gives an empty store field instead of a wrong one; the review screen shows the date with the year.
- English and Turkish texts for the new screens.
- Tests: parser unit tests, 8 sample receipts in `test/fixtures/receipts/` checked by `receipt_fixtures_test.dart` (prints the accuracy per field), and widget tests for the review flow.
- Docs: `docs/Fis_Okuma_Dogruluk.md` (measuring OCR accuracy with 20+ real receipts), `docs/Kullanici_Testi.md` (3–5 person user test plan), `docs/Surum_Cikarma.md` (stable APK, version number and tag).

## 2026-11-28 — Item split (Enes Çelik)

- New split type "Items" in the expense form: add receipt items (name and amount), choose who had each item with chips, and every item is split equally between those people (the payer gets the leftover kuruş of each item). A "Per person" list shows what everybody pays, and the total turns green when the items add up to the expense amount.
- Saving checks that there is at least one item, that every item has a name, an amount and at least one person, and that the items add up to the total.
- Items are saved in `expense_items`, and every item and person gets a share in `expense_shares` with `item_id` set (id `itemId_userId`). No database change was needed; both tables exist since version 3.
- Editing an item split fills the item cards again. Removing an item or switching to another split type soft-deletes the old items and their shares. Deleting an expense now also soft-deletes its items.
- For receipt scanning (Enes Yahya Bodur): `AddExpenseScreen(items: [...])` with the parsed items opens the form in the item split with the items filled in and shared by everybody at first. The item ids are not used for a new expense.
- New `ItemSplit` and `splitByItems` in `split_calculator.dart`, new widget `ItemSplitCard` (with `ItemDraft`) in `lib/widgets/item_split_card.dart`, `ExpenseShare.createItemShareId`, `ExpenseService.getItemsOfExpense`.
- English and Turkish texts for the item split.
- Tests: `splitByItems` (examples and a check over 200 generated receipts that the totals always add up) and the item split form (cards, chips, per person totals, the three error messages, removing an item, editing, items of a new expense).

## 2026-11-28 — Edit expenses (Enes Çelik)

- Tapping an expense on the group screen opens the expense form filled with it ("Edit expense"); pressing and holding still deletes. The add and edit screens are the same file, `AddExpenseScreen`, with an optional `expense`.
- `ExpenseService.updateExpense` saves the changed expense with the same id. Shares of people who were taken out of the split are soft-deleted, so they no longer count in the balances. `addExpense` and `updateExpense` share one private `_saveExpense`.
- Only the share amounts are saved, so `percentagesFromShares` (in `split_calculator.dart`) calculates the percentages back for the form.
- If the payer or someone in the split has left the group, they are shown as "Unknown" in the form, so their share is not dropped and the payer dropdown does not crash. A category that is not in the list falls back to "Other".
- Tests: `percentagesFromShares` (examples and a check over 1,300+ amount/percentage combinations that editing without changes gives exactly the same shares) and the edit form (filled fields for all three split types, a payer who left the group, an unknown category).

## 2026-11-28 — Clean up .gitignore (Enes Çelik)

- Removed the rules that were copied from the Flutter SDK's own repository (`/bin/cache/`, `/dev/...`, a bare `version` rule that would hide any file named `version`) and the unused macOS, Windows and Linux sections.
- Grouped the rest with short comments and added signing keys (`*.keystore`), `.env` and built apps (`*.apk`, `*.aab`, `*.ipa`). The same files as before are ignored; nothing that was committed is affected.

## 2026-11-28 — Debt simplification and settle up (Enes Çelik)

- `lib/utils/debt_simplifier.dart`: `simplifyDebts` turns the balances of a group into a short list of suggested payments ("Ayşe pays Ali 100 TL"). The person who owes the most pays the person who gets back the most, until everybody is at 0; for n people there are at most n − 1 payments. The suggestions are calculated on the phone and not saved.
- Group screen: a new "Settle up" card lists the suggested payments, or "Everybody is settled up." Tapping "Paid" opens a dialog with the suggested amount already filled in; it can be lowered for a part payment, but not raised. Saving it stores a settlement.
- `SettlementService` (`lib/services/settlement_service.dart`): add, read and soft-delete payments with `SyncService.saveRow`, so they work offline and reach the other members.
- `calculateBalances` takes the settlements too: a payment raises the payer's balance and lowers the receiver's. The parameter is optional, so the old calls still work.
- Payments are shown in the expense list, mixed with the expenses by date ("Ayşe → Ali · Payment"). Press and hold to delete one saved by mistake. The section is now called "Expenses and payments".
- New widgets: `SuggestedPaymentTile`, `SettlementTile` and `SettleUpDialog`. New `formatMoneyForInput` in `money.dart` fills the amount field ("100,00").
- English and Turkish texts for the new card, dialog and messages.
- Tests: debt simplification (worked examples, rules that must hold for every group, one case from expenses to payments), balances with settlements (full and part payment, paying all suggestions settles everybody), the payment dialog and `formatMoneyForInput`.
- Roadmap: marked PR #6, PR #7, the first presentation and this item as done; Phase 2 items are now checkboxes.

## 2026-11-18 — Fix Android release OCR shrinker rules (Enes Çelik)

- Load app ProGuard rules for release builds and suppress missing-class warnings for the optional non-Latin ML Kit models. Receipt scanning uses only the bundled Latin model.

## 2026-11-16 — Document receipt OCR prototype (Enes Yahya Bodur)

- Updated the roadmap to show the camera, gallery and raw OCR trial as implemented while keeping receipt parsing and device accuracy checks pending.
- Updated the README with the prototype's current scope and how to try it.

## 2026-11-15 — Gallery input and OCR reading order (Enes Yahya Bodur)

- Added gallery photo selection alongside camera capture, using the existing preview and raw OCR flow.
- Added English and Turkish gallery error messages and widget tests.
- Display OCR lines by their position on the receipt (top to bottom, then left to right on each row) so raw text is easier to inspect. This does not parse receipt fields.

## 2026-11-15 — Receipt camera and raw OCR trial (Enes Yahya Bodur)

- Added a receipt camera entry on the group screen, photo preview and retake, and on-device ML Kit text recognition.
- Added English and Turkish messages for camera and OCR errors, plus tests for basic failure cases.
- Receipt parsing and expense saving remain for the next phase.

## 2026-11-15 — Roadmap and README update (Enes Çelik)

- Roadmap: marked the finished Phase 0 and Phase 1 items (Firebase, sign in, groups, sync, expenses, splitting, balances, theme and dark mode). Gate 1 still needs the test on two devices.
- Roadmap: the data model table now matches the code (`group_id` in every synced table, `title` in `expenses`, the local `settings` table) and lists the database versions; the next table change is version 5.
- Roadmap: editing an expense moved to Phase 2, the Figma wireframes were replaced by the design in `app_theme.dart`, and "Next steps" is now the list for 16–22 November.
- README: ticked the five core features.

## 2026-11-15 — New theme: green, cream and dark mode (Enes Çelik)

- `lib/utils/app_theme.dart`: all colors (forest green, cream, one mustard accent), the font and the styles of buttons, cards, text fields and dialogs are defined here once, for light and dark mode. Screens only use the normal Flutter widgets and `Theme.of(context)`.
- Font: Plus Jakarta Sans. The four `.ttf` files are in `assets/fonts/`, so it works offline and no package is needed.
- Dark mode: a sun/moon button on the home screen switches between light and dark with one tap. On the first start the app follows the phone setting; after that the last choice is saved in the new `settings` table (database version 4, only on this phone, not synced) by `ThemeService`.
- Screens: groups on the home screen are cards, the sign-in and sign-up screens share a logo with a short tagline (`AppLogoHeader` in `lib/widgets/`), members and expenses on the group screen are grouped in cards, and members show the first letter of their name in a circle.
- `MemberBalanceTile` no longer has its own fixed green; "gets back" uses the primary color of the theme.
- `CLAUDE.md`: new "Design rules" section, so new screens keep the same look.
- App icon: the Flutter logo is replaced by the CoTab logo (a cream C with a mustard T inside, on green) on Android and iOS. Android 8+ uses an adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`). The sign-in and sign-up screens show the same logo (`assets/images/logo.png`). The design is saved as `docs/logo.svg`.
- Tests: the light and dark theme, and that the app switches when the theme mode changes.

## 2026-11-15 — Add expense screen, expense list and balances (Enes Çelik)

- New add expense screen: title, amount, who paid (me by default), category, date (today by default) and the split. Equal split: tick who shares it and see each share right away. Percent and amount split: one field per member and a running total that turns from red to green when it is right.
- Group screen: an "Add expense" button, the members now show their balance (green "gets back", red "owes", grey "settled up"), and the expense list replaces the placeholder. Press and hold an expense to delete it (soft delete). Pull to refresh sends my changes and downloads the latest data.
- `lib/utils/money.dart`: `parseMoney` reads typed amounts (comma or dot) into kuruş, `formatMoney` shows them as `1.250,50 ₺`.
- `lib/utils/expense_categories.dart`: the five categories with their names and icons.
- New widgets `MemberBalanceTile` and `ExpenseTile` in `lib/widgets/`.
- Theme: the background is cream now; all other colors still come from the teal seed color.
- English and Turkish texts for the new screens. Removed the unused `expensesPlaceholder` text.
- Not in the MVP: editing an expense (delete and add it again instead) and dark mode.
- Tests: `parseMoney`/`formatMoney`, and the add expense form (empty fields, equal shares, percentages that are not 100).

## 2026-11-15 — Splitting, balances and expense service (Enes Çelik)

- `lib/utils/split_calculator.dart`: equal and percentage splits in kuruş. The leftover kuruş go to the payer, so the shares always add up to the total (100 TL / 3 = 33.34 + 33.33 + 33.33). Checks for "percentages add up to 100" and "exact amounts add up to the total".
- `lib/utils/balance_calculator.dart`: balance of each member = what they paid − their shares. Positive means the others owe them.
- `ExpenseService` (`lib/services/expense_service.dart`): add an expense with its shares, read the expenses and shares of a group, and soft-delete an expense with its shares. Everything is saved with `SyncService.saveRow`.
- `SyncService.pushPending` now reads the queue again until it is empty. Before, rows saved while a push was running (the shares saved right after their expense) stayed in the queue until the next full sync.
- Tests: equal and percentage splits, leftover kuruş, the checks, and balances.

## 2026-11-15 — Expense tables and models (Enes Çelik)

- Database version 3: new tables `expenses`, `expense_items`, `expense_shares` and `settlements`. Old databases get them through `onUpgrade`.
- Every new table has `group_id`, so it can be downloaded per group, and all amounts are in kuruş.
- `expense_shares` stores only the final amount of each person, also for percentage splits.
- `expense_items` (receipt items) and `settlements` ("I paid you back") are not used yet; they are added now so we do not need another database version later.
- Added the four tables to `SyncService.groupTables`.
- Added the models `Expense`, `ExpenseShare`, `ExpenseItem` and `Settlement` with `toMap`/`fromMap`. The share id is `expenseId_userId`, so editing an expense does not create a second share for the same person.
- `GroupService.getMembers` now also returns `user_id`; the split screen needs it to connect each share to a member.
- Tests: map round trips and column names of the four models.

## 2026-11-15 — Team notes (Ahmet Anıl Çay)

- Added `docs/Ekip_Notlari.md` (Turkish) with the setup steps teammates need: Flutter and Java versions, Kotlin upgrade, Firebase configuration.
- Documented the data and sync rules: SQLite as the source of truth, `SyncService.saveRow`, sync columns, and database version ownership.

## 2026-11-15 — Offline sync (Ahmet Anıl Çay)

- New table `sync_queue` (id, table_name, row_id, created_at): the local changes that still have to be sent to Firestore. It is added in the same database version 2 step as `group_members`, because version 2 was not released yet. It is the only table without `updated_at`/`deleted_at`, and its rows are really deleted once sent.
- New `SyncService` (`lib/services/sync_service.dart`):
  - `saveRow(table, row)`: writes the row to SQLite, adds it to `sync_queue` and tries to send it right away. It never fails because of a missing internet connection.
  - `pushPending()`: sends the queued rows to Firestore, oldest first; stops at the first error and keeps the rest for later. A row queued several times is sent once.
  - `pullGroup(groupId)`: downloads the group, the rows of every table in `groupTables` with this `group_id`, and the members' users.
  - `syncAll()`: sends my changes, then downloads my groups and everything in them. Returns `false` when the server could not be reached.
  - `saveIfNewer` moved here from `GroupService` ("newer wins" by `updated_at`). Downloaded rows are never put back into the queue.
- The home screen syncs when it opens, on pull-to-refresh and when the app comes back to the foreground. Without internet it shows "You're offline — showing saved data" above the list (English and Turkish).
- The group screen downloads the latest group data with `pullGroup` when it opens. Joining a group also uses `pullGroup`; `GroupService.refreshMembers` was removed.
- Tests: the "is the remote row newer?" rule and picking one queue entry per row (`lib/utils/sync_rules.dart`).
- How to use from other modules: build the row with `updated_at` set to `DateTime.now().millisecondsSinceEpoch` (and `deleted_at` to delete it, never `DELETE`), then call `SyncService.saveRow('expenses', expense.toMap())`. Add the table name to `groupTables` in `sync_service.dart`. Every synced table needs `group_id`, `updated_at` and `deleted_at` columns.

## 2026-11-15 — Groups and invite codes (Ahmet Anıl Çay)

- Database version 2: new `group_members` table (id = `groupId_userId`, group_id, user_id, role, joined_at, updated_at, deleted_at). Old databases get it through `onUpgrade`. The next table change should be version 3; see the comment in `_upgradeTables` in `database_helper.dart`.
- Added the `Group` and `GroupMember` models.
- `GroupService` (`lib/services/group_service.dart`): create a group, join with an invite code, read my groups and the members of a group from SQLite, and download them from Firestore (`groups`, `group_members`, `users`). The newer `updated_at` wins when saving downloaded rows.
- Creating and joining need internet, because the invite code is checked on the server. They write to Firestore and to SQLite.
- Invite codes are 6 characters without look-alike characters such as 0/O and 1/I (`lib/utils/invite_code.dart`). The creator of a group is its admin.
- Home screen lists my groups (pull to refresh), with a "New group" button and a "Join a group" button.
- New screens: create group (name, home or trip), join group (invite code) and group detail (invite code with a copy button, members, a placeholder for expenses).
- Added English and Turkish texts for the new screens.
- Tests: `Group`/`GroupMember` map round trips, the invite code generator and the create/join form validation. `HomeScreen` takes an optional `groupLoader` so its test does not need SQLite or Firebase.

## 2026-11-15 — Sign up and sign in (Ahmet Anıl Çay)

- Added the sign-in and sign-up screens with form validation, a loading state and error messages in a SnackBar.
- "Forgot password?" sends a password reset email to the typed address.
- `AuthService` (`lib/services/auth_service.dart`) signs up, signs in and signs out with Firebase Auth, and saves the user to Firestore (`users/{uid}`) and to the local `users` table.
- Firestore documents use exactly the same fields as the SQLite row (`toMap()`): collection name = table name, document id = row id. The coming sync service relies on this.
- Added the `AppUser` model (`lib/models/app_user.dart`) that matches the `users` table.
- `main.dart` now starts with `AuthGate`: the sign-in screen when nobody is signed in, the home screen otherwise. `CoTabApp` takes an optional `home` so tests can run without Firebase.
- Home screen: added a sign-out button in the app bar.
- Added English and Turkish texts for the new screens and Firebase error messages.
- Tests: `AppUser` map round trip and sign-in form validation.

## 2026-11-15 — Firebase setup (Ahmet Anıl Çay)

- Added the packages `firebase_core`, `firebase_auth` and `cloud_firestore`.
- `main.dart` now initializes Firebase before `runApp`.
- Added the google-services Gradle plugin and `firebase.json` (generated by `flutterfire configure`).
- `google-services.json` and `firebase_options.dart` stay gitignored; each developer generates them (see README Setup).
- Firestore security rule in the Firebase console allows read and write only for signed-in users.
- iOS is not configured yet.
- README: added Firebase setup notes.
- Kotlin Gradle plugin raised from 2.2.20 to 2.4.21, because firebase_auth's Android library is built with Kotlin 2.4.
- Moved `kotlinOptions` to the new `kotlin { compilerOptions { ... } }` block (required by Kotlin 2.4) and ignored `android/.kotlin/`.

## 2026-11-01 — Sync columns and roadmap decisions (Enes Çelik)

- Added `updated_at` and `deleted_at` (INTEGER, milliseconds since epoch) to the `users` and `groups` tables. Every future table except `sync_queue` gets them too: the newer `updated_at` wins when syncing, and rows are soft-deleted with `deleted_at`.
- QR invites moved from the MVP to Phase 2. The MVP uses invite codes only.
- Receipt images stay on the phone that scanned them for now; no Firebase Storage.
- Branch names are in English (`feature/receipt-scan`). The roadmap now lists `refactor:` as a commit type, like the README.
- README: updated the tech stack (setState, Navigator, sqflite, local notifications) and the team table, and added the changelog rule.
- Roadmap: the project skeleton is now listed under Enes Çelik; the Phase 2 Turkish item became "review the Turkish translations".
- Roadmap: noted how the plan now differs from the scope and work plan document sent to the instructor (skeleton owner, simpler tech stack); these are reported in the first weekly report.

## 2026-11-01 — Project skeleton (Enes Çelik)

- Created the Flutter project: name `cotab`, package id `io.github.enescelik00.cotab`, Android and iOS only. The app is shown as "CoTab" on both platforms.
- Moved `README.md` from `docs/` to the project root. `docs/Road_Map.md` stays in `docs/`.
- Added packages: `sqflite`, `path`, `flutter_localizations`, `intl`. Removed `cupertino_icons` (we only use Material icons).
- Created the folder structure: `lib/models`, `lib/screens`, `lib/services`, `lib/widgets`, `lib/utils`.
- Added `lib/services/database_helper.dart`: opens `cotab.db` and creates the `users` and `groups` tables with plain SQL. IDs are `TEXT` because they will come from Firebase.
- Added `lib/main.dart` (Material 3 theme) and an empty home screen in `lib/screens/home_screen.dart`.
- Set up localization: English is the default, Turkish is the second language (`l10n.yaml`, `lib/l10n/app_en.arb`, `lib/l10n/app_tr.arb`). The generated `app_localizations*.dart` files are committed.
- Replaced the default counter test with a test that checks the home screen opens.
- `.gitignore`: removed the `*.lock` rule so `pubspec.lock` is committed and everyone uses the same package versions. Added IDE folders and Firebase config files (`google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`).
- Added `CLAUDE.md` with the project rules and this changelog.
