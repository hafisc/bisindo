"""Uji kinerja ringan /api/predict: 50 permintaan bertahap (jeda 0,2 detik).

Hasil (p50, p95, maks, rata-rata dalam milidetik) disimpan ke BISINDO_HASIL_DIR/kinerja_*.json
untuk laporan. Ambangnya longgar: tujuannya mengukur, bukan membebani server.
"""

import json
import os
import statistics
import time
from pathlib import Path

import pytest

JUMLAH, JEDA = 50, 0.2


def _ringkas(durasi_ms):
    urut = sorted(durasi_ms)
    p95 = urut[max(0, int(round(0.95 * len(urut))) - 1)]
    return {"jumlah": len(urut), "p50_ms": round(statistics.median(urut), 1), "p95_ms": round(p95, 1),
            "maks_ms": round(urut[-1], 1), "rata_ms": round(statistics.mean(urut), 1)}


def _simpan(nama, hasil):
    folder = os.environ.get("BISINDO_HASIL_DIR")
    if folder:
        Path(folder).mkdir(parents=True, exist_ok=True)
        (Path(folder) / f"kinerja_{nama}.json").write_text(json.dumps(hasil, indent=2), encoding="utf-8")
    print(nama, hasil)


def test_kinerja_prediksi_lokal(sampel_satu_tangan, tmp_path):
    from app import create_app

    app = create_app({"TESTING": True, "SQLALCHEMY_DATABASE_URI": f"sqlite:///{(tmp_path / 'k.db').as_posix()}", "SECRET_KEY": "uji"})
    client = app.test_client()
    _, titik = sampel_satu_tangan
    client.post("/api/predict", json={"landmarks": titik})  # pemanasan model
    durasi = []
    for _ in range(JUMLAH):
        t0 = time.perf_counter()
        r = client.post("/api/predict", json={"landmarks": titik})
        durasi.append((time.perf_counter() - t0) * 1000)
        assert r.status_code == 200
    hasil = _ringkas(durasi)
    _simpan("lokal", hasil)
    assert hasil["p95_ms"] < 1000


@pytest.mark.live
def test_kinerja_prediksi_produksi(http, live_url, sampel_satu_tangan):
    _, titik = sampel_satu_tangan
    http.get(f"{live_url}/api/status", timeout=90)  # bangunkan server
    durasi, gagal = [], 0
    for _ in range(JUMLAH):
        t0 = time.perf_counter()
        r = http.post(f"{live_url}/api/predict", json={"landmarks": titik}, timeout=60)
        durasi.append((time.perf_counter() - t0) * 1000)
        gagal += r.status_code != 200
        time.sleep(JEDA)
    hasil = _ringkas(durasi) | {"gagal": gagal}
    _simpan("produksi", hasil)
    assert gagal == 0
    assert hasil["p95_ms"] < 5000
