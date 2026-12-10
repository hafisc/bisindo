"""Fixture untuk test terhadap server produksi (marker ``live``).

Test di folder ini HANYA MEMBACA: tidak mengunggah, menghapus, atau mengaktifkan
dataset/model, tidak menulis riwayat/profil, dan login admin dicoba salah paling
banyak satu kali agar akun tidak terkunci.

Variabel lingkungan (tidak ada yang ditulis di berkas):
- ``BISINDO_LIVE_URL``      alamat server produksi; kosong = semua test dilewati
- ``BISINDO_ADMIN_USER``    username panel admin (untuk test login admin)
- ``BISINDO_ADMIN_PASSWORD`` password panel admin
- ``BISINDO_HASIL_DIR``     folder untuk menyimpan hasil pengukuran kinerja (JSON)
"""

import csv
import os
import re
from pathlib import Path

import pytest
import requests

DATASET = Path(__file__).resolve().parents[3] / "ml" / "src" / "dataset" / "dataset_bisindo_landmarks.csv"
_AXES = ("x", "y", "z")


def pytest_collection_modifyitems(items):
    for item in items:
        if "/live/" in item.nodeid.replace("\\", "/"):
            item.add_marker(pytest.mark.live)


@pytest.fixture(scope="session")
def live_url():
    url = (os.environ.get("BISINDO_LIVE_URL") or "").strip().rstrip("/")
    if not url:
        pytest.skip("BISINDO_LIVE_URL tidak diisi: test server produksi dilewati.")
    return url


@pytest.fixture(scope="session")
def admin_cred():
    user, pw = os.environ.get("BISINDO_ADMIN_USER"), os.environ.get("BISINDO_ADMIN_PASSWORD")
    if not user or not pw:
        pytest.skip("Kredensial admin tidak diisi.")
    return user, pw


@pytest.fixture()
def http():
    s = requests.Session()
    s.headers["User-Agent"] = "bisindo-pengujian"
    yield s
    s.close()


@pytest.fixture(scope="session")
def sampel_satu_tangan():
    """Satu baris peragaan satu tangan dari dataset, sebagai 21 titik {x, y, z} + labelnya."""
    if not DATASET.exists():
        pytest.skip(f"Dataset contoh tidak ada: {DATASET}")
    with open(DATASET, newline="", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            if (row.get("is_two_handed") or "").strip() in ("0", "0.0"):
                pts = [{a: float(row[f"h1_pt{i}_{a}"]) for a in _AXES} for i in range(21)]
                return (row["label"] or "").strip().upper(), pts
    pytest.skip("Tidak ada contoh satu tangan di dataset.")


def _ambil_csrf(html: str) -> str:
    m = re.search(r'name="csrf_token"\s+value="([^"]+)"', html)
    assert m, "token CSRF tidak ditemukan di halaman"
    return m.group(1)


@pytest.fixture()
def ambil_csrf():
    return _ambil_csrf
