# SIKAWAN

A cross-platform Flutter mobile application designed to streamline Teacher Working Group (KKG) governance, activity scheduling, cash bookkeeping, digital attendance, teaching material and photo archiving, meeting minutes, and professional self-reflection.

* **Repository:** `https://github.com/ArthurGvP123/sikawan`
* **Android APK Download:** [Google Drive APK SIKAWAN](https://drive.google.com/file/d/1_gl1RiTsG5wDAC0SMc8QlqCK_9gMsuto/view?usp=sharing)
* **Brand Logo Assets:** [Google Drive File Logo SIKAWAN](https://drive.google.com/file/d/11_m_e7DEEkKCXpggV7wEF39rYvSOjp5b/view?usp=drive_link)
* **User Manual:** [Google Docs User Guide SIKAWAN](https://docs.google.com/document/d/1lI_hHeue3OsJueYYOujeRR8IjuEGYh5l/edit?usp=sharing&ouid=113922251280812517857)

## About
SIKAWAN (Sistem Informasi Kegiatan dan Wawasan) digitalizes teacher collaboration and KKG administration. All group workflows live in a single mobile app, spanning cross-group calendars, Admin and Member role management, real-time cash ledgers, scheduled attendance, and automated bulk export to Excel, PDF, and ZIP archives.

## Key Features
* **Authentication & Self-Service Profile:** Email/Password sign-in and registration with profile editing and 1:1 cropped avatars uploaded to Cloudinary.
* **Group & Role Management:** 6-character random group code creation (`A-Z0-9`), code-based joining, member search, and `Admin` / `Anggota` role promotion, demotion, and removal.
* **Unified Calendar (`TableCalendar`):** Cross-group agenda view on the Home screen and per-group single-day or date-range (`isRange`) activity management with archive filtering.
* **Group Cash Bookkeeping:** Real-time `Pemasukan` (Income) and `Pengeluaran` (Expense) transaction logging with automated balance calculation.
* **Scheduled Attendance:** Admin-configured attendance windows, automatic group broadcast notifications, and live `Sudah Hadir` / `Belum Hadir` tracking.
* **Documentation & Foldered Materials:** 2-column masonry photo gallery and document repository (`pdf`, `doc`, `docx`, `ppt`, `pptx`, `xls`, `xlsx`, `txt`) with default `Materi` and `Praktik` folders, breadcrumb navigation, Cloudinary storage, and local downloads to `Download/SiKawan`.
* **Autosaved Minutes & Reflections:** Writing editors with periodic `SharedPreferences` draft persistence (every 3s for minutes, 5s for reflections) and Unicode PDF export (`Roboto`).
* **Bulk Group Data Export:** Monthly activity selection exporting global and attendance `.xlsx` sheets, PDFs, reconstructed material folders, photos, and `.zip` packages.

## Tech Stack
* **Framework & Language:** Flutter SDK 3.10, Dart
* **Backend as a Service:** Firebase (Core, Authentication, Cloud Firestore)
* **Media & HTTP:** Cloudinary Public, Dio, HTTP, Image Picker, Image Cropper, File Picker
* **Calendar, Local Storage, & Export:** TableCalendar, Intl, SharedPreferences, PDF, Excel, Archive, Path Provider, Permission Handler
* **UI, Motion, & Tooling:** Google Fonts, Flutter Animate, Flutter Staggered Grid View, Cupertino Icons, Flutter Dotenv, Flutter Launcher Icons, Flutter Lints

## Prerequisites and Environment Configuration
Ensure Flutter SDK (v3.10 or higher recommended) is installed and Firebase configurations (`android/app/google-services.json` and `lib/firebase_options.dart`) are in place, then create a `.env` file in the project root (declared as a Flutter asset in `pubspec.yaml` and excluded via `.gitignore`) with the following placeholders:

```env
CLOUDINARY_CLOUD_NAME="your-cloudinary-cloud-name"
CLOUDINARY_UPLOAD_PRESET="your-unsigned-upload-preset"
```

## Installation and Local Development
```bash
# Clone the repository
git clone https://github.com/ArthurGvP123/sikawan.git

# Navigate to the project directory
cd sikawan

# Install dependencies
flutter pub get

# Run on an attached device or emulator
flutter run
```

## Available Commands
```bash
# Build Android release APK
flutter build apk --release

# Run static Dart analysis
flutter analyze

# Run Flutter tests
flutter test
```

## Directory Structure
```text
lib/
├── firebase_options.dart        # FlutterFire platform configuration (Android, iOS, Web)
├── main.dart                    # Firebase/dotenv bootstrap, SiKawanApp, and AuthWrapper
├── models/                      # Data models (User, Group, Activity, Attendance, Finance, Notification)
├── screens/                     # Primary screens (Splash, Login, Register, Welcome, Home, Group, Finance, Info, Profile, About, Export)
│   └── sub_screens/             # 5 activity tab views plus Minutes and Reflection editors/detail views
├── services/                    # Service layer (AuthService, GroupService, FinanceService, NotificationService, PermissionService)
├── theme/                       # Material 3 AppColors and AppTheme
└── widgets/                     # Shared UI widgets (SiKawanHeader, SiKawanSidebar, SiKawanButton, DoubleBackPopScope, SubtleAnimatedBackground)
```

## Documentation
Explore the complete project documentation in the `documentation/` directory for business context, system architecture, data design, and user instructions:
* [BRD (Business Requirements Document)](./documentation/BRD.md): Review business objectives, project scope, stakeholder RACI matrix, and business constraints.
* [PRD (Product Requirements Document)](./documentation/PRD.md): Understand user personas, user stories, prioritized functional requirements, and non-functional standards.
* [BPMN (Business Process Model)](./documentation/BPMN.md): Inspect *As-Is* vs *To-Be* workflows and diagrams for six critical system sub-processes.
* [FSD (Functional Specification Document)](./documentation/FSD.md): Explore the Flutter mobile architecture, screen RBAC map, module specifications, error handling, and known limitations.
* [ERD & Data Dictionary](./documentation/ERD.md): Reference the nested Cloud Firestore schema, entity relationships, `SharedPreferences` keys, and composite index requirements.
* [API Specification](./documentation/API_Spec.md): Check integration contracts for Cloudinary Public, Dio/HTTP downloads, Firebase Auth, Cloud Firestore, and non-200 error handling.
* [RTM (Requirements Traceability Matrix)](./documentation/RTM.md): Trace end-to-end alignment across business objectives, requirements, BPMN flows, code modules, and acceptance criteria.
* [User Guide](./documentation/User_Guide.md): Follow step-by-step tutorials and how-to guides for both KKG Admins and Members.

## Screenshots

**Home & Cross-Group Calendar (Home)**

![Home](<./documentation/screenshots/5 Home.webp>)

---

**Group Workspace & Activity Calendar (In Group Home)**

![In Group Home](<./documentation/screenshots/12 In Group Home.webp>)

---

**Group Information & Member Roles (Group Information)**

![Group Information](<./documentation/screenshots/16 Group Information.webp>)

---

**Group Financial Tracking**

![Group Financial Tracking](<./documentation/screenshots/17 Group Financial Tracking.webp>)

---

**Scheduled Activity Attendance**

![Activity Attendance](<./documentation/screenshots/19 Activity Attendance.webp>)

---

**Documentation Gallery**

![Documentation Gallery](<./documentation/screenshots/20 Activity Documentation Gallery.webp>)

---

**Foldered Document Archive**

![Document Archive](<./documentation/screenshots/21 Acitivity Document Archive.webp>)

---

**Minutes of Meeting Editor (Autosave)**

![Write MoM](<./documentation/screenshots/26 Write MoM.webp>)

---

**Self-Reflection Journal (Self Improvement)**

![Self Improvement](<./documentation/screenshots/28 Activity Self Improvement.webp>)

---

**Bulk Group Data Export**

![Group Data Export](<./documentation/screenshots/32 Group Data Export.webp>)

---

**Exported ZIP, Excel, & PDF Output**

![Export Output](<./documentation/screenshots/33 Example Data Export.webp>)
