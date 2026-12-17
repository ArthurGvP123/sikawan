# Business Process Model (BPMN) for SIKAWAN

This document compares Teacher Working Group (KKG) workflows before the system (**As-Is**) and after adopting **SIKAWAN** (**To-Be**), maps six critical system sub-processes reflecting actual code behavior, and summarizes process improvements.

## 1. As-Is Process (Conventional KKG Operations)
In the conventional workflow, KKG administration relies on paper sign-in sheets, instant messaging chats, and local files scattered across personal devices, making records hard to track and consolidate.

```mermaid
flowchart LR
    A["Organizer Posts Schedule in Chat"] --> B["KKG Meeting & Paper Attendance"]
    B --> C["Record Cash in Physical Ledger"]
    C --> D["Photos & Files Buried in Chat Threads"]
    D --> E["Minutes & Reflections Saved Privately"]
    E -.->|"Lost Archives & Slow Reporting"| A
```

### Key As-Is Pain Points
* **Fragmented Information:** Schedules and shared files quickly get buried under chat messages.
* **Limited Accountability:** Members cannot monitor cash balances or attendance records in real time.
* **Slow Consolidation:** Compiling activity reports or thesis evidence requires manually gathering files from multiple sources.

## 2. To-Be Process (End-to-End in SIKAWAN)
With SIKAWAN, Admins, Members, and Field Researchers collaborate within one cloud ecosystem from group setup, calendar scheduling, attendance, cash bookkeeping, foldered media archiving, minutes/reflection writing, self-service profile & notifications to automated bulk reporting.

```mermaid
flowchart TD
    subgraph Admin ["KKG Organizer (Admin)"]
        A1["Create Group (6-Char Code) & Manage Roles"] --> A2["Add/Archive Activity & Broadcast Notification"]
        A2 --> A3["Set Attendance Window, Check In & Log Cash"]
        A3 --> A4["Moderate Materials, Photos & Export ZIP"]
    end

    subgraph Sistem ["SIKAWAN System (Flutter + Firebase + Cloudinary)"]
        S1["Store Profiles, Groups & Members in Firestore"]
        S2["Sync Calendar & Real-Time Notifications"]
        S3["Validate Local Attendance Window & Real-Time Cash Balance"]
        S4["Upload Media to Cloudinary & Docs/Notes to Firestore"]
        S5["Generate Excel, PDF & ZIP Package in Download/SiKawan"]
    end

    subgraph Anggota ["Participating Teacher (Member) & Researcher"]
        M1["Register/Login, Complete Profile & Join via Code"] --> M2["Monitor Calendar, Cash & Tap Notifications (markAsRead)"]
        M2 --> M3["Check In During Active Window"]
        M3 --> M4["Download/Upload Foldered Materials & Photos"]
        M4 --> M5["Write Minutes & Reflections (Local Autosave & PDF)"]
        M5 --> M6["Manage Profile (1:1 Crop), View About & Export ZIP"]
    end

    A1 --> S1
    M1 --> S1
    M6 --> S1
    A2 --> S2
    A3 -->|"Attendance Opened"| S2
    S2 --> M2
    A3 --> S3
    S3 -->|"Live Cash Transparency"| M2
    S3 --> M3
    M4 <--> S4
    A4 <--> S4
    M5 --> S4
    M6 <-->|"1:1 Avatar"| S4
    A4 --> S5
    M6 -->|"Member & Researcher"| S5
```

## 3. Critical Sub-Process 1: Authentication Gate and Profile Completeness
This diagram maps routing decisions across `SplashScreen`, `AuthWrapper`, `LoginScreen`, `RegisterScreen`, `WelcomeScreen`, the `Persona 4: Guest` boundary, and `DoubleBackPopScope` exit protection (double-back within 2s).

```mermaid
flowchart TD
    Start["Launch App (SplashScreen 3.5s, DoubleBackPopScope)"] --> Wrapper["AuthWrapper Listens to authStateChanges"]
    Wrapper -->|"User Null (Guest Restricted)"| Login["Show LoginScreen"]
    Login -->|"Tap Register"| Reg["Open RegisterScreen"]
    Reg -->|"Tap Batal dan Kembali"| Login
    Reg -->|"Register Success"| Home["Open HomeScreen Directly (DoubleBackPopScope)"]
    Login -->|"Login Success"| Welcome["WelcomeScreen (v2.1 Stable Release) -> HomeScreen"]
    Wrapper -->|"Active User"| CheckDoc{"Check users/{uid} (isProfileComplete)"}
    CheckDoc -->|"Complete (True)"| Home
    CheckDoc -->|"Incomplete / Network-Permission Error (False)"| Reg
    Home -->|"Sign Out (Reset to Root)"| Wrapper
```

## 4. Critical Sub-Process 2: Membership Governance (Create, Join, Roles, & Leave Safeguards)
This diagram maps the full group lifecycle in `HomeScreen` and `GroupInfoScreen`, covering 6-character random group creation, code joining, Admin role controls, and leave-group succession safeguards.

