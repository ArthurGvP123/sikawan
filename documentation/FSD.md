# Functional Specification Document (FSD) for SIKAWAN

This document details the Flutter mobile interface architecture, screen navigation map, access control matrix (RBAC), functional module behaviors, error handling, known implementation limitations, and security rule recommendations for **SIKAWAN**.

## 1. System Overview and Architecture
SIKAWAN is built with **Flutter SDK (`^3.10.0`)** and **Dart** using a layered modular structure: `models/` for entity serialization, `services/` for Cloud Firestore, Firebase Auth, and OS permissions, `screens/` and `sub_screens/` for UI views, and `widgets/` plus `theme/` (`AppColors`, `AppTheme`) for shared UI components.

```mermaid
flowchart TD
    User["User (KKG Admin / Member)"] --> App["Flutter Mobile App (Material 3)"]
    App --> Services["Service Layer (AuthService, GroupService, FinanceService, NotificationService, PermissionService)"]
    Services --> FBAuth["Firebase Authentication (Email/Password)"]
    Services --> Firestore[("Cloud Firestore (users, groups & sub-collections)")]
    App --> Cloudinary["Cloudinary Public SDK (profile_pictures, activity_docs, activity_materials)"]
    App --> LocalPrefs[("SharedPreferences (Minutes & Reflection Drafts)")]
    App --> LocalDisk[("Device Storage (Download/SiKawan: PDF, XLSX, ZIP, Media)")]
```

## 2. Screen Navigation Map and RBAC Matrix
Screen transitions use `Navigator` (`MaterialPageRoute`) paired with the context-aware `SiKawanSidebar` (`isInGroup: false` outside groups, `isInGroup: true` inside a group). Role separation between `Admin` and `Anggota` is currently enforced as a **UI-level guard** (hiding controls or opening different action sheets when `_myRole == 'Admin'`).

### A. Primary Screens (`lib/screens/`)
| Screen / Class | Source File | Context | Guest | Member | Admin | Notes |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| `SplashScreen` | `splash_screen.dart` | Global | Yes | Yes | Yes | 3.5-second launch screen routing to `AuthWrapper` |
| `LoginScreen` | `login_screen.dart` | Auth | Yes | Yes | Yes | Email and Password sign-in |
| `RegisterScreen` | `register_screen.dart` | Auth | Yes | Yes | Yes | New account registration and profile completion |
| `WelcomeScreen` | `welcome_screen.dart` | Auth | No | Yes | Yes | Welcome screen (`v2.1 Stable Release`) leading to `HomeScreen` |
| `HomeScreen` | `home_screen.dart` | Global | No | Yes | Yes | Group list, create/join group, cross-group calendar |
| `ProfileScreen` | `profile_screen.dart` | Global | No | Yes | Yes | Edit name/institution, 1:1 Cloudinary avatar, sign out |
| `GroupvProfileScreen` | `groupv_profile_screen.dart` | Group | No | Yes | Yes | Identical profile view preserving in-group sidebar context |
| `AboutScreen` | `about_screen.dart` | Global/Group | No | Yes | Yes | Researcher I, Researcher II (Supervisor), and app credits |
| `GroupInfoScreen` | `group_info_screen.dart` | Group | No | View | Full | Group info edit and member role controls restricted to `Admin` |
| `GroupScreen` | `group_screen.dart` | Group | No | View | Full | Add, archive, and delete activities restricted to `Admin` |
| `GroupFinanceScreen` | `group_finance_screen.dart` | Group | No | View | Full | Add transaction button (`+`) visible only to `Admin` |
| `ActivityScreen` | `activity_screen.dart` | Activity | No | Yes | Full | 5-tab container (`IndexedStack`) for KKG activity tools |
| `ExportDataScreen` | `export_data_screen.dart` | Group | No | Yes | Yes | Bulk export of selected activities to Excel, PDF, media, and `.zip` |

