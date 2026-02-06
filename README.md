# 📱 Aplikasi Presensi UNIBA

Aplikasi Presensi UNIBA adalah aplikasi presensi berbasis **Flutter & Firebase** yang dirancang untuk mendukung proses presensi perkuliahan secara **digital, aman, dan terstruktur** di lingkungan Universitas Universitas Bina Bangsa.

Aplikasi ini mendukung **tiga role utama**:
- 👨‍💼 **Admin**
- 👨‍🏫 **Dosen**
- 👨‍🎓 **Mahasiswa**

Setiap role memiliki hak akses dan fitur yang berbeda sesuai dengan kebutuhan akademik.

---

## 🚀 Teknologi yang Digunakan
- **Flutter** (Android)
- **Firebase Authentication**
- **Cloud Firestore**
- **Firebase Storage**
- **Material Design 3**

---

## 👥 Role & Fitur Utama

### 👨‍💼 Admin
- Membuat & mengelola **kelas**
- Membuat **user baru** (NIM / NIDN)
- Reset password user
- Mengatur role (Admin / Dosen / Mahasiswa)
- Mengelola **mata kuliah**
- Mengelola **jadwal perkuliahan**
- Mengelola **gedung & ruangan**
- Monitoring seluruh aktivitas presensi

---

### 👨‍🏫 Dosen
- Melihat jadwal mengajar
- Membuka & menutup sesi presensi
- Presensi menggunakan **QR Code**
- Melihat daftar:
  - Hadir
  - Terlambat
  - Izin
  - Alpa
- Rekap presensi per sesi
- Export rekap presensi ke **PDF**
- Menolak scan mahasiswa yang:
  - Sudah izin
  - Tidak terdaftar di kelas

---

### 👨‍🎓 Mahasiswa
- Login menggunakan akun terdaftar
- Melihat jadwal perkuliahan
- Scan QR presensi
- Status presensi otomatis:
  - Hadir
  - Terlambat
- **Ajukan Izin**
  - Hanya aktif jika dosen membuka sesi
  - Hanya jika mahasiswa terdaftar di kelas
  - Setelah izin → tombol otomatis nonaktif
  - Jika sudah izin → scan QR akan ditolak
- Riwayat presensi:
  - Hadir
  - Terlambat
  - Izin
  - Alpa (otomatis saat sesi ditutup)

---

## 🔐 Aturan & Validasi Sistem
- Mahasiswa **tidak terdaftar kelas**:
  - Tidak bisa scan QR
  - Tidak bisa ajukan izin
- Mahasiswa **sudah izin**:
  - Tidak bisa scan QR
- Mahasiswa **tidak presensi hingga sesi ditutup**:
  - Otomatis tercatat **ALPA**
- Semua aktivitas tercatat di:
  - Riwayat Mahasiswa
  - Rekap Dosen

---

## 📸 Screenshot Halaman

### Autentikasi & Umum
![Login Page](assets/screenshots/loginpage.png)
![Forgot Password](assets/screenshots/forgot.png)
![Keamanan](assets/screenshots/keamanan.png)
![Kebijakan Privasi](assets/screenshots/kebijakanprivasi.png)
![Syarat dan Ketentuan](assets/screenshots/syaratdanketentuan.png)
![Tentang Aplikasi](assets/screenshots/aboutapp.png)
![Bantuan](assets/screenshots/bantuan.png)
![Notifikasi](assets/screenshots/notif.png)

---

### Navigasi
![Navigation Drawer Mahasiswa](assets/screenshots/navdrawermhs.png)
![Navigation Drawer Dosen](assets/screenshots/navdrawerdosen.png)

---

### Halaman Mahasiswa
![Home Mahasiswa](assets/screenshots/homemhs.png)
![Jadwal Mahasiswa](assets/screenshots/jadwalmhs.png)
![Detail Jadwal Mahasiswa](assets/screenshots/detailjadwalmhs.png)
![Detail Hari Ini](assets/screenshots/detailmhstoday.png)
![Riwayat Presensi](assets/screenshots/riwayat.png)
![Riwayat Presensi Mahasiswa](assets/screenshots/riwayatmhs.png)
![Riwayat Presensi Detail](assets/screenshots/riwayatpresensimhs.png)
![Scan Mahasiswa](assets/screenshots/scanmhs.png)
![Scan Ditolak Hadir](assets/screenshots/scanrejectudahhadir.png)
![Reject Scan Sudah Izin](assets/screenshots/rejectscanudahizin.png)

---

### Halaman Dosen
![Dashboard Dosen](assets/screenshots/dosendahubkasesimk.png)
![Jadwal Dosen](assets/screenshots/jadwaldosen.png)
![Detail Jadwal Dosen](assets/screenshots/jadwaldosendetail.png)
![Buka Sesi](assets/screenshots/mhsizin.png)
![Tutup Sesi](assets/screenshots/tutupsesi.png)
![Sesi Selesai](assets/screenshots/mhsseselesaidantutup.png)
![Rekap Presensi Dosen](assets/screenshots/rekapdosen.png)
![Rekap Presensi Detail](assets/screenshots/rekapdetaipng.png)
![Rekap Presensi Sesi](assets/screenshots/rekappresensidosen.png)
![Export PDF Rekap](assets/screenshots/rekapdosenpdf.png)

---

### Izin & Presensi
![Izin Mahasiswa](assets/screenshots/mhsizin.png)
![Reject Scan Sudah Izin](assets/screenshots/rejectscanudahizin.png)

---

### Profil & Pengaturan
![Profil Mahasiswa](assets/screenshots/profilemhs.png)
![Profil Dosen](assets/screenshots/profiledosen.png)
![Pengaturan](assets/screenshots/pengaturan.png)

---

### Tugas & Aktivitas Tambahan
![Tugas Dico](assets/screenshots/tugasdico.png)
![Tugas Hani](assets/screenshots/tugashani.png)
![Tugas Indra](assets/screenshots/tugasindra.png)
![Tugas Kartika](assets/screenshots/tugaskartika.png)
![Tugas Nabil](assets/screenshots/tugasnabil.png)
![Tugas Putri](assets/screenshots/tugasputri.png)
![Tugas Rido](assets/screenshots/tugasrido.png)
![Tim Project](assets/screenshots/timproject.png)

---

## 📌 Penutup
Aplikasi Presensi UNIBA dikembangkan sebagai solusi presensi modern yang:
- Aman
- Transparan
- Terintegrasi
- Siap digunakan di lingkungan akademik

---

© 2026 — Presensi UNIBA  
Dikembangkan oleh **Tuan Muda Dico yang Agung**