```mermaid
flowchart TD
    StartGrp["Group Actions in HomeScreen / GroupInfoScreen"] --> ActionGrp{"User Action"}
    ActionGrp -->|"Create Group"| GenId["Generate 6-Char A-Z0-9 groupId (No Collision Check)"] --> SaveAdmin["Save Group & Add Creator as Admin"]
    ActionGrp -->|"Join Code"| ValCode["Validate 6 Uppercase Chars & Group Exists"] --> CheckDup{"Already Member?"}
    CheckDup -->|"No"| JoinMem["Write members/{uid} as Anggota"]
    CheckDup -->|"Yes"| BlockDup["Reject Duplicate Join"]
    ActionGrp -->|"Manage Roles & Info (Admin)"| AdminOps["Edit Group Info, Promote/Demote Role, or Kick Member"]
    ActionGrp -->|"View Roster (All)"| ViewMem["Copy Invite Code & Search Members (Admin Sorted First)"]
    ActionGrp -->|"Leave Group"| CountMem{"Total Members <= 1?"}
    CountMem -->|"Yes (Last Member)"| ConfirmDel["Confirm Permanent Group Deletion"]
    ConfirmDel -->|"Yes"| DelGroup["Delete members Sub-Collection & Group Doc -> HomeScreen (activities/finances remain)"]
    CountMem -->|"No"| CheckRole{"User Role == Admin?"}
    CheckRole -->|"No (Member)"| ConfirmLeave["Confirm Leave Group Dialog"]
    CheckRole -->|"Yes (Admin)"| CountAdmin{"Admin Count <= 1?"}
    CountAdmin -->|"Yes"| Block["Show Warning: Promote Another Admin First"]
    CountAdmin -->|"No"| ConfirmLeave
    ConfirmLeave -->|"Yes"| RemoveMem["Delete members/{uid} -> HomeScreen"]
```

## 5. Critical Sub-Process 3: Scheduled Attendance Lifecycle
This diagram maps status transitions in `AttendanceView` (`ActivityScreen` Tab 1) driven by Admin setup, broadcast notifications, and the local device clock (`DateTime.now()`).

```mermaid
flowchart TD
    Open["Open Attendance Tab"] --> CheckConf{"AttendanceConfig Set?"}
    CheckConf -->|"No & Admin"| Setup["Admin Sets Start & End Time (TimeOfDay) -> Broadcast Attendance Opened Notification"]
    CheckConf -->|"No & Member"| Wait["Show Status: Not Started / Unconfigured"]
    CheckConf -->|"Yes"| TimeCheck{"Compare Local Device Clock (DateTime.now())"}
    TimeCheck -->|"Before Start (!isStarted)"| Upcoming["Show Schedule (Admin Can Edit) & Live Roster Stream"]
    TimeCheck -->|"Active (isStarted && !isExpired)"| Active["Show Check-In Button (Remains Visible After Check-In)"]
    Active --> Submit["Admin/Member Taps Check-In -> Write/Overwrite attendance/{uid} & Update Roster Live"]
    TimeCheck -->|"Past End (isExpired)"| Closed["Status Closed & Show Present / Absent Summary"]
```

## 6. Critical Sub-Process 4: Documentation Gallery & Foldered Materials (Cloudinary & Dio)
This diagram maps default folder initialization (`Materi` and `Praktik`), breadcrumb navigation, root-only creation vs long-press deletion in `MaterialView`, file metadata removal, Dio downloads, and the parallel `DocumentationView` flow.

```mermaid
flowchart TD
    Init["Open Materials / Documentation Tab"] --> TabChoice{"Select Sub-Module"}
    TabChoice -->|"Documentation (activity_docs)"| DocFlow["2-Col Grid -> Tap + (Camera Perm then Gallery) -> 60% Compress & Cloudinary Upload -> Dio Download / Delete Metadata Only (isOwner || isAdmin, Cloudinary File Remains)"]
    TabChoice -->|"Materials (activity_materials)"| Default["checkAndCreateDefaultFolders: Ensure Materi & Praktik at Root"]
    Default --> Browse["Stream materials where parentFolderId == _currentFolderId"]
    Browse --> Action{"User Action"}
    Action -->|"Tap Folder"| PushStack["Enter Folder & Push Breadcrumb Stack"]
    Action -->|"Long Press Folder"| DelFolder["Delete Folder Doc (Any Member, Children Not Deleted Recursively)"]
    Action -->|"Tap FAB at Root"| CreateFolder["Save Doc type:'folder' with parentFolderId null"]
    Action -->|"Tap FAB in Sub-Folder / Upload"| Pick["FilePicker (pdf/doc/ppt/xls/txt) -> Cloudinary Upload & Save secureUrl"]
    Action -->|"Download File"| Dio["Dio.download to Download/SiKawan (Handles 401/404 Errors)"]
    Action -->|"File Options (isAdmin || isOwner)"| DelFile["Delete Firestore File Metadata Only (Cloudinary File Remains)"]
```

