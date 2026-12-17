# Business Requirements Document (BRD) for SIKAWAN

This document defines the business objectives, Teacher Working Group (KKG) governance challenges, project scope, stakeholder analysis, and core business requirements for the **SIKAWAN** mobile application.

## 1. Document Control and Metadata
* **Project Name:** SIKAWAN (Sistem Informasi Kegiatan dan Wawasan)
* **Document Version:** 1.0
* **Status:** Approved (Aligned with Field Release & APK Distribution)
* **Development Period:** September 25, 2025 to May 10, 2026
* **Target Platform:** Android & iOS (Flutter Cross-Platform)
* **Distribution Artifact:** Android APK ([Google Drive APK SIKAWAN](https://drive.google.com/file/d/1_gl1RiTsG5wDAC0SMc8QlqCK_9gMsuto/view?usp=sharing))
* **Source Repository:** `https://github.com/ArthurGvP123/sikawan`

## 2. Executive Summary
Conventional management of Teacher Working Groups (KKG) relies heavily on fragmented paper sign-in sheets, chat threads, and personal laptops. As a result, meeting schedules get buried, cash balances lack visibility, attendance records are difficult to verify, and teaching materials, meeting minutes, and teacher self-reflections are easily lost.

**SIKAWAN** addresses these issues as an integrated mobile application that brings order, transparency, and continuity to KKG operations. It supports code-based group creation, centralized calendar scheduling, cash bookkeeping, time-boxed attendance, cloud photo and foldered material archiving, autosaved minutes and reflections, and bulk reporting into Excel, PDF, and ZIP packages.

## 3. Business Objectives and Success Metrics
| Objective ID | Business Objective | Success Indicator |
| :--- | :--- | :--- |
| **OBJ-01** | Digitalize KKG group and membership governance | Organizers create groups with unique 6-character codes and manage `Admin` and `Anggota` roles in real time |
| **OBJ-02** | Unify KKG activity schedules transparently | All cross-group and internal group agendas appear on interactive `TableCalendar` views |
| **OBJ-03** | Establish transparent cash and attendance tracking | Members view live cash balances (`Pemasukan`/`Pengeluaran`) and check in during Admin-defined windows |
| **OBJ-04** | Preserve teaching materials, photos, and meeting minutes | Activity photos, folder-structured materials, and meeting minutes are stored in the cloud and downloadable |
| **OBJ-05** | Foster a culture of teacher reflection and growth | Teachers write self-reflection notes per activity with local autosave and PDF export |
| **OBJ-06** | Simplify administrative reporting and thesis research | Admins and members export selected activities into structured Excel, PDF, media, and `.zip` packages |

## 4. Project Scope

### In-Scope
* Email/Password registration and login alongside self-service profile updates (name, institution, and 1:1 cropped avatar uploaded to Cloudinary).
* Group creation with unique 6-character codes, code-based joining, group info editing, role management (`Admin` vs `Anggota`), and leave/delete group rules.
* Unified calendars on the Home screen (cross-group) and inside each group, covering single-day/date-range activity creation, archiving, deletion, and broadcast notifications.
* Group cash transaction logging (`Pemasukan` and `Pengeluaran`) by Admins with real-time balance computation.
* Five modules inside every activity: scheduled attendance, documentation photo gallery (Cloudinary), folder-based material repository (`Materi`, `Praktik`, and custom folders), meeting minutes editor with local autosave and PDF export, and self-reflection editor with local autosave and PDF export.
* Bulk export of selected activities to local `Download/SiKawan` folders and `.zip` archives.
* In-app researcher identity and academic credit page (`AboutScreen`) supporting the UNNES PJKR Master's thesis study, custom brand logo and adaptive app icon design, and standalone Android APK (*sideload*) packaging paired with an official user manual.

### Out-of-Scope
* Real-time group chat or threaded discussion comments.
* Digital payment gateway integration for automated membership dues.
* GPS geofencing or QR code scanning for attendance verification.
* Standalone web admin dashboard outside the mobile application.
* Automated deletion of physical media files on Cloudinary servers when Firestore references are deleted.
* Active Google Sign-In button on the v1.0.0+1 login screen.
* OS-level background push notifications (via Firebase Cloud Messaging / FCM) outside the in-app notification panel.
* Manual Admin approval queue for joining groups or NIP/NUPTK teacher credential verification during sign-up.
* Forms to edit saved activity details (only archiving and permanent deletion are supported) or edit/delete recorded cash transactions.

## 5. Stakeholder Analysis and RACI Matrix
| Role | Actor Description | Primary System Responsibilities |
| :--- | :--- | :--- |
| **KKG Admin** | KKG chairperson or core organizer (group creator or promoted member) | Creates/edits group info, manages member roles, creates/archives/deletes activities, opens attendance windows, records cash transactions, moderates content |
| **KKG Member** | Participating teacher joining via group code | Marks attendance within active windows, uploads documentation and materials, writes minutes and reflections, monitors schedules and cash, exports reports |
| **Researcher & Developer** | UNNES PJKR Master's student (Dhimas Adista, S.Pd.), Academic Supervisor (Dr. Ranu Baskora Aji Putra, S.Pd., M.Pd.), and App Developer | Maintains Firebase and Cloudinary infrastructure, distributes APK releases, and evaluates research instrument effectiveness |

### Key Activity RACI Matrix
| Activity | KKG Admin | KKG Member | Researcher / Developer |
| :--- | :---: | :---: | :---: |
| Group & Role Management | R, A | I | C |
| Activity Scheduling & Attendance Setup | R, A | I | I |
| Group Cash Bookkeeping | R, A | I | I |
| Attendance Check-In & Self-Reflection | R | R, A | I |
| Material, Photo & Minutes Uploads | R, A | R | I |
| Activity Data Report Export | R, A | R | C |
| Cloud Infrastructure & APK Maintenance | I | I | R, A |

*(Legend: R = Responsible, A = Accountable, C = Consulted, I = Informed)*

## 6. Business Requirements
* **BR-01 (Code-Based Group & Role Management):** The system must allow users to create KKG groups with unique 6-character codes, join via code, enforce role differences between `Admin` and `Anggota`, and protect leadership continuity by blocking the last Admin from leaving until a replacement is promoted.
* **BR-02 (Cross-Group Scheduling & Calendar):** The system must display agendas from all joined groups on the Home calendar while providing dedicated calendars and archives inside each group.
* **BR-03 (Group Cash Transparency):** The system must let Admins record income and expense entries and display real-time balances to all group members.
* **BR-04 (Time-Boxed Scheduled Attendance):** The system must allow Admins to configure attendance start and end times so member check-ins occur within active windows.
* **BR-05 (Foldered Documentation & Material Preservation):** The system must store activity photos and teaching files in cloud storage with structured folders and local download capability.
* **BR-06 (Draft-Safe Minutes & Reflection Editors):** The system must provide meeting minutes and self-reflection editors with periodic local draft saving to prevent data loss if the app closes.
* **BR-07 (Packaged Administrative Report Export):** The system must convert selected activity data into Excel summaries, PDF minutes and reflections, media copies, and a consolidated `.zip` archive.
* **BR-08 (Group Broadcast Notifications & Self-Service Profile):** The system must notify members when new activities or attendance windows open, and let users update profiles and avatars independently.

## 7. Business Constraints and Assumptions
* **Internet Connectivity:** Firestore synchronization, Cloudinary uploads, and data exports require active internet access (local draft typing in `SharedPreferences` works offline).
* **Cloud Media Quota & Retention:** Media uploads rely on Cloudinary's unsigned upload preset quota; deleting an item in the app removes only its Firestore reference, not the underlying Cloudinary asset.
* **Device Storage Permissions:** Downloading media/materials and exporting PDF/Excel/ZIP files require user-granted Android/iOS storage permissions via `permission_handler`.
* **Email/Password Authentication Assumption:** In this release, sign-in relies strictly on Email and Password credentials managed by users.
* **Append-Only Cash Ledger Assumption:** Recorded financial transactions are permanent in this release to preserve auditability (no edit or delete transaction UI is provided).
* **Client Clock Dependency for Attendance:** Attendance window validation relies on the client device's local clock (not server time) and assumes attendance windows apply to the same calendar date on which the Admin saves the configuration.
* **Non-Store Distribution (*Sideload* APK):** The app is distributed directly as an Android APK via Google Drive for field research purposes (outside Google Play Store and Apple App Store), requiring Android users to allow installation from external sources.
* **Firebase Quota & Security Dependency:** Authentication reliability and real-time data synchronization are subject to Google Firebase service quotas and server-side *Firestore Security Rules* enforcement.
* **Invite Code Confidentiality Assumption:** Group membership access control relies on Admins and members keeping the 6-character invite code confidential within the intended KKG community.
