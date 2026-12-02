"""Layar kamera: Scan dan Mode Belajar.

Pengenalan gesture tidak bisa diuji otomatis (butuh tangan di depan kamera),
jadi yang diuji adalah layar terbuka, kontrolnya tampil, dan bisa kembali.
"""

import pytest

pytestmark = pytest.mark.login


def test_layar_scan_terbuka_dengan_kontrol(home):
    home.tap("Scan Sekarang")
    for kontrol in ("Alamat server", "Sembunyikan skeleton", "Matikan suara", "Spasi", "Hapus", "Reset"):
        assert home.el(kontrol), kontrol
    home.shot("layar scan")

    home.back()
    assert home.el("Scan Sekarang")


def test_mode_belajar_terbuka_dan_bisa_kembali(home):
    home.tap_starts("Mode\nBelajar")
    assert home.el("Kembali")
    assert home.el("Lewati")
    home.shot("mode belajar")

    assert home.tap_then_expect("Kembali", "Scan Sekarang")
