# UI Test (End-to-End) Aplikasi BISINDO dengan Appium

Test di folder ini menjalankan aplikasi sungguhan di HP Android atau emulator,
lalu menekan tombol dan mengetik seperti pengguna. Fungsinya melengkapi unit
test Flutter di `mobile/test/`:

| Lapisan | Alat | Lokasi |
|---|---|---|
| Unit dan widget test | `flutter test` | `mobile/test/` |
| UI / end-to-end test | Appium + UiAutomator2 + pytest | `mobile/e2e/` |

Tombol dicari dari teks yang tampil di layar (accessibility id). Kode aplikasi
tidak perlu diubah.

## Persiapan (sekali saja)

1. Node.js 20+ dan Python 3.10+.
2. Pasang Appium dan driver Android:
   ```bash
   npm install -g appium
   appium driver install uiautomator2
   ```
3. Pasang klien Python (dari folder `mobile/e2e`):
   ```bash
   pip install -r requirements.txt
   ```
4. Set `ANDROID_HOME` ke folder Android SDK, misalnya
   `C:\Users\<nama>\AppData\Local\Android\Sdk`.
5. HP: aktifkan **Opsi pengembang** dan **USB debugging**, sambungkan USB,
   lalu pastikan `adb devices` menampilkan status `device`.

## Menjalankan

```bash
# Terminal 1: server Appium
appium

# Terminal 2 (opsional): server Flask, agar layar Scan "Terhubung"
cd web && python run.py
adb reverse tcp:5000 tcp:5000

# Terminal 3: pasang APK lalu jalankan test
cd mobile
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
cd e2e
python -m pytest
```

Sebelum test dijalankan, aplikasi harus **sudah login** di HP. Test hanya
menekan menu dan tidak mengubah data, kecuali test favorit. Test favorit
mengembalikan status huruf C seperti semula di akhir test.

### Test login dan onboarding

Test di `tests/test_06_login.py` menghapus data aplikasi, jadi HP akan logout.
Test ini hanya jalan bila diizinkan:

```bash
# PowerShell
$env:BISINDO_E2E_RESET = "1"
$env:BISINDO_E2E_EMAIL = "akun-test@contoh.com"     # opsional
$env:BISINDO_E2E_PASSWORD = "..."                   # opsional
python -m pytest tests/test_06_login.py
```

Pakai akun khusus test, jangan akun pribadi. Kata sandi hanya diisi lewat
variabel environment dan tidak ditulis di kode.

## Daftar skenario

| Berkas | Skenario |
|---|---|
| `test_01_beranda.py` | Menu Beranda tampil; navigasi bar bawah Kamus, Riwayat, Profil, Beranda |
| `test_02_kamus.py` | Daftar huruf; buka dari Beranda; cari "B" (1 hasil); cari "zz" (0 hasil); detail gesture |
| `test_03_favorit.py` | Tambah ke favorit, muncul di halaman Favorit, hapus lagi |
| `test_04_scan_belajar.py` | Layar Scan dan kontrolnya; Mode Belajar terbuka dan bisa kembali |
| `test_05_riwayat.py` | Riwayat dan filternya; buka dari Beranda; filter Suara |
| `test_06_login.py` | Onboarding; validasi login kosong; ke halaman Daftar; login akun test |

Hasil terakhir (30 November 2026, Samsung Galaxy A54, Android 17):
20 test, semuanya lulus (termasuk login dengan akun test). Tanpa
`BISINDO_E2E_RESET=1`: 16 lulus, 4 dilewati.

## Catatan

- Login Firebase pernah butuh 81 detik sebelum berhasil, jadi batas waktu
  test login 120 detik (atur lewat `BISINDO_E2E_LOGIN_TIMEOUT`).
- Menghapus data aplikasi juga mencabut izin kamera. Test memberi izin
  kamera dan mikrofon otomatis setiap kali aplikasi dibuka ulang.
- Ketukan saat animasi pindah halaman kadang diabaikan Flutter, jadi tombol
  kembali diketuk ulang sekali bila halaman belum berpindah
  (`tap_then_expect`).
