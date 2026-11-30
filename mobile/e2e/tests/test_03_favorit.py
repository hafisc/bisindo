"""Favorit: menambah dan menghapus huruf dari favorit.

Status favorit huruf yang diuji dikembalikan seperti semula di akhir test,
supaya data pengguna di perangkat tidak berubah.
"""

import pytest

pytestmark = pytest.mark.login

HURUF = "C"
KARTU = f"Ilustrasi peragaan huruf {HURUF},"
TAMBAH = "Tambah ke Favorit"
HAPUS = "Hapus dari Favorit"


def _buka_detail(app):
    app.tap("Kamus")
    app.tap_starts(KARTU)
    assert app.el("Detail Gesture")


def test_tambah_dan_hapus_favorit(home):
    _buka_detail(home)
    awalnya_favorit = home.has(HAPUS)

    try:
        if awalnya_favorit:
            home.tap(HAPUS)
            assert home.el(TAMBAH)

        home.shot(f"detail {HURUF} belum favorit")
        home.tap(TAMBAH)
        assert home.el(HAPUS)
        home.shot(f"detail {HURUF} sudah favorit")

        # Huruf muncul di halaman Favorit.
        home.restart()
        home.tap("Favorit")
        assert home.el_starts(KARTU)
        home.shot("halaman favorit")

        # Hapus lagi dari favorit.
        home.tap_starts(KARTU)
        home.tap(HAPUS)
        assert home.el(TAMBAH)
        home.shot(f"detail {HURUF} dihapus dari favorit")
    finally:
        # Kembalikan ke kondisi awal.
        home.restart()
        _buka_detail(home)
        sekarang_favorit = home.has(HAPUS)
        if sekarang_favorit != awalnya_favorit:
            home.tap(HAPUS if sekarang_favorit else TAMBAH)
