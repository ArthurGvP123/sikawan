# User Guide for SIKAWAN

This guide follows the **Diátaxis** framework (*Tutorials, How-To Guides, Reference, Explanation*) to help **KKG Admins** and **KKG Members** operate the **SIKAWAN** mobile application effectively. The external Google Docs manual is also available at [Official SIKAWAN User Manual](https://docs.google.com/document/d/1lI_hHeue3OsJueYYOujeRR8IjuEGYh5l/edit?usp=sharing&ouid=113922251280812517857).

## 1. Tutorials: Getting Started from Scratch

### A. Account Registration and Sign-In
1. Launch **SIKAWAN** on your Android device (after the 3.5-second **Splash** screen, the app opens the **Login** page).
2. If you do not have an account, tap **Daftar Akun**, enter **Nama Lengkap**, **Email**, **Instansi** (school/unit), and **Password**, then tap **Daftar** (you are routed directly to **Home**).
3. If you already have an account, sign in with email and password. You will pass through the **Welcome** screen (`v2.1 Stable Release`) and tap **Mulai** to reach the **Home** screen displaying your cross-group calendar and group list.
4. On top-level screens (**Login**, **Register**, **Home**, and **Profile**), pressing the Android *Back* button once shows `"Tekan tombol back sekali lagi untuk keluar"`; press twice within 2 seconds to exit the app.

### B. Creating a New Group (For Organizers / Admins)
1. On the **Home** screen, tap the floating group button at the bottom right and select **Buat Grup Baru**.
2. Enter **Nama Grup** and **Deskripsi Singkat**, then tap **Simpan**.
3. You are automatically assigned as group **Admin** and navigated into **Kegiatan**. Open the sidebar -> **Informasi grup** to copy the unique 6-character code and share it with KKG teachers.

### C. Joining a Group (For Teachers / Members)
1. On the **Home** screen, tap the floating group button at the bottom right and select **Gabung Grup Via Kode**.
2. Enter the 6-character code shared by your organizer and tap **Gabung**.
3. The group appears on your **Home** list with the **Anggota** role.

## 2. Practical How-To Guides

### How to Monitor the Cross-Group Calendar and Read Notifications
1. **Home Calendar:** Tap any date marked with a blue dot on the **Home** calendar to open a read-only dialog listing all scheduled events across your groups along with each source group badge.
2. **Header Notification Panel:** When new alerts arrive (such as new activities or opened attendance), the top-right bell icon shows a **red dot**. Tap the bell icon to open the notification dialog, then tap any notification card to mark it read and remove it from the list.

### How to Schedule, Manage, and Search Archived Group Activities
1. Open a group from **Home** to enter the **Kegiatan** screen.
2. **Adding Activities (Admin Only):** Tap the bottom-right add activity button, enter **Nama kegiatan** and **Deskripsi singkat**, and toggle **Gunakan rentang tanggal (periode)** for multi-day events. Pick start/end dates and tap **Simpan kegiatan** (all members receive an automatic header notification).
3. **Opening and Managing Events:** Tapping a blue-dotted date on the group calendar and picking an item opens the 5-tab activity workspace (`ActivityScreen`) directly. For **Kegiatan Aktif** cards below the calendar, **Members** open the activity directly on tap, while **Admins** see an action sheet with **Buka Kegiatan**, **Arsipkan Kegiatan**, or **Hapus Permanen**.
4. **Searching Archived Activities:** Expand **Arsip Kegiatan** below the active list, type a keyword into `"Cari nama di arsip..."` to filter past or archived events, and tap any card to open it.

### How to Open and Submit Activity Attendance
1. Open an activity from the group list or calendar and select the **Absensi** tab.
2. **For Admins:** Before the start time arrives, tap **Modifikasi periode absensi** to set **Waktu mulai** and **Waktu selesai** (the picker selects hours/minutes on the current date, and the modify button disappears once the start time passes), then save. An `"Absensi dibuka!"` notification is sent to every group member.
3. **For Members and Admins:** While status reads **ABSENSI BERLANGSUNG**, tap **Klik untuk Hadir** to record your presence in **Sudah Hadir** alongside the live **Belum Hadir** roster.

### How to Track Group Cash Finances
1. Open the in-group sidebar and select **Keuangan**.
2. All members can inspect **Total Kas**, **Pemasukan**, **Pengeluaran**, and **Riwayat Transaksi** in real time (note: saved entries are permanent and cannot yet be edited or deleted in the UI).
3. **Admins Only:** Tap `+`, select **Pemasukan** or **Pengeluaran**, enter the rupiah amount, description, and date, then tap **Simpan Transaksi**.

### How to Upload Documentation Photos and Foldered Materials
1. **Documentation Gallery (Dokumen Tab):** Tap the camera button at the bottom right (the app requests camera permission first) to pick and upload a gallery photo. Tap the download icon on any photo card to save it to `Download/SiKawan`, or tap the trash icon (uploader or Admin only) to delete it.
2. **Material Archive (Materi Tab):** Root (*Materi Utama*) provides default **Materi** and **Praktik** folders. Tap a folder to enter, and tap any folder segment in the top *breadcrumb* bar to jump back up.
3. **Adding & Deleting Material Folders/Files:** At root level (*Materi Utama*), `+` lets you **Buat Folder Baru** or **Upload File Langsung** (`pdf`, `doc`, `docx`, `ppt`, `pptx`, `xls`, `xlsx`, `txt`); inside a sub-folder, the upload button opens the file picker directly. Tap a file card to **Unduh File** to `Download/SiKawan` or **Hapus File** (uploader or Admin only). To delete a folder, **press and hold (*long press*)** the folder card and confirm deletion.

### How to Write Meeting Minutes and Self-Reflections
1. Open the **Notulensi** tab (meeting minutes) or **Refleksi** tab (self-development).
2. Tap the floating button to open the editor. Your text automatically saves locally (every 3 seconds in Minutes, every 5 seconds in Reflection) if the app closes before uploading, appearing as an orange draft card when you return.
3. On the orange draft card, tap **Buka Draf** / **Buka Refleksi** to resume writing, or tap the red trash icon at the card corner to permanently delete the local draft.
4. Tap **Upload Notulensi** / **Upload Refleksi** to publish to the group. Tap any card to read full text (`SelectableText`), use the three-dot menu to **Edit** (owner) or **Hapus** (owner or Admin), or tap the **PDF** icon to export to `Download/SiKawan`.

### How to Bulk-Export Group Data to Excel, PDF, and ZIP
1. Open the in-group sidebar and select **Ekspor Data**.
2. Check the activities you want to export (use the top-right select-all button or monthly checkboxes).
3. Tap the export button at the bottom and grant storage permission. The app writes both the full structured folder and a `.zip` file to `Download/SiKawan`.

### How to Update Profile, Manage Group Info & Members, and Sign Out
1. **Updating Profile & Signing Out:** Open the sidebar -> **Profil** (available both outside and inside groups). **Email Pengguna** is read-only; to update **Nama Lengkap** and **Unit Kerja / Sekolah**, tap **Edit Informasi**, edit the fields, and tap **Simpan** (or **Batal**). Tap the camera badge on your avatar to choose **Ganti / Upload Foto** (with 1:1 cropping) or **Hapus Foto Profil** (visible when a photo is set). Tap **Keluar Akun** to sign out.
2. **Managing Group Info & Members (`Informasi grup`):**
   * Tap the copy icon next to **Kode akses (ID)** to copy the 6-character invite code, and use `"Cari nama anggota..."` to filter the member list.
   * **Admins Only:** Tap **Edit Informasi Grup** to update **Nama grup** and **Deskripsi** and tap **Simpan**. Tap any member row to **Promosikan jadi admin**, **Turunkan jadi anggota**, or **Keluarkan dari grup**.
   * **Leaving a Group:** Tap **Keluar Grup** to exit. Regular members and non-sole Admins leave after confirmation; if you are the sole Admin while other members remain, the action is blocked until you promote another Admin; if you are the final member, confirming **permanently deletes the group**.

## 3. Reference

### Sidebar Navigation Map
* **Global Menu (Outside Groups):** **Beranda**, **Profil**, and **Tentang** (Lead Researcher, Academic Supervisor, and application summary).
* **In-Group Menu (`Menu grup`):** **Profil**, **Tentang**, **Informasi grup** (group info, invite code, member roster, role controls, leave/delete group), **Kegiatan** (calendar, active list, and archive), **Keuangan** (group cash ledger), and **Ekspor Data** (Excel, PDF, & ZIP export), plus the **Beranda** footer link.

### Five-Tab Activity Workspace
| Tab | Primary Purpose | Role Permissions |
| :--- | :--- | :--- |
| **Absensi** | Member attendance tracking | Admin sets window before start; Members & Admins check in while active |
| **Dokumen** | 2-column activity photo gallery | All members upload/download; owner & Admin can delete |
| **Materi** | Foldered document archive | All members upload/download & create root folders; owner & Admin can delete files; *long press* deletes folders |
| **Notulensi** | Meeting minutes & PDF export | All members write/export PDF; owner can edit; owner & Admin can delete |
| **Refleksi** | Teacher reflection journal & PDF export | All members write/export PDF; owner can edit; owner & Admin can delete |

### Local Storage Location and Export Directory Structure
All downloaded media, teaching files, individual PDFs, Excel summaries, and `.zip` packages are saved on Android at `/storage/emulated/0/Download/SiKawan` (or the app documents directory on iOS). For **Ekspor Data**, the app produces both a `.zip` file and an extracted folder named `Ekspor_<group_name>_<date_time>` containing:
* `rekap_kegiatan_<group_name>.xlsx`: Summary spreadsheet of all group activities.
* `<Activity_Name>/rekap_absensi_<activity>.xlsx`: Attendance summary (`Hadir` / `Tidak Hadir`) across all group members.
* `<Activity_Name>/Dokumentasi/`: Downloaded activity photos (`.jpg`).
* `<Activity_Name>/Materi/`: Reconstructed folder hierarchy with all material files.
* `<Activity_Name>/Notulensi/`: Individual PDF exports for each meeting minute.
* `<Activity_Name>/Hasil Refleksi/`: Individual PDF exports for each teacher reflection.

## 4. Explanation

### Why Are Minutes and Reflection Drafts Saved Locally?
KKG meetings frequently take place in school halls or field venues with unstable mobile internet. By automatically saving drafts to `SharedPreferences` every few seconds, teachers never lose long-form writing if the device battery runs out or the app closes before submitting to Cloud Firestore.

### Why Is the Last Admin Protected When Leaving a Group?
Every KKG group needs at least one **Admin** to manage schedules, cash entries, and member permissions. Therefore, the system prevents the sole remaining Admin from leaving while other members are still present, requiring them either to promote another member first or leave as the final member (which permanently deletes the group).
