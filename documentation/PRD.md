# Product Requirements Document (PRD) for SIKAWAN

This document defines the product vision, user personas, user stories, functional requirements, and non-functional standards for the **SIKAWAN** mobile application.

## 1. Document Information
* **Product Name:** SIKAWAN (Sistem Informasi Kegiatan dan Wawasan)
* **Release Version:** `1.0.0+1` (`pubspec.yaml`) / `v2.1 Stable Release` (UI label)
* **Primary Tech Stack:** Flutter SDK (`^3.10.0`), Dart, Firebase Auth (`^6.1.4`), Cloud Firestore (`^6.1.2`), Cloudinary Public (`^0.23.1`), TableCalendar (`^3.2.0`), SharedPreferences (`^2.2.2`), PDF (`^3.10.7`), Excel (`^4.0.0`), Archive (`^3.3.7`), Dio (`^5.9.1`)
* **Related Documents:** `BRD.md`, `BPMN.md`, `FSD.md`, `ERD.md`, `API_Spec.md`, `RTM.md`

## 2. Background and Problem Statement
Teachers participating in Teacher Working Groups (KKG) need a lightweight yet complete mobile workspace to coordinate meetings, record attendance, track group cash, share lesson modules, and document pedagogical reflections. Previously, files and announcements were scattered across chat apps, making it difficult to compile formal reports or thesis research evidence. SIKAWAN consolidates the entire KKG workflow into a single Android/iOS application.

## 3. User Personas
* **Persona 1 (KKG Chairperson / Organizer - Admin):** Needs full control to create KKG groups, distribute invite codes, schedule agendas, open attendance windows, record cash flows, manage member roles, and archive or export activity reports.
* **Persona 2 (Participating Teacher - Member):** Needs an easy way to join groups via code, receive broadcast group notifications, monitor schedules on calendars and cash balances in real time, submit attendance on time, download teaching materials, write meeting minutes, log self-reflections, and export activity reports.
* **Persona 3 (Academic Researcher / Field Evaluator):** Needs clean bulk exports (`.xlsx`, `.pdf`, photos, foldered materials, and `.zip` archives) accessed via an in-group account as verifiable evidence for the UNNES PJKR Master's thesis study, with researcher and supervisor credits displayed on `AboutScreen`.
* **Persona 4 (New / Unauthenticated User - Guest):** A teacher who has not yet signed in or completed their `users/{uid}` profile document; access is strictly gated to `SplashScreen`, `LoginScreen`, and `RegisterScreen` before viewing any home or group screens.

## 4. User Stories and Acceptance Criteria

### US-01: Account Authentication and Profile Completion
As a new teacher, I want to register and sign in with my email and password while providing my full name and school institution so my identity is clear within KKG groups.
* `SplashScreen` displays a 3.5-second intro before `AuthWrapper` verifies login state and Firestore `users/{uid}` completeness; incomplete profiles are routed to `RegisterScreen`.
* New users enter Full Name, Email, Institution, and Password in `RegisterScreen` and navigate straight to `HomeScreen` (or tap `"Batal dan Kembali"`).
* Users signing in via `LoginScreen` pass through `WelcomeScreen` (`v2.1 Stable Release`) before entering `HomeScreen`, while active sessions in `AuthWrapper` open `HomeScreen` directly; top-level screens are guarded by `DoubleBackPopScope` (double-back within 2s to exit).

### US-02: Group Creation, Code Joining, and Member Management
As an organizer or member, I want to create groups with unique codes or join via code and manage member roles so KKG governance stays structured.
* Creating a group generates a random 6-character uppercase alphanumeric `groupId` and assigns the creator as `Admin`.
* Users entering a valid 6-character code join as `Anggota` and are prevented from duplicate membership.
* On `GroupInfoScreen`, Admins can edit group name/description, copy the invite code, search members, remove members, and promote/demote roles, with a safeguard preventing the last Admin from leaving before promoting another member.

