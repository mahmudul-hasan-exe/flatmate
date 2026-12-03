# FlatMate (ফ্ল্যাটমেট)

**FlatMate** is a shared-flat & mess management Android application built with Flutter and Cloud Firestore (`flatmate-bd-2026`), crafted around a **Monochrome Bento Minimal** design system exclusively in **বাংলা (Bangla)**.

---

## Key Features

- **Home Overview & 5-Month Filter**:
  - **Manager Card**: Shows total monthly outflow alongside separate totals for bazaar (`কাঁচাবাজার / বাজার`), house rent (`বাসা ভাড়া`), electricity (`বিদ্যুৎ বিল`), gas (`গ্যাস বিল`), water (`পানি বিল`), internet (`ইন্টারনেট ও ওয়াইফাই`), housekeeping (`বুয়া ও পরিচ্ছন্নতা`), and more.
  - **Member Personal Card**: Shows the member's own total spend (`মোট খরচ হয়েছে`), total flat outflow (`মোট ফ্ল্যাট খরচ`), and personal breakdown (`বাসা ভাড়া`, `খাবারের টাকা`, `অন্যান্য বিল`), with tap-to-view full category details.
  - **5-Month Data Filter & Gas Cylinder Tracker**: Filter across the last 5 months and track the latest gas cylinder refill date.
- **Separated Food Fund & Bazaar Accounting (`হিসাব`)**:
  - **খাবারের টাকা (`Food Money Paid`)**: Track how much each member contributed into the food pool (`মোট জমা`), total spent on bazaar (`মোট খরচ`), and remaining fund (`অবশিষ্ট আছে`) without mixing deposit amounts into expense ledgers.
  - **কাঁচাবাজার / বাজার (`Bazaar / Grocery`)**: Record bazaar purchases and who shopped (`বাজার করেছেন`), completely separated from member food-fund deposits.
  - **ভাড়া ও বিলসমূহ**: Individual category cards and member payment tracking (`দিয়েছেন / দেননি`).
  - **পরিশোধ ও বকেয়া (`Settlements`)**: Defaults to **Manager → Bazaar Buyer** reimbursement so when a non-manager member shops using personal money, the manager records the payback cleanly and settles dues to zero.
- **Role & Member Management**:
  - Phone + password authentication with offline local session persistence (`SharedPreferences`) so users stay logged in across restarts.
  - Flat invite code sharing, offline member onboarding, and sole-manager dropdown assignment with confirmation dialog.
- **Real-Time Local Notifications & Auto Cleanup**:
  - Instant Android OS notifications (`flutter_local_notifications`) for expenses, settlements, and member joins respecting user notification preferences.
  - Automatic retention cleanup: keeps the last **7 days** of notifications and the last **5 months** of flat accounting data, removing older records automatically.

---

## Download APK

The latest pre-built Android release APK is stored in:

- [`release/FlatMate.apk`](release/FlatMate.apk)

---

## Tech Stack & Project Structure

- **Framework**: Flutter (Material 3, `Provider`)
- **Database & Auth**: Cloud Firestore (`asia-south1`, validated by `firestore.rules`)
- **Notifications & Local Storage**: `flutter_local_notifications`, `shared_preferences`, `connectivity_plus`
- **Typography & Icons**: `Hind Siliguri` with Bengali numerals (`০–৯`) and `৳` BDT formatting; `Iconly` light/bold icons

```text
├── android/                  # Android Gradle, manifest, and launcher resources
├── assets/                   # Fonts and local assets
├── lib/
│   ├── controllers/          # FlatMateController & SettingsController
│   ├── core/                 # Theme, typography, Bangla l10n, UI components
│   ├── models/               # Domain models & MonthlySummary engine
│   ├── screens/              # Home, Accounts, Settings, Reports, Sheets, Widgets
│   └── services/             # FirebaseRepository, LocalNotificationService, RealTimeClock
├── release/
│   └── FlatMate.apk          # Shareable Android release APK
├── test/                     # Unit & widget tests
└── firestore.rules           # Deployed Cloud Firestore security rules
```

---

## Local Development, Testing & APK Build

### 1. Install dependencies & run checks
```bash
flutter pub get
flutter analyze
flutter test
```

### 2. Build a new Release APK
```bash
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk release/FlatMate.apk
```

### 3. Install on a connected Android device
```bash
flutter devices
flutter install -d <DEVICE_ID>
```

---

## Git & GitHub Push Guide

Follow these steps whenever updating the codebase and publishing a new APK to GitHub:

### 1. Check modified files
```bash
git status
```

### 2. Rebuild and update the release APK (if code or assets changed)
```bash
flutter analyze && flutter test
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk release/FlatMate.apk
```

### 3. Stage & commit changes
```bash
git add -A
git commit -m "chore: update FlatMate app and release APK"
```

### 4. Push to GitHub (`main` branch)
If `origin` is not added yet:
```bash
git remote add origin https://github.com/mahmudul-hasan-exe/flatmate.git
```
Push to GitHub:
```bash
git push -u origin main
```
For subsequent pushes:
```bash
git push origin main
```

### 5. Deploy Firestore Security Rules (if `firestore.rules` changed)
```bash
npx -y firebase-tools@latest deploy --only firestore:rules --project flatmate-bd-2026
```