### B. Activity Sub-Screens & Tabs (`lib/screens/sub_screens/`)
| Sub-Screen / Tab | Source File | Navigation Mode | Member | Admin | Owner (`isOwner`) | Access Control Notes |
| :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| `AttendanceView` | `attendance_view.dart` | Tab 1 `ActivityScreen` | Check-In | Configure & Check-In | - | Attendance window configuration allowed only for `Admin` while `!isStarted` |
| `DocumentationView` | `documentation_view.dart` | Tab 2 `ActivityScreen` | Upload / Download | Delete Any | Delete Own | Photo delete icon visible to `isOwner \|\| isAdmin` |
| `MaterialView` | `material_view.dart` | Tab 3 `ActivityScreen` | Upload / Download / Create & Delete Folders | Delete Any File | Delete Own File | File deletion gated by `isAdmin \|\| isOwner`; folder *long press* deletion has no role guard |
| `NotulensiView` | `notulensi_view.dart` | Tab 4 `ActivityScreen` | Write / Export PDF | Delete Any | Edit & Delete | `Edit` restricted to `isOwner`; `Delete` allowed for `isOwner \|\| isAdmin` |
| `NoteEditorScreen` | `note_editor_screen.dart` | `Navigator.push` | Create New | Create New | Edit Existing | Minutes editor with 3-second local autosave |
| `NoteDetailScreen` | `note_detail_screen.dart` | `Navigator.push` | Read | Read | Read | Full-screen `SelectableText` minutes reader |
| `SelfDevView` | `self_dev_view.dart` | Tab 5 `ActivityScreen` | Write / Export PDF | Delete Any | Edit & Delete | `Edit` restricted to `isOwner`; `Delete` allowed for `isOwner \|\| isAdmin` |
| `SelfDevEditorScreen` | `self_dev_editor_screen.dart` | `Navigator.push` | Create New | Create New | Edit Existing | Self-reflection editor with 5-second local autosave |
| `SelfDevDetailScreen` | `self_dev_detail_screen.dart` | `Navigator.push` | Read | Read | Read | Full-screen `SelectableText` reflection reader |

## 3. Functional Module Specifications

### Module FR-01: Authentication and Profile Verification (`main.dart`, `splash_screen.dart`, `login_screen.dart`, `register_screen.dart`, `welcome_screen.dart`, `auth_service.dart`)
* **Launch Gate (`SplashScreen` & `AuthWrapper`):** `SplashScreen` animates the logo and `"SiKawan / Kawan Guru Indonesia"` tagline for 3.5 seconds before navigating to `AuthWrapper`. `AuthWrapper` listens to `auth.authStateChanges`: if `user == null`, it renders `LoginScreen`; if `user != null`, it calls `auth.isProfileComplete(user.uid)` to verify `users/{uid}` exists and routes directly to `HomeScreen` (complete) or `RegisterScreen` (missing).
* **Email/Password Login (`LoginScreen`):** Validates non-empty email and password, provides a password visibility toggle (`_obscurePassword`), calls `signInWithEmailAndPassword`, and routes to `WelcomeScreen` (which proceeds to `HomeScreen` via `"Mulai"`).
* **Registration (`RegisterScreen`):** Validates non-empty Full Name, Email, Institution, and Password, provides a visibility toggle and `"Batal dan Kembali"` button, calls `createUserWithEmailAndPassword`, writes `UserModel` to `users/{uid}` via `SetOptions(merge: true)`, and resets navigation directly to `HomeScreen` (skipping `WelcomeScreen`).

### Module FR-02: Group and Member Role Governance (`home_screen.dart`, `group_info_screen.dart`, `group_service.dart`)
* **Create Group:** Generates a random 6-character code (`A-Z0-9`), creates `groups/{groupId}`, and adds the creator to `members/{adminUid}` with `role: 'Admin'`.
* **Join Group:** Validates 6-character length (`toUpperCase()`), checks existence of `groups/{groupId}` and prevents duplicate joins in `members/{userUid}` before adding the user with `role: 'Anggota'`.
* **Role Management & Leave Safeguards (`GroupInfoScreen`):**
  * `getGroupMembers` joins `members` with `users` profiles and sorts `Admin` users first followed alphabetically by `name`.
  * Only `Admin` users can edit group name/description (reloading via `_fetchData()` after saving) and open the member options bottom sheet (promote `Anggota` to `Admin`, remove `Anggota`, or demote `Admin` to `Anggota`).
  * If total members `<= 1`, leaving triggers a permanent group deletion confirmation (`deleteGroup`).
  * If the last `Admin` (`adminCount <= 1`) attempts to leave while other members remain, the system displays a warning dialog and blocks the action until another Admin is promoted.
  * All members can copy the group code to clipboard and filter members by name.

