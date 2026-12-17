# Entity Relationship Diagram (ERD) and Data Dictionary for SIKAWAN

This document defines the **Cloud Firestore (NoSQL)** database schema and local client persistence used in **SIKAWAN**, including collection relationships, nested sub-collections, payload fields vs auto-generated document IDs, denormalization, deletion integrity impacts, `SharedPreferences` and file-system outputs, plus index and query patterns.

## 1. Firestore Collection Relationship Diagram

```mermaid
erDiagram
    USERS ||--o{ NOTIFICATIONS : "has sub-collection"
    USERS ||--o{ MEMBERS : "registered as (uid)"
    USERS ||--o{ GROUPS : "creates (createdBy)"
    GROUPS ||--|{ MEMBERS : "has members"
    GROUPS ||--o{ FINANCES : "logs cash"
    GROUPS ||--o{ ACTIVITIES : "hosts"
    ACTIVITIES ||--o{ ATTENDANCE : "records"
    ACTIVITIES ||--o{ DOCUMENTATION : "stores photos"
    ACTIVITIES ||--o{ MATERIALS : "stores folders/files"
    MATERIALS ||--o{ MATERIALS : "nests subfolder (parentFolderId)"
    ACTIVITIES ||--o{ NOTES : "stores minutes"
    ACTIVITIES ||--o{ REFLECTIONS : "stores reflections"

    USERS {
        string uid PK "Doc ID and payload field"
        string email
        string name
        string institution
        string photoUrl "nullable"
        timestamp updatedAt "optional on profile edit"
    }

    NOTIFICATIONS {
        string notificationId PK "Auto Document ID (non-payload)"
        string title
        string body
        timestamp timestamp
        string groupId FK
    }

    GROUPS {
        string groupId PK "6 char A-Z0-9 and payload field"
        string name
        string description
        string createdBy FK
        string createdAt "ISO-8601 string"
    }

    MEMBERS {
        string uid PK "Doc ID and payload field"
        string role "Admin | Anggota"
        timestamp joinedAt
    }

    FINANCES {
        string financeId PK "Auto Document ID (non-payload)"
        string type "Pemasukan | Pengeluaran"
        number amount
        timestamp date
        string description
    }

    ACTIVITIES {
        string activityId PK "Auto Document ID (non-payload)"
        string title
        string description
        timestamp startDate
        timestamp endDate "nullable / populated on archive"
        boolean isRange
        map attendanceConfig "optional (AttendanceConfig)"
    }

    ATTENDANCE {
        string uid PK "Doc ID and payload field"
        timestamp timestamp
    }

    DOCUMENTATION {
        string docId PK "Auto Document ID (non-payload)"
        string photoUrl
        string uploaderId FK "nullable if init incomplete"
        string uploaderName
        string timestamp "ISO-8601 string"
    }

    MATERIALS {
        string materialId PK "Auto Document ID (non-payload)"
        string title
        string type "folder | file"
        string parentFolderId "nullable (FK to MATERIALS)"
        string uploaderId FK "system for default folders"
        string timestamp "ISO-8601 string"
        string fileUrl "file only"
        string fileName "file only"
        string description "file only (may be empty)"
        string uploaderName "file only"
    }

    NOTES {
        string noteId PK "Auto Document ID (non-payload)"
        string title
        string content
        string uploaderId FK
        string uploaderName
        string timestamp "ISO-8601 string"
    }

    REFLECTIONS {
        string reflectionId PK "Auto Document ID (non-payload)"
        string title
        string content
        string uploaderId FK
        string uploaderName
        string timestamp "ISO-8601 string"
    }
```

## 2. Data Dictionary

**Document ID vs Payload Field Convention:** Collections `users/{uid}`, `groups/{groupId}`, `groups/{groupId}/members/{uid}`, and `activities/{activityId}/attendance/{uid}` store their primary key both as the Firestore **Document ID** and inside the document payload. By contrast, `notifications`, `finances`, `activities`, `documentation`, `materials`, `notes`, and `reflections` rely on Firestore **Auto Document IDs** from `.add(...)` that are not stored as payload fields and are injected client-side on read (`doc.id` / `'id'`).

### Collection `users/{uid}`
Stores teacher user profiles (`UserModel`). On registration (`AuthService._saveUserToFirestore`), documents are written using `SetOptions(merge: true)` with `photoUrl: null`. Profile edits (`updateUserData`) update only `name`, `institution`, and `updatedAt` (`email` remains unchanged), while avatar updates (`updateProfilePicture`) modify only `photoUrl` without updating `updatedAt`.

| Field | Data Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `uid` | `string` | Yes | Unique user ID from Firebase Auth (matches Document ID) |
| `email` | `string` | Yes | Registered email address |
| `name` | `string` | Yes | User full name |
| `institution` | `string` | Yes | School or institution name |
| `photoUrl` | `string \| null` | No | Cloudinary avatar URL (`profile_pictures`), set to `null` on sign-up or removal |
| `updatedAt` | `timestamp` | No | Last profile text update timestamp (`FieldValue.serverTimestamp()`), written on `updateUserData` |

