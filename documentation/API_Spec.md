# API and Service Integration Specification for SIKAWAN

This document defines the external REST/HTTP service contracts (**Cloudinary** uploads and **Dio/http** downloads), **Firebase Authentication** and **Cloud Firestore** operation contracts, Non-200 HTTP and **Firebase SDK** error handling, local device persistence (`SharedPreferences` and download directories), and bundled local assets in **SIKAWAN**.

## 1. External API Integrations (REST / HTTP)

### A. Cloudinary Upload API (`cloudinary_public`)
Used in profile screens (`profile_screen.dart`, `groupv_profile_screen.dart`), documentation gallery (`documentation_view.dart`), and material repository (`material_view.dart`) to upload photos and documents directly from the client via an *unsigned upload preset* wrapped by `cloudinary_public`.
* **Endpoints:**
  * Photo Upload (`ProfileScreen`, `GroupvProfileScreen`, `DocumentationView`): `POST https://api.cloudinary.com/v1_1/{CLOUD_NAME}/image/upload`
  * Material Upload (`MaterialView` with `CloudinaryResourceType.Auto`): `POST https://api.cloudinary.com/v1_1/{CLOUD_NAME}/auto/upload`
* **Content-Type:** `multipart/form-data`
* **Environment Variables (`.env`):** `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET` (loaded via `dotenv.load(fileName: ".env")` in `main.dart`).

#### Request Body (FormData via `CloudinaryFile.fromFile`)
| Parameter | Type | Required | Value / Notes |
| :--- | :--- | :--- | :--- |
| `file` | `File` | Yes | 1:1 cropped JPEG (`ProfileScreen`/`GroupvProfileScreen`), gallery photo `imageQuality: 60` (`DocumentationView`), or document `pdf`/`doc`/`docx`/`ppt`/`pptx`/`xls`/`xlsx`/`txt` (`MaterialView`) |
| `upload_preset` | `string` | Yes | Value from `dotenv.get('CLOUDINARY_UPLOAD_PRESET')` |
| `folder` | `string` | Yes | `"profile_pictures"`, `"activity_docs"`, or `"activity_materials"` |

#### Caller Module Mapping
| Calling Module | Target Folder | Resource Type | Stored Firestore Field |
| :--- | :--- | :--- | :--- |
| `ProfileScreen` & `GroupvProfileScreen` | `profile_pictures` | Default (`Image`) | `users/{uid}.photoUrl` (`response.secureUrl`) |
| `DocumentationView` | `activity_docs` | Default (`Image`) | `documentation/{docId}.photoUrl` (`response.secureUrl`) |
| `MaterialView` | `activity_materials` | `CloudinaryResourceType.Auto` | `materials/{materialId}.fileUrl` (`response.secureUrl`) |

#### Sample Success Response (`200 OK`)
```json
{
  "secure_url": "https://res.cloudinary.com/<cloud_name>/image/upload/v1700000000/activity_docs/sample.jpg",
  "public_id": "activity_docs/sample"
}
```
* **App Mapping:** `cloudinary_public` parses the `200 OK` JSON response into `CloudinaryResponse`. The app stores only `response.secureUrl` in Firestore and ignores `publicId`, so deleting records in Firestore (`deleteDocumentation`, `deleteMaterial`, `updateProfilePicture(uid, null)`) leaves physical files on Cloudinary untouched.

