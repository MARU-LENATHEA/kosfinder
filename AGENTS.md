# AGENTS.md — Aturan Kerja Agen AI untuk KosFinder

## 1. Konteks Proyek & Dokumen Acuan
**KosFinder** adalah aplikasi mobile pencarian dan pengelolaan informasi kos di sekitar kampus berbasis Flutter dengan backend Supabase.
Seluruh pengerjaan wajib mengacu pada dokumen berikut:
- `docs/PRD.md` — kebutuhan produk, pengguna, scope versi 1, NFR, user story, dan acceptance criteria.
- `docs/ARCHITECTURE.md` — arsitektur aplikasi, struktur folder, skema database, dan aturan akses.
- `docs/TASKS.md` — daftar task terpecah beserta ID task yang menjadi acuan pengerjaan.

---

## 2. Cara Kerja
- **Satu task per permintaan:** Kerjakan hanya 1 task pada satu waktu sesuai permintaan pengguna.
- **Batasi perubahan file:** Jangan mengubah, menghapus, atau merapikan file di luar ruang lingkup task yang sedang dikerjakan.
- **Rencanakan perubahan besar:** Untuk perubahan arsitektur, skema data, atau perubahan berdampak luas, susun rencana terlebih dahulu dan minta persetujuan sebelum menulis kode.
- **Solusi paling sederhana:** Pilih implementasi yang paling sederhana, jelas, dan langsung memenuhi acceptance criteria (hindari over-engineering).
- **Persetujuan package:** Jangan menambahkan dependency/package baru di `pubspec.yaml` tanpa persetujuan pengguna terlebih dahulu.

---

## 3. Teknologi
- **Framework:** Flutter (target utama Android).
- **State Management:** Provider.
- **Backend & Storage:** Supabase (Auth, PostgreSQL Database, Storage).

---

## 4. Keamanan
- **Tanpa rahasia di kode:** Jangan pernah menaruh API key, secret, token, atau password secara hardcode di dalam kode sumber maupun melakukan commit file `.env`.
- **Dilarang memakai `service_role` key:** `service_role` key tidak boleh pernah digunakan atau disimpan di aplikasi klien.
- **Otorisasi di server:** Seluruh hak akses baca, tambah, ubah, dan hapus data wajib ditegakkan melalui **Row Level Security (RLS)** di Supabase (bukan hanya validasi di sisi UI).

---

## 5. Aturan Git
- **Satu task, satu commit:** Setiap penyelesaian 1 task dibuat menjadi tepat 1 commit.
- **Format pesan commit:** Pesan commit wajib mencantumkan **ID task** dari `docs/TASKS.md` (contoh: `feat(T01): ...` atau `docs(T02): ...`).

---

## 6. Definition of Done (DoD)
Sebuah task dinyatakan selesai hanya jika seluruh syarat berikut terpenuhi:
1. `flutter analyze` bersih (0 error dan 0 warning/issue yang tersisa).
2. `flutter test` seluruh pengujian lulus.
3. Aplikasi berhasil dijalankan dan diverifikasi di device/emulator yang tersedia.
4. Melaporkan secara jujur bagian atau skenario apa saja yang **belum diuji**.

---

## 7. Informasi Halaman About
- Halaman **About** di aplikasi wajib menampilkan NIM dan Nama pengembang dengan format:
  `2415051046 - I Kadek Dimas Pradana`
