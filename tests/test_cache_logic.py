import importlib
import logging
import sys
import types
from decimal import Decimal
from pathlib import Path

import pytest


class FakeRedisError(Exception):
    pass


class FakeRedis:
    def __init__(self):
        self.store: dict[str, str] = {}
        self.available = True

    def ping(self):
        if not self.available:
            raise FakeRedisError("Connection refused")
        return True

    def get(self, key: str):
        if not self.available:
            raise FakeRedisError("Connection refused")
        return self.store.get(key)

    def setex(self, key: str, ttl: int, value: str):
        if not self.available:
            raise FakeRedisError("Connection refused")
        self.store[key] = value

    def delete(self, key: str) -> int:
        if not self.available:
            raise FakeRedisError("Connection refused")
        return 1 if self.store.pop(key, None) is not None else 0


class FakeCursor:
    def __init__(self, db_rows: dict[int, dict]):
        self.db_rows = db_rows
        self._result = None

    def __enter__(self):
        return self

    def __exit__(self, *args):
        return False

    def execute(self, query: str, params=None):
        q = " ".join(query.split()).upper()
        if "SELECT 1" in q:
            self._result = (1,)
        elif "FROM PRODUCTS WHERE ID = %S" in q:
            self._result = self.db_rows.get(int(params[0]))
        elif "UPDATE PRODUCTS SET PRICE = %S" in q:
            new_price, pid = params
            row = self.db_rows.get(int(pid))
            if row is not None:
                row["price"] = Decimal(new_price)
                row["updated_at"] = "2026-12-24T02:05:10+00:00"
            self._result = row
        elif "FROM PRODUCTS ORDER BY ID" in q:
            self._result = [self.db_rows[k] for k in sorted(self.db_rows)]

    def fetchone(self):
        return self._result

    def fetchall(self):
        return self._result if isinstance(self._result, list) else []


class FakeConnection:
    def __init__(self, db_rows: dict[int, dict]):
        self.db_rows = db_rows

    def __enter__(self):
        return self

    def __exit__(self, *args):
        return False

    def cursor(self):
        return FakeCursor(self.db_rows)

    def commit(self):
        pass


def load_main_module(monkeypatch):
    """Загружает app/main.py с подменёнными драйверами для модульной проверки."""
    app_dir = str(Path(__file__).resolve().parent.parent / "app")
    if app_dir not in sys.path:
        sys.path.insert(0, app_dir)

    psycopg_mod = types.ModuleType("psycopg")
    psycopg_mod.connect = lambda *a, **kw: None
    rows_mod = types.ModuleType("psycopg.rows")
    rows_mod.dict_row = object()
    psycopg_mod.rows = rows_mod

    redis_mod = types.ModuleType("redis")
    redis_mod.RedisError = FakeRedisError

    class DummyRedis:
        @staticmethod
        def from_url(*args, **kwargs):
            return FakeRedis()

    redis_mod.Redis = DummyRedis

    fastapi_mod = types.ModuleType("fastapi")

    class HTTPException(Exception):
        def __init__(self, status_code: int, detail: str):
            super().__init__(detail)
            self.status_code = status_code
            self.detail = detail

    class FastAPI:
        def __init__(self, *args, **kwargs):
            pass

        def get(self, *args, **kwargs):
            return lambda fn: fn

        def put(self, *args, **kwargs):
            return lambda fn: fn

    fastapi_mod.FastAPI = FastAPI
    fastapi_mod.HTTPException = HTTPException

    pydantic_mod = types.ModuleType("pydantic")

    class BaseModel:
        def __init__(self, **kwargs):
            for k, v in kwargs.items():
                setattr(self, k, v)

    pydantic_mod.BaseModel = BaseModel
    pydantic_mod.Field = lambda default=None, **kwargs: default

    monkeypatch.setitem(sys.modules, "psycopg", psycopg_mod)
    monkeypatch.setitem(sys.modules, "psycopg.rows", rows_mod)
    monkeypatch.setitem(sys.modules, "redis", redis_mod)
    monkeypatch.setitem(sys.modules, "fastapi", fastapi_mod)
    monkeypatch.setitem(sys.modules, "pydantic", pydantic_mod)
    sys.modules.pop("main", None)

    module = importlib.import_module("main")
    return module


def test_cache_aside_and_invalidation(monkeypatch, caplog):
    module = load_main_module(monkeypatch)
    db_rows = {
        1: {
            "id": 1,
            "name": "Термокружка «Север»",
            "description": "Стальная термокружка 350 мл",
            "price": Decimal("250.00"),
            "currency": "RUB",
            "updated_at": "2026-12-24T02:00:00+00:00",
        }
    }
    fake_redis = FakeRedis()
    monkeypatch.setattr(module, "redis_client", fake_redis)
    monkeypatch.setattr(module, "get_db_connection", lambda: FakeConnection(db_rows))

    with caplog.at_level(logging.INFO, logger="catalog-api"):
        # 1. Первый запрос — чтение из PostgreSQL
        r1 = module.get_product(1)
        assert r1["price"] == 250.0
        assert r1["source"] == "postgres"

        # 2. Второй запрос — чтение из кеша Redis
        r2 = module.get_product(1)
        assert r2["price"] == 250.0
        assert r2["source"] == "redis"

        # 3. Обновление цены — запись в PostgreSQL и удаление ключа из Redis
        upd = module.update_price(1, module.PriceUpdate(price=Decimal("280")))
        assert upd["price"] == 280.0
        assert upd["source"] == "postgres"
        assert "product:1" not in fake_redis.store

        # 4. Запрос после обновления — сразу новая цена из PostgreSQL
        r3 = module.get_product(1)
        assert r3["price"] == 280.0
        assert r3["source"] == "postgres"

        # 5. Повторный запрос — новая цена из кеша Redis
        r4 = module.get_product(1)
        assert r4["price"] == 280.0
        assert r4["source"] == "redis"

    messages = "\n".join(rec.getMessage() for rec in caplog.records)
    assert "source=postgres" in messages
    assert "cache_set | product_id=1" in messages
    assert "source=redis" in messages
    assert "cache_invalidate | product_id=1 deleted=1" in messages
    assert "new_price=280.0 RUB" in messages


def test_graceful_fallback_when_redis_unavailable(monkeypatch, caplog):
    module = load_main_module(monkeypatch)
    db_rows = {
        1: {
            "id": 1,
            "name": "Термокружка «Север»",
            "description": "Стальная термокружка 350 мл",
            "price": Decimal("280.00"),
            "currency": "RUB",
            "updated_at": "2026-12-24T02:05:10+00:00",
        }
    }
    fake_redis = FakeRedis()
    fake_redis.available = False
    monkeypatch.setattr(module, "redis_client", fake_redis)
    monkeypatch.setattr(module, "get_db_connection", lambda: FakeConnection(db_rows))

    with caplog.at_level(logging.INFO, logger="catalog-api"):
        res = module.get_product(1)
        assert res["price"] == 280.0
        assert res["source"] == "postgres"

    assert any("fallback=postgres" in rec.getMessage() for rec in caplog.records)
