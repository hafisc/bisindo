"""Smoke test dan keamanan server produksi (hanya baca)."""

import string

import pytest

TIMEOUT = 60  # server gratis bisa perlu waktu untuk bangun


# ── API publik ──────────────────────────────────────────────────────────────


def test_status_online_dan_model_termuat(http, live_url):
    r = http.get(f"{live_url}/api/status", timeout=TIMEOUT)
    assert r.status_code == 200
    data = r.json()
    assert data["status"] == "online"
    assert data["model_loaded"] is True
    assert data["class_count"] == 26


def test_info_model_tersedia(http, live_url):
    r = http.get(f"{live_url}/api/model", timeout=TIMEOUT)
    assert r.status_code == 200
    data = r.json()
    assert data.get("loaded") is True
    assert data.get("feature_count") == 127


def test_kamus_berisi_26_huruf(http, live_url):
    r = http.get(f"{live_url}/api/dictionary", timeout=TIMEOUT)
    assert r.status_code == 200
    assert [x["letter"] for x in r.json()] == list(string.ascii_uppercase)


def test_detail_kamus_huruf_a(http, live_url):
    r = http.get(f"{live_url}/api/dictionary/A", timeout=TIMEOUT)
    assert r.status_code == 200
    assert r.json()["letter"] == "A"


def test_detail_kamus_huruf_tidak_ada_404(http, live_url):
    assert http.get(f"{live_url}/api/dictionary/1", timeout=TIMEOUT).status_code == 404


def test_prediksi_landmark_asli_menghasilkan_huruf(http, live_url, sampel_satu_tangan):
    label, titik = sampel_satu_tangan
    r = http.post(f"{live_url}/api/predict", json={"landmarks": titik}, timeout=TIMEOUT)  # tanpa "log": tidak disimpan
    assert r.status_code == 200
    data = r.json()
    assert data["prediction"] in string.ascii_uppercase
    assert 0.0 <= data["confidence"] <= 1.0
    print(f"label={label} prediksi={data['prediction']} confidence={data['confidence']:.3f}")


@pytest.mark.parametrize(
    "payload",
    [{"landmarks": []}, {"landmarks": [{"x": 0, "y": 0, "z": 0}] * 5}, {"tanpa_landmark": 1}],
    ids=["kosong", "jumlah-titik-salah", "field-hilang"],
)
def test_prediksi_payload_tidak_valid_ditolak_400(http, live_url, payload):
    r = http.post(f"{live_url}/api/predict", json=payload, timeout=TIMEOUT)
    assert r.status_code == 400
    assert "error" in r.json()


def test_prediksi_bukan_json_ditolak_400(http, live_url):
    r = http.post(f"{live_url}/api/predict", data="teks", headers={"Content-Type": "text/plain"}, timeout=TIMEOUT)
    assert r.status_code == 400


def test_galat_tidak_membocorkan_detail_internal(http, live_url):
    r = http.post(f"{live_url}/api/predict", json={"landmarks": "rusak"}, timeout=TIMEOUT)
    teks = r.text.lower()
    assert r.status_code == 400
    assert "traceback" not in teks and "file \"" not in teks


# ── Panel admin: keamanan dan akses ──────────────────────────────────────────


def test_halaman_login_admin_dengan_header_keamanan(http, live_url):
    r = http.get(f"{live_url}/admin/login", timeout=TIMEOUT)
    assert r.status_code == 200
    h = r.headers
    assert h.get("X-Frame-Options") == "DENY"
    assert h.get("X-Content-Type-Options") == "nosniff"
    assert "script-src 'self'" in h.get("Content-Security-Policy", "")
    assert "max-age=" in h.get("Strict-Transport-Security", "")


def test_cookie_sesi_admin_aman(http, live_url):
    http.get(f"{live_url}/admin/login", timeout=TIMEOUT)
    cookie = next((c for c in http.cookies if c.name == "session"), None)
    assert cookie is not None
    assert cookie.secure is True
    assert cookie.has_nonstandard_attr("HttpOnly") or "httponly" in str(cookie._rest).lower()


@pytest.mark.parametrize("path", ["/admin/dashboard", "/admin/users", "/admin/logs", "/admin/dataset", "/admin/model"])
def test_halaman_admin_tanpa_login_dialihkan(http, live_url, path):
    r = http.get(f"{live_url}{path}", allow_redirects=False, timeout=TIMEOUT)
    assert r.status_code == 302
    assert "/admin/login" in r.headers["Location"]


def test_login_tanpa_csrf_ditolak(http, live_url):
    r = http.post(f"{live_url}/admin/login", data={"username": "x", "password": "y"}, timeout=TIMEOUT)
    assert r.status_code == 400


def test_alur_login_admin_salah_lalu_benar_dan_jelajah(http, live_url, admin_cred, ambil_csrf):
    """Satu login salah (pesan galat), lalu login benar (mereset hitungan gagal),
    membuka semua halaman admin dengan GET saja, lalu keluar."""
    user, pw = admin_cred
    token = ambil_csrf(http.get(f"{live_url}/admin/login", timeout=TIMEOUT).text)
    salah = http.post(f"{live_url}/admin/login", data={"username": user, "password": pw + "-salah", "csrf_token": token}, timeout=TIMEOUT)
    assert salah.status_code == 200
    assert "Username atau password salah." in salah.text

    token = ambil_csrf(salah.text)
    benar = http.post(f"{live_url}/admin/login", data={"username": user, "password": pw, "csrf_token": token}, allow_redirects=False, timeout=TIMEOUT)
    assert benar.status_code == 302
    assert "/admin/dashboard" in benar.headers["Location"]

    for path, judul in (("/admin/dashboard", "Dashboard"), ("/admin/users", "Pengguna"), ("/admin/logs", "Log"),
                        ("/admin/dataset", "Dataset"), ("/admin/model", "Model")):
        r = http.get(f"{live_url}{path}", timeout=TIMEOUT)
        assert r.status_code == 200, path
        assert judul in r.text, path
        assert r.headers.get("Cache-Control") == "no-store", path

    token = ambil_csrf(r.text)
    keluar = http.post(f"{live_url}/admin/logout", data={"csrf_token": token}, allow_redirects=False, timeout=TIMEOUT)
    assert keluar.status_code == 302
    assert http.get(f"{live_url}/admin/dashboard", allow_redirects=False, timeout=TIMEOUT).status_code == 302
