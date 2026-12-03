"""Test normalisasi DATABASE_URL untuk deployment cloud."""

import pytest

from app import config


@pytest.mark.parametrize(
    ("raw", "expected"),
    [
        ("postgres://u:p@host:5432/db", "postgresql+psycopg://u:p@host:5432/db"),
        ("postgresql://u:p@host:5432/db", "postgresql+psycopg://u:p@host:5432/db"),
        ("  postgresql://u:p@host/db  ", "postgresql+psycopg://u:p@host/db"),
        # URL yang sudah menyebut driver dibiarkan.
        ("postgresql+psycopg2://u:p@host/db", "postgresql+psycopg2://u:p@host/db"),
        ("sqlite:////tmp/x.db", "sqlite:////tmp/x.db"),
    ],
)
def test_database_url_dinormalkan(monkeypatch, raw, expected):
    monkeypatch.setenv("DATABASE_URL", raw)
    assert config._database_uri() == expected


def test_tanpa_database_url_memakai_sqlite(monkeypatch):
    monkeypatch.delenv("DATABASE_URL", raising=False)
    assert config._database_uri().startswith("sqlite:///")


def test_driver_postgres_terpasang(monkeypatch):
    """Engine Postgres harus bisa dibuat tanpa koneksi, artinya driver ada."""
    pytest.importorskip("psycopg")
    from sqlalchemy import create_engine

    monkeypatch.setenv("DATABASE_URL", "postgresql://u:p@localhost:5432/db")
    engine = create_engine(config._database_uri())
    assert engine.dialect.driver == "psycopg"
