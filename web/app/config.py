import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent

# Folder data yang ditulis saat runtime: database SQLite, dataset unggahan, dan
# model unggahan. Di cloud, arahkan ke volume persisten lewat env INSTANCE_DIR,
# karena filesystem container dibuang setiap redeploy.
INSTANCE_DIR = Path(os.environ.get("INSTANCE_DIR") or (BASE_DIR / "instance"))


def _database_uri() -> str:
    """URI database, dengan dukungan Postgres untuk deployment cloud.

    Penyedia cloud (Railway, Render, Heroku) memberi ``postgres://`` atau
    ``postgresql://`` tanpa nama driver. SQLAlchemy 2 menolak ``postgres://``,
    dan driver bawaan untuk ``postgresql://`` berbeda antarversi (psycopg2 di
    2.0, psycopg 3 di 2.1). Karena itu URL dinormalkan ke
    ``postgresql+psycopg://``, sesuai driver di requirements.txt. URL yang
    sudah menyebut driver sendiri dibiarkan apa adanya.
    """
    url = (os.environ.get("DATABASE_URL") or "").strip()

    if not url:
        return f"sqlite:///{(INSTANCE_DIR / 'bisindo.db').as_posix()}"

    for prefix in ("postgres://", "postgresql://"):
        if url.startswith(prefix):
            url = "postgresql+psycopg://" + url[len(prefix) :]
            break

    return url


class Config:
    """Konfigurasi dasar. Nilainya dibaca dari environment (file .env)."""

    # Kosong berarti create_app membuat kunci acak dan menyimpannya di
    # INSTANCE_DIR. Jangan pakai nilai tetap di kode: siapa pun yang tahu
    # kuncinya bisa memalsukan cookie sesi admin.
    SECRET_KEY = os.environ.get("SECRET_KEY") or None

    # Cookie sesi admin tidak ikut terkirim dari situs lain. Aktifkan
    # SESSION_COOKIE_SECURE=1 bila server sudah memakai HTTPS.
    SESSION_COOKIE_HTTPONLY = True
    SESSION_COOKIE_SAMESITE = "Lax"
    SESSION_COOKIE_SECURE = os.environ.get("SESSION_COOKIE_SECURE", "0") in ("1", "true", "True")

    # Login admin dikunci sementara setelah beberapa kali gagal dari alamat
    # yang sama, supaya password tidak bisa ditebak berulang-ulang.
    ADMIN_LOGIN_MAX_ATTEMPTS = 5
    ADMIN_LOGIN_LOCK_SECONDS = 10 * 60

    # Verifikasi Firebase ID token untuk /api/history dan /api/profile.
    # Di server publik nyalakan REQUIRE_FIREBASE_AUTH=1 agar header X-User-Id
    # yang tidak bisa diverifikasi ditolak.
    FIREBASE_PROJECT_ID = os.environ.get("FIREBASE_PROJECT_ID", "bisindo-translator-e87d1")
    REQUIRE_FIREBASE_AUTH = os.environ.get("REQUIRE_FIREBASE_AUTH", "0") in ("1", "true", "True")

    # Content-Security-Policy untuk semua respons. Script hanya dari server
    # sendiri (tanpa script inline); style inline masih diizinkan karena
    # template memakai atribut style. Font Poppins dari Google Fonts.
    CONTENT_SECURITY_POLICY = (
        "default-src 'self'; "
        "script-src 'self'; "
        "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; "
        "font-src 'self' https://fonts.gstatic.com; "
        "img-src 'self' data:; "
        "object-src 'none'; "
        "base-uri 'self'; "
        "form-action 'self'; "
        "frame-ancestors 'none'"
    )

    ADMIN_USERNAME = os.environ.get("ADMIN_USERNAME", "admin")
    ADMIN_PASSWORD = os.environ.get("ADMIN_PASSWORD", "admin123")

    SQLALCHEMY_DATABASE_URI = _database_uri()
    SQLALCHEMY_TRACK_MODIFICATIONS = False

    # Path model machine learning BISINDO (artefak joblib hasil ml/src/training/train_svm.py)
    MODEL_PATH = os.environ.get("MODEL_PATH") or (
        (BASE_DIR.parent / "ml" / "models" / "svm_rbf_bisindo.joblib").as_posix()
    )

    # Folder unggahan lewat panel admin. Isinya tidak masuk git.
    DATASET_DIR = (INSTANCE_DIR / "datasets").as_posix()
    MODEL_UPLOAD_DIR = (INSTANCE_DIR / "models").as_posix()

    # Batas ukuran unggahan: dataset landmark sekitar 9 MB, model sekitar 2 MB.
    MAX_CONTENT_LENGTH = 64 * 1024 * 1024  # 64 MB

    # Jumlah baris per halaman pada tabel admin.
    ADMIN_PER_PAGE = 10
