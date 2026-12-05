# Keamanan Aplikasi Mobile BISINDO: OWASP Mobile Top 10 (2024)

Dokumen ini memetakan aplikasi Flutter (`mobile/`, Android) ke OWASP Mobile
Top 10 2024. Bagian server (REST API dan panel admin) dibahas terpisah di
`web/docs/owasp-top10.md`.

## Cara menjalankan pemeriksaan

Dari folder `mobile/`:

```bash
flutter analyze          # analisis statis Dart
flutter test             # unit dan widget test, termasuk test keamanan
```

Cek kerentanan paket: `pubspec.lock` dicocokkan dengan database
[OSV.dev](https://osv.dev) (ekosistem Pub), misalnya dengan
[osv-scanner](https://google.github.io/osv-scanner/):
`osv-scanner --lockfile=pubspec.lock`.

Hasil terakhir (30 November 2026):

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | 91 lulus, 0 gagal |
| OSV.dev (153 paket di `pubspec.lock`) | 0 paket rentan |

## Pemetaan per kategori

### M1 Improper Credential Usage

- Tidak ada password, token, atau kunci rahasia yang ditulis di kode Dart.
- Login memakai Firebase Auth (email/password dan Google). Token disimpan dan
  diperbarui oleh SDK Firebase, bukan oleh kode aplikasi.
- Keystore release (`key.properties`, `*.jks`, `*.keystore`) tidak masuk git
  (`android/.gitignore`).
- `google-services.json` memang ada di repo. Isinya bukan rahasia menurut
  Firebase, tapi API key-nya sebaiknya dibatasi di Google Cloud Console
  (lihat [Rekomendasi](#rekomendasi-lanjutan)).

### M2 Inadequate Supply Chain Security

- Versi paket dikunci lewat `pubspec.lock`. Hasil cek OSV.dev: tidak ada paket
  yang rentan.
- Paket berasal dari pub.dev resmi dan Google Maven (MediaPipe).

### M3 Insecure Authentication/Authorization

- Request riwayat ke server membawa `Authorization: Bearer <Firebase ID
  token>`. Server memverifikasi tanda tangan token, jadi UID tidak bisa
  dipalsukan.
- Firestore Security Rules: pengguna hanya boleh membaca dan menulis dokumen
  `users/{uid}` miliknya sendiri. Rules yang aktif di Firebase Console
  (dipublish 19 November 2026) sudah memakai aturan ini (diperiksa
  30 November 2026). **Baru:** salinannya disimpan di
  `firebase/firestore.rules` agar tercatat di git, ditambah aturan eksplisit
  yang menolak koleksi lain (Firestore juga menolaknya secara bawaan).
- Ganti password meminta password lama (reauthenticate). Akun Google yang membuat password diverifikasi ulang lewat Google bila sesinya sudah lama.

### M4 Insufficient Input/Output Validation

- Alamat server ditetapkan saat build (`ApiConfig`), memakai HTTPS, dan tidak
  bisa diubah pengguna.
- Foto profil dibatasi maksimal 600 KB (`AvatarDataUri`). Data URI yang
  rusak saat dibaca tidak membuat aplikasi crash, tapi kembali ke avatar
  bawaan.
- Data landmark divalidasi ulang di server sebelum masuk ke model.

Bukti: `test/core/api_config_test.dart`,
`test/features/profile/avatar_data_uri_test.dart`,
`test/features/scan/landmark_payload_test.dart`.

### M5 Insecure Communication

- Firebase dan layanan Google selalu memakai HTTPS.
- Server di Render memakai HTTPS.
- Risiko diterima: `network_security_config.xml` mengizinkan HTTP polos karena
  server lokal di laptop (WiFi/`adb reverse`) tidak punya sertifikat, dan
  Android tidak bisa membatasi izin per rentang IP. Untuk rilis publik yang
  hanya memakai server HTTPS, ubah `cleartextTrafficPermitted` menjadi
  `false`.

### M6 Inadequate Privacy Controls

- **Baru:** `debugPrint` dimatikan di APK release
  (`lib/core/utils/release_logging.dart`). Sebelumnya, log berisi email dan
  UID pengguna tetap tertulis ke logcat dan bisa dibaca dengan `adb logcat`.
- Aplikasi hanya meminta izin yang dibutuhkan: internet dan kamera untuk scan.

Bukti: `test/core/release_logging_test.dart`.

### M7 Insufficient Binary Protections

- Build release memakai R8 (`isMinifyEnabled = true`) untuk mengecilkan dan
  mengaburkan kode Java/Kotlin.
- Saran: bangun APK dengan
  `flutter build apk --release --obfuscate --split-debug-info=build/symbols`
  supaya nama fungsi Dart juga dikaburkan.
- Catatan: tanpa `key.properties`, build release ditandatangani dengan kunci
  debug. Untuk rilis resmi wajib memakai keystore release.

### M8 Security Misconfiguration

- Hanya `MainActivity` yang diekspor (wajib untuk launcher). Tidak ada service
  atau receiver yang terbuka untuk aplikasi lain.
- Pengaturan `allowBackup` belum diset (bawaan Android: aktif). Lihat
  rekomendasi.

### M9 Insecure Data Storage

- Data di perangkat: favorit kamus, status onboarding
  (SharedPreferences), dan riwayat terjemahan (SQLite). Tidak ada password
  atau token yang disimpan oleh kode aplikasi.
- Sesi login dikelola SDK Firebase di penyimpanan privat aplikasi.

### M10 Insufficient Cryptography

- Aplikasi tidak membuat algoritme kriptografi sendiri. Enkripsi dan tanda
  tangan ditangani TLS, Firebase Auth (JWT RS256), dan sistem Android.

## Rekomendasi lanjutan

Butir berikut tidak diubah di kode karena memengaruhi perilaku aplikasi atau
butuh akses ke console:

1. Jaga `firebase/firestore.rules` tetap sama dengan rules di Firebase
   Console. Setiap perubahan rules sebaiknya lewat berkas ini dan di-review
   tim dulu.
2. Batasi API key Android di Google Cloud Console > Credentials: hanya untuk
   aplikasi `com.bisindo.bisindo_translator` dengan SHA-1 keystore release.
3. Set `android:allowBackup="false"` bila riwayat terjemahan tidak boleh ikut
   dicadangkan ke Google Drive atau dipindah lewat `adb backup`.
4. Matikan HTTP polos (`cleartextTrafficPermitted="false"`) untuk APK yang
   hanya memakai server HTTPS.
5. Bangun APK rilis dengan `--obfuscate` dan keystore release.
