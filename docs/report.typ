#set document(
  title: "Отчёт по производственной практике — Контейнеризация приложения с помощью Docker Compose",
  author: "Назаров Степан Антонович",
)

#set page(
  paper: "a4",
  margin: (left: 30mm, right: 15mm, top: 20mm, bottom: 20mm),
  numbering: "1",
  number-align: center + bottom,
  footer-descent: 30%,
  footer: context {
    if counter(page).get().first() > 1 {
      align(center)[#text(font: "Times New Roman", size: 12pt)[#counter(page).display()]]
    }
  },
)

#set text(
  font: "Times New Roman",
  size: 14pt,
  lang: "ru",
  region: "RU",
  fill: black,
)

#set par(
  justify: true,
  leading: 0.88em,
  spacing: 0.6em,
  first-line-indent: (amount: 1.25cm, all: true),
)

#set list(
  marker: [–],
  indent: 1.25cm,
  body-indent: 0.45cm,
  spacing: 0.65em,
)

#set heading(numbering: none)

// Стили для заголовков ГОСТ
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  set par(first-line-indent: 0cm, justify: false, leading: 0.8em)
  block(above: 0pt, below: 12pt, width: 100%)[
    #if it.numbering != none {
      align(left)[
        #h(1.25cm)
        #text(size: 14pt, weight: "bold")[#counter(heading).display(it.numbering) #it.body]
      ]
    } else {
      align(center)[
        #text(size: 14pt, weight: "bold")[#upper(it.body)]
      ]
    }
  ]
}

#show heading.where(level: 2): it => {
  set par(first-line-indent: 0cm, justify: false)
  block(above: 14pt, below: 8pt, sticky: true)[
    #h(1.25cm)
    #text(size: 14pt, weight: "bold")[#counter(heading).display(it.numbering) #it.body]
  ]
}

#show raw.where(block: true): it => {
  set par(first-line-indent: 0cm, justify: false, leading: 0.55em)
  block(
    width: 100%,
    inset: (x: 8pt, y: 7pt),
    stroke: 0.6pt + luma(70),
    fill: luma(250),
    breakable: true,
  )[
    #text(font: "Courier New", size: 8.0pt)[#it]
  ]
}

#show figure.where(kind: table): set figure.caption(position: top)
#show figure.caption: it => {
  set par(first-line-indent: 0cm, justify: false, leading: 0.6em)
  text(size: 12pt)[#it]
}

#set figure(numbering: "1")
#set figure(supplement: [Рисунок])
#show figure.where(kind: table): set figure(supplement: [Таблица])
#show figure.caption: it => {
  if it.kind == table {
    align(left)[#text(size: 12pt)[#it.supplement #context it.counter.display() — #it.body]]
  } else {
    align(center)[#text(size: 12pt)[#it.supplement #context it.counter.display() — #it.body]]
  }
}

#set table(
  stroke: 0.5pt + black,
  inset: (x: 4pt, y: 3pt),
)

// ==================== ТИТУЛЬНЫЙ ЛИСТ ====================
#align(center)[
  #set par(first-line-indent: 0cm, leading: 0.65em, spacing: 0.5em)
  #text(size: 12pt, weight: "bold")[
    ФЕДЕРАЛЬНОЕ ГОСУДАРСТВЕННОЕ АВТОНОМНОЕ ОБРАЗОВАТЕЛЬНОЕ \
    УЧРЕЖДЕНИЕ ВЫСШЕГО ОБРАЗОВАНИЯ \
    «Волгоградский государственный университет» \
    университетский колледж
  ]

  #v(2.6cm)
  #text(size: 16pt, weight: "bold")[ОТЧЕТ] \
  #text(size: 14pt, weight: "bold")[по производственной практике] \
  #v(0.35cm)
  #text(size: 13pt)[ПМ.01 «Техническая эксплуатация инфокоммуникационных сетей связи»] \
  #v(0.25cm)
  #text(size: 13pt)[Специальность: 11.02.15 «Инфокоммуникационные сети и системы связи»] \
  #v(0.5cm)
  #text(size: 13pt, weight: "bold")[
    Индивидуальное задание: \
    «Контейнеризация приложения с помощью Docker Compose»
  ] \
  #v(0.45cm)
  #text(size: 13pt, weight: "bold")[Группа: ИССкф-241]
]

