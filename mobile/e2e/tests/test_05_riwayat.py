"""Riwayat Translasi: filter dan pencarian. Riwayat tidak dihapus."""

import pytest

pytestmark = pytest.mark.login


def test_riwayat_menampilkan_filter(home):
    home.tap("Riwayat")
    assert home.el("Riwayat Translasi")
    for filter_ in ("Semua", "Teks", "Suara"):
        assert home.el(filter_), filter_
    home.shot("riwayat translasi")


def test_riwayat_dibuka_dari_menu_beranda(home):
    home.tap_starts("Riwayat\nTranslasi")
    assert home.el("Riwayat Translasi")
    home.shot("riwayat dari beranda")


def test_filter_suara(home):
    home.tap("Riwayat")
    home.tap("Suara")
    assert home.el("Riwayat Translasi")
    home.shot("filter riwayat suara")
