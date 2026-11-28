# PRD: KosFinder (v1)

## 1. Masalah dan Tujuan
**Masalah:** Informasi kos di sekitar kampus tersebar di media sosial, grup WhatsApp, dan informasi lisan sehingga pencari sulit membandingkan harga dan fasilitas, serta pemilik sulit memperbarui ketersediaan kamar.

**Tujuan Terukur (v1):**
1. Pencari dapat melihat daftar kos, memfilter (area, harga, kategori, fasilitas), dan membuka WhatsApp pemilik dalam ≤ 3 langkah tanpa login.
2. 100% kos terpublikasi memuat harga per bulan, kategori, fasilitas, jumlah kamar, foto, link Google Maps, dan kontak WhatsApp.
3. 100% aksi ubah/hapus kos oleh pemilik dibatasi hanya pada kos miliknya sendiri (0 akses lintas pemilik).
4. Daftar kos yang pernah dimuat tetap terbaca saat perangkat offline lewat cache lokal.

## 2. Pengguna
- **Pencari:** Mahasiswa/masyarakat; **tanpa login** untuk mencari, melihat detail, dan menghubungi pemilik via WhatsApp.
- **Pemilik:** **Wajib login** untuk menambah, mengubah, memperbarui kamar, dan menghapus kos miliknya sendiri.
- **Admin:** **Wajib login** untuk memoderasi dan menghapus listing kos spam/tidak valid.

## 3. Scope Versi 1
**Masuk (In-Scope):**
- Aplikasi **Android** (Flutter), backend **Supabase**, dan **cache lokal/offline** untuk data yang pernah dimuat.
- Daftar kos, pencarian area, filter harga per bulan, kategori (Putra/Putri/Campur), dan fasilitas.
- Kos dengan kamar `0` **tetap ditampilkan** dengan label **Penuh**.
- Upload foto kos, input **link Google Maps**, dan tombol **Buka WhatsApp** di halaman detail.
- Daftar/masuk Pemilik & Admin, kelola kos milik sendiri (Pemilik), serta moderasi/hapus kos (Admin).

**TIDAK Masuk (Out-of-Scope):**
- Pembayaran online, chat di dalam aplikasi, ulasan/rating, rekomendasi AI, verifikasi identitas pemilik, dan peta interaktif di dalam aplikasi.

## 4. Non-Functional Requirements (NFR)
- **Keamanan:** RLS Supabase wajib memvalidasi `owner_id` untuk ubah/hapus Pemilik dan peran `admin` untuk moderasi; permintaan ilegal ditolak server.
- **Keandalan:** Cache lokal menyimpan daftar kos terakhir yang berhasil dimuat; kegagalan koneksi menampilkan pesan error dan tombol coba lagi tanpa crash.
- **Kemudahan Pakai:** Pencari dapat menelusuri, memfilter, dan menekan **Buka WhatsApp** tanpa login dengan alur antarmuka jelas berbahasa Indonesia.
- **Performa:** Daftar kos tampil ≤ 1 detik dari cache dan ≤ 3 detik dari Supabase (koneksi 4G); filter lokal merespons ≤ 1 detik.
- **Privasi:** Password dikelola aman oleh Supabase Auth dan tidak dicatat di log; nomor WhatsApp hanya ditampilkan sebagai kontak kos pada halaman detail.

## 5. User Story
- **US01:** Sebagai Pencari, saya ingin melihat daftar kos tanpa login termasuk dari cache saat offline, agar saya dapat menelusuri pilihan kos kapan saja.
- **US02:** Sebagai Pencari, saya ingin mencari area serta memfilter harga per bulan, kategori (Putra/Putri/Campur), dan fasilitas, agar mudah membandingkan kos.
- **US03:** Sebagai Pencari, saya ingin melihat detail kos (foto, link Google Maps, info kamar/Penuh) dan menekan Buka WhatsApp, agar bisa cek lokasi dan menghubungi pemilik.
- **US04:** Sebagai Pemilik, saya ingin mendaftar dan masuk ke akun saya, agar dapat mengelola listing kos milik saya.
- **US05:** Sebagai Pemilik, saya ingin menambah kos baru beserta foto dan link Google Maps, agar kos saya tampil untuk pencari.
- **US06:** Sebagai Pemilik, saya ingin mengubah detail/ketersediaan kamar dan menghapus kos milik saya sendiri, agar data akurat dan aman dari pihak lain.
- **US07:** Sebagai Admin, saya ingin melihat seluruh kos dan menghapus kos bermasalah, agar kualitas listing tetap terjaga.

