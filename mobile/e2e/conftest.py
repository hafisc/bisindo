"""Fixture bersama untuk UI test (end-to-end) BISINDO dengan Appium.

Elemen dicari lewat *accessibility id*. Flutter meneruskan teks yang tampil di
layar (label tombol, judul) sebagai `content-desc` Android, jadi kode
aplikasi tidak perlu diberi id khusus.

Setiap langkah bisa memanggil ``app.shot("nama")`` untuk menyimpan screenshot
ke ``e2e/screenshots/<nama-test>/``. Saat test gagal, screenshot terakhir
juga diambil otomatis. Screenshot ini dipakai untuk buku pedoman / laporan.

Variabel environment:

- ``APPIUM_URL``       alamat server Appium (bawaan http://127.0.0.1:4723)
- ``ANDROID_UDID``     serial perangkat (lihat ``adb devices``); kosong = satu-satunya
- ``BISINDO_APK``      path APK untuk dipasang dulu; kosong = pakai yang terpasang
- ``BISINDO_E2E_RESET=1``  izinkan test yang menghapus data aplikasi (logout)
- ``BISINDO_E2E_EMAIL`` / ``BISINDO_E2E_PASSWORD``  akun test untuk skenario login
"""

from __future__ import annotations

import os
import re
import time
from pathlib import Path

import pytest
from appium import webdriver
from appium.options.android import UiAutomator2Options
from appium.webdriver.common.appiumby import AppiumBy
from selenium.common.exceptions import TimeoutException
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait

PACKAGE = "com.bisindo.bisindo_translator"
PERMISSIONS = ["android.permission.CAMERA", "android.permission.RECORD_AUDIO"]
SCREENSHOT_DIR = Path(__file__).resolve().parent / "screenshots"
TIMEOUT = 15


def _options() -> UiAutomator2Options:
    opts = UiAutomator2Options()
    opts.app_package = PACKAGE
    opts.app_activity = ".MainActivity"
    # Data aplikasi (login, favorit, riwayat) tidak dihapus antar test.
    opts.no_reset = True
    opts.auto_grant_permissions = True
    opts.new_command_timeout = 300
    if os.environ.get("ANDROID_UDID"):
        opts.udid = os.environ["ANDROID_UDID"]
    if os.environ.get("BISINDO_APK"):
        opts.app = os.path.abspath(os.environ["BISINDO_APK"])
    return opts


class App:
    """Pembungkus driver dengan helper yang mudah dibaca di test."""

    def __init__(self, driver, test_name: str):
        self.driver = driver
        self._shot_dir = SCREENSHOT_DIR / test_name
        self._shot_no = 0

    # ── Mencari elemen ──────────────────────────────────────────────────
    def _wait(self, locator, timeout=TIMEOUT):
        return WebDriverWait(self.driver, timeout).until(
            EC.presence_of_element_located(locator)
        )

    def el(self, desc: str, timeout=TIMEOUT):
        """Elemen dengan accessibility id (content-desc) persis ``desc``."""
        return self._wait((AppiumBy.ACCESSIBILITY_ID, desc), timeout)

    def el_starts(self, prefix: str, timeout=TIMEOUT):
        """Elemen yang content-desc-nya diawali ``prefix``.

        Dipakai untuk label multi-baris, mis. "Kamus\\nBISINDO".
        """
        selector = f'new UiSelector().descriptionStartsWith("{prefix}")'
        return self._wait((AppiumBy.ANDROID_UIAUTOMATOR, selector), timeout)

    def text_field(self, index: int = 0, timeout=TIMEOUT):
        self._wait((AppiumBy.CLASS_NAME, "android.widget.EditText"), timeout)
        return self.driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")[index]

    def has(self, desc: str, timeout=3) -> bool:
        try:
            self.el(desc, timeout)
            return True
        except TimeoutException:
            return False

    def tap(self, desc: str):
        self.el(desc).click()

    def tap_starts(self, prefix: str):
        self.el_starts(prefix).click()

    def gulir_ke_bawah(self):
        """Gulir halaman sampai paling bawah."""
        for _ in range(3):
            self.driver.execute_script("mobile: scrollGesture", {
                "left": 100, "top": 600, "width": 800, "height": 1200, "direction": "down", "percent": 1.0})
        time.sleep(2)  # tunggu guliran berhenti agar ketukan berikutnya tidak hanya menghentikan guliran

    def tap_kanan(self, prefix: str, posisi: float = 0.88):
        """Ketuk bagian kanan elemen, misalnya tautan "Daftar di sini" yang
        berada di ujung kalimat "Belum punya akun? Daftar di sini"."""
        r = self.el_starts(prefix).rect
        self.driver.execute_script("mobile: clickGesture", {
            "x": int(r["x"] + r["width"] * posisi), "y": int(r["y"] + r["height"] / 2)})

    def tap_then_expect(self, desc: str, expected: str, attempts: int = 2):
        """Ketuk ``desc`` sampai ``expected`` muncul.

        Ketukan saat animasi pindah halaman kadang diabaikan Flutter, jadi
        ketukan diulang sekali bila halaman tujuan belum tampil.
        """
        for attempt in range(attempts):
            if attempt and not self.has(desc, timeout=2):
                break  # tombol sudah hilang: halaman sudah berpindah
            self.tap(desc)
            if self.has(expected, timeout=5):
                return self.el(expected)
        return self.el(expected)

    def type_into(self, text: str, index: int = 0):
        field = self.text_field(index)
        field.click()
        field.clear()
        field.send_keys(text)
        self.hide_keyboard()

    def hide_keyboard(self):
        try:
            self.driver.hide_keyboard()
        except Exception:  # keyboard sudah tertutup
            pass

    def back(self):
        self.driver.back()

    # ── Screenshot ──────────────────────────────────────────────────────
    def shot(self, name: str):
        """Simpan screenshot berurutan: 01_beranda.png, 02_kamus.png, ..."""
        time.sleep(0.8)  # tunggu animasi transisi selesai
        self._shot_dir.mkdir(parents=True, exist_ok=True)
        self._shot_no += 1
        slug = re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")
        path = self._shot_dir / f"{self._shot_no:02d}_{slug}.png"
        self.driver.get_screenshot_as_file(str(path))
        return path

    # ── Siklus aplikasi ─────────────────────────────────────────────────
    def grant_permissions(self):
        """Beri izin kamera dan mikrofon supaya dialog izin tidak menutupi layar.

        ``autoGrantPermissions`` hanya berlaku saat Appium memasang APK, dan
        izin ikut dicabut ketika data aplikasi dihapus.
        """
        self.driver.execute_script(
            "mobile: changePermissions",
            {"permissions": PERMISSIONS, "appPackage": PACKAGE, "action": "grant"},
        )

    def restart(self):
        self.driver.terminate_app(PACKAGE)
        self.grant_permissions()
        self.driver.activate_app(PACKAGE)

    def clear_data(self):
        """Hapus data aplikasi (sama dengan Setelan > Aplikasi > Hapus data)."""
        self.driver.execute_script("mobile: clearApp", {"appId": PACKAGE})
        self.grant_permissions()
        self.driver.activate_app(PACKAGE)


