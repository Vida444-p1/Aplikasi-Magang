# LAPORAN PROGRES PROYEK BESAR
## Penugasan Lanjutan Fundamen Sains Data — Tahap Implementasi (4–11 Desember 2026)

---

## 1. Identitas Proyek

| Aspek | Keterangan |
| :--- | :--- |
| **Nama Lengkap** | Vida Rizki Prasetyo |
| **NIM** | 25523013 |
| **Judul Proyek Awal** | Magangin: Platform Manajemen Magang Terpadu Berbasis AI |
| **Nama Produk** | **Magangin** |
| **Kode SIRKEL** | Usulan Judul Mandiri (Non-SIRKEL) |
| **Jenis Penugasan** | Individu |
| **Tanggal Laporan** | 8 Desember 2026 |

---

## 2. Tahap Awal — Project Refinement (Evaluasi & Penyempurnaan)

### 2.1 Peninjauan Kembali Masalah, Target Pengguna, Kompetitor, Solusi, dan Nilai Tambah
Berdasarkan evaluasi dari tiga peer reviewer pada Bagian 1 dan 2, ruang lingkup **Magangin** diperkuat tidak hanya untuk menyelesaikan fragmentasi rekrutmen dan logbook manual, tetapi juga untuk menjawab risiko **manipulasi kata kunci (*keyword stuffing*)**, **pengisian logbook secara rapel**, serta **ketidakamanan psikologis mahasiswa** saat melaporkan kendala magang.

- **Target Pengguna:**
  1. **Mahasiswa / Peserta Magang** (pencarian lowongan, simulasi peluang & uang saku, lamaran terstruktur, logbook harian & ringkasan AI).
  2. **Perusahaan / Mitra Industri (HRD & Mentor)** (publikasi & edit lowongan dengan draf AI Gemini, seleksi kandidat berbasis Explainable AI, validasi logbook & sertifikat PDF).
  3. **Admin / Koordinator Magang Kampus** (pengawasan terpusat, peringatan dini sentimen kendala privat, rekap jam kerja & ekspor laporan).
- **Nilai Tambah Utama (Mengapa Pengguna Memilih Magangin Dibanding Kompetitor):**
  - Dibanding job portal umum (Glints, Kalibrr, LinkedIn Jobs) yang berhenti di tahap melamar, **Magangin** mencakup siklus *end-to-end* hingga logbook harian, validasi mentor, dan sertifikat/rekap PDF untuk konversi SKS.
  - Dibanding portal pemerintah (MSIB Kampus Merdeka) yang terikat jadwal/kuota tertentu, **Magangin** fleksibel untuk magang mandiri/reguler sepanjang tahun serta dilengkapi **AI Smart Candidate Matcher (Explainable AI)**, **Gemini AI Assistant**, **Timestamp Lock**, dan **Proteksi Privasi Sentimen Kendala**.

### 2.2 Keputusan Fitur (Dipertahankan, Diperbaiki, Ditambahkan, Ditunda)
- **Dipertahankan:** Alur *end-to-end* 3 peran (`peserta`, `perusahaan`, `admin`), ekspor rekap PDF & CSV, serta 4 algoritma ML (Linear Regression, Logistic Regression, SVM, Naive Bayes).
- **Diperbaiki:**
  - Model AI Candidate Matcher diubah menjadi pendekatan *hybrid* (Rule-Based + pembobotan portofolio + SVM + Logistic Regression berbobot rendah di fase MVP) disertai *Explainable AI*.
  - Perbaikan rumus Sigmoid pada Logistic Regression (`1 / (1 + exp(-z))`) agar probabilitas kelolosan akurat.
  - Penghapusan seluruh data *dummy* bawaan (lowongan, pelamar, logbook, statistik dashboard, dan dokumen lamaran) agar seluruh halaman menampilkan data riil.
  - Penyempurnaan UX/UI responsif (font `Plus Jakarta Sans` konsisten, pembatasan *text scaling*, form mobile 1 kolom, dialog evaluasi responsif, dan proteksi tombol *Back* di Android).