#v(1.1cm)
#set par(first-line-indent: 0cm, leading: 0.6em)
#table(
  columns: (6.0cm, 10.5cm),
  align: (left + horizon, left + horizon),
  [#text(size: 11pt, weight: "bold")[Студент]],
  [#text(size: 11pt)[Назаров Степан Антонович \ (подпись: \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_)]],
  [#text(size: 11pt, weight: "bold")[Руководитель практики от ВолГУ]],
  [#text(size: 11pt)[Оверченко С.С., преподаватель Университетского колледжа \ (подпись: \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_)]],
  [#text(size: 11pt, weight: "bold")[Ответственный за организацию практики]],
  [#text(size: 11pt)[Сандалова В.А. \ (подпись: \_\_\_\_\_\_\_\_\_\_\_\_\_\_\_)]],
  [#text(size: 11pt, weight: "bold")[Место прохождения практики]],
  [#text(size: 11pt)[с 22.12.2026 по 28.12.2026 — ООО «ФудТехЛаб»; \ с 12.01.2027 по 18.01.2027 — ООО «АБАК-2000»]],
  [#text(size: 11pt, weight: "bold")[Сроки прохождения практики]],
  [#text(size: 11pt)[с «22» декабря 2026 г. по «28» декабря 2026 г.; \ с «12» января 2027 г. по «18» января 2027 г. (72 часа)]],
)

#v(1fr)
#align(center)[
  #text(size: 13pt)[Волгоград, 2026–2027]
]

// ==================== СОДЕРЖАНИЕ ====================
#set par(justify: true, leading: 0.83em, first-line-indent: (amount: 1.25cm, all: true))
#heading(level: 1, outlined: false)[СОДЕРЖАНИЕ]

#show outline.entry: it => {
  set par(first-line-indent: 0cm)
  link(it.element.location())[
    #it.indented(it.prefix(), it.body() + box(width: 1fr, repeat([ . ])) + it.page())
  ]
}
#outline(title: none, indent: 0.6cm)

// ==================== ВВЕДЕНИЕ ====================
#heading(level: 1)[ВВЕДЕНИЕ]

При разработке веб-приложений, состоящих из нескольких взаимодействующих компонентов (прикладного сервера, реляционной базы данных и системы кеширования), требуется обеспечить предсказуемый и воспроизводимый запуск всего стенда. Использование Docker и Docker Compose позволяет описать все сервисы, их сетевое взаимодействие, зависимости запуска и постоянные хранилища данных в виде декларативной конфигурации.

В рамках производственной практики выполнена контейнеризация учебного каталога товаров, состоящего из трёх сервисов: REST API на базе FastAPI, СУБД PostgreSQL 16 и хранилища ключ–значение Redis 7. Акцент сделан на корректной реализации стратегии кеширования Cache-Aside: при первом обращении карточка товара читается из PostgreSQL и сохраняется в Redis, при повторных запросах отдаётся из кеша, а при изменении цены устаревшая запись в кеше немедленно удаляется.

Дополнительно реализованы рекомендации из раздела развития задания: многоэтапная сборка Docker-образа, запуск приложения от непривилегированного пользователя `appuser` и устойчивость к временной недоступности Redis (при ошибке обращения к кешу сервис возвращает актуальные данные напрямую из PostgreSQL).

// ==================== РАЗДЕЛ 1 ====================
#set heading(numbering: "1.1")
#heading(level: 1)[ПОСТАНОВКА ЗАДАЧИ И АРХИТЕКТУРА СИСТЕМЫ]

#heading(level: 2)[Цель и задачи работы]

Целью работы является развёртывание контейнеризированного каталога товаров из трёх компонентов с хранением актуальных цен в PostgreSQL, кешированием карточек товаров в Redis и автоматической инвалидацией кеша при обновлении цены.

Для достижения поставленной цели решены следующие задачи:
- разработано REST API для просмотра каталога, получения карточки товара и изменения цены;
- подготовлен многоэтапный Dockerfile с запуском от непривилегированного пользователя;
- описаны три сервиса в `compose.yaml` с вынесением настроек в файл `.env`;
- настроены именованный том `postgres_data` и публикация только порта приложения;
- реализованы проверки готовности PostgreSQL и Redis (`healthcheck`) и ожидание их запуска;
- настроено логирование источника данных (`postgres` или `redis`) и удаление записи из кеша при обновлении цены;
- подготовлены пример конфигурации `.env.example` без секретов и инструкция `README.md`.

#heading(level: 2)[Схема взаимодействия сервисов]

Стенд состоит из трёх контейнеров, объединённых в изолированную bridge-сеть `catalog_net`. Внешний доступ разрешён только к HTTP-порту 8000 сервиса `app`; порты PostgreSQL (5432) и Redis (6379) доступны исключительно внутри сети Docker. Структурная схема взаимодействия сервисов приведена на рисунке 1.

#figure(
  image("schema.png", width: 96%),
  caption: [Схема взаимодействия сервисов учебного каталога товаров],
)

Постоянное хранение таблицы товаров обеспечивается именованным томом `postgres_data`, смонтированным в каталог `/var/lib/postgresql/data` контейнера `db`. При пересоздании контейнеров все ранее изменённые цены сохраняются. Кеш Redis является эфемерным и хранится в оперативной памяти.

// ==================== РАЗДЕЛ 2 ====================
#heading(level: 1)[РЕАЛИЗАЦИЯ СЕРВИСОВ И КОНТЕЙНЕРИЗАЦИИ]

#heading(level: 2)[Структура проекта и программный интерфейс]

Проект организован в виде Git-репозитория (`https://github.com/X1e3e/docker-compose-catalog`). Локальный файл `.env` исключён из версионирования с помощью `.gitignore`, а в репозиторий добавлен шаблон `.env.example` без реальных паролей. Состав конечных точек API представлен в таблице 1.

#figure(
  kind: table,
  caption: [Основные методы REST API каталога товаров],
  table(
    columns: (1.8cm, 4.3cm, 6.7cm, 3.6cm),
    fill: (_, y) => if y == 0 { luma(242) } else { white },
    align: (center + horizon, left + horizon, left + horizon, left + horizon),
    [#text(size: 11pt, weight: "bold")[Метод]],
    [#text(size: 11pt, weight: "bold")[Маршрут]],
    [#text(size: 11pt, weight: "bold")[Назначение]],
    [#text(size: 11pt, weight: "bold")[Источник данных]],
    [#text(size: 11pt)[GET]], [#text(size: 11pt)[`/health`]], [#text(size: 11pt)[Проверка доступности API, PostgreSQL и Redis]], [#text(size: 11pt)[postgres, redis]],
    [#text(size: 11pt)[GET]], [#text(size: 11pt)[`/products`]], [#text(size: 11pt)[Получение списка всех товаров]], [#text(size: 11pt)[postgres]],
    [#text(size: 11pt)[GET]], [#text(size: 11pt)[`/products/{id}`]], [#text(size: 11pt)[Получение карточки товара с кешированием]], [#text(size: 11pt)[redis / postgres]],
    [#text(size: 11pt)[PUT]], [#text(size: 11pt)[`/products/{id}/price`]], [#text(size: 11pt)[Изменение цены и удаление старой записи из кеша]], [#text(size: 11pt)[postgres (+ DEL)]],
  ),
)

При старте приложения функция `init_db()` создаёт таблицу `products`, если она отсутствует, и заполняет её тремя тестовыми товарами. Для товара с идентификатором `id = 1` задана начальная цена 250,00 руб., что соответствует контрольному сценарию из задания.

#heading(level: 2)[Описание Dockerfile и compose.yaml]

Для уменьшения размера итогового образа и исключения лишних инструментов сборки в `Dockerfile` применён двухэтапный подход (multi-stage build). На этапе `builder` зависимости из `app/requirements.txt` устанавливаются в отдельное виртуальное окружение `/opt/venv`. На этапе `runtime` в чистый образ `python:3.12-slim` копируются только `/opt/venv` и исходный файл `app/main.py`. Создаётся системный пользователь `appuser` без привилегий root, от имени которого запускается `uvicorn`.

Конфигурация сервисов в `compose.yaml` описывает три компонента. Основные параметры сервисов сведены в таблицу 2.

#figure(
  kind: table,
  caption: [Параметры сервисов в файле compose.yaml],
  table(
    columns: (1.9cm, 3.5cm, 2.7cm, 4.7cm, 3.6cm),
    fill: (_, y) => if y == 0 { luma(242) } else { white },
    align: (center + horizon, left + horizon, left + horizon, left + horizon, left + horizon),
    [#text(size: 11pt, weight: "bold")[Сервис]],
    [#text(size: 11pt, weight: "bold")[Образ / сборка]],
    [#text(size: 11pt, weight: "bold")[Порт]],
    [#text(size: 11pt, weight: "bold")[Проверка готовности]],
    [#text(size: 11pt, weight: "bold")[Зависимости]],
    [#text(size: 11pt)[`db`]], [#text(size: 11pt)[`postgres:16-alpine`]], [#text(size: 11pt)[5432 (внутр.)]], [#text(size: 11pt)[`pg_isready`]], [#text(size: 11pt)[—]],
    [#text(size: 11pt)[`redis`]], [#text(size: 11pt)[`redis:7-alpine`]], [#text(size: 11pt)[6379 (внутр.)]], [#text(size: 11pt)[`redis-cli ping`]], [#text(size: 11pt)[—]],
    [#text(size: 11pt)[`app`]], [#text(size: 11pt)[`build: Dockerfile`]], [#text(size: 11pt)[8000:8000]], [#text(size: 11pt)[`GET /health`]], [#text(size: 11pt)[db, redis (healthy)]],
  ),
)

Ожидание готовности обеспечивается условием `condition: service_healthy` в блоке `depends_on` сервиса `app`. Благодаря этому прикладной сервер не запускается до тех пор, пока PostgreSQL и Redis не начнут принимать подключения.

// ==================== РАЗДЕЛ 3 ====================
#heading(level: 1)[ПРОВЕРКА РАБОТОСПОСОБНОСТИ И АНАЛИЗ ЖУРНАЛОВ]

#heading(level: 2)[Порядок запуска и сценарий проверки]

Перед запуском стенда необходимо скопировать шаблон переменных окружения (`.env.example`) в файл `.env` и выполнить сборку и старт контейнеров одной командой `docker compose up -d --build`. Контрольный сценарий проверки выполняется с помощью утилиты `curl`:

```bash
cp .env.example .env
docker compose up -d --build
docker compose ps
curl http://localhost:8000/products/1
curl http://localhost:8000/products/1
curl -X PUT http://localhost:8000/products/1/price \
  -H "Content-Type: application/json" -d '{"price": 280}'
curl http://localhost:8000/products/1
docker compose down && docker compose up -d
curl http://localhost:8000/products/1
docker compose logs app
```

#heading(level: 2)[Результаты проверки стенда и журнал работы приложения]

Синтаксическая корректность кода `app/main.py` проверена командой `python3 -m py_compile`, структура `compose.yaml` провалидирована парсером YAML. Логика кеширования Cache-Aside, инвалидации ключа `product:1` при обновлении цены и резервного чтения из PostgreSQL при недоступности Redis проверена автоматизированными модульными тестами `tests/test_cache_logic.py` (`pytest`: 2 passed), после чего выполнена полная проверка на запущенных Docker-контейнерах (`catalog-db`, `catalog-redis`, `catalog-app`) в среде Colima.

На рисунке 2 приведены результаты проверки состояния контейнеров и последовательного выполнения HTTP-запросов: чтение начальной цены 250.0 RUB из PostgreSQL, повторное чтение из Redis, обновление цены на 280.0 RUB, инвалидация старой записи кеша, проверка сохранности цены после пересоздания контейнеров и работа при остановленном Redis.

#figure(
  image("screenshot_ps_curl.png", width: 93%),
  caption: [Результаты запуска контейнеров и проверки API],
)

Фрагмент реального журнала контейнера `catalog-app` после пересоздания стенда (с проверкой сохранения цены 280.0 RUB в томе `postgres_data` и резервного чтения из PostgreSQL при остановке Redis) показан на рисунке 3.

#figure(
  image("screenshot_logs.png", width: 96%),
  caption: [Журнал работы приложения catalog-app (docker logs)],
)

#pagebreak()
#text(weight: "bold")[Текстовый вывод журнала `docker logs catalog-app`:]

#raw(read("sample_log.txt"), block: true, lang: "text")

По результатам проверки подтверждены следующие факты:
- все три контейнера (`catalog-db`, `catalog-redis`, `catalog-app`) переходят в состояние `healthy`;
- первый запрос для товара `id = 1` возвращает цену 250.0 RUB из PostgreSQL (`source=postgres`), второй — из Redis (`source=redis`);
- после `PUT /products/1/price` с ценой 280 устаревший ключ удаляется из Redis и следующий запрос сразу возвращает 280.0 RUB из PostgreSQL;
- после пересоздания контейнеров с тем же томом `postgres_data` цена 280.0 RUB сохраняется;
- при остановке Redis сервис фиксирует предупреждение `WARNING` и продолжает возвращать 280.0 RUB из PostgreSQL (`fallback=postgres`).

// ==================== ЗАКЛЮЧЕНИЕ ====================
#set heading(numbering: none)
#heading(level: 1)[ЗАКЛЮЧЕНИЕ]

В ходе производственной практики выполнена контейнеризация веб-приложения каталога товаров из трёх сервисов с помощью Docker Compose. Реализовано REST API на базе FastAPI для просмотра карточек товаров и обновления цен с подключением PostgreSQL 16 в качестве основного хранилища и Redis 7 в качестве кеша.

Настроен двухэтапный `Dockerfile` с запуском от непривилегированного пользователя `appuser`, описан файл `compose.yaml` с изолированной сетью `catalog_net`, именованным томом `postgres_data`, проверками готовности сервисов и публикацией только порта приложения. Секреты и локальные настройки вынесены в файл `.env`, исключённый из Git; в репозиторий добавлен шаблон `.env.example` и подробная инструкция `README.md`.

Проведённые проверки на запущенных контейнерах подтвердили корректную работу шаблона Cache-Aside: первичное чтение выполняется из PostgreSQL, повторное — из Redis, после изменения цены устаревший кеш инвалидируется и пользователь сразу получает актуальную цену. Также обеспечено резервное чтение из PostgreSQL при временной недоступности Redis.

// ==================== СПИСОК ИСТОЧНИКОВ ====================
#heading(level: 1)[СПИСОК ИСПОЛЬЗОВАННЫХ ИСТОЧНИКОВ]

#set par(first-line-indent: 0cm, justify: false)
1. Документация Docker Compose \[Электронный ресурс\]. – URL: `https://docs.docker.com/compose/` (дата обращения: 24.12.2026).

2. Документация Dockerfile reference \[Электронный ресурс\]. – URL: `https://docs.docker.com/reference/dockerfile/` (дата обращения: 24.12.2026).

3. Документация FastAPI \[Электронный ресурс\]. – URL: `https://fastapi.tiangolo.com/` (дата обращения: 24.12.2026).

4. Документация PostgreSQL 16 \[Электронный ресурс\]. – URL: `https://www.postgresql.org/docs/16/` (дата обращения: 24.12.2026).

5. Документация Redis \[Электронный ресурс\]. – URL: `https://redis.io/docs/latest/` (дата обращения: 24.12.2026).

6. ГОСТ 7.32-2017. Отчёт о научно-исследовательской работе. Структура и правила оформления. – М. : Стандартинформ, 2017. – 28 с.

// ==================== ПРИЛОЖЕНИЕ А ====================
#heading(level: 1)[ПРИЛОЖЕНИЕ А \ ЛИСТИНГ ОСНОВНЫХ ФАЙЛОВ ПРОЕКТА]

#text(size: 12pt, weight: "bold")[Файл Dockerfile:]
#raw(read("../Dockerfile"), block: true, lang: "dockerfile")

#text(size: 12pt, weight: "bold")[Файл compose.yaml:]
#raw(read("../compose.yaml"), block: true, lang: "yaml")

#text(size: 12pt, weight: "bold")[Файл .env.example:]
#raw(read("../.env.example"), block: true, lang: "text")