## 7. Critical Sub-Process 5: Minutes/Reflection Editor, Local Autosave, Detail View, & PDF Export
This diagram maps both new draft writing and editing existing Firestore entries across `NotulensiView`, `SelfDevView`, `NoteEditorScreen`, `SelfDevEditorScreen`, detail screens (`NoteDetailScreen`/`SelfDevDetailScreen`), and Unicode PDF export.

```mermaid
flowchart TD
    ListView["Open Minutes / Reflections Tab (View Entries & Draft Recovery Cards)"] --> Choice{"User Action"}
    Choice -->|"Tap Entry Card"| Detail["Open Detail Screen (SelectableText) / Edit (isOwner) / Delete (isOwner || isAdmin)"]
    Choice -->|"Tap PDF Icon"| ExportPDF["Render A4 pw.MultiPage PDF (Roboto Fonts) -> Download/SiKawan"]
    Choice -->|"Open New Editor / Resume Draft"| LoadDraft["Load SharedPreferences Draft (if any) & Start Autosave Timer (3s Minutes / 5s Reflection)"]
    Choice -->|"Edit Existing Entry (isOwner)"| LoadExisting["Load Title & Content from Firestore"]
    LoadDraft --> SaveLocal["Persist Draft Periodically to SharedPreferences"]
    SaveLocal --> Submit{"User Taps Upload / Save?"}
    LoadExisting --> Submit
    Submit -->|"Yes"| SaveFS["Save/Update Firestore & Clear Local Draft"]
    Submit -->|"Exit Without Saving"| KeepDraft["Draft Remains as Recovery Card (Can Be Deleted Manually)"]
```

## 8. Critical Sub-Process 6: Bulk Group Export to Excel, PDF, and ZIP
This diagram maps the end-to-end export pipeline inside `ExportDataScreen`, accessible to Admins, Members, and Field Researchers.

```mermaid
flowchart TD
    Select["Select Activities by Month (All / Monthly / Individual)"] --> Perm["Request Storage Permission via PermissionService"]
    Perm -->|"Denied"| Stop["Abort Export"]
    Perm -->|"Granted"| GlobalXls["Create rekap_kegiatan_[group].xlsx in TempDir (Filename Unsanitized)"]
    GlobalXls --> Loop["Loop Selected Activities (Folder Name Regex-Sanitized)"]
    Loop --> AbsXls["Create rekap_absensi_[activity].xlsx"]
    AbsXls --> FetchMedia["Download Photos & Reconstruct Material Folders via http.get (Per-File Error Isolation, No 200 Check)"]
    FetchMedia --> GenPDF["Render Minutes & Reflections to Unicode PDF (Roboto Fonts, Sanitized Names)"]
    GenPDF --> Zip["Compress Export Directory to .zip via ZipFileEncoder"]
    Zip --> CopyOut["Copy .zip & Extracted Folder to Download/SiKawan (Android) or AppDocuments/SiKawan (iOS)"]
```

## 9. Process Improvement Summary (As-Is to To-Be)
| Process Area | As-Is State | To-Be State (SIKAWAN) |
| :--- | :--- | :--- |
| **Membership Governance** | Manual rosters or informal chat lists | 6-character code group creation, self-join, member search/role controls in `GroupInfoScreen`, and last-Admin succession safeguard |
| **Agenda Scheduling** | Meeting notices lost in chat history | Unified cross-group and group calendars (`TableCalendar`) with archive separation and automatic broadcast notifications |
| **Group Cash Bookkeeping** | Paper notebooks or isolated spreadsheets | Real-time cash ledger (`Pemasukan`/`Pengeluaran`) with live balance calculation operating in `Append-Only` mode for audit integrity |
| **Meeting Attendance** | Paper sign-in sheets prone to loss | Time-boxed digital check-ins based on local device clock (without GPS/QR per *Out-of-Scope*) with instant `Sudah Hadir` and `Belum Hadir` lists |
| **Materials & Photo Archives** | Files scattered across galleries and expired links | Centralized Cloudinary storage with folder structure (`Materi`/`Praktik`), breadcrumb navigation, and Dio downloads to `Download/SiKawan` |
| **Minutes & Teacher Reflections** | Written separately and easily misplaced | Integrated editors with local `SharedPreferences` autosave, draft recovery, `SelectableText` detail views, and Unicode PDF export |
| **Reporting & Thesis Evidence** | Days spent manually compiling records | On-device bulk export (for Admins, Members, and Researchers) into Excel summaries, PDFs, media folders, and `.zip` archives |
| **Broadcast Notifications, Profile, & Research Credits** | Schedules/attendance re-announced in chat, school affiliations untracked, and thesis credits separate | Real-time in-app broadcast panel (`markAsRead`), self-service profile with 1:1 cropped avatar, and `AboutScreen` displaying researcher & supervisor credits |
| **Access Control & Security Governance** | No formal role boundaries within chat announcements | Clear role separation among `Admin`, `Anggota`, and item owners via *UI-level guards*, paired with documented *Firestore Security Rules* (`FSD.md` Section 6) for production enforcement |
