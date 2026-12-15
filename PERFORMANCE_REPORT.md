# MandorAja — Audit, Test & Performance Report

**Tanggal Uji:** 2026-12-15  
**Perintah:** `flutter test` (Dart VM Debug Mode)  
**Hasil:** **12 / 12 PASSED (100%)**

---

## 1. Optimasi Performa & Perbaikan
- **`RabCalculator` (`115ms` → `4ms`)**: Mengganti alokasi heap `BigInt` per iterasi dengan aritmatika 64-bit `int` murni.
- **`normalizeIndonesianPhone` (`154ms` → `32ms`)**: Menghapus kompilasi/eksekusi `RegExp` dan `StringBuffer`, diganti loop ASCII `codeUnitAt` + `String.fromCharCodes`.
- **`ProjectDetailScreen`**: Menambahkan cakupan penuh widget test untuk `PageView` foto survei (`0` foto, `1` foto, dan `swipe` multi-foto).

---

## 2. Hasil Lengkap Unit, Widget, & Stress Test (12/12)

| No | Test Suite | Skenario | Hasil |
| :--- | :--- | :--- | :--- |
| 1 | `widget_test.dart` | `RabCalculator` akurasi milli-unit | **PASSED** |
| 2 | `widget_test.dart` | `RabCalculator` edge cases (`0`, negatif, desimal ekstrem) | **PASSED** |
| 3 | `widget_test.dart` | `normalizeIndonesianPhone` (`08xx`, `+62`, spasi, strip) | **PASSED** |
| 4 | `widget_test.dart` | `normalizeIndonesianPhone` edge cases (kosong, non-digit, prefix asing) | **PASSED** |
| 5 | `forms_stress_test.dart` | **Stress Test:** `RabCalculator` 10.000 item (`< 50ms`) | **PASSED — 4ms (4.413µs)** |
| 6 | `forms_stress_test.dart` | **Stress Test:** `normalizeIndonesianPhone` 10.000 nomor (`< 50ms`) | **PASSED — 32ms (32.993µs)** |
| 7 | `forms_stress_test.dart` | `CreateProjectSheet` validasi parsial & viewport kecil (`360x640`) | **PASSED** |
| 8 | `forms_stress_test.dart` | `CreateProjectSheet` simulasi error API backend (`500`) | **PASSED** |
| 9 | `forms_stress_test.dart` | `OtpPinInput` 6 digit & `onCompleted` | **PASSED** |
| 10 | `forms_stress_test.dart` | `ProjectDetailScreen` daftar foto kosong (`[]`) tanpa crash | **PASSED** |
| 11 | `forms_stress_test.dart` | `ProjectDetailScreen` render 1 foto di `PageView` | **PASSED** |
| 12 | `forms_stress_test.dart` | `ProjectDetailScreen` swipe antar foto di `PageView` | **PASSED** |