#### Error Responses (Non-200 & Client Validation)
| Condition / HTTP Status | Common Cause | Actual Behavior in SIKAWAN Codebase |
| :--- | :--- | :--- |
| **Cancelled Picker / Cropper** | User cancels `ImagePicker`, `ImageCropper`, or `FilePicker` (`null`) | Returns early before calling `cloudinary.uploadFile` |
| **Missing / Unloaded `.env` Variables** | `CLOUDINARY_CLOUD_NAME` or `CLOUDINARY_UPLOAD_PRESET` is absent, or `.env` fails to load | In `main.dart`, `await dotenv.load(fileName: ".env")` runs without `try / catch`, so a missing `.env` asset crashes app startup. `ProfileScreen` & `GroupvProfileScreen` pass `fallback: ''` (request fails server-side), while `DocumentationView` & `MaterialView` instantiate `CloudinaryPublic(dotenv.get(...), ...)` directly as State fields without `fallback` and throw on State initialization |
| **Network Failure** | Device offline, DNS issue, or connection timeout | `ProfileScreen` & `GroupvProfileScreen` catch it (`debugPrint`, reset `_isLoading`, no `SnackBar`); `DocumentationView` & `MaterialView` use `try / finally` without `catch`, leaving the exception uncaught in UI |
| **`400 Bad Request`** | Invalid or signed-only preset, or rejected file format | `cloudinary_public` throws `CloudinaryException` / `DioException`; Firestore write is skipped. No error `SnackBar` is shown on any of the four upload screens |
| **`401 Unauthorized`** | Invalid cloud name or unauthorized upload preset | Same as `400`: exception aborts Firestore update; `ProfileScreen` & `GroupvProfileScreen` log to `debugPrint`, while `DocumentationView` & `MaterialView` propagate the exception |
| **`413 Payload Too Large`** | Uploaded photo or file exceeds Cloudinary plan limit | Throws exception and aborts Firestore persistence without UI error feedback |
| **`5xx Server Error`** | Temporary Cloudinary server outage | Throws exception and aborts Firestore persistence with no automatic retry |

### B. Media & File Downloads (`Dio().download` & `http.get`)
Used to download activity photos and teaching materials from Cloudinary URLs (`https://res.cloudinary.com/...`) onto local device storage.
* **Endpoint:** `GET {fileUrl}` or `GET {photoUrl}` (`MaterialView` upgrades `http://` prefixes to `https://`, whereas `DocumentationView` passes the raw URL)
* **Request Headers & Options:**
  * `MaterialView._downloadFile`: configures `Options(followRedirects: true, headers: {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36'})` and `onReceiveProgress` logging percentage to `debugPrint`.
  * `DocumentationView._downloadImage`: invokes bare `Dio().download(url, savePath)` with no `Options`, no `User-Agent` header, and no `https://` URL upgrade.
* **HTTP Client Timeouts:** Both `Dio().download` (`MaterialView`, `DocumentationView`) and `http.get` (`ExportDataScreen`) rely on HTTP client defaults without explicit `connectTimeout`/`receiveTimeout` or `.timeout(...)` bounds.
* **Local Destination:** `/storage/emulated/0/Download/SiKawan` (Android) or `getApplicationDocumentsDirectory()/SiKawan` (iOS/Desktop), with `ExportDataScreen` staging folders and `.zip` archives in `getTemporaryDirectory()` (`path_provider`).

#### Success Response (`200 OK`)
* **Individual Downloads (`MaterialView._downloadFile`, `DocumentationView._downloadImage`):** `Dio().download(...)` writes the `200 OK` binary stream directly to `savePath` and shows a green confirmation `SnackBar`.
* **Bulk Export (`ExportDataScreen._processActivityData`):** `http.get(Uri.parse(...))` fetches `res.bodyBytes` for documentation photos (`{doc.id}.jpg`) and material files into `getTemporaryDirectory()` prior to `.zip` compression. For material files whose `title` lacks a dot (`.`), the extension is extracted from the last URL segment (`url.split('?').first.split('.').last`).

