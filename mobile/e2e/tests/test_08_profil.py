"""Profil (desain v1.0.3): informasi akun, menu, dialog, dan halaman turunannya.

Tidak ada yang diubah: dialog Ganti Password dibatalkan, dan tombol Keluar
tidak dikonfirmasi.
"""

import re

import pytest

pytestmark = pytest.mark.login


def _buka_profil(app):
    app.tap("Profil")
    assert app.el("Profil")
    app.gulir_ke_bawah()


def _bounds(app, desc):
    m = re.search(r'content-desc="%s"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"' % re.escape(desc), app.driver.page_source)
    assert m, f"elemen {desc} tidak ditemukan"
    return tuple(int(v) for v in m.groups())


def test_profil_menampilkan_info_akun_dan_menu(home):
    _buka_profil(home)
    assert home.el("Masuk dengan email")
    for menu in ("Akun", "Aplikasi", "Notifikasi", "Syarat & Ketentuan", "Kebijakan Privasi", "Keluar"):
        assert home.el(menu), menu
    assert home.el_starts("Edit Profil")
    assert home.el_starts("Ganti Password")
    home.shot("profil")


def test_profil_dimuat_dari_server_tanpa_galat(home):
    """Hasil yang diharapkan: data profil termuat tanpa pesan galat."""
    _buka_profil(home)
    assert not home.has("Gagal memuat profil dari server.", timeout=8), \
        "Profil menampilkan 'Gagal memuat profil dari server.'"


def test_menu_keluar_tidak_tertutup_bilah_navigasi(home):
    """Setelah digulir ke paling bawah, kartu Keluar harus berada di atas bilah
    navigasi bawah agar bisa diketuk."""
    _buka_profil(home)
    home.gulir_ke_bawah()
    _, _, _, bawah_keluar = _bounds(home, "Keluar")
    _, atas_nav, _, _ = _bounds(home, "Beranda")
    home.shot("bagian bawah profil")
    assert bawah_keluar <= atas_nav, f"kartu Keluar (bawah y={bawah_keluar}) tertutup bilah navigasi (atas y={atas_nav})"


def test_dialog_ganti_password_bisa_dibatalkan(home):
    _buka_profil(home)
    home.tap_starts("Ganti Password")
    assert home.el("Simpan")
    # Label kolom disimpan sebagai teks petunjuk (hint) EditText, bukan content-desc.
    petunjuk = [e.get_attribute("hint") or "" for e in home.driver.find_elements("class name", "android.widget.EditText")]
    for kolom in ("Password saat ini", "Password baru", "Konfirmasi password"):
        assert any(p.startswith(kolom) for p in petunjuk), (kolom, petunjuk)
    home.shot("dialog ganti password")
    home.tap("Batal")
    assert home.el("Kebijakan Privasi")
    assert not home.has("Simpan", timeout=2)


def test_halaman_edit_profil(home):
    _buka_profil(home)
    home.tap_starts("Edit Profil")
    assert home.el("Informasi Pribadi")
    assert home.el("Nama Lengkap")
    assert home.el("Simpan Perubahan")
    assert home.tap_then_expect("Back", "Kebijakan Privasi")


def test_halaman_notifikasi(home):
    _buka_profil(home)
    # Ketukan saat halaman masih bergulir hanya menghentikan guliran, jadi diulang sekali bila perlu.
    assert home.tap_then_expect("Notifikasi", "Tandai dibaca")
    assert home.el_starts("Selamat datang di BISINDO Translator")
    home.shot("notifikasi")
    home.back()
    assert home.el("Kebijakan Privasi")


def test_halaman_syarat_dan_kebijakan_privasi(home):
    _buka_profil(home)
    home.tap("Syarat & Ketentuan")
    assert home.el("Syarat dan Ketentuan")
    home.shot("syarat dan ketentuan")
    assert home.tap_then_expect("Back", "Kebijakan Privasi")
    home.tap("Kebijakan Privasi")
    assert home.el("Data akun")
    home.shot("kebijakan privasi")
    assert home.tap_then_expect("Back", "Syarat & Ketentuan")
