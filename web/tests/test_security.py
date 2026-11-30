"""Test keamanan berdasarkan OWASP Top 10 (2021).

Setiap test diberi kode kategori OWASP yang diujinya. Pemetaan lengkapnya ada
di ``web/docs/owasp-top10.md``.
"""

import secrets
from pathlib import Path

import pytest

from app import create_app
from app.extensions import db
from app.models import User

ADMIN_PASSWORD = secrets.token_hex(16)
TEMPLATE_DIR = Path(__file__).resolve().parent.parent / "app" / "templates"


def _make_app(tmp_path, **overrides):
    config = {
        "TESTING": True,
        "SQLALCHEMY_DATABASE_URI": f"sqlite:///{(tmp_path / 'test.db').as_posix()}",
        "SECRET_KEY": "test-secret",
        "ADMIN_USERNAME": "admin",
        "ADMIN_PASSWORD": ADMIN_PASSWORD,
    }
    config.update(overrides)
    return create_app(config)


@pytest.fixture()
def app(tmp_path):
    app = _make_app(tmp_path)
    yield app
    with app.app_context():
        db.session.remove()
        db.drop_all()


@pytest.fixture()
def client(app):
    return app.test_client()


def _csrf(client, path="/admin/login"):
    client.get(path)
    with client.session_transaction() as sess:
        return sess["_csrf"]


def _login(client, password=ADMIN_PASSWORD):
    return client.post(
        "/admin/login",
        data={"username": "admin", "password": password, "csrf_token": _csrf(client)},
    )


# ── A01 Broken Access Control ────────────────────────────────────────────────


@pytest.mark.parametrize(
    "method, path",
    [
        ("post", "/admin/dataset/upload"),
        ("post", "/admin/model/upload"),
        ("post", "/admin/dataset/1/delete"),
        ("post", "/admin/model/1/delete"),
    ],
)
def test_a01_aksi_admin_tanpa_login_ditolak(client, method, path):
    response = getattr(client, method)(path)
    # Diarahkan ke login (302) atau ditolak, tidak pernah dijalankan.
    assert response.status_code in (302, 400, 401, 403, 404, 405)
    if response.status_code == 302:
        assert "/admin/login" in response.headers["Location"]


def test_a01_x_user_id_ditolak_di_mode_server_publik(tmp_path):
    """Di server publik, header X-User-Id saja tidak cukup untuk membaca
    riwayat orang lain (IDOR)."""
    app = _make_app(tmp_path, REQUIRE_FIREBASE_AUTH=True)
    client = app.test_client()
    for path in ("/api/history", "/api/profile"):
        response = client.get(path, headers={"X-User-Id": "uid-korban"})
        assert response.status_code == 401


# ── A02 Cryptographic Failures ───────────────────────────────────────────────


def test_a02_cookie_sesi_httponly_dan_samesite(client):
    _login(client)
    cookie = client.get_cookie("session")
    assert cookie is not None
    assert cookie.http_only is True
    assert cookie.same_site == "Lax"


def test_a02_hsts_dan_cookie_secure_saat_https(tmp_path):
    app = _make_app(tmp_path, SESSION_COOKIE_SECURE=True)
    response = app.test_client().get("/admin/login")
    assert "max-age=" in response.headers["Strict-Transport-Security"]


def test_a02_tanpa_hsts_saat_http_lokal(client):
    # HSTS di HTTP lokal akan mengunci browser ke HTTPS yang tidak ada.
    assert "Strict-Transport-Security" not in client.get("/admin/login").headers


# ── A03 Injection ────────────────────────────────────────────────────────────


@pytest.mark.parametrize(
    "payload",
    ["' OR '1'='1", "'; DROP TABLE users; --", "%", "_"],
    ids=["or-true", "drop-table", "wildcard-persen", "wildcard-garis"],
)
def test_a03_sql_injection_pada_pencarian_tidak_bocor(app, client, payload):
    with app.app_context():
        db.session.add(User(name="Rahasia", email="rahasia@mail.com"))
        db.session.commit()
    _login(client)

    response = client.get("/admin/users", query_string={"q": payload})

    assert response.status_code == 200
    assert b"rahasia@mail.com" not in response.data
    with app.app_context():
        # Tabel masih utuh.
        assert db.session.query(User).count() == 1


def test_a03_xss_nama_pengguna_di_escape(app, client):
    with app.app_context():
        db.session.add(User(name="<script>alert(1)</script>", email="xss@mail.com"))
        db.session.commit()
    _login(client)

    response = client.get("/admin/users")

    assert b"<script>alert(1)</script>" not in response.data
    assert b"&lt;script&gt;" in response.data


def test_a03_template_tanpa_handler_javascript_inline():
    """CSP menolak script inline, jadi template tidak boleh memakainya."""
    for template in TEMPLATE_DIR.rglob("*.html"):
        text = template.read_text(encoding="utf-8").lower()
        for handler in ("onsubmit=", "onclick=", "onload=", "onchange=", "javascript:"):
            assert handler not in text, f"{template.name} memakai {handler}"


# ── A05 Security Misconfiguration ────────────────────────────────────────────


def test_a05_header_keamanan_lengkap(client):
    headers = client.get("/admin/login").headers
    csp = headers["Content-Security-Policy"]
    assert "script-src 'self'" in csp
    assert "frame-ancestors 'none'" in csp
    assert "object-src 'none'" in csp
    assert headers["X-Frame-Options"] == "DENY"
    assert headers["X-Content-Type-Options"] == "nosniff"
    assert "camera=()" in headers["Permissions-Policy"]


def test_a05_halaman_admin_tidak_di_cache(client):
    _login(client)
    response = client.get("/admin/dashboard")
    assert response.headers["Cache-Control"] == "no-store"


def test_a05_galat_internal_tidak_bocor_ke_klien(client, monkeypatch):
    from app.api import routes

    def meledak(_payload):
        raise RuntimeError("detail-internal C:/server/rahasia.py")

    monkeypatch.setattr(routes, "preprocess_landmarks_variants", meledak)
    response = client.post("/api/predict", json={"landmarks": []})

    assert response.status_code == 400
    assert "rahasia" not in response.get_data(as_text=True)


def test_a05_unggahan_terlalu_besar_ditolak(tmp_path):
    app = _make_app(tmp_path, MAX_CONTENT_LENGTH=1024)
    response = app.test_client().post(
        "/api/predict", data=b"x" * 4096, content_type="application/json"
    )
    assert response.status_code == 413


# ── A07 Identification and Authentication Failures ───────────────────────────


@pytest.mark.parametrize("kosong", ["", None])
def test_a07_password_admin_kosong_tidak_bisa_login(tmp_path, kosong):
    app = _make_app(tmp_path, ADMIN_PASSWORD=kosong)
    client = app.test_client()

    response = _login(client, password="")

    assert response.status_code == 200  # tetap di halaman login
    with client.session_transaction() as sess:
        assert sess.get("is_admin") is not True


def test_a07_sesi_diganti_setelah_login(client):
    """Session fixation: token CSRF sebelum login tidak terbawa ke sesi baru."""
    token_sebelum = _csrf(client)
    _login(client)
    with client.session_transaction() as sess:
        assert sess.get("is_admin") is True
        assert sess.get("_csrf") != token_sebelum


def test_a07_logout_tanpa_csrf_ditolak(client):
    _login(client)
    response = client.post("/admin/logout", data={})
    assert response.status_code == 400
    with client.session_transaction() as sess:
        assert sess.get("is_admin") is True
