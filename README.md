# FlatMate (ফ্ল্যাটমেট)

**FlatMate** একটি শেয়ার্ড ফ্ল্যাট ও মেস ম্যানেজমেন্ট অ্যান্ড্রয়েড অ্যাপ, যা **Flutter** এবং **Cloud Firestore (`flatmate-bd-2026`)** দিয়ে তৈরি। অ্যাপটির সম্পূর্ণ ইন্টারফেস **বাংলায় (Bangla)** এবং **Monochrome Bento Minimal** ডিজাইন সিস্টেমে সাজানো।

---

## প্রধান ফিচারসমূহ (Key Features)

- **হোম ও ৫ মাসের ফিল্টার (`হোম`, `সদস্য`, `রিপোর্ট`)**:
  - **ম্যানেজার ভিউ**: মাসের মোট ফ্ল্যাট খরচসহ কাঁচাবাজার, বাসা ভাড়া, বিদ্যুৎ, গ্যাস, পানি, ইন্টারনেট ও বুয়া বিলের আলাদা খাতওয়ারি হিসাব।
  - **সদস্য ভিউ**: সদস্যের নিজস্ব মোট খরচ (`মোট খরচ হয়েছে`), পুরো ফ্ল্যাটের মোট খরচ (`মোট ফ্ল্যাট খরচ`), এবং ব্যক্তিগত খাতভিত্তিক ব্রেকডাউন (`বাসা ভাড়া`, `খাবারের টাকা`, `অন্যান্য বিল`)। যেকোনো সদস্যের নামে ট্যাপ করলে তার পূর্ণ খাতওয়ারি হিসাব দেখা যায়।
  - **গ্যাস সিলিন্ডার ট্র্যাকার**: সর্বশেষ গ্যাস সিলিন্ডার আনার তারিখ সংরক্ষণ ও প্রদর্শন।
- **আলাদা খাবারের ফান্ড ও বাজারের হিসাব (`হিসাব`)**:
  - **খাবারের টাকা পরিশোধ**: কে কত টাকা খাবারের ফান্ডে জমা দিয়েছেন (`মোট জমা`), বাজার বাবদ কত খরচ হয়েছে (`মোট খরচ`), এবং ফান্ডে কত টাকা অবশিষ্ট আছে (`অবশিষ্ট আছে`) তার স্বচ্ছ হিসাব।
  - **কাঁচাবাজার / বাজার**: খাবারের জমা টাকা থেকে সম্পূর্ণ আলাদা রেখে কে কত টাকার বাজার করেছেন তার হিসাব।
  - **ভাড়া ও ইউটিলিটি বিল**: বাসা ভাড়া, কারেন্ট, গ্যাস, পানি ও ওয়াইফাই বিলের স্ট্যাটাস ও প্রগ্রেস বার।
  - **পরিশোধ ও বকেয়া (বাজারের টাকা ফেরত)**: ম্যানেজার ছাড়া অন্য কোনো সদস্য নিজের টাকা দিয়ে বাজার করলে **কে দিচ্ছেন (ম্যানেজার)** → **কে পাচ্ছেন (যিনি বাজার করেছেন)** ডিফল্ট অপশনের মাধ্যমে ম্যানেজার সহজেই সেই টাকা ফেরত দেওয়ার এন্ট্রি করতে পারেন।
- **রোল ও সদস্য ব্যবস্থাপনা**:
  - ফোন নম্বর ও পাসওয়ার্ড দিয়ে লগইন/রেজিস্ট্রেশন এবং লোকাল সেশন সংরক্ষণ (`SharedPreferences`), যাতে অ্যাপ বন্ধ করলেও বারবার লগইন করতে না হয়।
  - ফ্ল্যাট ইনভাইট কোড শেয়ার, অফলাইন সদস্য যোগ এবং কনফার্মেশন ডায়ালগসহ একমাত্র ম্যানেজার পরিবর্তনের ড্রপডাউন।
- **নোটিফিকেশন কন্ট্রোল ও অটো-ক্লিনআপ**:
  - সেটিংস থেকে **নতুন খরচ ও বিলের নোটিফিকেশন**, **বকেয়া পরিশোধের নোটিফিকেশন**, এবং **মাসিক রিপোর্ট সারাংশ** আলাদাভাবে বন্ধ বা চালু করা যায়। বন্ধ করলে ফোনে ও ইন-অ্যাপে সেই নোটিফিকেশন আসা বন্ধ থাকে এবং পুনরায় চালু করলে নতুন নোটিফিকেশন স্বাভাবিকভাবে আসে।
  - স্বয়ংক্রিয় ডেটা রিটেনশন: সর্বশেষ **৭ দিনের** নোটিফিকেশন এবং সর্বশেষ **৫ মাসের** হিসাব সংরক্ষিত থাকে; পুরোনো ডেটা স্বয়ংক্রিয়ভাবে মুছে যায়।

