# Magangin — Platform Manajemen Magang Terpadu Berbasis AI

**Magangin** adalah ekosistem digital *end-to-end* berbasis **Web (Desktop & Mobile)** dan **Android Mobile (APK)** untuk pencarian lowongan magang, pendaftaran berkas terstruktur, seleksi kandidat otomatis berbasis *Explainable AI*, pencatatan logbook harian dengan *Timestamp Lock*, serta penerbitan rekap & sertifikat PDF.

- **Identitas Pembuat:** Vida Rizki Prasetyo (`25523013`)
- **Live Web Deployment (Vercel):** https://magangin-phi.vercel.app
- **Laporan Progres:** [LAPORAN_PROGRES_MAGANGIN.md](LAPORAN_PROGRES_MAGANGIN.md)

---

## Fitur Utama

1. **Multi-Role & RBAC (3 Peran):**
   - **Mahasiswa / Peserta:** Eksplorasi lowongan, simulasi peluang lolos & estimasi uang saku (ML), pendaftaran wajib berkas (CV, Surat Pengantar, Portofolio), pelacakan status *real-time*, Logbook harian (*Timestamp Lock* H-3), **Ringkas AI (Gemini)**, dan ekspor PDF.
   - **Perusahaan / Mitra Industri:** Manajemen & Edit lowongan (dengan proteksi kepemilikan perusahaan), **Buat Draf Lowongan Otomatis (Gemini AI)**, Review Berkas & dokumen asli, **Evaluasi AI Otomatis (SVM, Logistic Regression, Naive Bayes)**, validasi logbook (*Batch Approval*), serta Evaluasi & Sertifikat Magang PDF.
   - **Admin / Koordinator Kampus:** Monitoring seluruh peserta, deteksi dini sentimen kendala privat, manajemen lowongan & pengguna.
2. **Integrasi Backend & Auth:** Supabase PostgreSQL, Supabase Storage, dan **Google Login**.
3. **AI Generatif:** Google **Gemini 3.5 Flash-Lite API** (`models/gemini-3.5-flash-lite`).
4. **Machine Learning (4 Algoritma):** Linear Regression, Logistic Regression (Sigmoid), Support Vector Machine (SVM), dan Multinomial Naive Bayes.

---

## Petunjuk Singkat Menjalankan Aplikasi

### Prasyarat
- **Flutter SDK** (`>= 3.3.0`, channel `stable`)
- **Android Studio / Android SDK** (untuk build/run Android) atau **Chrome** (untuk Web)
- Akun **Supabase** dan **Gemini API Key** (Google AI Studio)

### 1. Clone Repository
```bash
git clone https://github.com/Vida444-p1/Aplikasi-Magang.git
cd Aplikasi-Magang
```

### 2. Konfigurasi Environment (`.env`)
Salin file `.env.example` menjadi `.env` di folder utama project, lalu isi kredensial Anda:
```env
SUPABASE_URL=https://<project-id>.supabase.co
SUPABASE_ANON_KEY=<supabase-anon-key>
GEMINI_API_KEY=<gemini-api-key>
```
*(Jalankan migrasi SQL di folder `supabase/migrations/` pada Supabase SQL Editor jika membuat database baru.)*

### 3. Install Dependensi
```bash
flutter pub get
```

### 4. Menjalankan Aplikasi
- **Di Web (Chrome):**
  ```bash
  flutter run -d chrome
  ```
- **Di Android (Emulator / HP via USB Debugging):**
  ```bash
  flutter run
  ```

### 5. Build Produksi (APK & Web)
- **Build Android APK Release:**
  ```bash
  flutter build apk --release
  ```
  Hasil APK tersedia di `build/app/outputs/flutter-apk/app-release.apk`.
- **Build Web Release:**
  ```bash
  flutter build web --release
  ```
  Hasil Web tersedia di folder `build/web/` (siap di-deploy ke Vercel/Netlify).