## 6. Acceptance Criteria
- **US01-AC1:** **Given** koneksi aktif dan data tersedia di Supabase, **When** Pencari membuka beranda tanpa login, **Then** daftar kos (termasuk kamar `0` berlabel "Penuh") tampil dan tersimpan ke cache lokal.
- **US01-AC2:** **Given** database dan cache lokal kosong, **When** Pencari membuka beranda, **Then** tampil status data kosong ("Belum ada data kos") tanpa error.
- **US01-AC3:** **Given** koneksi ke Supabase gagal/offline, **When** Pencari membuka beranda, **Then** cache lokal ditampilkan dengan penanda offline, atau pesan koneksi gagal + tombol coba lagi jika cache kosong.
- **US02-AC1:** **Given** daftar kos sudah dimuat, **When** Pencari mengisi area dan memilih filter harga, kategori, serta fasilitas, **Then** hanya kos yang sesuai seluruh kriteria yang tampil.
- **US02-AC2:** **Given** tidak ada kos yang cocok dengan filter, **When** filter diterapkan, **Then** tampil pesan "Kos tidak ditemukan" beserta tombol reset filter.
- **US03-AC1:** **Given** Pencari di detail kos dengan link Google Maps dan nomor WhatsApp valid, **When** menekan link Google Maps atau "Buka WhatsApp", **Then** aplikasi membuka Google Maps atau WhatsApp ke pemilik kos.
- **US03-AC2:** **Given** kos memiliki `0` kamar tersedia, **When** Pencari membuka detail kos, **Then** halaman detail tetap tampil dengan status "Penuh".
- **US04-AC1:** **Given** Pemilik di form daftar/masuk, **When** mengirim kredensial valid, **Then** akun terautentikasi dan masuk ke daftar kos miliknya.
- **US04-AC2:** **Given** koneksi internet terputus, **When** Pemilik menekan masuk/daftar, **Then** tampil pesan koneksi gagal dan input form tidak hilang.
- **US05-AC1:** **Given** Pemilik login dan mengisi semua kolom wajib, foto, serta link Google Maps, **When** menekan simpan, **Then** foto terunggah dan kos tersimpan di Supabase.
- **US05-AC2:** **Given** kolom wajib kosong atau koneksi gagal saat simpan, **When** menekan simpan, **Then** data tidak tersimpan dan pesan validasi/koneksi gagal tampil.
- **US06-AC1:** **Given** Pemilik A login sebagai pemilik sah kos X, **When** memperbarui stok kamar atau mengonfirmasi hapus kos X, **Then** perubahan tersimpan atau kos X terhapus.
- **US06-AC2:** **Given** Pemilik belum memiliki kos, **When** membuka daftar kos miliknya, **Then** tampil status data kosong beserta tombol tambah kos.
- **US06-AC3:** **Given** Pemilik A mencoba mengubah/menghapus kos milik Pemilik B (via UI atau endpoint Supabase), **When** diproses server, **Then** Supabase menolak (RLS/unauthorized) dan data kos B tidak berubah.
- **US07-AC1:** **Given** Admin login dan memilih kos bermasalah, **When** menekan hapus dan mengonfirmasi, **Then** kos terhapus dari daftar publik.
- **US07-AC2:** **Given** pengguna non-Admin mengakses aksi moderasi atau koneksi gagal saat hapus, **When** dijalankan, **Then** aksi non-Admin ditolak server dan kegagalan koneksi menampilkan pesan error tanpa mengubah data.

## 7. Hal yang Masih Ambigu (Pertanyaan Terbuka)
1. **Area & Fasilitas:** Pencarian area memakai teks bebas atau daftar lokasi/kampus baku, dan daftar fasilitas baku apa saja yang disepakati?
2. **Kepemilikan & Hapus Kos:** Apakah satu Pemilik boleh memiliki lebih dari 1 kos, dan apakah hapus kos bersifat permanen (*hard delete*) atau arsip (*soft delete*)?
3. **Registrasi Pemilik:** Kolom profil apa saja yang wajib diisi saat daftar (misal nama dan nomor WhatsApp)?
4. **Batas Upload Foto:** Berapa jumlah foto maksimal per kos dan ukuran file maksimalnya?
5. **Akun Admin:** Apakah akun Admin dibuat manual lewat dashboard Supabase tanpa menu registrasi admin di aplikasi?
6. **Cakupan Cache Offline:** Apakah cache lokal hanya menyimpan data teks kos terakhir, atau juga foto kos yang sudah dibuka?