#### Error Responses (Non-200 & Permission Checks)
| Function & Source File | Condition / HTTP Status | Actual Behavior in Code |
| :--- | :--- | :--- |
| `MaterialView._downloadFile` (`material_view.dart`) | **Empty URL / Permission Denied** | Guard `if (url.isEmpty) return;` and when `!PermissionService.requestStoragePermission()`, shows `"Izin penyimpanan ditolak. Gagal mengunduh."` |
| `MaterialView._downloadFile` (`material_view.dart`) | **`401 Unauthorized`** | **Explicitly handled** via `if (e is DioException)` and `e.response?.statusCode == 401`, showing a red `SnackBar`: `"Akses ditolak (401). Pastikan file di Cloudinary bersifat Public."` |
| `MaterialView._downloadFile` (`material_view.dart`) | **`404 Not Found`** | **Explicitly handled** via `e.response?.statusCode == 404`, showing a red `SnackBar`: `"File tidak ditemukan di server (404)."` |
| `MaterialView._downloadFile` (`material_view.dart`) | **Other Non-200 (`400`, `403`, `5xx`) / Network Error** | Falls into generic `catch (e)`, showing a red `SnackBar` `"Gagal mengunduh file."` |
| `DocumentationView._downloadImage` (`documentation_view.dart`) | **Permission Denied** | Shows `"Izin akses penyimpanan ditolak"` before invoking `Dio().download` |
| `DocumentationView._downloadImage` (`documentation_view.dart`) | **Any Non-200 (`401`, `404`, `5xx`) / Network Error** | Does not inspect `statusCode`; catches all `DioException` and network errors uniformly and displays a red `SnackBar` `"Gagal mengunduh foto"` |
| `ExportDataScreen._processActivityData` (`export_data_screen.dart`) | **Any Non-200 (`401`, `403`, `404`, `5xx`) on `http.get`** | **Does not check `res.statusCode == 200`**. Since `http.get` returns a `Response` instead of throwing on HTTP error codes, server HTML/JSON error payloads are written directly into `.jpg` or material files (risking corrupt exports). Only network/URI exceptions are swallowed silently by `catch (_) {}` so other items still export |
| `ExportDataScreen._startExportProcess` (`export_data_screen.dart`) | **Permission Denied / `.xlsx` Write Failure** | When `!PermissionService.requestStoragePermission()`, the method returns silently without showing a `SnackBar`. Any `FileSystemException` from unsanitized `.xlsx` names or main-loop failures falls into the top-level `catch (e)` showing `"Gagal ekspor: $e"` |

## 2. Firebase Authentication Operation Contracts
Initialized in `main.dart` via `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` for Firebase project `sikawan-hi32h90` (supporting Android, iOS, and Web without an active Google provider flow in `LoginScreen`).

| Operation | SDK Method | Input | Behavior / Result |
| :--- | :--- | :--- | :--- |
| Session Stream | `authStateChanges` | `auth` stream | Monitors active authentication session in `AuthWrapper` (`main.dart`) |
| Email Sign In | `signInWithEmailAndPassword` | `email`, `password` | Returns `User?` via `AuthService.loginWithEmail`; on success, `LoginScreen` navigates to `WelcomeScreen` |
| Register | `createUserWithEmailAndPassword` | `email`, `password`, `name`, `institution` | Creates Auth user then writes `UserModel` to `users/{uid}` via `SetOptions(merge: true)` |
| Sign Out | `signOut` | `auth` | Ends active session in `AuthService.signOut`; `ProfileScreen` / `GroupvProfileScreen` resets route to `'/'` |

## 3. Cloud Firestore Operation Contracts (CRUD & Real-Time)

| Collection / Path | Operation | Source Module | Operation Description |
| :--- | :--- | :--- | :--- |
| `users/{uid}` | `get` / `set(merge)` / `update` | `AuthService`, `AuthWrapper`, `ProfileScreen`, `GroupvProfileScreen`, `NoteEditorScreen`, `SelfDevEditorScreen` | Checks profile existence, reads user profiles, updates `name`, `institution`, `updatedAt`, and `photoUrl` |
| `users/{uid}/notifications` | `snapshots` (`orderBy timestamp desc`), `add`, `delete` | `NotificationService`, `SiKawanHeader`, `GroupScreen`, `AttendanceView` | Streams live notifications, broadcasts group alerts to all members, and deletes documents when marked read (`markAsRead`) |
| `groups/{groupId}` | `set` / `get` / `update` / `delete` | `GroupService`, `HomeScreen`, `GroupInfoScreen`, `ExportDataScreen` | Creates 6-character coded groups, fetches group metadata, updates info, and deletes groups |
| `groups/{groupId}/members` | `collectionGroup(where uid)`, `snapshots`, `get`, `set`, `update`, `delete` | `GroupService`, `HomeScreen`, `GroupInfoScreen`, `NotificationService`, `ExportDataScreen` | Tracks user's joined groups, fetches/sorts member roster with `users` data, manages roles (`Admin`/`Anggota`), counts admins/members, and removes members |
| `groups/{groupId}/finances` | `add` / `snapshots` (`orderBy date desc`) | `FinanceService`, `GroupFinanceScreen` | Logs `Pemasukan`/`Pengeluaran` transactions and streams real-time group balances |
| `groups/{groupId}/activities` | `add`, `snapshots` (`orderBy startDate asc`), `update`, `delete` | `GroupService`, `HomeScreen`, `GroupScreen`, `AttendanceView`, `ExportDataScreen` | Creates single/range events, archives events (moves dates to yesterday), deletes events, and reads/writes `attendanceConfig` |
| `.../activities/{id}/attendance/{uid}` | `set` / `snapshots` / `get` | `GroupService`, `AttendanceView`, `ExportDataScreen` | Records check-in (`uid`, `timestamp`), streams live attendee lists, and compiles attendance exports |
| `.../activities/{id}/documentation` | `add`, `snapshots` (`orderBy timestamp desc`), `delete`, `get` | `GroupService`, `DocumentationView`, `ExportDataScreen` | Stores Cloudinary photo URL metadata, renders gallery, deletes entries, and fetches photos during export |
| `.../activities/{id}/materials` | `where(parentFolderId).orderBy(timestamp desc)`, `add`, `delete`, `get` | `GroupService`, `MaterialView`, `ExportDataScreen` | Creates default `Materi` & `Praktik` folders, manages folders and Cloudinary file metadata, and reconstructs folders during export |
| `.../activities/{id}/notes` | `add`, `update`, `snapshots` (`orderBy timestamp desc`), `delete`, `get` | `GroupService`, `NotulensiView`, `NoteEditorScreen`, `ExportDataScreen` | Creates, updates, streams, exports, and deletes meeting minutes |
| `.../activities/{id}/reflections` | `add`, `update`, `snapshots` (`orderBy timestamp desc`), `delete`, `get` | `GroupService`, `SelfDevView`, `SelfDevEditorScreen`, `ExportDataScreen` | Creates, updates, streams, exports, and deletes teacher self-reflections |

