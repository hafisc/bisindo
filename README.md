<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="mobile/assets/images/logo-dark.png">
  <img src="mobile/assets/images/bisindo-logo.webp" alt="BISINDO Translator" width="320">
</picture>

<h3>Penerjemah Bahasa Isyarat Indonesia secara real-time lewat kamera HP</h3>

[![Flutter](https://img.shields.io/badge/Flutter-3.32-02569B?style=flat-square&logo=flutter&logoColor=white)](mobile/README.md)
[![Flask](https://img.shields.io/badge/Flask-REST%20API-000000?style=flat-square&logo=flask&logoColor=white)](web/README.md)
[![Model](https://img.shields.io/badge/SVM%20RBF-akurasi%2086%2C6%25%20%28frame%20HP%29-F7931E?style=flat-square&logo=scikitlearn&logoColor=white)](ml/README.md)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%26%20Firestore-FFCA28?style=flat-square&logo=firebase&logoColor=black)](https://firebase.google.com)
[![Release](https://img.shields.io/github/v/release/hafisc/bisindo?include_prereleases&style=flat-square&label=APK&color=2563EB)](https://github.com/hafisc/bisindo/releases)

Project Based Learning Semester 5, Kelompok 1

[Fitur](#fitur) &nbsp;·&nbsp; [Cara Kerja](#cara-kerja) &nbsp;·&nbsp; [Coba Langsung](#coba-langsung) &nbsp;·&nbsp; [Menjalankan](#menjalankan) &nbsp;·&nbsp; [Dokumentasi](#dokumentasi) &nbsp;·&nbsp; [Tim](#tim)

<br>
</div>

## Tentang

Banyak orang ingin berkomunikasi dengan teman tuli tetapi belum menguasai bahasa isyarat. BISINDO Translator mengenali huruf BISINDO yang diperagakan di depan kamera, lalu menampilkannya sebagai teks dan membacakannya dengan suara. Aplikasi ini juga menyediakan kamus dan mode belajar untuk berlatih.

## Fitur

| Fitur | Fungsi |
| :--- | :--- |
| **Scan real-time** | Mengenali huruf A-Z dari kamera, lalu menampilkan dan membacakannya. Saran kata muncul saat mengeja (mis. T-E-R → TERIMA KASIH) |
| **Mode Belajar** | Latihan memperagakan huruf acak dengan skor |
| **Kamus** | Gambar bentuk tangan huruf A-Z BISINDO beserta cara memperagakannya |
| **Favorit** | Menyimpan huruf yang sering dilatih |
| **Riwayat** | Hasil terjemahan tersimpan per akun dan tersinkron ke server |
| **Beranda** | Pintasan ke semua fitur dan tips harian yang berganti setiap hari |
| **Akun** | Login email atau Google, verifikasi email otomatis, edit profil dan foto, ganti password (akun Google bisa membuat password) |
| **Panel Admin** | Web untuk mengelola pengguna, log deteksi, dataset, dan versi model |

## Tampilan Aplikasi

### Aplikasi Mobile

<table>
  <tr>
    <td align="center"><img src="mobile/docs/screenshots/onboarding-1.webp" width="240" alt="Onboarding 1"><br><sub><b>Onboarding 1</b></sub></td>
    <td align="center"><img src="mobile/docs/screenshots/onboarding-2.webp" width="240" alt="Onboarding 2"><br><sub><b>Onboarding 2</b></sub></td>
    <td align="center"><img src="mobile/docs/screenshots/onboarding-3.webp" width="240" alt="Onboarding 3"><br><sub><b>Onboarding 3</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="mobile/docs/screenshots/login.webp" width="240" alt="Masuk"><br><sub><b>Masuk</b></sub></td>
    <td align="center"><img src="mobile/docs/screenshots/beranda.webp" width="240" alt="Beranda"><br><sub><b>Beranda</b></sub></td>
    <td align="center"><img src="mobile/docs/screenshots/kamus.webp" width="240" alt="Kamus BISINDO"><br><sub><b>Kamus BISINDO</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="mobile/docs/screenshots/kamus-detail.webp" width="240" alt="Detail Huruf"><br><sub><b>Detail Huruf</b></sub></td>
    <td align="center"><img src="mobile/docs/screenshots/riwayat.webp" width="240" alt="Riwayat"><br><sub><b>Riwayat</b></sub></td>
    <td align="center"><img src="mobile/docs/screenshots/profil.webp" width="240" alt="Profil"><br><sub><b>Profil</b></sub></td>
  </tr>
</table>

### Panel Admin (Web)

<table>
  <tr>
    <td align="center" colspan="2"><img src="web/docs/screenshots/admin-dashboard.webp" width="820" alt="Dashboard admin"><br><sub><b>Dashboard</b>: ringkasan pengguna, deteksi, dan huruf yang paling sering terdeteksi</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="web/docs/screenshots/admin-dataset.webp" width="400" alt="Kelola dataset"><br><sub><b>Dataset</b>: unggah CSV landmark dan lihat sebaran kelas</sub></td>
    <td align="center"><img src="web/docs/screenshots/admin-model.webp" width="400" alt="Kelola model"><br><sub><b>Model</b>: unggah versi model SVM dan lihat model yang aktif</sub></td>
  </tr>
</table>

## Cara Kerja

```mermaid
flowchart LR
    A["Kamera HP"] --> B["MediaPipe<br/>titik tangan"]
    B -- "21 atau 42 titik" --> C["Server Flask<br/>/api/predict"]
    C --> D["Model SVM"]
    D -- "huruf" --> E["Aplikasi<br/>teks dan suara"]
```

HP hanya mengirim koordinat titik tangan, bukan gambar kamera. Server menormalkan koordinat menjadi 127 fitur, lalu model SVM (kernel RBF) menebak hurufnya. Model dilatih dari 5.789 foto dan mencapai **akurasi 86,6%** pada foto uji yang belum pernah dilihat model, dinilai dalam bentuk frame kamera HP (rata-rata 5 pembagian per kelompok foto). Alur lengkap dari foto sampai model ada di [ml/README.md](ml/README.md).

| Bagian | Teknologi |
| :--- | :--- |
| Mobile | Flutter, Riverpod, GoRouter, MediaPipe Hand Landmarker, SQLite |
| Backend | Flask, SQLAlchemy, PostgreSQL, Gunicorn, Docker, Railway |
| Machine Learning | Python, scikit-learn, MediaPipe, pandas |
| Layanan | Firebase Auth dan Firestore |

## Coba Langsung

| | Alamat |
| :--- | :--- |
| Server API | [bisindo-translator.up.railway.app/api/status](https://bisindo-translator.up.railway.app/api/status) |
| Panel admin | [bisindo-translator.up.railway.app/admin](https://bisindo-translator.up.railway.app/admin) |
| APK Android | Halaman [Releases](https://github.com/hafisc/bisindo/releases) |

Aplikasi langsung terhubung ke server di atas, jadi APK bisa dipasang dan dipakai tanpa mengatur apa pun dan tanpa menjalankan server sendiri.

## Menjalankan

Butuh Flutter 3.32 atau lebih baru, Python 3.10 atau lebih baru, dan HP Android asli. Emulator tidak bisa menjalankan MediaPipe.

**Aplikasi** dijalankan dari folder `mobile/`, dengan HP tersambung lewat USB dan `google-services.json` sudah ada di `mobile/android/app/`. Aplikasi otomatis memakai server online.

```bash
flutter pub get
flutter run                      # mode pengembangan
flutter build apk --release      # APK untuk dibagikan
```

**Server lokal** (opsional, untuk mengembangkan backend) dijalankan dari folder `web/`, lalu aplikasi diarahkan ke laptop saat build:

```bash
pip install -r requirements.txt
python run.py
```

```bash
adb reverse tcp:5000 tcp:5000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:5000
```

Pengaturan lain seperti koneksi lewat WiFi dan deploy server ada di [Dokumentasi](#dokumentasi).

## Struktur Repositori

```
bisindo/
├── mobile/   Aplikasi Flutter
├── web/      Server Flask: REST API dan panel admin
└── ml/       Dataset, training, dan evaluasi model
```

## Dokumentasi

| Dokumen | Isi |
| :--- | :--- |
| [mobile/README.md](mobile/README.md) | Struktur kode, alamat server, Firestore, build APK release |
| [web/README.md](web/README.md) | Daftar endpoint API, panel admin, variabel lingkungan, deploy ke Railway |
| [ml/README.md](ml/README.md) | Dataset, pipeline training, hasil evaluasi model |

Pengujian otomatis: 139 test mobile (`flutter test`), 199 test web (`pytest`), dan 27 test ML.

## Tim

<div align="center">

![Progres](https://img.shields.io/badge/progres%20proyek-100%25-16A34A?style=for-the-badge)

**Pekerjaan dibagi rata.** Setiap anggota memegang satu bagian di aplikasi mobile, server web, dan machine learning, sehingga beban tiap orang sama besar, yaitu 20% dari keseluruhan proyek.

</div>

| Anggota | Mobile | Web | Machine Learning | Progres |
| :--- | :--- | :--- | :--- | :---: |
| Aryaputra Ferdiananta | Kamus BISINDO | API kamus | Konversi model\* | 100% |
| Fadhil Taufiqurrachman | Onboarding, login, register | API autentikasi\* | Ekstraksi landmark MediaPipe | 100% |
| M. Aldyth Rafiansyah Fauzi | Scan kamera | API prediksi | Training model | 100% |
| Mohammad Al Hafis H. | Beranda dan navigasi | Panel admin | Evaluasi model | 100% |
| Mokhamad Rizki Hadiono S. | Riwayat dan profil | API riwayat dan profil | Pengumpulan dan pembersihan dataset | 100% |

<sub>\* Disesuaikan selama pengerjaan: model SVM tidak bisa dikonversi ke TFLite sehingga prediksi dijalankan di server, dan login ditangani langsung oleh Firebase Auth. Progres per 15 November 2026.</sub>
