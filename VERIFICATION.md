# «Между строк» — тесты, smoke-тест и деплой

[Открыть приложение](https://mezhdu-strok-idz.alwaysdata.net/) · [Результаты GitHub Actions](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807) · [Проверенный коммит `c6c6790`](https://github.com/EternalMech/Bookshelf-IDZ-Public/commit/c6c6790042c29dbf53fb4e31d307b79f1a5070bf)

**Результат:** все 26 тестов прошли. GitHub Actions опубликовал проверенную сборку на alwaysdata и подтвердил её доступность по HTTPS.

## Автоматические тесты

| Набор | Что проверяется | Результат |
| --- | --- | --- |
| [Логика полки](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/test/bookshelf_controller_test.dart) | Добавление и удаление книг, смена статуса, поиск с фильтрами, обработка ошибок чтения и записи | [9 из 9](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807/job/151111930881#step:5:1) |
| [Вход](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/test/sign_in_test.dart) и [интерфейс](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/test/widget_test.dart) | Регистрация, переключение аккаунтов, восстановление сессии, валидация форм и смена статуса через обложку при ширине 390 и 960 px | [8 из 8](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807/job/151111930881#step:5:1) |
| [API и SQLite](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/server/app.test.mjs) | Вход и выход, изоляция данных пользователей, сохранность книг после перезапуска, истечение сессий и ограничения доступа | [6 из 6](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807/job/151111930881#step:6:1) |
| [Механизм деплоя](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/deploy/test_alwaysdata.py) | Установка новой версии, откат к предыдущей и отказ от установки некорректного архива | [2 из 2](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807/job/151111930881#step:7:1) |
| [Браузерный smoke-тест](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/e2e/tests/bookshelf.spec.mjs) | Основной сценарий от регистрации до повторного входа в Chromium | [1 из 1](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807/job/151111930881#step:9:1) |

## Smoke-тест в Chromium

Перед деплоем Playwright открывает собранное Flutter Web-приложение. [Тестовый сервер](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/e2e/serve.mjs) использует отдельную SQLite-базу в памяти. Тест не создаёт аккаунты на опубликованном сайте.

1. Зарегистрировать пользователя и убедиться, что его полка пуста.
2. Отправить пустую форму, проверить подсказку и добавить «Солярис» Станислава Лема.
3. Перевести книгу в «Читаю», затем в «Прочитано». Выбрать фильтр «Прочитано» и проверить, что в нём одна книга.
4. Обновить страницу. Проверить, что вход сохранился, «Солярис» остался на полке, а счётчик прочитанных книг равен единице.
5. В отдельном профиле браузера с размером окна 390 × 844 зарегистрировать второго пользователя. Убедиться, что его полка пуста и «Солярис» не виден.
6. В первом профиле выйти из аккаунта, проверить отказ при неверном пароле и войти с верным. Убедиться, что книга и статус сохранились.

[Код сценария](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/e2e/tests/bookshelf.spec.mjs) · [Результат в Chromium](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807/job/151111930881#step:9:1) · [Как повторить локально](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/README.md#проверка)

## Деплой на alwaysdata

Приложение использует сервер Node.js и постоянную базу SQLite, поэтому размещено на **alwaysdata**, а не на GitHub Pages. Сервер отдаёт веб-интерфейс и обрабатывает запросы API на одном домене.

После успешных проверок в `main` GitHub Actions скачивает архив из того же запуска, сверяет его SHA-256 и проверяет, что коммит по-прежнему актуален. На хостинг отправляется именно протестированная сборка. База данных хранится отдельно от каталогов релизов.

После переключения версии GitHub Actions проверяет по HTTPS:

- [Версию приложения](https://mezhdu-strok-idz.alwaysdata.net/deployment.json) — коммит и номер запуска совпадают с ожидаемыми.
- [Состояние API](https://mezhdu-strok-idz.alwaysdata.net/api/health) — сервер возвращает `{"ok":true}`.
- [Главную страницу](https://mezhdu-strok-idz.alwaysdata.net/) — HTML содержит загрузчик Flutter.

Если проверки не проходят за 15 попыток, GitHub Actions запрашивает откат. В описанном запуске все три проверки прошли, откат не потребовался.

[Результат деплоя и проверки HTTPS](https://github.com/EternalMech/Bookshelf-IDZ-Public/actions/runs/49124140807/job/151113007194#step:3:1) · [Конфигурация GitHub Actions](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/.github/workflows/ci.yml) · [Установка и откат версии](https://github.com/EternalMech/Bookshelf-IDZ-Public/blob/c6c6790042c29dbf53fb4e31d307b79f1a5070bf/deploy/alwaysdata.py)