* **Query Strategy, N+1 Patterns, & Composite Index Notes:**
  * `GroupService.getUserGroups` runs `collectionGroup('members').where('uid', isEqualTo: uid)`, requiring a *Collection Group Index* on `uid`, then executes `getGroupDetails(groupId)` per group document inside `asyncMap` (N+1 reads).
  * `GroupService.getGroupMembers` calls `users/{uid}.get()` per member inside `asyncMap` (members lacking a `users` document are silently skipped).
  * `NotificationService.sendGroupNotification` reads `groups/{groupId}/members` and runs sequential `await ...add()` writes to `users/{doc.id}/notifications` (non-atomic without `WriteBatch`).
  * `GroupService.getMaterials` combines `where('parentFolderId', isEqualTo: parentFolderId)` with `orderBy('timestamp', descending: true)`, requiring a **Composite Index** `(parentFolderId ASC, timestamp DESC)`.
  * `GroupService.checkAndCreateDefaultFolders` combines three `where` clauses (`type`, `title`, `parentFolderId`), requiring a **Composite Index** `(type ASC, title ASC, parentFolderId ASC)`.

## 4. Firebase Web/Mobile SDK Error Handling (Auth & Firestore)
Unlike external REST calls via `Dio` and `http`, **Firebase Authentication** and **Cloud Firestore** are accessed through the **FlutterFire SDK**, which throws `FirebaseAuthException` and `FirebaseException` (`error.code` and `error.message`) rather than raw HTTP status codes:
* **Auth Errors (`AuthService`, `LoginScreen`, `RegisterScreen`):** `loginWithEmail` and `registerAccount` catch all exceptions in `try / catch (e)`, log via `debugPrint`, and return `null` without surfacing specific codes (`wrong-password`, `user-not-found`, `email-already-in-use`, `weak-password`). The UI shows generic failure `SnackBar` messages.
* **Side Effects on `AuthWrapper` & `signOut` Errors:**
  * In `AuthWrapper` (`main.dart`), if `auth.isProfileComplete(user.uid)` fails to read `users/{uid}` (e.g., offline or `permission-denied`), `AuthService` catches the error and returns `false`, causing already-registered users to be routed to `RegisterScreen(isGoogleRedirect: true)`.
  * In `ProfileScreen` and `GroupvProfileScreen`, `AuthService.signOut()` catches errors internally without rethrowing, so the route reset to `'/'` still executes even if `signOut` fails.
