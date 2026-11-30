"""Beranda dan navigasi bar bawah."""

import pytest

pytestmark = pytest.mark.login


def test_beranda_menampilkan_menu_utama(home):
    assert home.el_starts("Halo,")
    assert home.has("Scan Sekarang")
    assert home.el_starts("Kamus\nBISINDO")
    assert home.el_starts("Mode\nBelajar")
    assert home.el_starts("Riwayat\nTranslasi")
    assert home.has("Favorit")
    home.shot("beranda")


@pytest.mark.parametrize(
    "tab, judul",
    [
        ("Kamus", "Kamus BISINDO"),
        ("Riwayat", "Riwayat Translasi"),
        ("Profil", "Profil"),
        ("Beranda", "Scan Sekarang"),
    ],
)
def test_navigasi_bar_bawah(home, tab, judul):
    home.tap(tab)
    assert home.el(judul)
    home.shot(f"tab {tab}")
