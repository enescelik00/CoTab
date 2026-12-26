# CoTab

**Shared expenses, shopping and chores for people who live together.**

CoTab is a mobile app for student houses and travel groups. It brings shared spending, a common shopping list and a rotating chore schedule into one place, so nobody has to dig through group chats or spreadsheets to find out who owes what or whose turn it is.

> This project was developed for the *Mobile Programming* course (2026–2027 Fall) at Istanbul University-Cerrahpaşa.

---

## Features

### Core
- [x] Sign up and sign in
- [x] Create a group and invite members with a code
- [x] Add expenses and split them equally, by percentage or by exact amounts
- [x] Per-member balances and expense history
- [x] Offline-first: everything is saved locally and synced when you're back online

### Extended
- [x] **Receipt scanning (OCR):** read the date, total and VAT from Turkish market receipts, then review and correct before saving
  - [x] Take or choose a receipt photo, read the text on the phone, parse store, date, total, VAT and items, check them on a review screen and continue to the item split
- [x] **Item-level splitting:** assign each item on a receipt to one or more people (items are typed in, or filled in from a scanned receipt)
- [x] **QR invites:** join a group by scanning a QR code
- [x] **Debt simplification:** settle up with the minimum number of payments, and record "I paid"
- [x] **Chore schedule:** rotating duties with reminder notifications
- [x] **Shared shopping list:** a bought item turns into an expense with one tap
  - [x] Real-time shared list: add items, tick them off, see who bought what

### Nice to have
- [ ] Spending charts by category
- [ ] Multiple currencies for travel groups
- [ ] Recurring expenses (rent, internet, etc.)
- [x] Dark theme

The app is built in English with Turkish language support.

## Screenshots

| Home | Group | Expenses | Scan receipt |
| --- | --- | --- | --- |
| <img src="docs/screenshots/english/02_home.png" width="190" alt="Home screen with the groups"> | <img src="docs/screenshots/english/03_group.png" width="190" alt="Group screen with the balances"> | <img src="docs/screenshots/english/04_expenses.png" width="190" alt="Expense list of a group"> | <img src="docs/screenshots/english/05_scan_receipt.png" width="190" alt="Receipt scan screen"> |

| Shopping list | Chores | QR invite | Dark mode |
| --- | --- | --- | --- |
| <img src="docs/screenshots/english/06_shopping_list.png" width="190" alt="Shared shopping list"> | <img src="docs/screenshots/english/07_chores.png" width="190" alt="Chore schedule"> | <img src="docs/screenshots/light/07_invite_qr.png" width="190" alt="QR code of a group invite"> | <img src="docs/screenshots/dark/08_group_balances.png" width="190" alt="Group screen in dark mode"> |

All screens, in light and dark mode, are in [docs/screenshots/](docs/screenshots/). The people, groups and receipts in them are made up.

---

## Tech Stack

| Layer | Technology |
| --- | --- |
| App | Flutter, Dart, Material 3 |
| State management | StatefulWidget + setState |
| Navigation | Navigator |
| Local storage | SQLite via sqflite (plain SQL) |
| Backend | Firebase Authentication, Cloud Firestore |
| Receipt scanning | image_picker (camera/gallery) and Google ML Kit Text Recognition (on-device) |
| QR invites | qr_flutter (show) and mobile_scanner (scan) |
| Notifications | Local notifications (flutter_local_notifications) |
| Languages | English (default) and Turkish, via Flutter's built-in localization |

The code is kept deliberately simple so that every team member can read and explain every file. The project rules are in [CLAUDE.md](CLAUDE.md).

## How It Works

CoTab is **offline-first**. Every change is written to the local SQLite database first, so the app works without a connection. Pending changes are kept in a sync queue and pushed to Firestore when the device is online, where they reach the other members of the group.

Amounts are stored as integers in kuruş (cents) to avoid floating-point errors. When an amount doesn't divide evenly, the leftover kuruş goes to the person who paid, so the shares always add up to the exact total (e.g. 100.00 TL split three ways → 33.34 + 33.33 + 33.33).

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
- Android Studio or VS Code with the Flutter extension
- A Firebase project

### Setup

```bash
git clone https://github.com/enescelik00/CoTab.git
cd CoTab
flutter pub get
```

Firebase project: `cotab-7a4dc`. Ask Ahmet Anıl Çay (Firebase project owner) to add your Google account to it, then generate your own config files:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=cotab-7a4dc --platforms=android
```

This creates `android/app/google-services.json` and `lib/firebase_options.dart`. They are not committed to the repository (see `.gitignore`), so run this once before your first `flutter run`. iOS is not configured yet.

### Run

```bash
flutter run
```

To scan a receipt, open a group and tap the receipt icon. Take a photo or choose one from the gallery, tap **Read text**, check and correct the store, date, total and items, then tap **Continue to split** to assign the items and save the expense. Accuracy is measured as described in [docs/Fis_Okuma_Dogruluk.md](docs/Fis_Okuma_Dogruluk.md).

---

## Contributing

We use a simple branch-and-pull-request workflow:

- New features are developed on their own branch and merged into `main` with a pull request.
- Branch names: `feature/receipt-scan`, `fix/balance-rounding`, `docs/readme`
- Commit messages start with a type: `feat:`, `fix:`, `docs:`, `test:`, `refactor:`
- Every pull request adds a short entry to [docs/CHANGELOG.md](docs/CHANGELOG.md).
- Run `flutter analyze` and `flutter test` before opening a pull request.
- Tasks are tracked in the [roadmap](docs/Road_Map.md).

Project documents, including the [roadmap](docs/Road_Map.md) and the [team notes](docs/Ekip_Notlari.md), are in the [docs/](docs/) folder.

---

## Team

| Member | Role | Focus |
| --- | --- | --- |
| Enes Çelik | Project Manager | Project setup, groups, expenses, splitting and debt simplification |
| Enes Yahya Bodur | Tech Lead | Camera, OCR and receipt review; code review and testing |
| Ahmet Anıl Çay | Public Relations | Firebase, authentication, sync, notifications, chores and shopping list |
