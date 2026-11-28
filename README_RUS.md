# Godot RPG Character Controller

[![Персонаж бежит по площадке, перекатывается к манекену и наносит три удара мечами подряд.](docs/media/gameplay.gif)](https://godot.su/games/rpg-controller/)

[Играть в браузере](https://godot.su/games/rpg-controller/) · [English version](README.md)

Изометрический контроллер персонажа для RPG и других 3D-игр. На тренировочной площадке можно подняться по двум рампам, упасть с верхней платформы и отработать комбо из трёх ударов мечами на манекенах. Ортографическая камера следует за персонажем, а стены становятся прозрачными, когда закрывают его.

| Действие | Клавиатура и мышь |
| --- | --- |
| Движение относительно камеры | W, A, S, D (в браузере также стрелки) |
| Перекат в сторону взгляда | Пробел |
| Удар мечами | ЛКМ или J |
| Продолжение комбо | Нажать удар ещё раз, когда откроется окно продолжения текущего удара |

На сенсорном экране доступны стик и две кнопки действий. Направление удара и переката задаёт поворот персонажа. Наклон камеры в сцене игрока составляет 30°.

## Запуск в Godot

Откройте `project.godot` в Godot 4.8 и нажмите **F5**. Главная сцена — `scenes/main.tscn`. Контроллер на GDScript в `scripts/player/player.gd` отвечает за движение, падение, перекат и атаки. Дорожки в анимациях задают окна попадания и время для следующего удара. В репозиторий входит нативная библиотека шлюза для Windows x64.

## Веб-сборка с Three.js

Физика, ввод и анимации Godot выполняются в браузере через WebAssembly. Расширение на Rust передаёт камеру, позы костей и трансформации объектов в Three.js, который рисует кадр. Готовую игру можно разместить в подкаталоге обычного статического сайта.

1. Установите Git, Python 3.11+, Node.js с npm, Rust через rustup и **стандартный редактор Godot 4.8 beta 3**. Нужны стандартные шаблоны экспорта той же версии. Для опубликованной сборки использованы Three.js 0.187.0 и Emscripten 6.0.12. [Скачать Godot 4.8 beta 3](https://github.com/godotengine/godot-builds/releases/tag/4.8-beta3) · [Emscripten SDK](https://emscripten.org/docs/getting_started/downloads.html)
2. В каталоге emsdk установите и активируйте SDK. Ниже команды для PowerShell. В Linux или macOS используйте `./emsdk` и `source ./emsdk_env.sh`. Выполняйте сборку в том же терминале.

   ```powershell
   .\emsdk.bat install 6.0.12
   .\emsdk.bat activate 6.0.12
   . .\emsdk_env.ps1
   rustup toolchain install nightly --profile minimal --component rust-src --target wasm32-unknown-emscripten
   ```

3. Из корня проекта выполните команды ниже. Стандартный редактор Godot должен быть доступен в PATH как `godot`. Полный путь к редактору можно передать через `--godot`. Для локального шаблона добавьте `--template "/путь/к/web_dlink_nothreads_release.zip"`.

   ```sh
   python tools/build_web.py --godot godot --out dist
   python -m http.server 8000 --bind 127.0.0.1 --directory dist
   ```

4. Откройте локальную игру. Для публикации загрузите на сервер **содержимое** `dist/`, сохранив структуру каталога `models/`. Сервер должен отдавать `.wasm` с типом `application/wasm`, а `.pck` — с типом `application/octet-stream`. В сборке есть `.htaccess` с настройками типов и сжатия для Apache. [Локальная игра](http://127.0.0.1:8000/)

Скрипт загружает зафиксированную ревизию шлюза, применяет патч управления и рендера, запекает геометрию площадки и экспортирует однопоточную игру. Версии зависимостей Rust и npm зафиксированы в `addons/three_gateway/locks/`. Для опубликованной сборки использован Rust nightly от 25 ноября 2026 года. Для первой сборки нужен доступ к сети. [Исходники шлюза](https://github.com/warlock-su/godot-theejs-gateway)

## Проверка

После импорта проекта в Godot можно запустить тест контроллера. Для проверки веб-сборки установите Google Chrome и пакет Playwright для Python. Тест загружает игру, отключает сеть в браузере и проверяет движение, перекат и удар.

```sh
godot --headless --path . --fixed-fps 60 --script tests/training_controller.gd
python -m pip install playwright
python tools/check_web.py http://127.0.0.1:8000/
```

## Лицензия и авторство

Код контроллера и инструменты сборки распространяются под лицензией MIT. В демо использованы модель Styl Alice, адаптированные анимации Mixamo и текстуры площадки из Kenney Prototype Textures. Сторонние ресурсы и компоненты движка сохраняют свои лицензии. [Лицензия MIT](LICENSE) · [Условия использования Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) · [Kenney Prototype Textures](https://kenney.nl/assets/prototype-textures)

© 2026 Godot Zavod · [godot.su](https://godot.su/) · [X](https://x.com/godotzavod) · [Reddit](https://www.reddit.com/user/GodotZavod/submitted/) · [Telegram](https://t.me/godotzavod)
