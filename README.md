# FlatMate (ফ্ল্যাটমেট)

**FlatMate** is a shared-flat & mess management Android application built with Flutter and Cloud Firestore (`flatmate-bd-2026`), featuring a clean **Monochrome Bento Minimal** design system in **বাংলা (Bangla)**.

## Key Features

- **Home Overview & 5-Month Filter**: Monthly financial summary (`হোম`, `সদস্য`, `রিপোর্ট`), gas cylinder refill tracking, and quick navigation across the last 5 months.
- **Food Fund & Bazaar Accounting (`হিসাব`)**:
  - **খাবারের টাকা পরিশোধ**: Track how much each member contributed to the food fund (`মোট জমা`).
  - **কাঁচাবাজার / বাজার**: Track actual raw grocery/bazaar purchases (`মোট খরচ`) and remaining food balance (`অবশিষ্ট আছে`).
  - **ভাড়া ও ইউটিলিটি বিল**: Track rent, electricity, gas, water, internet, housekeeping, and service charges.
  - **পরিশোধ ও বকেয়া নিষ্পত্তি**: Automatic minimum-transfer settlement suggestions and payment history (`নগদ`, `বিকাশ`, `নগদ ওয়ালেট`, `ব্যাংক ট্রান্সফার`).
- **Role & Member Management**: Phone number + password login/registration, flat invite code sharing, offline member creation, and sole-manager transfer dropdown with confirmation dialog.
- **Real-Time Local Notifications**: OS-level Android notifications (`flutter_local_notifications`) for flat expenses, settlements, and member updates, with 7-day notification retention and automatic cleanup.
- **Automatic Data Retention**: Keeps the last 7 days of notifications and the last 5 months of flat accounting records, pruning expired entries automatically.

## Download APK

Pre-built release APK is available in this repository:

- [`release/FlatMate.apk`](release/FlatMate.apk)

## Tech Stack & Architecture

- **Framework**: Flutter (Material 3, `Provider` state management)
- **Typography & Icons**: `Hind Siliguri` font with localized Bengali numerals (`০–৯`) and `৳` BDT currency formatting; `Iconly` light/bold iconography
- **Backend**: Firebase Core & Cloud Firestore (`asia-south1`, schema-validated security rules in `firestore.rules`)
- **Local Persistence & Notifications**: `shared_preferences`, `flutter_local_notifications`, `connectivity_plus`

## Project Structure

```text
├── android/                  # Android Gradle & manifest config
├── assets/                   # Fonts and local assets
├── lib/
│   ├── controllers/          # FlatMateController & SettingsController
│   ├── core/                 # Theme, typography, l10n, reusable widgets
│   ├── models/               # Domain models & MonthlySummary engine
│   ├── screens/              # Home, Accounts, Settings, Reports, Sheets
│   └── services/             # FirebaseRepository, LocalNotificationService, RealTimeClock
├── release/
│   └── FlatMate.apk          # Shareable Android release APK
├── test/                     # Unit & widget tests
└── firestore.rules           # Deployed Firestore security rules
```

## Getting Started

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Build a release APK:

```bash
flutter build apk --release
```