### US-03: Unified Activity Calendar and Agenda Management
As a KKG member, I want to view all scheduled agendas on both the Home calendar and group calendar so I never miss a meeting.
* `HomeScreen` renders a `TableCalendar` aggregating activities across all joined groups, and tapping a blue-dotted date opens an event detail dialog showing each source group badge.
* Inside `GroupScreen`, activities are split into `Kegiatan Aktif` and `Arsip Kegiatan` (a collapsible `ExpansionTile` with archive title search).
* Admins can add single-day or date-range (`isRange`) activities, archive activities (moving dates to yesterday), or permanently delete activities; adding an activity automatically triggers a group-wide notification.

### US-04: Group Cash Bookkeeping
As a KKG organizer, I want to record group income and expenses and display the balance transparently to every member.
* Only `Admin` users see the add transaction (`+`) button on `GroupFinanceScreen`.
* Transactions support `Pemasukan` (Income) and `Pengeluaran` (Expense) types, rupiah amounts, descriptions, and dates.
* The summary card displays real-time Total Cash, Income, and Expense totals from the `finances` sub-collection.

### US-05: Time-Boxed Activity Attendance
As an Admin and KKG Member, I want to configure and submit attendance within scheduled windows so participation records remain accurate.
* Before the start time (`!isStarted`), Admins can configure start and end times, which also broadcasts an `"Absensi dibuka!"` notification.
* Members and Admins can tap `"Klik untuk Hadir"` during the active window (`isStarted && !isExpired`) to record attendance in `attendance/{uid}`.
* Real-time lists separate members into `Sudah Hadir` (Present) and `Belum Hadir` (Not Yet Present).

### US-06: Documentation Gallery and Foldered Material Repository
As a KKG user, I want to upload activity photos and organize teaching files into folders so archives are easy to browse and download.
* `DocumentationView` renders a 2-column staggered photo grid, supports gallery uploads to Cloudinary (`activity_docs`), downloads to `Download/SiKawan`, and deletion by owner or Admin.
* `MaterialView` automatically ensures default `Materi` and `Praktik` folders exist at root, supports root folder creation (the `+` button inside sub-folders launches file selection directly), folder deletion via *long press*, breadcrumb navigation, document uploads (`pdf`, `doc`, `docx`, `ppt`, `pptx`, `xls`, `xlsx`, `txt`) to Cloudinary (`activity_materials`), local downloads via Dio, and file deletion by owner or Admin.

### US-07: Autosaved Minutes & Reflection Editors and PDF Export
As a participating teacher, I want to write meeting minutes and self-reflections with automatic local draft saving and PDF export so my writing is preserved cleanly.
* `NoteEditorScreen` autosaves drafts every 3 seconds to `SharedPreferences` (`draft_title_*`, `draft_content_*`), while `SelfDevEditorScreen` autosaves every 5 seconds (`selfdev_title_*`, `selfdev_content_*`).
* Unpublished local drafts appear as recovery cards in the Minutes/Reflection lists and can be manually deleted.
* Any published minute or reflection can be read in full (`NoteDetailScreen` / `SelfDevDetailScreen`), edited by its owner, deleted by owner or Admin, and exported as a multi-page Unicode (`Roboto`) PDF to `Download/SiKawan`.

### US-08: Bulk Group Export, Notifications, Profile, and About Credits
As an organizer or researcher, I want to export selected activities into a compressed archive, receive and manage notifications, view researcher credits, and update my personal profile independently.
* `ExportDataScreen` groups activities by month, supports select-all/monthly/individual selection, and produces `rekap_kegiatan_*.xlsx`, `rekap_absensi_*.xlsx`, `Dokumentasi` photos, reconstructed `Materi` folders, `Notulensi` and `Hasil Refleksi` PDFs, and a `.zip` package in `Download/SiKawan`.
* `SiKawanHeader` shows a red badge indicator for unread notifications in `users/{uid}/notifications`, and tapping a notification marks it read and deletes it (`markAsRead`).
* `ProfileScreen` / `GroupvProfileScreen` lets users update name and institution (email is read-only), crop a 1:1 profile photo (Cloudinary `profile_pictures`), delete their avatar, or sign out; `AboutScreen` presents lead researcher (`Dista.png`), supervisor (`Dosen.png`), and app credits.

