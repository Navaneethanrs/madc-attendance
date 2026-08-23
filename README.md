# MADC – Club Attendance Portal

Complete source code for the MADC (Mobile Application and App Development Club)
attendance system: a Node.js/Express/MongoDB backend and a Flutter mobile app for
scanning ID cards, marking attendance, and administering the club roster.

```
madc-attendance/
├── backend/     Node.js + Express + MongoDB API
├── mobile/      Flutter app source (lib/ + pubspec.yaml)
├── data/        Your uploaded member list (members.csv)
└── README.md    You are here
```

> **Why there's no APK in this download:** building an Android APK requires the
> Flutter SDK, Android SDK, and Gradle running on a real machine with internet
> access — none of which are available in the sandbox that generated this code.
> Follow the steps below (about 15 minutes) on your own laptop to get a working
> APK. Every step is copy-paste.

---

## 1. Backend setup

### 1.1 Prerequisites
- Node.js 18+ installed
- A MongoDB database — easiest option: a free [MongoDB Atlas](https://www.mongodb.com/cloud/atlas/register) cluster (get a connection string), or a local `mongod`.

### 1.2 Install & configure

```bash
cd backend
npm install
cp .env.example .env
```

Edit `.env`:
```
MONGODB_URI=<your MongoDB connection string>
JWT_SECRET=<any long random string>
PORT=5000
DEFAULT_ADMIN_USERNAME=admin
DEFAULT_ADMIN_PASSWORD=<choose a password>
DEFAULT_SCANNER_USERNAME=scanner
DEFAULT_SCANNER_PASSWORD=<choose a password>
```

### 1.3 Create the login accounts

```bash
npm run seed:users
```

This creates one **admin** account and one **scanner** account using the
credentials from `.env`. Re-running it is safe (it just updates the passwords).

### 1.4 Import your member list

Your uploaded file (`data/members.csv`, a Google Form export with columns
`Timestamp, Email Address, name, roll no, dept, year, phone no, photo`) is
already handled by the importer — it matches columns by name, not position, so
it works with this file as-is or with a plain `Roll Number / Name` sheet.

```bash
node scripts/importMembers.js ../data/members.csv
```

Re-run this any time to add new members or update names/details — it upserts by
roll number and never creates duplicates. Duplicate roll numbers *within* the
file (this export has one: `25CSR067` / DIVIT S, submitted twice) are detected
and only the first occurrence is kept.

### 1.5 Run the server

```bash
npm start
```

You should see `MongoDB connected.` and `MADC Attendance API listening on port 5000`.
Visit `http://localhost:5000/api/health` to confirm it's alive.

Keep this running while you use the app. For real deployment (so the app works
outside your home Wi-Fi), deploy this `backend/` folder to a host like Render,
Railway, or a small VPS, and use that public URL in step 2.3.

---

## 2. Mobile app setup (Flutter)

### 2.1 Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed (`flutter doctor` should pass)
- Android Studio (for the Android SDK) or just the command-line SDK tools
- A physical Android phone (with USB debugging on) or an emulator

### 2.2 Scaffold the native Android project

The `mobile/` folder contains the Dart source only. Generate the native
Android/iOS wrapper around it:

```bash
cd mobile
flutter create --org com.madcclub --project-name madc_attendance .
```

This adds `android/`, `ios/`, etc. **without touching** the `lib/` and
`pubspec.yaml` already in this folder (it only fills in what's missing).

### 2.3 Add the camera permission

The scanner needs camera access. Open
`android/app/src/main/AndroidManifest.xml` and add this line just inside the
`<manifest>` tag (above `<application>`):

```xml
<uses-permission android:name="android.permission.CAMERA"/>
```

### 2.4 Point the app at your backend

Open `lib/config/api_config.dart` and set `defaultBaseUrl`:

- Testing on an **Android emulator**, backend running on the same machine:
  leave it as `http://10.0.2.2:5000/api` (this is the emulator's alias for
  "localhost on the host machine").
- Testing on a **physical phone** over Wi-Fi: use your computer's LAN IP,
  e.g. `http://192.168.1.20:5000/api` (find it with `ipconfig` / `ifconfig`).
  Phone and computer must be on the same Wi-Fi network.
- Using a **deployed backend**: use its public HTTPS URL, e.g.
  `https://madc-api.onrender.com/api`.

You can also change this later from inside the app: Login screen → **Server
Settings** — handy if you move between networks without rebuilding.

### 2.5 Install dependencies

```bash
flutter pub get
```

### 2.6 Run it (for testing during development)

```bash
flutter run
```

### 2.7 Build the release APK

```bash
flutter build apk --release
```

The APK will be at:
```
mobile/build/app/outputs/flutter-apk/app-release.apk
```

Copy that file to your phone (or `flutter install` while it's plugged in) and
install it.

---

## 3. Default login credentials

Whatever you set in `backend/.env` before running `npm run seed:users`:

| Role    | Username (example)             | Password (example)        |
|---------|---------------------------------|----------------------------|
| Admin   | `DEFAULT_ADMIN_USERNAME` value   | `DEFAULT_ADMIN_PASSWORD` value |
| Scanner | `DEFAULT_SCANNER_USERNAME` value | `DEFAULT_SCANNER_PASSWORD` value |

Change these any time by editing `.env` and re-running `npm run seed:users`, or
build an Admin "manage users" screen later if you want it self-service (not
included yet — see §5).

---

## 4. How duplicate-attendance protection actually works

- MongoDB has a **compound unique index** on `{ rollNumber, date }` in the
  `attendance` collection (`backend/models/Attendance.js`).
- Both the scan and manual-entry endpoints just try to `create()` an
  attendance document. If one already exists for that member+date, MongoDB
  itself rejects the insert (error code `11000`), and the API returns
  `409 Attendance already marked`.
- This means duplicates are impossible even if two operators scan the same
  student at the same moment from two different phones — the database is the
  single source of truth, not the app.

---

## 5. Making changes / rebuilding the APK later

This project is deliberately split so it's easy to hand back for changes:

- **Backend changes** (new fields, new routes, logic changes): edit files
  under `backend/`, restart with `npm start`. No APK rebuild needed unless the
  *app* also needs to change to use the new feature.
- **App changes** (UI, new screens, new flows): edit files under `mobile/lib/`,
  then just re-run `flutter build apk --release` to get a new APK — you do
  **not** need to redo the `flutter create` step again.

When you come back with a change request, describe it the same way you did the
original spec and the corresponding files will be updated — you'll still run
the same one-line rebuild command to get the new APK.

---

## 6. Test checklist (matches your Test 1–9)

| # | Action | Expected |
|---|--------|----------|
| 1 | Scan a valid member's ID | "Attendance Marked Successfully" bottom sheet |
| 2 | Scan the same ID again | "Already Marked" bottom sheet, no new DB row (verify in Atlas/Compass) |
| 3 | Manual entry, valid roll number | Correct name shown, "MARK ATTENDANCE" succeeds |
| 4 | Manual entry, invalid roll number | "Member Not Found" |
| 5 | Wrong admin password | "Invalid username or password." |
| 6 | Log in as scanner | Can scan + manual entry; Admin nav items are not present in that account's UI, and hitting `/api/members` POST/PUT/DELETE or `/api/attendance/present` with a scanner token returns `403` |
| 7 | Log in as admin | Present/Absent lists and dashboard stats populate |
| 8 | Add/edit/delete a member as admin | Reflected immediately in MongoDB and in the Members list |
| 9 | Mark attendance, then check from a second login/session | Present list shows it (data comes from the shared backend/DB, not local state) |

---

## 7. Project structure reference

```
backend/
├── models/          Member, Attendance, User (Mongoose schemas)
├── controllers/      Request handlers (business logic)
├── routes/            Express routers + role checks
├── middleware/       JWT auth + role guard
├── scripts/            seedUsers.js, importMembers.js
└── server.js           App entry point

mobile/lib/
├── config/             API base URL (persisted, editable in-app)
├── models/             Member, AttendanceRecord
├── services/           ApiClient, AuthService, AttendanceService, MemberService
├── theme/                MADC green/white branding
├── widgets/             Shared UI: header, stat cards, result sheets, offline banner
└── screens/
    ├── auth/            Splash, Login, Server Settings
    ├── scanner/          Dashboard, Scan (camera), Manual Entry
    └── admin/             Dashboard, Members (CRUD), Present, Absent, History, Import
```