### Module FR-03: Cross-Group Calendar & Activity Management (`home_screen.dart`, `group_screen.dart`, `group_service.dart`)
* **Home Calendar (`HomeScreen`):** Queries `collectionGroup('members').where('uid', isEqualTo: uid)` to track all joined groups, subscribes to each group's `activities` stream, and renders events on `TableCalendar` (`id_ID`). Tapping a day with events opens a detail dialog displaying each event and its source group name.
* **Group Activities (`GroupScreen`):** Splits activities into `Kegiatan Aktif` (`!checkDate.isBefore(today)`) and `Arsip Kegiatan` (searchable `ExpansionTile` via `_archiveSearchQuery`). Tapping an item in the calendar popup or an archived card opens `ActivityScreen` directly, whereas tapping an active card as `Admin` opens `_showAdminOptions` (`Buka Kegiatan`, `Arsipkan Kegiatan`, or `Hapus Permanen`). Only `Admin` users can open the add-activity sheet (title, description, `isRange` toggle, `startDate` and `endDate` pickers), archive activities (sets `startDate` and `endDate` to yesterday with `isRange: false`), or delete permanently. Adding an activity automatically triggers `sendGroupNotification` (`"Kegiatan Baru!"`).

### Module FR-04: Group Cash Bookkeeping (`group_finance_screen.dart`, `finance_service.dart`)
* Streams `groups/{groupId}/finances` ordered by `date` descending.
* Computes `totalIncome` (`type == 'Pemasukan'`), `totalExpense` (`type == 'Pengeluaran'`), and `balance = totalIncome - totalExpense` in real time formatted in Rupiah (`Rp `).
* The add transaction FAB (`+`) is visible only to `Admin`, supporting `Pemasukan` or `Pengeluaran` selection, numeric amount, description, and date picker.

### Module FR-05: Scheduled Activity Attendance (`attendance_view.dart`, `group_service.dart`)
* Stores window configuration (`startTime`, `endTime`, `isConfigured`) inside `attendanceConfig` on `activities/{activityId}`.
* Displays three states: `ABSENSI BELUM DIMULAI` (`!isStarted`), `ABSENSI BERLANGSUNG` (`isStarted && !isExpired`), and `ABSENSI DITUTUP` (`isExpired`).
* `Admin` users can configure or modify start and end times only while `!isStarted`; saving configuration broadcasts `sendGroupNotification` with title `"Absensi dibuka!"`.
* Members and Admins tap `"Klik untuk Hadir"` during the active window (`isStarted && !isExpired`), writing to `attendance/{uid}` and updating `Sudah Hadir` and `Belum Hadir` lists in real time.

### Module FR-06: Documentation Gallery & Foldered Materials (`documentation_view.dart`, `material_view.dart`)
* **Documentation (`DocumentationView`):** Renders photos in `MasonryGridView.count(crossAxisCount: 2)`. Tapping the FAB requests camera permission via `PermissionService.requestCameraPermission()`, picks an image from gallery (`imageQuality: 60`), uploads to Cloudinary folder `activity_docs`, and saves metadata to `documentation`. Download icons save photos via `Dio().download` to `Download/SiKawan/{timestamp}.jpg`, and delete icons are shown to `isOwner || isAdmin`.
* **Materials (`MaterialView`):** On init, `checkAndCreateDefaultFolders` ensures `Materi` and `Praktik` folders exist at root (`parentFolderId: null`). Supports breadcrumb navigation (`_breadcrumbStack`), root folder creation (`_currentFolderId == null`), folder deletion via `onLongPress` (available to all members without an `isAdmin || isOwner` guard), file uploads (`pdf`, `doc`, `docx`, `ppt`, `pptx`, `xls`, `xlsx`, `txt`) to Cloudinary folder `activity_materials` (`CloudinaryResourceType.Auto`), 3-column grid sorting (folders first, then alphabetical), HTTPS-sanitized Dio downloads with `User-Agent`, and file deletion in `_showFileOptions` restricted to `isAdmin || isOwner`.