## 5. Prioritized Functional Requirements (MoSCoW)
| ID | Requirement Name | Priority | Business Source |
| :--- | :--- | :--- | :--- |
| **FR-01** | Email/Password Authentication & Profile Verification | Must Have | BR-01, BR-08 |
| **FR-02** | Group Management (Create, Join Code, Roles, Leave/Delete) | Must Have | BR-01 |
| **FR-03** | Cross-Group Unified Calendar & Activity CRUD/Archive | Must Have | BR-02 |
| **FR-04** | Group Cash Bookkeeping (Income & Expense) | Must Have | BR-03 |
| **FR-05** | Scheduled Activity Attendance Configuration & Check-In | Must Have | BR-04 |
| **FR-06** | Documentation Gallery & Foldered Material Archive (Cloudinary & Dio) | Must Have | BR-05 |
| **FR-07** | Minutes & Reflection Editors (Local Autosave & PDF Export) | Should Have | BR-06 |
| **FR-08** | Bulk Group Data Export to Excel, PDF, & ZIP Archive | Should Have | BR-07 |
| **FR-09** | Broadcast Notification Panel, Self-Service Profile (1:1 Crop), & About | Should Have | BR-08 |

## 6. Non-Functional Requirements (NFR)
* **UI Performance:** Built with Flutter native rendering, `IndexedStack` in `ActivityScreen` to preserve state across all 5 activity tabs, and `DoubleBackPopScope` to prevent accidental app exits.
* **Real-Time Synchronization:** Updates to group lists (`HomeScreen`), agendas (`GroupScreen`), cash ledgers (`GroupFinanceScreen`), attendance rosters (`AttendanceView`), galleries, materials, minutes, reflections, and notification badges (`SiKawanHeader`) stream automatically in real time via Cloud Firestore `.snapshots()` without manual refresh.
* **Session Persistence & Cross-Platform Compatibility:** Login sessions persist via Firebase Authentication (`authStateChanges`), with FlutterFire build configurations targeting **Android** (`min_sdk_android: 21`, Java 17), **iOS**, and **Web** (`firebase_options.dart`), and primary field distribution as an Android APK (*sideload*).
* **Visual Design & Motion Standards:** Applies **Material 3** (`useMaterial3: true`), consistent theme tokens (`AppColors`, `AppTheme`), micro-animations (`flutter_animate`), animated canvas backdrops (`SubtleAnimatedBackground`), masonry photo layouts (`flutter_staggered_grid_view`), and adaptive app icons (`flutter_launcher_icons`).
* **Localization & Typography:** Indonesian date and currency formatting (`id_ID`, `Rp `) paired with `Plus Jakarta Sans` (`GoogleFonts`) UI typography and Unicode PDF fonts (`Roboto-Regular.ttf`, `Roboto-Bold.ttf`).
* **Client-Side Media Compression:** Profile avatars are compressed (`imageQuality: 70`, 1:1 crop at `compressQuality: 80` JPEG) and documentation photos are compressed (`imageQuality: 60`) prior to Cloudinary upload to save field bandwidth and speed up uploads.
* **Local Draft Resilience:** Minutes and reflection editors persist drafts periodically to `SharedPreferences` to protect long-form text during connectivity drops.
* **On-Device Bulk Export Resilience:** Generation of `.xlsx` workbooks, A4 `pw.MultiPage` PDFs, and `.zip` archives runs completely on-device (`ExportDataScreen`), featuring per-file download error isolation and filename character sanitization for PDFs and export folders.
* **Client Configuration Security & Authorization Boundaries:** Cloudinary credentials (`CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET`) are loaded from `.env` via `flutter_dotenv` without hardcoding or embedding an API secret (*unsigned upload preset*), while production data security relies on server-side *Firestore Security Rules*.
* **Device Permission Compatibility:** Adaptive Android 13+ and iOS camera/storage permission handling via `PermissionService` and `AndroidManifest.xml` (`CAMERA`, `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`).
