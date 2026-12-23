import json
import logging
import os
import sys
from contextlib import asynccontextmanager
from decimal import Decimal
from typing import Any

import psycopg
from psycopg.rows import dict_row
import redis
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

# Настройка структурированного логирования в stdout для docker compose logs
logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO").upper(),
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
    stream=sys.stdout,
)
logger = logging.getLogger("catalog-api")

# Настройки подключения к PostgreSQL и Redis из переменных окружения
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql://catalog:catalog@db:5432/catalog",
)
REDIS_URL = os.getenv("REDIS_URL", "redis://redis:6379/0")
CACHE_TTL_SECONDS = int(os.getenv("CACHE_TTL_SECONDS", "300"))


def get_db_connection() -> psycopg.Connection[Any]:
    return psycopg.connect(DATABASE_URL, row_factory=dict_row, connect_timeout=5)


def get_redis_client() -> redis.Redis:
    return redis.Redis.from_url(
        REDIS_URL,
        decode_responses=True,
        socket_connect_timeout=2,
        socket_timeout=2,
    )


def init_db() -> None:
    """Создаёт таблицу товаров и добавляет тестовые записи при первом запуске."""
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                CREATE TABLE IF NOT EXISTS products (
                    id SERIAL PRIMARY KEY,
                    name VARCHAR(150) NOT NULL,
                    description TEXT NOT NULL DEFAULT '',
                    price NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
                    currency VARCHAR(10) NOT NULL DEFAULT 'RUB',
                    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
                );
                """
            )
            cur.execute("SELECT COUNT(*) AS cnt FROM products;")
            row = cur.fetchone()
            if row and row["cnt"] == 0:
                cur.executemany(
                    """
                    INSERT INTO products (id, name, description, price, currency)
                    VALUES (%s, %s, %s, %s, %s);
                    """,
                    [
                        (
                            1,
                            "Термокружка «Север»",
                            "Стальная термокружка 350 мл с вакуумной изоляцией",
                            Decimal("250.00"),
                            "RUB",
                        ),
                        (
                            2,
                            "Блокнот А5 в точку",
                            "Твёрдая обложка, 160 страниц плотной бумаги 120 г/м²",
                            Decimal("390.00"),
                            "RUB",
                        ),
                        (
                            3,
                            "Кабель USB-C 1.5 м",
                            "Нейлоновая оплётка, поддержка быстрой зарядки до 60 Вт",
                            Decimal("450.00"),
                            "RUB",
                        ),
                    ],
                )
                cur.execute(
                    "SELECT setval(pg_get_serial_sequence('products', 'id'), "
                    "COALESCE((SELECT MAX(id) FROM products), 1));"
                )
                logger.info("db_seed | Загружены 3 тестовых товара (id=1: 250.00 RUB)")
        conn.commit()


def serialize_product(row: dict[str, Any]) -> dict[str, Any]:
    return {
        "id": int(row["id"]),
        "name": row["name"],
        "description": row["description"],
        "price": float(row["price"]),
        "currency": row["currency"],
        "updated_at": row["updated_at"].isoformat()
        if hasattr(row["updated_at"], "isoformat")
        else str(row["updated_at"]),
    }


def cache_key(product_id: int) -> str:
    return f"product:{product_id}"


redis_client = get_redis_client()


@asynccontextmanager
async def lifespan(_: FastAPI):
    logger.info("startup | Инициализация схемы и тестовых данных PostgreSQL")
    init_db()
    yield
    logger.info("shutdown | Остановка сервиса catalog-api")


app = FastAPI(
    title="Каталог товаров API",
    description="Учебный сервис каталога товаров с PostgreSQL и кешированием в Redis.",
    version="1.0.0",
    lifespan=lifespan,
)


class PriceUpdate(BaseModel):
    price: Decimal = Field(..., ge=0, description="Новая цена товара")


class ProductResponse(BaseModel):
    id: int
    name: str
    description: str
    price: float
    currency: str
    updated_at: str
    source: str


@app.get("/health", tags=["service"])
def health() -> dict[str, str]:
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT 1;")
    redis_status = "ok"
    try:
        redis_client.ping()
    except redis.RedisError as exc:
        logger.warning("health | Redis недоступен: %s", exc)
        redis_status = "degraded"
    return {"status": "ok", "postgres": "ok", "redis": redis_status}


@app.get("/products", tags=["products"])
def list_products() -> list[dict[str, Any]]:
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, name, description, price, currency, updated_at "
                "FROM products ORDER BY id;"
            )
            rows = cur.fetchall()
    logger.info("product_list | count=%d source=postgres", len(rows))
    return [serialize_product(row) for row in rows]


@app.get("/products/{product_id}", response_model=ProductResponse, tags=["products"])
def get_product(product_id: int) -> dict[str, Any]:
    key = cache_key(product_id)

    # 1. Пытаемся прочитать карточку товара из Redis
    try:
        cached = redis_client.get(key)
        if cached is not None:
            product = json.loads(cached)
            logger.info(
                "product_get | product_id=%d price=%s %s source=redis",
                product_id,
                product["price"],
                product["currency"],
            )
            return {**product, "source": "redis"}
    except redis.RedisError as exc:
        logger.warning(
            "cache_error | product_id=%d action=get error=%s fallback=postgres",
            product_id,
            exc,
        )

    # 2. Если в кеше нет (или Redis недоступен) — читаем из PostgreSQL
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT id, name, description, price, currency, updated_at
                FROM products
                WHERE id = %s;
                """,
                (product_id,),
            )
            row = cur.fetchone()

    if row is None:
        logger.info("product_get | product_id=%d status=not_found", product_id)
        raise HTTPException(status_code=404, detail="Товар не найден")

    product = serialize_product(row)

    # 3. Сохраняем карточку в Redis с TTL
    try:
        redis_client.setex(key, CACHE_TTL_SECONDS, json.dumps(product, ensure_ascii=False))
        logger.info(
            "cache_set | product_id=%d ttl=%ds",
            product_id,
            CACHE_TTL_SECONDS,
        )
    except redis.RedisError as exc:
        logger.warning(
            "cache_error | product_id=%d action=set error=%s",
            product_id,
            exc,
        )

    logger.info(
        "product_get | product_id=%d price=%s %s source=postgres",
        product_id,
        product["price"],
        product["currency"],
    )
    return {**product, "source": "postgres"}


@app.put("/products/{product_id}/price", response_model=ProductResponse, tags=["products"])
def update_price(product_id: int, payload: PriceUpdate) -> dict[str, Any]:
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE products
                SET price = %s, updated_at = NOW()
                WHERE id = %s
                RETURNING id, name, description, price, currency, updated_at;
                """,
                (payload.price, product_id),
            )
            row = cur.fetchone()
        conn.commit()

    if row is None:
        logger.info("product_update | product_id=%d status=not_found", product_id)
        raise HTTPException(status_code=404, detail="Товар не найден")

    product = serialize_product(row)
    key = cache_key(product_id)

    # Удаляем устаревшую запись из Redis (Cache-Aside invalidation)
    try:
        deleted = redis_client.delete(key)
        logger.info(
            "cache_invalidate | product_id=%d deleted=%d",
            product_id,
            deleted,
        )
    except redis.RedisError as exc:
        logger.warning(
            "cache_error | product_id=%d action=delete error=%s",
            product_id,
            exc,
        )

    logger.info(
        "product_update | product_id=%d new_price=%s %s source=postgres",
        product_id,
        product["price"],
        product["currency"],
    )
    return {**product, "source": "postgres"}