### Module FR-07: Minutes & Reflection Editors (`notulensi_view.dart`, `note_editor_screen.dart`, `note_detail_screen.dart`, `self_dev_view.dart`, `self_dev_editor_screen.dart`, `self_dev_detail_screen.dart`)
* **Local Autosave:** `NoteEditorScreen` saves drafts every 3 seconds to `SharedPreferences` (`draft_title_{activityId}`, `draft_content_{activityId}`); `SelfDevEditorScreen` saves every 5 seconds (`selfdev_title_{activityId}`, `selfdev_content_{activityId}`). Unpublished drafts appear as recovery cards in the list and are cleared upon successful Firestore submission (`saveNote` / `saveReflection`). Author names resolve from `user.displayName` with a fallback query to `users/{uid}`.
* **Read, Edit, & PDF Export:** Tapping a card opens the detail reader (`NoteDetailScreen` / `SelfDevDetailScreen`) with `SelectableText`; the overflow menu offers `Edit` (`isOwner`) and `Hapus` (`isOwner || isAdmin`). The PDF icon builds an A4 `pw.MultiPage` document using bundled `Roboto-Regular.ttf` and `Roboto-Bold.ttf` fonts for Unicode safety, strips illegal filename characters via `RegExp(r'[<>:"/\\|?*]')`, and saves to `Download/SiKawan`.

### Module FR-08: Bulk Group Data Export (`export_data_screen.dart`)
* Groups activities by month (`MMMM yyyy`, `id_ID`) with select-all, per-month, and per-item checkboxes.
* After obtaining storage permission via `PermissionService.requestStoragePermission()`, creates a staging folder in `getTemporaryDirectory()` (`Ekspor_<group>_<timestamp>` sanitized via `RegExp(r'[^\w\s]+')`) and `rekap_kegiatan_<group>.xlsx`, then processes each selected activity (folder names sanitized with the same regex) to output: `rekap_absensi_<activity>.xlsx`, `Dokumentasi/{docId}.jpg` (via `http.get`), recursively reconstructed `Materi/` folders, plus `Notulensi/` and `Hasil Refleksi/` PDFs.
* Packages the export folder into `.zip` using `ZipFileEncoder` and copies both the `.zip` archive and extracted directory to `Download/SiKawan` (Android) or `ApplicationDocumentsDirectory/SiKawan` (iOS).

### Module FR-09: Broadcast Notifications, Profile, About, & Exit Guard (`app_header.dart`, `app_sidebar.dart`, `profile_screen.dart`, `groupv_profile_screen.dart`, `about_screen.dart`, `double_back_pop_scope.dart`)
* `SiKawanHeader` listens to `users/{uid}/notifications` and displays a red badge dot when unread notifications exist; tapping a notification calls `markAsRead` (deletes the document).
* `ProfileScreen` / `GroupvProfileScreen` crops avatars to 1:1 (`ImageCropper`, `UCropActivity`, `compressQuality: 80`), uploads to Cloudinary (`profile_pictures`), updates or clears `photoUrl`, updates name/institution, and signs out (`signOut` followed by route reset to `'/'`).
* `AboutScreen` renders profiles for the lead researcher (`Dista.png`), academic supervisor (`Dosen.png`), and app overview (`Logo.png`), accessible from both global and in-group sidebars.
* `DoubleBackPopScope` wraps main screens (`SplashScreen`, `LoginScreen`, `RegisterScreen`, `HomeScreen`, `ProfileScreen`, `GroupvProfileScreen`) requiring two back presses within 2 seconds to exit.