@pytest.fixture(scope="session")
def driver():
    url = os.environ.get("APPIUM_URL", "http://127.0.0.1:4723")
    drv = webdriver.Remote(url, options=_options())
    # Halaman dengan animasi tanpa akhir (mis. "Menunggu verifikasi") membuat
    # UiAutomator2 menunggu layar diam sampai prosesnya mati. Jangan menunggu.
    drv.update_settings({"waitForIdleTimeout": 0})
    yield drv
    drv.quit()


@pytest.hookimpl(hookwrapper=True)
def pytest_runtest_makereport(item, call):
    outcome = yield
    report = outcome.get_result()
    setattr(item, f"rep_{report.when}", report)


@pytest.fixture()
def app(driver, request):
    """Aplikasi dibuka ulang dari awal untuk setiap test."""
    instance = App(driver, request.node.name)
    instance.restart()
    yield instance
    report = getattr(request.node, "rep_call", None)
    if report is not None and report.failed:
        instance.shot("GAGAL")


def login_akun_uji(app, timeout=180):
    """Login lewat halaman Masuk memakai akun uji dari variabel lingkungan.

    Login Firebase bisa lambat (pernah 81 detik), jadi batas tunggunya longgar.
    """
    email = os.environ.get("BISINDO_E2E_EMAIL")
    password = os.environ.get("BISINDO_E2E_PASSWORD")
    if not email or not password:
        return False
    app.type_into(email, index=0)
    app.type_into(password, index=1)
    app.tap("Masuk")
    return app.has("Scan Sekarang", timeout=timeout)


@pytest.fixture()
def home(app):
    """Aplikasi di Beranda. Bila masih di halaman Masuk, login dengan akun uji;
    tanpa akun uji, test dilewati."""
    if app.has("Beranda", timeout=TIMEOUT):
        return app
    if app.has("Selamat Datang!", timeout=3) and login_akun_uji(app):
        return app
    pytest.skip("Perangkat belum login: isi BISINDO_E2E_EMAIL dan BISINDO_E2E_PASSWORD, atau login manual.")


@pytest.fixture()
def fresh_app(app):
    """Aplikasi dengan data dihapus (seperti baru dipasang)."""
    if os.environ.get("BISINDO_E2E_RESET") != "1":
        pytest.skip("Menghapus data aplikasi (logout). Set BISINDO_E2E_RESET=1 untuk menjalankan.")
    app.clear_data()
    return app