### Sub-Collection `users/{uid}/notifications/{notificationId}`
Stores broadcast notifications from group events (`NotificationModel`) using Auto Document IDs. Documents are deleted when tapped (`NotificationService.markAsRead`).

| Field | Data Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `title` | `string` | Yes | Notification title (e.g., `"Kegiatan Baru!"`, `"Absensi dibuka!"`) |
| `body` | `string` | Yes | Notification body message |
| `timestamp` | `timestamp` | Yes | Server delivery timestamp (`FieldValue.serverTimestamp()`) |
| `groupId` | `string` | Yes | Source group ID |

### Collection `groups/{groupId}`
Stores KKG group metadata (`GroupModel`). Document IDs are random 6-character uppercase alphanumeric codes (`A-Z0-9`) generated by `GroupService._generateGroupId()` and written via `.set()` without checking existing group ID collisions.

| Field | Data Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `groupId` | `string` | Yes | Unique 6-character group code (matches Document ID) |
| `name` | `string` | Yes | KKG group name |
| `description` | `string` | Yes | Short group summary or purpose |
| `createdBy` | `string` | Yes | Creator `uid` (references `users/{uid}`) |
| `createdAt` | `string` | Yes | Creation timestamp (ISO-8601 string from `DateTime.now()`) |

### Sub-Collection `groups/{groupId}/members/{uid}`
Stores group membership and role assignments.

| Field | Data Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `uid` | `string` | Yes | Member user ID (matches Document ID) |
| `role` | `string` | Yes | Group role: `'Admin'` or `'Anggota'` |
| `joinedAt` | `timestamp` | Yes | Join timestamp (`FieldValue.serverTimestamp()`) |

### Sub-Collection `groups/{groupId}/finances/{financeId}`
Stores group cash ledger entries (`FinanceModel`) with Auto Document IDs. Operates in `Append-Only` mode in release `1.0.0+1` (no UI edit or delete actions).

| Field | Data Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `type` | `string` | Yes | Entry type: `'Pemasukan'` (Income) or `'Pengeluaran'` (Expense) |
| `amount` | `number` | Yes | Amount in Indonesian Rupiah (`double`) |
| `date` | `timestamp` | Yes | Transaction date |
| `description` | `string` | Yes | Entry description or purpose |

### Sub-Collection `groups/{groupId}/activities/{activityId}`
Stores group activity schedules (`ActivityModel`) with Auto Document IDs and embedded attendance configuration (`AttendanceConfig`).

| Field | Data Type | Required | Description |
| :--- | :--- | :--- | :--- |
| `title` | `string` | Yes | Activity title |
| `description` | `string` | Yes | Activity summary |
| `startDate` | `timestamp` | Yes | Start date (or single-day date; overwritten with yesterday on `archiveActivity`) |
| `endDate` | `timestamp \| null` | No | End date when `isRange == true`; also set to yesterday (`Timestamp` non-null) when archived via `archiveActivity` even though `isRange` becomes `false` |
| `isRange` | `boolean` | Yes | Indicates multi-day event span |
| `attendanceConfig` | `map` | No | Embedded `AttendanceConfig` object configured by `Admin` before `!isStarted` |

**Embedded `attendanceConfig` Sub-Schema (`AttendanceConfig`):**
* `startTime` (`timestamp`): Window start timestamp on the configuration date.
* `endTime` (`timestamp`): Window end timestamp on the configuration date.
* `isConfigured` (`boolean`): Marks attendance schedule as configured (`true` when saved; Dart constructor default `false`).

### Sub-Collections Under `groups/{groupId}/activities/{activityId}`

1. **`attendance/{uid}`:**
   * `uid` (`string`): Attending member ID (identical to Document ID).
   * `timestamp` (`timestamp`): Check-in timestamp (`FieldValue.serverTimestamp()`). (Note: no `status` field is stored; `ExportDataScreen` treats document existence as `"Hadir"` and absence as `"Tidak Hadir"`, and repeated taps overwrite the same document.)
2. **`documentation/{docId}` (Auto Document ID):**
   * `photoUrl` (`string`): Cloudinary image URL (`activity_docs`).
   * `uploaderId` (`string | null`): Uploader UID (`_myUid`; nullable if user info load is incomplete).
   * `uploaderName` (`string`): Reads `_auth.currentUser?.displayName ?? "Anggota"`.
   * `timestamp` (`string`): Upload timestamp in ISO-8601 format.
3. **`materials/{materialId}` (Auto Document ID):**
   * Common fields (`folder` and `file`): `title` (`string`), `type` (`'folder'` or `'file'`), `parentFolderId` (`string | null`, recursive reference to parent folder `materialId` or `null` at root), `uploaderId` (`string | null`, or `'system'` for default `Materi` and `Praktik` folders), `timestamp` (`string` ISO-8601).
   * File-only fields (`type == 'file'`, omitted on `folder` docs): `fileUrl` (`string`), `fileName` (`string`), `description` (`string`, may be empty `""`), `uploaderName` (`string`, reads `_auth.currentUser?.displayName ?? "User"`).
