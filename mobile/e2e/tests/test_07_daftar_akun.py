"""Pendaftaran akun baru lewat halaman Daftar.

Hanya jalan bila ``BISINDO_E2E_DAFTAR=1`` karena setiap pendaftaran membuat akun
sungguhan di Firebase. Data akun diambil dari ``BISINDO_E2E_EMAIL``,
``BISINDO_E2E_PASSWORD``, dan ``BISINDO_E2E_NAMA`` (tidak ditulis di berkas).
Setelah test ini, tautan verifikasi dikirim ke email tersebut.
"""

import os

import pytest

pytestmark = pytest.mark.reset


@pytest.fixture()
def data_akun():
    if os.environ.get("BISINDO_E2E_DAFTAR") != "1":
        pytest.skip("Pendaftaran membuat akun sungguhan. Set BISINDO_E2E_DAFTAR=1 untuk menjalankan.")
    email, password = os.environ.get("BISINDO_E2E_EMAIL"), os.environ.get("BISINDO_E2E_PASSWORD")
    if not email or not password:
        pytest.skip("Isi BISINDO_E2E_EMAIL dan BISINDO_E2E_PASSWORD.")
    return os.environ.get("BISINDO_E2E_NAMA", "Akun Uji BISINDO"), email, password


def test_daftar_akun_baru_menuju_verifikasi_email(app, data_akun):
    nama, email, password = data_akun
    assert app.el("Selamat Datang!"), "mulai dari halaman Masuk (belum login)"
    app.tap_kanan("Belum punya akun?")
    assert app.el("Daftar Akun")
    app.shot("halaman daftar akun")

    for i, nilai in enumerate((nama, email, password, password)):
        app.type_into(nilai, index=i)
    app.driver.find_element("class name", "android.widget.CheckBox").click()
    app.shot("formulir daftar terisi")
    app.tap("Daftar")

    # Sejak v1.0.3 halaman verifikasi menunggu otomatis: setelah tautan di email
    # diklik, aplikasi langsung masuk tanpa menekan tombol apa pun.
    assert app.el_starts("Link verifikasi", timeout=180)
    assert app.has("Menunggu verifikasi", timeout=10)
    assert app.el_starts("Kirim ulang", timeout=5)  # "Kirim ulang dalam NNs" (hitung mundur)
    assert app.has("Ganti email", timeout=5)
    app.shot("halaman verifikasi email")
