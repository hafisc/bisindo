"""Unit test untuk app/api/validation.py (dipakai /api/history dan /api/profile)."""

import pytest
from flask import Flask

from app.api.validation import ValidationError, clean_text, json_body

# ── clean_text ───────────────────────────────────────────────────────────────


def test_clean_text_mengembalikan_teks_yang_dirapikan():
    assert clean_text({"nama": "  Budi  "}, "nama", 20) == "Budi"


def test_clean_text_field_opsional_tidak_dikirim_menjadi_none():
    assert clean_text({}, "nama", 20) is None


@pytest.mark.parametrize("kosong", ["", "   ", "\t\n"])
def test_clean_text_field_opsional_kosong_menjadi_none(kosong):
    assert clean_text({"nama": kosong}, "nama", 20) is None


def test_clean_text_field_wajib_tidak_dikirim_ditolak():
    with pytest.raises(ValidationError, match="wajib diisi"):
        clean_text({}, "nama", 20, required=True)


def test_clean_text_field_wajib_kosong_ditolak():
    with pytest.raises(ValidationError, match="tidak boleh kosong"):
        clean_text({"nama": "   "}, "nama", 20, required=True)


@pytest.mark.parametrize("bukan_teks", [123, 4.5, True, ["Budi"], {"a": 1}])
def test_clean_text_bukan_string_ditolak(bukan_teks):
    with pytest.raises(ValidationError, match="harus berupa string"):
        clean_text({"nama": bukan_teks}, "nama", 20)


def test_clean_text_tepat_di_batas_panjang_diterima():
    assert clean_text({"nama": "a" * 20}, "nama", 20) == "a" * 20


def test_clean_text_melebihi_batas_panjang_ditolak():
    with pytest.raises(ValidationError, match="maksimal 20 karakter"):
        clean_text({"nama": "a" * 21}, "nama", 20)


def test_clean_text_batas_dihitung_setelah_spasi_dibuang():
    assert clean_text({"nama": "  " + "a" * 20 + "  "}, "nama", 20) == "a" * 20


def test_validation_error_menyimpan_pesan():
    err = ValidationError("pesan uji")
    assert err.message == "pesan uji"
    assert str(err) == "pesan uji"


# ── json_body ────────────────────────────────────────────────────────────────

app = Flask(__name__)


def test_json_body_menerima_object():
    with app.test_request_context(json={"a": 1}):
        assert json_body() == {"a": 1}


@pytest.mark.parametrize("bukan_object", [[1, 2], "teks", 5, None])
def test_json_body_menolak_json_bukan_object(bukan_object):
    with app.test_request_context(json=bukan_object):
        with pytest.raises(ValidationError, match="JSON object"):
            json_body()


def test_json_body_menolak_body_bukan_json():
    with app.test_request_context(data="bukan json", content_type="text/plain"):
        with pytest.raises(ValidationError, match="JSON object"):
            json_body()


def test_json_body_menolak_json_rusak():
    with app.test_request_context(data="{rusak", content_type="application/json"):
        with pytest.raises(ValidationError, match="JSON object"):
            json_body()
