# MandorAja

Aplikasi mobile Flutter (Client & Mandor) untuk **MandorAja** — platform manajemen proyek konstruksi & renovasi berbasis **Supabase** dengan arsitektur production-hardened (`PLAN.md` v5.0) dan build iOS Debug `.ipa` otomatis via GitHub Actions (`HOW_TO.md`).

---

## 1. Struktur Proyek (`lib/`)

```text
lib/
├── main.dart                                # Entry point, inisialisasi Supabase, & reactive role router
├── core/
│   ├── constants/app_constants.dart         # Batas geografis Indonesia, limit survei (3), limit upload (5), nama bucket
│   ├── math/rab_calculator.dart             # Kalkulator RAB integer milli-units (identik dengan SQL)
│   ├── theme/app_theme.dart                 # Tema Merah-Putih (#C81E2B / #FFFFFF) tanpa pink surface tint
│   ├── types/service_result.dart            # Sealed class ServiceResult<T> (ServiceOk / ServiceErr)
│   ├── utils/
│   │   ├── error_mapper.dart                # Penerjemah error Supabase/jaringan ke bahasa Indonesia
│   │   └── phone_formatter.dart             # Normalisasi nomor HP Indonesia ke format 628xxx
│   └── widgets/
│       ├── animated_press_button.dart       # Tombol dengan micro-animation scale (0.96)
│       ├── animated_project_card.dart       # Kartu proyek dengan status badge berwarna
│       ├── confirm_dialog.dart              # Popup konfirmasi reusable (keluar akun, dll.)
│       ├── fade_slide_in.dart               # Animasi masuk GPU-only (Transform + Opacity)
│       ├── gradient_header.dart             # Header merah gradasi + avatar inisial user
│       ├── map_location_picker.dart         # Peta interaktif OpenStreetMap (pin tengah, debounce 2 detik, tombol Locate)
│       ├── otp_pin_input.dart               # Input OTP 6 kotak terpisah (auto-next, auto-back, support paste)
│       └── pulsing_logo.dart                # Layar loading awal dengan pulse logo.jpg
├── models/
│   └── project_model.dart                   # Model ProjectModel & enum UserRole / ProjectStatus
├── services/
│   └── supabase_service.dart                # Wrapper Auth, Profile, Projects, Storage, & Hardened RPCs
└── features/
    ├── auth/auth_screen.dart                # Masuk, Daftar, & Verifikasi Email OTP 6 digit (rate-limit timer)
    ├── client/
    │   ├── client_home_screen.dart          # Beranda Klien (daftar proyek & tombol Survei Baru)
    │   └── create_project_sheet.dart        # Bottom sheet pengajuan survei + peta + upload maks 5 foto
    └── mandor/
        └── mandor_home_screen.dart          # Beranda Mandor (daftar survei & proyek berjalan)
```

---

## 2. Alur Utama (App Flow)

1. **Splash & Inisialisasi**:
   - Native splash (`assets/splash.jpg` fullscreen) → `PulsingLogo` (`assets/logo.jpg`) saat mengecek sesi & role di `public.profiles`.
2. **Autentikasi (`AuthScreen`)**:
   - **Daftar**: Input Nama Lengkap, No. WhatsApp (`08xx` → `628xx`), Email, Password → Supabase mengirim **Email OTP 6 digit** (via Resend SMTP) → user memasukkan 6 digit PIN → otomatis verifikasi & masuk.
   - **Masuk**: Email + Password → jika sudah terverifikasi langsung masuk; jika belum terverifikasi otomatis kirim ulang OTP dan arahkan ke halaman verifikasi 6 digit.
3. **Pengajuan Survei (Client)**:
   - Client menekan **Survei Baru** → mengisi Judul, Kategori, Deskripsi, Alamat → memilih titik lokasi di `MapLocationPicker` (pin tengah, tunggu 2 detik stabil, tombol Locate GPS) → opsional unggah **0–5 foto kondisi awal** → foto diunggah ke bucket `project-photos` (`{project_id}/{user_id}/{timestamp}.jpg`) dan path disimpan ke `projects.photo_paths`.

---

## 3. Role-Based Access

| Role | Akses di Aplikasi Mobile | Keterangan |
| :--- | :--- | :--- |
| **`client`** | `ClientHomeScreen` | Melihat proyek sendiri, mengajukan survei baru (maks 3 `pending_survey`), menyetujui/revisi RAB, upload bukti bayar termin. |
| **`mandor`** | `MandorHomeScreen` | Melihat proyek yang ditugaskan (`pending_survey` sebagai surveyor, `in_progress` sebagai mandor). |
| **`admin`** | **Diblokir dari Mobile** | Otomatis `signOut()` jika login di mobile. Admin hanya mengakses melalui Admin Web Dashboard. |

---

## 4. Database & Migrasi Supabase

Jalankan file SQL berikut secara berurutan di **Supabase Dashboard → SQL Editor**:
1. [001_init_hardened.sql](supabase/migrations/001_init_hardened.sql) — Schema `private`, tabel, trigger, RLS policies, per-column grants, storage buckets, & hardened RPCs.
2. [002_project_initial_photos.sql](supabase/migrations/002_project_initial_photos.sql) — Kolom `photo_paths` pada `public.projects` & policy update untuk foto survei awal klien.

---

## 5. Build & Jalankan

- **Android (Local)**:
  ```powershell
  flutter pub get
  flutter run
  ```
- **iOS Unsigned Debug `.ipa` (GitHub Actions)**:
  Buka tab **Actions** → **Build Unsigned Debug iOS IPA** → **Run workflow**, lalu unduh artifact `Runner.ipa` untuk sideload via Sideloadly/AltStore dan `flutter attach`.
