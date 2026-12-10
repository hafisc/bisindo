"""Onboarding dan login, dimulai dari aplikasi yang datanya dihapus.

PERHATIAN: test di berkas ini menghapus data aplikasi, jadi perangkat akan
logout. Hanya jalan bila ``BISINDO_E2E_RESET=1``. Skenario login berhasil
butuh akun test lewat ``BISINDO_E2E_EMAIL`` dan ``BISINDO_E2E_PASSWORD``.
"""

import os

import pytest

pytestmark = pytest.mark.reset


def _lewati_onboarding(app):
    assert app.el("Lewati")
    app.tap("Lewati")
    assert app.el("Selamat Datang!")


def test_onboarding_sampai_halaman_login(fresh_app):
    assert fresh_app.el_starts("Selanjutnya")
    fresh_app.shot("onboarding slide 1")
    fresh_app.tap_starts("Selanjutnya")
    fresh_app.shot("onboarding slide 2")

    _lewati_onboarding(fresh_app)
    fresh_app.shot("halaman login")


def test_login_kosong_menampilkan_pesan_validasi(fresh_app):
    _lewati_onboarding(fresh_app)
    fresh_app.tap("Masuk")
    assert fresh_app.el("Email tidak boleh kosong")
    assert fresh_app.el("Password tidak boleh kosong")
    fresh_app.shot("validasi login kosong")


def test_ke_halaman_daftar(fresh_app):
    _lewati_onboarding(fresh_app)
    # Tautan "Daftar di sini" ada di ujung kanan kalimat "Belum punya akun?".
    fresh_app.tap_kanan("Belum punya akun?")
    assert fresh_app.el("Daftar Akun")
    fresh_app.shot("halaman daftar")


def test_login_dengan_akun_test(fresh_app):
    email = os.environ.get("BISINDO_E2E_EMAIL")
    password = os.environ.get("BISINDO_E2E_PASSWORD")
    if not email or not password:
        pytest.skip("Isi BISINDO_E2E_EMAIL dan BISINDO_E2E_PASSWORD untuk akun test.")

    _lewati_onboarding(fresh_app)
    fresh_app.type_into(email, index=0)
    fresh_app.type_into(password, index=1)
    fresh_app.shot("form login terisi")
    fresh_app.tap("Masuk")

    # Balasan Firebase Auth bisa lambat (pernah terukur 81 detik), jadi batas
    # waktunya longgar. Atur lewat BISINDO_E2E_LOGIN_TIMEOUT bila perlu.
    timeout = int(os.environ.get("BISINDO_E2E_LOGIN_TIMEOUT", "120"))
    assert fresh_app.el("Scan Sekarang", timeout=timeout)
    fresh_app.shot("berhasil login ke beranda")
