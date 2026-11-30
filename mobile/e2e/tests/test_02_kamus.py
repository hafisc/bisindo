"""Kamus BISINDO: daftar huruf, pencarian, dan detail gesture."""

import pytest

pytestmark = pytest.mark.login

HURUF_A = "Ilustrasi peragaan huruf A,"
HURUF_B = "Ilustrasi peragaan huruf B,"


def test_kamus_menampilkan_daftar_huruf(home):
    home.tap("Kamus")
    assert home.el("Kamus BISINDO")
    assert home.el("Huruf A-Z")
    assert home.el_starts(HURUF_A)
    assert home.el_starts(HURUF_B)
    home.shot("daftar huruf kamus")


def test_kamus_dibuka_dari_menu_beranda(home):
    home.tap_starts("Kamus\nBISINDO")
    assert home.el("Kamus BISINDO")
    home.shot("kamus dari beranda")
    assert home.tap_then_expect("Back", "Scan Sekarang")


def test_cari_huruf_menampilkan_satu_hasil(home):
    home.tap("Kamus")
    home.type_into("B")
    assert home.el("Hasil Pencarian (1)")
    assert home.el_starts(HURUF_B)
    home.shot("cari huruf B")


def test_cari_kata_tidak_ada_menampilkan_pesan_kosong(home):
    home.tap("Kamus")
    home.type_into("zz")
    assert home.el("Hasil Pencarian (0)")
    assert home.el("Tidak ada data.")
    home.shot("pencarian tanpa hasil")


def test_detail_gesture_huruf(home):
    home.tap("Kamus")
    home.tap_starts(HURUF_A)
    assert home.el("Detail Gesture")
    assert home.el("Cara Melakukan")
    assert home.el("A")
    home.shot("detail huruf A")

    assert home.tap_then_expect("Back", "Kamus BISINDO")
