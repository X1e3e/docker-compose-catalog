# Каталог товаров с PostgreSQL и Redis в Docker Compose

Учебный проект по контейнеризации веб-приложения из трёх сервисов:

- **`app`** — REST API на FastAPI (единственный сервис с опубликованным портом `${APP_PORT:-8000}`), запускается от непривилегированного пользователя `appuser`.
- **`db`** — PostgreSQL 16 с именованным томом `postgres_data` для сохранения данных между пересозданиями контейнеров.
- **`redis`** — Redis 7 для кеширования карточек товаров по шаблону **Cache-Aside**.

## Структура проекта

```text
.
├── app/
│   ├── main.py              # REST API, работа с PostgreSQL и Redis, логирование источника данных
│   └── requirements.txt     # Зависимости Python
├── Dockerfile               # Многоэтапная сборка образа от непривилегированного пользователя
├── compose.yaml             # Описание трёх сервисов, healthcheck, volume и сети
├── .env.example             # Пример переменных окружения без секретов
├── .dockerignore
├── .gitignore
├── docs/
│   └── schema.png           # Схема взаимодействия сервисов
└── README.md
```

## Быстрый запуск

1. Создайте локальный файл настроек `.env` на основе шаблона:

```bash
cp .env.example .env
```

2. Запустите все сервисы одной командой:

```bash
docker compose up -d --build
```

3. Проверьте готовность сервисов:

```bash
docker compose ps
curl http://localhost:8000/health
```

Интерактивная документация Swagger доступна по адресу: `http://localhost:8000/docs`.

## Сценарий проверки

### 1. Первый запрос (чтение из PostgreSQL и сохранение в кеш)

```bash
curl http://localhost:8000/products/1
```

Ожидаемый ответ: цена `250.0`, `"source": "postgres"`.

### 2. Повторный запрос (чтение из кеша Redis)

```bash
curl http://localhost:8000/products/1
```

Ожидаемый ответ: цена `250.0`, `"source": "redis"`.

### 3. Изменение цены и инвалидация кеша

```bash
curl -X PUT http://localhost:8000/products/1/price \
  -H "Content-Type: application/json" \
  -d '{"price": 280}'
```

### 4. Запрос после обновления

```bash
curl http://localhost:8000/products/1
```

Ожидаемый ответ: цена `280.0`, `"source": "postgres"` (старая запись из Redis удалена при обновлении). Повторный запрос снова вернёт `280.0` с `"source": "redis"`.

### 5. Проверка сохранения данных после пересоздания контейнеров

```bash
docker compose down
docker compose up -d
curl http://localhost:8000/products/1
```

Ожидаемый ответ: цена по-прежнему `280.0` (данные сохранены в томе `postgres_data`).

### 6. Проверка работы при недоступном Redis (Graceful Fallback)

```bash
docker compose stop redis
curl http://localhost:8000/products/1
docker compose start redis
```

Приложение продолжает возвращать актуальную цену напрямую из PostgreSQL и фиксирует предупреждение в журнале.

### 7. Просмотр журнала (логов)

```bash
docker compose logs app
```

## Остановка

Остановить контейнеры (данные сохраняются в томе):

```bash
docker compose down
```

Остановить и полностью удалить том с данными:

```bash
docker compose down -v
```