## 4. Error Handling, Validation, and Security Notes
* **Empty Input Validation:** `LoginScreen`, `RegisterScreen`, `NoteEditorScreen`, and `SelfDevEditorScreen` check required fields and display `SnackBar` alerts; by contrast, dialogs in `HomeScreen` (create/join group), `GroupScreen` (add activity), and `GroupFinanceScreen` (add transaction) abort silently with no `SnackBar` warning when required inputs are incomplete.
* **Cloudinary Upload Errors (`ProfileScreen`, `GroupvProfileScreen`, `DocumentationView`, `MaterialView`):** `ProfileScreen` and `GroupvProfileScreen` catch failures via `try / catch` into `debugPrint` with no `SnackBar`, while `DocumentationView` and `MaterialView` use `try / finally` without `catch`, leaving Non-200 Cloudinary exceptions uncaught in UI.
* **Dio Download & PDF Export Errors (`MaterialView`, `DocumentationView`, `NotulensiView`, `SelfDevView`):** `MaterialView` catches `DioException` and distinguishes HTTP `401` (Cloudinary file access not public) and `404` (file missing); `DocumentationView` displays a generic failure `SnackBar`. `NotulensiView` and `SelfDevView` wrap PDF generation and disk writes in `try / catch (e)` showing `"Gagal membuat PDF: $e"`.
* **Bulk Export Errors (`ExportDataScreen`):** Per-file network or URI failures are swallowed by `catch (_) {}` so remaining activities continue exporting, while top-level errors display a `SnackBar`.
* **Auth Errors & `AuthWrapper` Side Effects (`AuthService`, `main.dart`):** Login and registration errors log via `debugPrint` and return `null` to show generic UI `SnackBar` alerts. In `AuthWrapper`, if `isProfileComplete(user.uid)` fails to read `users/{uid}`, it returns `false` and routes already-registered users to `RegisterScreen`.
* **Streams & Write Calls Without Error Handlers:** All `.snapshots()` streams (`GroupService`, `FinanceService`, `NotificationService`) and `.listen(...)` subscriptions (`HomeScreen`, `ExportDataScreen`) omit `onError` callbacks, and activity-module write methods plus `NotificationService` lack `try / catch` blocks.
* **Client-Side Security Notes:**
  * `.env` is bundled as a Flutter asset in `pubspec.yaml` (`assets: - .env`), embedding `CLOUDINARY_CLOUD_NAME` and `CLOUDINARY_UPLOAD_PRESET` inside the APK (*unsigned upload preset* with no client-side `file.size` limit).
  * All role checks (`Admin` vs `Anggota` vs `isOwner`) operate as *client-side UI guards*, so production security depends entirely on server-side *Firestore Security Rules*.
  * `AndroidManifest.xml` sets `android:requestLegacyExternalStorage="true"` to enable direct writes to `/storage/emulated/0/Download/SiKawan`.

## 5. Known Implementation Limitations
1. **Inactive Google Sign-In Scaffolding (`main.dart`, `register_screen.dart`):** `AuthWrapper` and `RegisterScreen` accept `isGoogleRedirect`, `preFillEmail`, and `preFillName`, yet `LoginScreen` lacks a Google Sign-In button and `RegisterScreen._handleRegister()` always calls `createUserWithEmailAndPassword`.
2. **Duplicated Profile Screen (`profile_screen.dart`, `groupv_profile_screen.dart`):** `GroupvProfileScreen` duplicates `ProfileScreen` solely to pass `SiKawanSidebar(isInGroup: true)`. Both also instantiate an undisposed `TextEditingController` for email inside `build()` and suppress Cloudinary upload errors to `debugPrint` without a `SnackBar`.
3. **Orphaned Cloudinary Assets:** Deleting documentation photos, materials, or profile avatars removes only the Firestore references without deleting physical files on Cloudinary (`cloudinary_public` is unsigned).
4. **Non-Recursive Group & Folder Deletion:** `GroupService.deleteGroup()` deletes `members` and the parent `groups/{groupId}` document, leaving `activities` and `finances` sub-collections behind. Similarly, deleting a folder in `MaterialView` does not delete nested children, and folder long-press deletion can be triggered by any member without an `isAdmin || isOwner` guard.
5. **Root-Only Sub-Folder Creation in UI (`material_view.dart`):** Although `parentFolderId` and `ExportDataScreen` support arbitrary folder nesting, the FAB inside a folder (`_currentFolderId != null`) opens file upload directly, restricting new folder creation in UI to root level.
6. **Camera Permission on Gallery Pick & `displayName` Fallback (`documentation_view.dart`, `material_view.dart`):** `DocumentationView._uploadImage()` requests `requestCameraPermission()` before opening `ImageSource.gallery`. Both views also read `_auth.currentUser?.displayName`, which remains `null` after standard email registration (falling back to `"Anggota"` or `"User"`), unlike `NoteEditorScreen` and `SelfDevEditorScreen` which look up `users/{uid}` in Firestore.
7. **Attendance, Activity Range, Finance, & Export Validation Gaps:**
   * `AttendanceView` uses `showTimePicker` only, evaluates windows against local device `DateTime.now()` (not server time), does not validate `endTime.isAfter(startTime)`, does not hide the check-in button after check-in (overwrites `attendance/{uid}` idempotently), and omits a `status` field (`ExportDataScreen` defaults presence to `"Hadir"`).
   * `GroupScreen` does not validate `end != null` when `isRange` is enabled.
   * `GroupFinanceScreen` calls `double.parse(amountController.text)` without `tryParse` and has no edit/delete transaction UI.
   * `ExportDataScreen` does not check `res.statusCode == 200` on `http.get` (Non-200 responses are written directly to disk, risking corrupt exports) and writes `rekap_kegiatan_${_group?.name}.xlsx` and `rekap_absensi_${act.title}.xlsx` without filename sanitization, while `DocumentationView` and `MaterialView` read `dotenv.get(...)` without a `fallback` parameter.