---

## ডাউনলোড APK (Download Release APK)

সর্বশেষ বিল্ড করা রিলিজ APK ফাইলটি রিপোজিটরির নিচের পাথে পাওয়া যাবে:

- [`release/FlatMate.apk`](release/FlatMate.apk)

---

## টেক স্ট্যাক ও প্রজেক্ট স্ট্রাকচার (Tech Stack & Structure)

- **Framework**: Flutter (Material 3, `Provider`)
- **Backend**: Firebase Core & Cloud Firestore (`asia-south1`, `firestore.rules`)
- **Local Storage & Notifications**: `shared_preferences`, `flutter_local_notifications`, `connectivity_plus`
- **Typography & Icons**: `Hind Siliguri` (বাংলা সংখ্যা `০–৯` ও `৳` ফরম্যাটিং) এবং `Iconly` আইকন

```text
├── android/                  # Android Gradle, manifest এবং অ্যাপ লঞ্চার আইকন কনফিগারেশন
├── assets/                   # ফন্ট, লোগো (`assets/icon/app_logo.png`) ও লোকাল অ্যাসেট
├── lib/
│   ├── controllers/          # FlatMateController ও SettingsController
│   ├── core/                 # থিম, টাইপোগ্রাফি, বাংলা লোক্যালাইজেশন ও কমন উইজেট
│   ├── models/               # ডোমেইন মডেল ও MonthlySummary ক্যালকুলেশন ইঞ্জিন
│   ├── screens/              # Home, Accounts, Settings, Reports, Sheets ও Widgets
│   └── services/             # FirebaseRepository, LocalNotificationService, RealTimeClock
├── release/
│   └── FlatMate.apk          # শেয়ার ও ইনস্টল করার প্রস্তুত Android Release APK
├── test/                     # ইউনিট ও উইজেট টেস্টসমূহ
└── firestore.rules           # ডিপ্লয় করা Cloud Firestore Security Rules
```

---

## লোকাল রান ও নতুন APK তৈরির নিয়ম (Build & Run Guide)

### ১. ডিপেন্ডেন্সি ইনস্টল ও কোড যাচাই
```bash
flutter pub get
flutter analyze
flutter test
```

### ২. নতুন Release APK তৈরি এবং `release/` ফোল্ডারে আপডেট করা
```bash
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk release/FlatMate.apk
```

### ৩. সংযুক্ত ফোনে সরাসরি ইনস্টল করা
```bash
flutter devices
flutter install -d <DEVICE_ID>
```

---

## GitHub-এ কোড ও নতুন APK পুশ করার গাইড (How to Push to GitHub)

প্রজেক্টে কোনো পরিবর্তন করার পর নতুন APK বানিয়ে GitHub-এ পুশ করতে নিচের ধাপগুলো অনুসরণ করুন:

### ধাপ ১: কোড চেক ও নতুন Release APK তৈরি করুন
```bash
flutter analyze && flutter test
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk release/FlatMate.apk
```

### ধাপ ২: কোন কোন ফাইল পরিবর্তন হয়েছে তা দেখুন
```bash
git status
```

### ধাপ ৩: সব পরিবর্তন Stage ও Commit করুন
```bash
git add -A
git commit -m "chore: update app features and rebuild release APK"
```

### ধাপ ৪: GitHub-এ পুশ করুন (`main` ব্রাঞ্চ)
যদি আগে থেকে `origin` যুক্ত করা না থাকে (শুধুমাত্র প্রথমবার):
```bash
git remote add origin https://github.com/mahmudul-hasan-exe/flatmate.git
git branch -M main
git push -u origin main
```

পরবর্তী প্রতিবার আপডেট পুশ করতে শুধুমাত্র নিচের কমান্ডটি চালান:
```bash
git push origin main
```

> **নোট**: যদি রিমোটে আগে থেকেই নতুন কোনো কমিট থাকে, তবে পুশ করার আগে `git pull --rebase origin main` চালিয়ে তারপর `git push origin main` দিন।

### ধাপ ৫: Firestore Security Rules ডিপ্লয় (শুধুমাত্র `firestore.rules` পরিবর্তন হলে)
```bash
npx -y firebase-tools@latest deploy --only firestore:rules --project flatmate-bd-2026
```