4. **`notes/{noteId}` and `reflections/{reflectionId}` (Auto Document ID):**
   * `title` (`string`), `content` (`string`), `uploaderId` (`string`), `uploaderName` (`string`, reads `displayName` with fallback lookup to `users/{uid}.name` then `"Anggota"`), `timestamp` (`string` ISO-8601).

### Denormalization, Relational Integrity, and Schema Security Notes
* **`uploaderName` Snapshot & Fallback Divergence:** Copied `uploaderName` values in `documentation`, `materials`, `notes`, and `reflections` act as point-in-time snapshots. Updating `name` in `users/{uid}` does not update historical entries. Because `AuthService.registerAccount` does not set `displayName`, `documentation` records `"Anggota"` and `materials` records `"User"`, whereas `notes` and `reflections` resolve actual names from `users/{uid}`.
* **Orphaned Sub-Collections & Non-Recursive Deletion:**
  * `GroupService.deleteGroup()` deletes `members` and parent `groups/{groupId}` only, leaving `activities` (and its 5 nested sub-collections) plus `finances` orphaned in Firestore.
  * `GroupService.deleteActivity()` deletes `activities/{activityId}` only, leaving `attendance`, `documentation`, `materials`, `notes`, and `reflections` orphaned.
  * `GroupService.deleteMaterial()` on a `'folder'` document removes only the folder record itself without recursively deleting child documents (`parentFolderId == folderId`).
  * Deleting records in `documentation`, `materials`, or clearing `photoUrl` updates Firestore only and does not delete physical files stored on Cloudinary.
* **Schema Security Enforcement (`FSD.md` Section 6):** No `Firestore Security Rules` file is bundled in the code repository; collection and sub-collection write guards rely on the rules documented in `FSD.md` Section 6 for Firebase project `sikawan-hi32h90`.

## 3. Client Local Storage

### A. `SharedPreferences` (Editor Autosave Drafts)
Used by `NoteEditorScreen` (`NotulensiView`) and `SelfDevEditorScreen` (`SelfDevView`) to preserve unsaved writing drafts:
* `draft_title_{activityId}` (`string`): Draft meeting minutes title (autosaved every 3 seconds).
* `draft_content_{activityId}` (`string`): Draft meeting minutes body text.
* `selfdev_title_{activityId}` (`string`): Draft self-reflection title (autosaved every 5 seconds).
* `selfdev_content_{activityId}` (`string`): Draft self-reflection body text.

### B. Device File System (`Download/SiKawan` / `AppDocuments/SiKawan`)
Used for downloads and on-device exports rooted at `/storage/emulated/0/Download/SiKawan` (Android) or `ApplicationDocumentsDirectory/SiKawan` (iOS):
* **Single Downloads & Exports:** Documentation photos (`{timestamp}.jpg`), original material files (`{fileName}`), and single-entry PDFs (`{title}_{uploader}_{activityTitle}.pdf`, illegal characters regex-sanitized).
* **Bulk Export Bundle (`ExportDataScreen`):** Assembled in `getTemporaryDirectory()` inside `Ekspor_[group]_[timestamp]`, packaged into `.zip`, and copied alongside the extracted folder to output storage containing `rekap_kegiatan_[group].xlsx` and per-activity subfolders (`rekap_absensi_[activity].xlsx`, `Dokumentasi/{docId}.jpg`, reconstructed `Materi/`, `Notulensi/*.pdf`, `Hasil Refleksi/*.pdf`).

## 4. Firestore Indexes, Composite Indexes, and Query Patterns
1. **Collection Group Index Scope on `members` (`GroupService.getUserGroups`):** `_db.collectionGroup('members').where('uid', isEqualTo: uid)` requires enabling a *Collection Group* index scope on `uid` under `members` so `HomeScreen` can retrieve all joined groups.
2. **Folder Filter & Material Ordering (`GroupService.getMaterials`):** `.where('parentFolderId', isEqualTo: parentFolderId).orderBy('timestamp', descending: true)` on `materials` requires a **Composite Index** `(parentFolderId ASC, timestamp DESC)`.
3. **Default Folder Existence Check (`GroupService.checkAndCreateDefaultFolders`):** `.where('type', isEqualTo: 'folder').where('title', isEqualTo: folderName).where('parentFolderId', isEqualTo: null)` requires a **Composite Index** `(type ASC, title ASC, parentFolderId ASC)`.
4. **Automatic Single-Field Indexes:** `activities` (`orderBy('startDate')`), `finances` (`orderBy('date', descending: true)`), `notifications` (`orderBy('timestamp', descending: true)`), `documentation` (`orderBy('timestamp', descending: true)`), `notes` (`orderBy('timestamp', descending: true)`), `reflections` (`orderBy('timestamp', descending: true)`), and `members.where('role', isEqualTo: 'Admin')` use Cloud Firestore's automatic single-field indexes.
5. **Client-Side N+1 Join Queries:** `GroupService.getUserGroups` fetches each `groups/{groupId}` document sequentially for every `collectionGroup('members')` match, and `GroupService.getGroupMembers` fetches each `users/{uid}` profile sequentially for every member document in a group.