8. **Login/Register Scroll & Group Code UX (`login_screen.dart`, `register_screen.dart`, `home_screen.dart`, `group_service.dart`):**
   * `LoginScreen` and `RegisterScreen` wrap forms in `SingleChildScrollView(physics: const NeverScrollableScrollPhysics())`, preventing scrolling when soft keyboards appear on small screens.
   * `GroupService._generateGroupId()` generates random 6-character codes without collision checking against `groups`, and `HomeScreen` does not show a `SnackBar` if a user taps `"Gabung"` with fewer than 6 characters.
9. **Build Config & Unused Dependencies (`pubspec.yaml`, `test/`, `android/`):** `gal: ^2.3.2` and `printing: ^5.11.1` are listed in `pubspec.yaml` but unused in `lib/`; `HomeScreen` does not cancel nested `getActivities` listeners when leaving a group; `test/widget_test.dart` still holds the default Flutter counter test; and `android/app/build.gradle.kts` uses `com.example.sikawan` with debug signing for release builds.

## 6. Recommended Firestore Security Rules
To protect production data on Firebase project `sikawan-hi32h90`, apply role-aware rules separating `Admin` vs `Anggota` writes per sub-collection and supporting `collectionGroup('members')`:
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isSignedIn() {
      return request.auth != null;
    }
    function isMember(groupId) {
      return isSignedIn() &&
        exists(/databases/$(database)/documents/groups/$(groupId)/members/$(request.auth.uid));
    }
    function isAdmin(groupId) {
      return isSignedIn() &&
        get(/databases/$(database)/documents/groups/$(groupId)/members/$(request.auth.uid)).data.role == 'Admin';
    }

    match /users/{userId} {
      allow read: if isSignedIn();
      allow write: if isSignedIn() && request.auth.uid == userId;
      match /notifications/{notifId} {
        allow read, delete: if isSignedIn() && request.auth.uid == userId;
        allow create: if isSignedIn();
      }
    }

    match /{path=**}/members/{memberId} {
      allow read: if isSignedIn() && resource.data.uid == request.auth.uid;
    }

    match /groups/{groupId} {
      allow read, create: if isSignedIn();
      allow update, delete: if isAdmin(groupId);

      match /members/{memberId} {
        allow read: if isMember(groupId);
        allow create: if isSignedIn() && request.auth.uid == memberId;
        allow update: if isAdmin(groupId);
        allow delete: if isAdmin(groupId) || (isSignedIn() && request.auth.uid == memberId);
      }
      match /finances/{financeId} {
        allow read: if isMember(groupId);
        allow write: if isAdmin(groupId);
      }
      match /activities/{activityId} {
        allow read: if isMember(groupId);
        allow write: if isAdmin(groupId);

        match /attendance/{uid} {
          allow read: if isMember(groupId);
          allow write: if isMember(groupId) && request.auth.uid == uid;
        }
        match /{contentCol}/{docId} {
          allow read, create: if isMember(groupId) &&
            contentCol in ['documentation', 'materials', 'notes', 'reflections'];
          allow update, delete: if isMember(groupId) &&
            contentCol in ['documentation', 'materials', 'notes', 'reflections'] &&
            (isAdmin(groupId) || resource.data.uploaderId == request.auth.uid);
        }
      }
    }
  }
}
```
