# FlatMate

**FlatMate** is a shared-flat and mess management Android application built with **Flutter** and **Cloud Firestore (`flatmate-bd-2026`)**. It features a **Monochrome Bento Minimal** design system with a complete Bangla (`বাংলা`) user interface.

---

## Key Features

- **Home Overview & 5-Month Filter**:
  - **Manager Dashboard**: Displays monthly flat outflow alongside individual category totals for groceries/bazaar, house rent, electricity, gas, water, internet/Wi-Fi, housekeeping, and service charges.
  - **Member Personal Card**: Displays each member's personal total spend, total flat spend, and individual breakdown (house rent, food fund contribution, and utility bills). Tapping any member opens a detailed category breakdown sheet.
  - **Gas Cylinder Tracker**: Records and displays the latest gas cylinder refill date.
- **Separated Food Fund & Bazaar Accounting**:
  - **Food Money Contributions (`foodMoney`)**: Tracks how much each member deposited into the shared food fund, total bazaar spend, and remaining balance without mixing deposits into expense shares.
  - **Bazaar / Groceries (`grocery`)**: Records raw grocery purchases and who shopped, kept completely separate from food fund deposits.
  - **Rent & Utility Bills**: Tracks rent and utility payments per member with clear paid/unpaid status indicators.
  - **Settlements & Bazaar Reimbursement**: Defaults to **Manager → Bazaar Buyer** so when a non-manager flatmate shops out of pocket, the manager can record the reimbursement cleanly and settle balances to zero.
- **Role & Member Management**:
  - Phone number + password authentication with local session persistence (`SharedPreferences`) so users remain signed in across app restarts and offline launches.
  - Flat invite code sharing, offline roommate creation, and sole-manager transfer dropdown with confirmation dialog.
- **Notification Controls & Automatic Data Retention**:
  - Independent toggles in Settings for **Expense & Bill Alerts**, **Settlement Alerts**, and **Monthly Report Summaries**. Turning a switch off immediately stops and clears notifications of that type on the user's device without muting alerts for other flatmates; turning it back on resumes alerts for new events.
  - Automatic cleanup retains the last **7 days** of notifications and the last **5 months** of accounting records, pruning expired documents automatically.

---

## Download Release APK

The latest pre-built Android release APK is available in the repository:

- [`release/FlatMate.apk`](release/FlatMate.apk)

---

## Tech Stack & Project Structure

- **Framework**: Flutter (Material 3, `Provider` state management)
- **Backend**: Firebase Core & Cloud Firestore (`asia-south1`, validated by `firestore.rules`)
- **Local Storage & Notifications**: `shared_preferences`, `flutter_local_notifications`, `connectivity_plus`
- **Typography & Icons**: `Hind Siliguri` font with localized Bengali numerals (`০–৯`) and `৳` BDT formatting; custom `Iconly` light/bold icon set and adaptive launcher icon

```text
├── android/                  # Android Gradle, manifest, and adaptive launcher icon resources
├── assets/                   # Fonts, master app logo (assets/icon/app_logo.png), and assets
├── lib/
│   ├── controllers/          # FlatMateController & SettingsController
│   ├── core/                 # Theme, typography, localization, formatters, and common widgets
│   ├── models/               # Domain models & MonthlySummary calculation engine
│   ├── screens/              # Home, Accounts, Settings, Reports, Sheets, and Widgets
│   └── services/             # FirebaseRepository, LocalNotificationService, RealTimeClock
├── release/
│   └── FlatMate.apk          # Pre-built shareable Android release APK
├── test/                     # Unit and widget tests
└── firestore.rules           # Deployed Cloud Firestore security rules
```

---

## Local Development & Building the APK

### 1. Install dependencies and run checks
```bash
flutter pub get
flutter analyze
flutter test
```

### 2. Build a new Release APK and update `release/`
```bash
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk release/FlatMate.apk
```

### 3. Install directly on a connected Android device
```bash
flutter devices
flutter install -d <DEVICE_ID>
```

---

## How to Push Updates & New APK to GitHub

Follow these steps whenever you make changes and want to publish a new APK to GitHub:

### Step 1: Verify code and build the Release APK
```bash
flutter analyze && flutter test
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk release/FlatMate.apk
```

### Step 2: Check modified files
```bash
git status
```

### Step 3: Stage and commit all changes
```bash
git add -A
git commit -m "chore: update app features and rebuild release APK"
```

### Step 4: Push to GitHub (`main` branch)
If the remote `origin` is not configured yet (first-time setup only):
```bash
git remote add origin https://github.com/mahmudul-hasan-exe/flatmate.git
git branch -M main
git push -u origin main
```

For all subsequent updates:
```bash
git push origin main
```

> **Note**: If the remote repository has new commits that are not in your local branch yet, run `git pull --rebase origin main` first, then run `git push origin main`.

### Step 5: Deploy Firestore Security Rules (only when `firestore.rules` changes)
```bash
npx -y firebase-tools@latest deploy --only firestore:rules --project flatmate-bd-2026
```
