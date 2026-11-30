# Keamanan Server BISINDO: OWASP Top 10 (2021)

Dokumen ini memetakan server Flask (`web/`: REST API untuk aplikasi mobile dan
panel admin) ke OWASP Top 10 2021. Setiap kategori berisi kontrol yang sudah
ada, bukti pengujiannya, dan risiko yang masih tersisa.

## Cara menjalankan pemeriksaan

Dari folder `web/`:

```bash
pip install -r requirements-dev.txt

# 1. Test keamanan otomatis (bagian dari test suite biasa)
python -m pytest tests/test_security.py tests/test_firebase_token.py -v

# 2. SAST: analisis statis kode Python
python -m bandit -r app

# 3. SCA: cek dependensi yang punya CVE
python -m pip_audit -r requirements.txt
```

Hasil terakhir (30 November 2026):

| Alat | Hasil |
|---|---|
| pytest (seluruh suite) | 189 lulus, 0 gagal |
| bandit | 0 issue. Satu temuan B608 diperiksa dan ditandai `nosec` (lihat A03) |
| pip-audit | Tidak ada dependensi yang rentan |

Untuk DAST (uji dari luar), jalankan server lalu pindai dengan
[OWASP ZAP](https://www.zaproxy.org/) mode *Automated Scan* ke
`http://127.0.0.1:5000`. Lihat bagian [Pemindaian ZAP](#pemindaian-zap).

## Pemetaan per kategori

### A01 Broken Access Control

- Semua halaman dan aksi `/admin/*` memakai `@login_required`.
- Endpoint `/api/history` dan `/api/profile` mengambil identitas dari Firebase
  ID token. Di server publik (`REQUIRE_FIREBASE_AUTH=1`, sudah diset di
  `render.yaml`), header `X-User-Id` saja ditolak, jadi pengguna tidak bisa
  membaca riwayat orang lain dengan menebak UID (IDOR).
- Riwayat dihapus dan dibaca berdasarkan pemiliknya. Pengguna lain tidak bisa
  menghapus riwayat milik orang lain.
- Redirect `next=` setelah login hanya boleh ke `/admin` (mencegah open
  redirect).

Bukti: `test_a01_*`, `test_history.py::test_riwayat_terisolasi_antar_pengguna`,
`test_history.py::test_tidak_bisa_hapus_riwayat_pengguna_lain`,
`test_admin.py::test_login_redirect_next_hanya_ke_admin`.

### A02 Cryptographic Failures

- `SECRET_KEY` tidak ditulis di kode. Kunci ini dibuat acak per instalasi atau
  diambil dari env (di Render memakai `generateValue`).
- Cookie sesi memakai `HttpOnly` dan `SameSite=Lax`, ditambah `Secure` di HTTPS.
- **Baru:** header HSTS dikirim saat `SESSION_COOKIE_SECURE=1`, supaya browser
  selalu memakai HTTPS.
- Token Firebase diverifikasi dengan RS256 dan kunci publik Google. Audience,
  issuer, dan masa berlakunya juga diperiksa.

Bukti: `test_a02_*`, `test_admin.py::test_secret_key_acak_dibuat_dan_dipakai_ulang`.

### A03 Injection

- Query database memakai SQLAlchemy ORM dengan parameter, bukan string SQL.
  Pencarian memakai `icontains(..., autoescape=True)`.
- Template Jinja meng-escape output secara otomatis, dan tidak ada `|safe`.
- **Baru:** Content-Security-Policy `script-src 'self'`. Kalau ada script
  sisipan, browser tidak akan menjalankannya. Handler `onsubmit` inline
  dipindah ke `static/js/admin.js` (atribut `data-confirm`).
- Temuan bandit B608 di `app/schema.py` adalah false positive. Nama kolom
  berasal dari konstanta `_COPIED_COLUMNS`, bukan input pengguna.

Bukti: `test_a03_sql_injection_pada_pencarian_tidak_bocor`,
`test_a03_xss_nama_pengguna_di_escape`,
`test_a03_template_tanpa_handler_javascript_inline`.

### A04 Insecure Design

- Training model tidak dijalankan dari request web, jadi tidak bisa memblokir
  server. Training dilakukan lewat CLI, lalu artefaknya diunggah.
- Ukuran unggahan dibatasi `MAX_CONTENT_LENGTH` (64 MB).
- Data landmark divalidasi jumlah dan tipenya sebelum masuk ke model.

Bukti: `test_a05_unggahan_terlalu_besar_ditolak`, `test_predict.py`.

### A05 Security Misconfiguration

- Debugger Werkzeug mati secara bawaan (`FLASK_DEBUG=0`).
- Header: `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`,
  `Referrer-Policy`. **Baru:** `Content-Security-Policy`,
  `Permissions-Policy`, dan `Cache-Control: no-store` untuk halaman admin.
- **Baru:** galat tak terduga di `/api/predict` tidak lagi mengirim pesan
  exception ke klien. Detailnya hanya dicatat di log server.
- Saat start, `run.py` memperingatkan bila password admin masih `admin123`.

Bukti: `test_a05_*`, `test_admin.py::test_header_keamanan_terpasang`.

### A06 Vulnerable and Outdated Components

- Dependensi diperiksa dengan `pip-audit`. Hasil terakhir: tidak ada CVE.
- Versi scikit-learn dikunci `<1.11` agar artefak model tetap terbaca.

### A07 Identification and Authentication Failures

- Password admin dibandingkan dengan `hmac.compare_digest` (tahan serangan
  timing).
- Login dikunci 10 menit setelah 5 kali gagal dari alamat yang sama.
- Sesi dibersihkan saat login (mencegah session fixation), dan logout wajib
  memakai CSRF token.
- **Baru:** bila `ADMIN_PASSWORD` di env kosong, semua login ditolak.
  Sebelumnya, login dengan password kosong justru diterima.
- Token `alg: none`, tanda tangan palsu, audience atau issuer salah, dan token
  kedaluwarsa semuanya ditolak.

Bukti: `test_a07_*`, `test_firebase_token.py::test_token_tidak_sah_ditolak`,
`test_admin.py::test_login_dikunci_setelah_terlalu_banyak_gagal`.

### A08 Software and Data Integrity Failures

- Semua form admin memakai CSRF token.
- Berkas model yang diunggah dicatat hash SHA-256-nya.
- Risiko tersisa: lihat butir pertama di [Risiko yang diterima](#risiko-yang-diterima).

### A09 Security Logging and Monitoring Failures

- Galat tak terduga di `/api/predict` dicatat lewat `app.logger.exception`.
- Di Render, log gunicorn bisa dilihat di dashboard.
- Saran lanjutan: catat percobaan login admin yang gagal beserta IP-nya.

### A10 Server-Side Request Forgery (SSRF)

- Server hanya mengambil URL tetap, yaitu kunci publik Google untuk verifikasi
  token. Tidak ada URL dari input pengguna yang diambil server. `avatar_url`
  hanya disimpan sebagai teks, tidak diunduh.

## Risiko yang diterima

| Risiko | Alasan diterima / mitigasi |
|---|---|
| Model `.joblib` dimuat dengan pickle. Berkas berbahaya bisa menjalankan kode di server | Hanya admin yang bisa mengunggah (login, CSRF, lockout). Jangan pernah mengunggah model dari sumber tak dikenal |
| CORS `/api/*` mengizinkan semua origin | API memakai token Bearer, bukan cookie, jadi situs lain tidak bisa memakai sesi pengguna |
| CSP masih mengizinkan `style-src 'unsafe-inline'` | Template memakai atribut `style`. Style inline tidak bisa menjalankan script |
| Penghitung lockout login disimpan di memori | Server berjalan dengan 1 worker (Procfile/Dockerfile). Penghitung reset saat restart |
| `/api/predict` belum punya rate limit | Dapat ditambah dengan Flask-Limiter bila server dipakai publik |

## Pemindaian ZAP

1. Jalankan server: `python run.py`.
2. Buka OWASP ZAP, pilih **Automated Scan**, isi URL `http://127.0.0.1:5000`,
   lalu klik **Attack**.
3. Simpan laporan lewat **Report > Generate Report** (HTML) untuk lampiran.

Peringatan ZAP yang wajar muncul di server lokal:

- "Strict-Transport-Security Header Not Set": HSTS sengaja hanya dikirim saat
  HTTPS.
- "CSP: style-src unsafe-inline": lihat tabel risiko di atas.