- **Ditambahkan:**
  - Integrasi **Gemini 3.5 Flash-Lite API** (*Buat Draf Lowongan Otomatis* & *Ringkas AI Logbook*).
  - Variabel **Lokasi/UMR Daerah** dan **Skala Perusahaan** pada Linear Regression uang saku.
  - **Timestamp Lock** (maksimal H-3), **Batch Approval** mentor, dan pemisahan privasi sentimen kendala.
  - **Edit Lowongan** dengan proteksi kepemilikan perusahaan (perusahaan lain tidak bisa mengedit/menghapus).
  - **Validasi wajib isi berkas lamaran** (CV, Surat Pengantar, Portofolio) & tombol **Buka** langsung ke dokumen/tautan asli.
- **Dimodifikasi / Ditunda:** Penggabungan penuh SVM & Logistic Regression dimodifikasi menjadi bobot bertahap (Logistic Regression diberi bobot rendah 10% pada fase MVP sampai data historis riil mencukupi). Kustomisasi template PDF per prodi dijadwalkan sebagai rencana pengembangan tahap lanjut.

---

### 2.3 Tabel Tindak Lanjut Evaluasi Tiga Peer Reviewer

| Nama Reviewer | Masukan | Keputusan & Alasan | Perubahan yang Dilakukan | Bukti / Status Implementasi |
| :--- | :--- | :--- | :--- | :--- |
| **Hafidz Taufiqurrahman** (25523049) | 1. Sederhanakan lingkup AI di tahap awal (mitigasi *cold-start*); pertimbangkan gabung SVM & Logistic Regression.<br>2. Tambahkan variabel lokasi/UMR daerah & skala perusahaan pada prediksi uang saku.<br>3. Antisipasi bias sentimen logbook melalui kanal privat.<br>4. Strategi adopsi bertahap (fokus 1 prodi & UMKM). | 1. **Dimodifikasi:** SVM & Logistic Regression tetap dipisah karena fungsinya berbeda, namun memakai skema *hybrid* MVP dengan bobot Logistic Regression rendah (10%).<br>2. **Diterima:** Meningkatkan akurasi estimasi uang saku sesuai realita regional.<br>3. **Diterima:** Menjaga kejujuran mahasiswa.<br>4. **Diterima (Strategi Bisnis):** Diterapkan pada tahap uji coba kampus. | - Menerapkan skor komposit *hybrid* (Skill Match 35%, Portofolio 35%, SVM 20%, Logistic Regression 10%).<br>- Menambahkan parameter `lokasiUmr` & `skalaPerusahaan` pada `MLService.predictLinearRegression`.<br>- Memisahkan visibilitas analisis sentimen kendala hanya untuk koordinator kampus. | **Sudah Diimplementasikan**<br>- `lib/services/ai_matcher_service.dart`<br>- `lib/services/ml_service.dart`<br>- `lib/views/admin/admin_monitoring_screen.dart` |
| **Arvianta Satya Pramadani** (25523027) | 1. Cegah *keyword stuffing* dengan pembobotan berbasis bukti portofolio pada AI Candidate Matcher.<br>2. Pisahkan hak akses hasil analisis sentimen logbook (hanya kampus, bukan mentor).<br>3. Sediakan opsi kustomisasi template ekspor PDF/CSV sesuai prodi. | 1. **Diterima:** Mencegah kandidat memanipulasi skor hanya dengan menumpuk kata kunci skill.<br>2. **Diterima:** Menjamin *psychological safety* mahasiswa.<br>3. **Diterima (Bertahap):** Ekspor PDF/CSV standar sudah aktif; kustomisasi template dinamis per prodi masuk rencana pengembangan. | - Menambahkan penalti anti-*keyword stuffing* (`effectiveSkillPct * 0.70`) jika kandidat tidak melampirkan bukti portofolio/GitHub.<br>- Menampilkan indikator sentimen Naive Bayes khusus pada panel Admin/Koordinator.<br>- Menyediakan ekspor PDF rekap logbook, sertifikat PDF, dan CSV pelamar. | **Sudah Diimplementasikan (Poin 1 & 2)**; **Rencana Pengembangan (Poin 3 kustomisasi template)**<br>- `lib/services/ai_matcher_service.dart`<br>- `lib/core/utils/pdf_export_helper.dart`<br>- `lib/core/utils/csv_export_helper.dart` |
| **Muhammad Zaidan Iben Naufal** (25523055) | 1. Gunakan pendekatan hibrida (*rule-based*/similarity) pada fase MVP untuk mitigasi *cold-start*.<br>2. Tangani negasi & bahasa campuran pada Naive Bayes.<br>3. Sediakan transparansi skor (*Explainable AI*) pada pemeringkatan kandidat.<br>4. Tambahkan *timestamp lock* pengisian logbook & *batch approval* mentor. | 1. **Diterima:** Realistis saat data historis masih terbatas.<br>2. **Diterima:** Meningkatkan akurasi deteksi kendala berbahasa Indonesia-Inggris.<br>3. **Diterima:** Meningkatkan kepercayaan HRD terhadap hasil AI.<br>4. **Diterima:** Mencegah pengisian logbook rapel & meringankan beban mentor. | - Menerapkan *rule-based skill extraction* + bobot *hybrid*.<br>- Menambahkan daftar alasan skor transparan (`explanations`) di kartu *Evaluasi AI Otomatis*.<br>- Menambahkan *Timestamp Lock* (maksimal H-3) pada dialog pencatatan logbook & fitur `batchApproveActivities` untuk mentor. | **Sudah Diimplementasikan**<br>- `lib/services/ai_matcher_service.dart`<br>- `lib/views/peserta/logbook_screen.dart`<br>- `lib/services/activity_service.dart` |