* **Handled Firestore Operations (`AuthService`, `GroupService`, `FinanceService`):**
  * `isProfileComplete`, `getUserData`, `updateUserData`, `updateProfilePicture`, `signOut`, `createGroup`, `getGroupDetails`, `getUserRole`, `updateGroupInfo`, `updateMemberRole`, `leaveGroup`, `deleteGroup`, `addActivity`, `deleteActivity`, `archiveActivity`, `getAttendanceConfig`, and `addTransaction` wrap calls in `try / catch` and return `false` or `null` (`joinGroup` returns `{'success': false, 'message': 'Terjadi kesalahan: $e'}`).
  * `_saveUserToFirestore` in `AuthService` logs and rethrows to `registerAccount`.
* **Operations & Stream Listeners Without Error Handlers:**
  * Write methods in `GroupService` (`saveAttendanceConfig`, `markAttendance`, `addDocumentation`, `deleteDocumentation`, `checkAndCreateDefaultFolders`, `addMaterial`, `deleteMaterial`, `saveNote`, `deleteNote`, `saveReflection`, `deleteReflection`), count queries (`getAdminCount`, `getTotalMemberCount`), and all `NotificationService` methods (`markAsRead`, `sendGroupNotification`) lack `try / catch` blocks, and their calling screens (`AttendanceView`, `DocumentationView`, `MaterialView`, `NoteEditorScreen`, `SelfDevEditorScreen`, `GroupScreen`) likewise omit `try / catch` error feedback.
  * All `.snapshots()` streams in `GroupService`, `FinanceService`, and `NotificationService`, `.listen(...)` subscriptions in `HomeScreen` and `ExportDataScreen` omit `onError` callbacks, and UI `StreamBuilder` widgets (including `AuthWrapper` in `main.dart`) do not inspect `snapshot.hasError`, so stream failures such as `permission-denied` or `failed-precondition` leave the UI stuck on loading indicators.

## 5. Device Local Persistence & OS Permission Contracts

### A. Local Draft Persistence (`SharedPreferences`)
Used in `NoteEditorScreen`, `NotulensiView`, `SelfDevEditorScreen`, and `SelfDevView` to autosave writing drafts per `activityId`:
* **Storage Keys:**
  * Meeting Minutes (3-second interval): `draft_title_{activityId}`, `draft_content_{activityId}`
  * Self-Reflection (5-second interval): `selfdev_title_{activityId}`, `selfdev_content_{activityId}`
* **Operations & Exclusions:** Obtains `SharedPreferences.getInstance()` and invokes `getString`, `setString`, and `remove` (cleared upon Firestore upload or manual draft deletion). Autosave returns early when editing an existing entry (`existingNote != null` / `existingReflection != null`) or when both title and content are empty.

### B. Device Permissions (`PermissionService`) & Export Directories
* **`PermissionService.requestStoragePermission()`:** On Android requests `[Permission.storage, Permission.photos, Permission.videos]` (`statuses.values.any((s) => s.isGranted)`); on iOS requests `Permission.photos`.
* **`PermissionService.requestCameraPermission()`:** Requests `Permission.camera` (invoked by `DocumentationView._uploadImage` prior to opening the gallery).
* **Target Directory:** `/storage/emulated/0/Download/SiKawan` on Android (`requestLegacyExternalStorage="true"` in `AndroidManifest.xml`) and `getApplicationDocumentsDirectory()/SiKawan` on iOS/Desktop (`ExportDataScreen` stages files in `getTemporaryDirectory()` before copying).

## 6. Bundled Local Assets, Font CDN, & Web Metadata
* **Bundled Visual Assets (`pubspec.yaml`):** `assets/images/LogoSplash.png`, `assets/images/IconApp.png`, `assets/images/Logo.png`, `assets/images/Dista.png`, `assets/images/Dosen.png`.
* **Offline Unicode PDF Fonts (`pubspec.yaml`):** `assets/fonts/Roboto-Regular.ttf` and `assets/fonts/Roboto-Bold.ttf` (loaded via `rootBundle.load`).
* **Online Google Fonts (`google_fonts`):** `GoogleFonts.plusJakartaSansTextTheme()` in `AppTheme.lightTheme` downloads font files over HTTPS from Google Fonts CDN at runtime when uncached (falling back to the system font offline).
* **Web Metadata (`web/index.html`):** Contains `<meta name="google-signin-client_id" ...>` generated by FlutterFire Web configuration even though `google_sign_in` is not in `pubspec.yaml` and Google Sign-In is inactive in Dart code.
