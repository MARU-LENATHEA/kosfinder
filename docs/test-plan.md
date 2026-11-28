# Test Plan: KosFinder (v1)

Mengacu pada seluruh Acceptance Criteria di [PRD.md](./PRD.md) (`US01-AC1` sampai `US07-AC2`), mencakup skenario positif dan negatif (hasil kosong, tanpa internet, input tidak valid, serta akses lintas pemilik/non-admin). Kolom **Hasil Nyata** dan **Lulus** dikosongkan untuk diisi saat eksekusi pengujian.

| ID | AC Terkait | Langkah | Hasil yang Diharapkan | Hasil Nyata | Lulus |
| :--- | :--- | :--- | :--- | :--- | :--- |
| TC01 | `US01-AC1` | 1. Aktifkan internet & pastikan ada data kos di Supabase.<br>2. Buka aplikasi tanpa login. | Daftar kos tampil (foto, harga/bulan, kategori, status kamar termasuk label `Penuh` bila `0`) dan tersimpan ke cache lokal. | | |
| TC02 | `US01-AC2` | 1. Pastikan tabel `kos` dan cache lokal kosong.<br>2. Buka aplikasi tanpa login. | Tampil pesan status kosong `"Belum ada data kos"` tanpa crash/error. | | |
| TC03 | `US01-AC3` | 1. Muat daftar kos saat online agar cache terisi.<br>2. Matikan internet lalu buka ulang aplikasi. | Daftar kos tampil dari cache lokal disertai penanda mode offline. | | |
| TC04 | `US01-AC3` | 1. Pastikan cache lokal kosong dan internet mati.<br>2. Buka aplikasi. | Tampil pesan koneksi gagal dan tombol coba lagi tanpa crash. | | |
| TC05 | `US02-AC1` | 1. Di beranda, ketik kata kunci area.<br>2. Pilih rentang harga, kategori (`Putra`/`Putri`/`Campur`), dan fasilitas. | Daftar hanya menampilkan kos yang memenuhi seluruh kriteria pencarian dan filter. | | |
| TC06 | `US02-AC2` | 1. Di beranda, isi area atau kombinasi filter yang tidak dimiliki kos mana pun. | Tampil pesan `"Kos tidak ditemukan"` beserta tombol reset filter yang memulihkan daftar saat ditekan. | | |
| TC07 | `US03-AC1` | 1. Ketuk salah satu kos untuk membuka detail.<br>2. Ketuk tautan Google Maps dan tombol **Buka WhatsApp**. | Tautan Google Maps membuka lokasi di Google Maps dan tombol **Buka WhatsApp** membuka chat ke nomor pemilik. | | |
| TC08 | `US03-AC2` | 1. Pilih kos dengan `available_rooms = 0`.<br>2. Buka halaman detail kos. | Halaman detail tetap dapat dibuka dan menampilkan status **Penuh**. | | |
| TC09 | `US04-AC1` | 1. Buka halaman daftar/masuk Pemilik.<br>2. Masukkan email dan password valid lalu kirim. | Akun terautentikasi dan pengguna diarahkan ke halaman kelola kos miliknya. | | |
| TC10 | `US04-AC1` | 1. Buka halaman daftar/masuk Pemilik.<br>2. Masukkan format email tidak valid atau password salah/kosong lalu kirim. | Proses ditolak dengan pesan validasi/autentikasi yang jelas dan tetap di form. | | |
| TC11 | `US04-AC2` | 1. Matikan internet.<br>2. Isi form daftar/masuk Pemilik lalu tekan kirim. | Tampil pesan koneksi gagal dan teks yang sudah diketik pada form tidak hilang. | | |
| TC12 | `US05-AC1` | 1. Login sebagai Pemilik.<br>2. Buka form tambah kos, isi semua kolom wajib, pilih foto, isi link Google Maps valid, lalu simpan. | Foto terunggah ke bucket `kos-photos`, data kos tersimpan di Supabase, dan tampil di daftar kos. | | |
| TC13 | `US05-AC2` | 1. Login sebagai Pemilik.<br>2. Kosongkan kolom wajib atau isi harga `<= 0` / angka kamar negatif, lalu tekan simpan. | Penyimpanan dibatalkan, data tidak masuk ke database, dan tampil pesan validasi pada input yang salah. | | |
| TC14 | `US05-AC2` | 1. Login sebagai Pemilik dan isi form tambah kos lengkap.<br>2. Matikan internet lalu tekan simpan. | Penyimpanan dibatalkan dan tampil pesan koneksi gagal tanpa crash. | | |
| TC15 | `US06-AC1` | 1. Login sebagai Pemilik A.<br>2. Ubah jumlah kamar/detail kos milik A lalu simpan, kemudian coba hapus dengan konfirmasi. | Perubahan tersimpan di database atau kos milik A terhapus dari daftar dan Supabase. | | |
| TC16 | `US06-AC2` | 1. Login sebagai Pemilik baru yang belum memiliki kos.<br>2. Buka dashboard Pemilik. | Tampil pesan status kosong dan tombol untuk menambah kos pertama. | | |
| TC17 | `US06-AC3` | 1. Login sebagai Pemilik B.<br>2. Kirim permintaan `UPDATE` atau `DELETE` (via UI/REST Supabase) dengan `id` kos milik Pemilik A. | Permintaan ditolak oleh RLS Supabase (0 baris berubah / unauthorized) dan data kos milik Pemilik A tetap utuh. | | |
| TC18 | `US07-AC1` | 1. Login dengan akun peran `admin`.<br>2. Pilih kos bermasalah di dashboard Admin, tekan hapus, lalu konfirmasi. | Data kos tersebut terhapus dari database dan tidak muncul lagi di daftar publik. | | |
| TC19 | `US07-AC2` | 1. Login sebagai Pemilik (non-Admin) lalu coba hapus kos milik orang lain via endpoint moderasi, **atau** login sebagai Admin tanpa internet lalu hapus kos. | Akses non-Admin ditolak RLS server; saat tanpa internet tampil pesan error koneksi dan data tidak berubah. | | |