---

### 2.4 Tabel Perbandingan Before vs. After

| Aspek | Before (Bagian 1 & 2) | After (Tahap Implementasi Saat Ini) | Status |
| :--- | :--- | :--- | :--- |
| **Masalah** | Fokus utama pada seleksi manual, *ghosting*, dan sulitnya rekap logbook. | Diperluas mencakup pencegahan *keyword stuffing*, pencegahan pengisian logbook rapel, dan perlindungan privasi pelaporan kendala mahasiswa. | **Sudah Diimplementasikan** |
| **Target Pengguna** | Mahasiswa, Perusahaan, Admin Kampus (umum). | Tetap 3 peran utama dengan pemisahan hak akses (RBAC) tegas, termasuk proteksi kepemilikan lowongan antar perusahaan dan privasi sentimen khusus Admin/Koordinator. | **Sudah Diimplementasikan** |
| **Fitur** | Prototipe awal masih memuat data *dummy* (lowongan, pelamar, logbook, dokumen), tombol edit belum aktif, dan beberapa layout mobile terpotong. | Seluruh data *dummy* dihapus; fitur Edit Lowongan khusus pemilik aktif; wajib isi dokumen lamaran (CV, Surat Pengantar, Portofolio) + tombol buka link/PDF langsung; *Timestamp Lock*, *Batch Approval*, ekspor PDF/CSV, serta UI responsif & logo konsisten **Magangin**. | **Sudah Diimplementasikan** |
| **Keunggulan Produk** | Alur *end-to-end* + 4 algoritma ML. | Alur *end-to-end* + **Explainable AI** berbasis bukti portofolio + **Gemini AI** + **Integritas Akademik** (*Timestamp Lock* & privasi sentimen). | **Sudah Diimplementasikan** |
| **Integrasi Mobile–Web** | Fokus pengembangan lokal pada satu platform. | Satu basis kode Flutter dikompilasi ke **Android APK (`Magangin.apk`)** dan **Web Responsif Desktop & Mobile** yang ter-deploy publik di Vercel (`https://magangin-phi.vercel.app`) dengan branding, font, dan alur identik. | **Sudah Diimplementasikan** |
| **Pemanfaatan Data** | Sebagian statistik dashboard dan daftar pelamar masih statis/*hardcoded*. | Dashboard Peserta, Dashboard Perusahaan, Daftar Pelamar, dan Lowongan membaca data riil terintegrasi Supabase (`profiles`, `lowongan`, `pendaftaran`, `kegiatan_magang`, `notifikasi`) dengan sinkronisasi UUID. | **Sudah Diimplementasikan** |
| **Machine Learning** | 4 algoritma ML masih tahap awal; rumus sigmoid lokal memiliki bug perkalian. | 4 algoritma aktif: **Linear Regression** (uang saku + UMR & skala), **Logistic Regression** (rumus sigmoid `math.exp(-z)` diperbaiki), **SVM** (kecocokan kandidat), dan **Multinomial Naive Bayes** (sentimen & domain). | **Sudah Diimplementasikan** *(pelatihan ulang model otomatis berbasis dataset historis besar masuk Rencana Pengembangan)* |
| **AI API** | Belum terintegrasi AI generatif eksternal. | Terintegrasi **Google Gemini 3.5 Flash-Lite API** (`models/gemini-3.5-flash-lite`) untuk **Buat Draf Lowongan Otomatis** dan **Ringkas AI Logbook**. | **Sudah Diimplementasikan** |
| **Manfaat bagi Pengguna** | Mempercepat pencarian lowongan dan pencatatan kegiatan. | Memangkas waktu penyusunan lowongan & rekap logbook lewat Gemini AI, memberi transparansi seleksi berbasis bukti bagi HRD & mahasiswa, serta memudahkan validasi akademik kampus. | **Sudah Diimplementasikan** |

---

## 3. Progres Persyaratan Teknis Wajib

### 3.1 Integrasi Mobile–Web & Alur End-to-End
- **Platform:** Android APK (`Magangin.apk`, `61.5 MB`) dan Web Responsif Desktop & Mobile (`https://magangin-phi.vercel.app`, terverifikasi `HTTP 200 OK` publik).
- **Alur End-to-End yang Berjalan:**
  1. **Perusahaan** login → membuat lowongan baru (bisa dibantu *Buat Draf Otomatis* Gemini AI) atau mengedit lowongan miliknya sendiri.
  2. **Mahasiswa** login → mencari lowongan aktif → melakukan simulasi uang saku & peluang lolos → mengirim lamaran dengan wajib mengisi CV, Surat Pengantar, dan Portofolio.
  3. **Perusahaan** membuka **Data Pendaftar** → meninjau berkas asli (tombol **Buka** langsung menuju dokumen/link) & melihat **Evaluasi AI Otomatis** → mengubah status (`Menunggu` → `Diproses` → `Diterima` / `Ditolak`) beserta catatan.
  4. **Mahasiswa** memantau status secara *real-time* → mencatat **Logbook Harian** (dengan *Timestamp Lock* H-3) → menggunakan **Ringkas AI (Gemini)** & ekspor rekap PDF.
  5. **Perusahaan / Admin** memvalidasi logbook (termasuk *Batch Approval*), memantau sentimen kendala, serta menerbitkan **Evaluasi & Sertifikat Magang (PDF)**.

### 3.2 Integrasi Supabase, Google Login, & Pengaturan Hak Akses (RBAC)
- **Database & Auth:** Menggunakan Supabase PostgreSQL (`20260928000001_initial_schema.sql` dan `20261007000001_enhance_google_auth.sql`) untuk autentikasi email/password, **Google Login**, penyimpanan profil, lowongan, pendaftaran, logbook, dan notifikasi.
- **Pengaturan Hak Akses (RBAC):**
  - Rute dipisahkan melalui `go_router` untuk peran `peserta`, `perusahaan`, dan `admin`.
  - Validasi kepemilikan lowongan memastikan perusahaan hanya dapat mengedit atau menghapus lowongan yang dibuat oleh perusahaannya sendiri (`v.perusahaanId == currentPerusahaanId`).

### 3.3 Integrasi AI API (Gemini 3.5 Flash-Lite)
- Dikonfigurasi pada `lib/services/gemini_service.dart` menggunakan endpoint `https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent` dengan API key dari `.env`.
- **Manfaat Nyata:**
  1. **Asisten Draf Lowongan (Perusahaan):** Menghasilkan deskripsi posisi, tanggung jawab, dan persyaratan kualifikasi terstruktur secara otomatis dari nama posisi, bidang, sistem kerja, dan durasi.
  2. **Ringkas AI Logbook (Mahasiswa):** Merangkum seluruh catatan aktivitas harian mahasiswa menjadi ringkasan laporan magang profesional siap salin.

### 3.4 Implementasi Machine Learning
1. **Linear Regression (`predictLinearRegression`):** Memprediksi estimasi uang saku bulanan berdasarkan jam kerja/minggu, jumlah skill, sektor industri, sistem kerja (WFO/Hybrid/WFH), **lokasi/UMR daerah**, dan **skala perusahaan**.
2. **Logistic Regression (`predictLogisticRegression`):** Memprediksi probabilitas kelolosan seleksi (`5%–99%`) menggunakan fungsi sigmoid $P = \frac{1}{1 + e^{-z}}$ dari IPK, kesesuaian jurusan, jumlah skill cocok, skor portofolio, dan pengalaman organisasi.
3. **Support Vector Machine / SVM (`evaluateApplicant`):** Mengklasifikasikan tingkat kecocokan kandidat (`Sangat Cocok`, `Cukup Sesuai`, `Kurang Sesuai`) beserta skor komposit *Explainable AI* dan penalti anti-*keyword stuffing*.
4. **Multinomial Naive Bayes (`classifyDomainNaiveBayes` & analisis sentimen):** Mengklasifikasikan domain spesialisasi kandidat serta sentimen logbook (`Positif`, `Netral`, `Kendala`).

### 3.5 Fitur yang Belum Selesai / Rencana Pengembangan Lanjutan
- [ ] **Kustomisasi Template Ekspor PDF per Program Studi:** Saat ini ekspor PDF menggunakan format standar kampus; editor template dinamis per prodi masuk rencana pengembangan.
- [ ] **Deployment Permanen Backend Python ML Microservice:** Saat ini aplikasi mendukung pemanggilan API microservice ML sekaligus *local fallback engine* yang sudah tervalidasi akurat di client agar aplikasi tetap berjalan lancar di Web & Mobile tanpa ketergantungan server lokal.
- [ ] **Pemindahan `GEMINI_API_KEY` ke Supabase Edge Function:** Untuk keamanan produksi skala luas agar kunci API tidak dibundel di sisi client.

---

## 4. Deliverables dan Tautan Pengumpulan

| Deliverable | Tautan | Keterangan |
| :--- | :--- | :--- |
| **Link Aplikasi Mobile (APK)** | `[ISI_LINK_GOOGLE_DRIVE_MAGANGIN_APK]` | File `Magangin.apk` (`61.5 MB`) siap instal di Android. *(Unggah ke Google Drive dengan akses "Anyone with the link" lalu tempel tautannya di sini.)* |
| **Link Aplikasi Web (Deployment)** | https://magangin-phi.vercel.app | Deployed di Vercel (Desktop & Mobile responsif, akses publik `200 OK` tanpa login Vercel). |
| **Link Repository GitHub** | https://github.com/Vida444-p1/Aplikasi-Magang | Source code lengkap Flutter (Mobile + Web), migrasi Supabase, dan petunjuk menjalankan aplikasi. |

---

## 5. Daftar Bukti Screenshot yang Disarankan (Untuk Ditempel di Google Docs / PDF)
1. Tampilan Login & Google Sign-In (Web Desktop & Mobile APK dengan logo **Magangin**).
2. Dashboard Perusahaan & Form Buat/Edit Lowongan dengan tombol **Buat Draf Otomatis (Gemini AI)**.
3. Halaman Eksplorasi Lowongan & Formulir Pendaftaran (validasi wajib isi berkas).
4. Halaman **Review Berkas Pelamar** menampilkan dokumen asli, **Evaluasi AI Otomatis (SVM, Logistic Regression, Naive Bayes)**, dan keputusan seleksi.
5. Dashboard Peserta (**AI Assistant Mahasiswa**: Prediksi Uang Saku & Peluang Lolos Seleksi) dan **Logbook Kegiatan** (**Ringkas AI Gemini** & ekspor PDF).
