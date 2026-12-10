"""Layar kamera: Scan dan Mode Belajar (tampilan v1.0.3).

Pengenalan gesture tidak bisa diuji otomatis (butuh tangan di depan kamera),
jadi yang diuji adalah layar terbuka, kontrolnya tampil dan berfungsi, lalu
bisa kembali. Screenshot layar kamera hanya diambil bila
``BISINDO_E2E_LENSA_TERTUTUP=1`` agar ruangan tidak ikut terfoto.
"""

import os

import pytest

pytestmark = pytest.mark.login
LENSA_TERTUTUP = os.environ.get("BISINDO_E2E_LENSA_TERTUTUP") == "1"


def _foto(app, nama):
    if LENSA_TERTUTUP:
        app.shot(nama)


def test_layar_scan_terbuka_dengan_kontrol(home):
    home.tap("Scan Sekarang")
    for kontrol in ("Kembali", "Ganti ke kamera belakang", "Sembunyikan titik tangan", "Matikan suara", "Spasi"):
        assert home.el(kontrol), kontrol
    for teks in ("Arahkan tangan ke kamera", "Hasil terjemahan", "Bersihkan"):
        assert home.el(teks), teks
    _foto(home, "layar scan")
    assert home.tap_then_expect("Kembali", "Scan Sekarang")


def test_scan_tombol_suara_dan_titik_tangan_bisa_diubah(home):
    home.tap("Scan Sekarang")
    home.tap("Matikan suara")
    assert home.el("Nyalakan suara")
    home.tap("Sembunyikan titik tangan")
    assert home.el("Tampilkan titik tangan")
    _foto(home, "suara mati dan titik tangan disembunyikan")
    # Kembalikan seperti semula.
    home.tap("Nyalakan suara")
    assert home.el("Matikan suara")
    home.tap("Tampilkan titik tangan")
    assert home.el("Sembunyikan titik tangan")
    assert home.tap_then_expect("Kembali", "Scan Sekarang")


def test_mode_belajar_terbuka_dan_bisa_melewati_huruf(home):
    home.tap_starts("Mode\nBelajar")
    assert home.el_starts("Huruf 1/10")
    assert home.el("Peragakan huruf")
    assert home.el("Arahkan tangan ke kamera")
    _foto(home, "mode belajar")
    home.tap("Lewati")
    assert home.el_starts("Huruf 2/10")
    assert home.tap_then_expect("Kembali", "Scan Sekarang")
