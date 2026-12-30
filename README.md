# Fractal Descent

Игра о полёте внутрь трёхмерного фрактала. Начните со **Free flight**. Выберите любую поверхность, направьте к ней героя и отпустите палец. Даже крошечная деталь на стене при приближении может заполнить весь экран.

## Сравнение стилей в версии 0.3

В меню **Visual style** выберите Lumina, Iridescence или Monolith. Игра запомнит выбор на этом устройстве. При первом запуске включена Lumina. В свободном полёте откройте паузу и нажмите **Compare styles**. Переключатели внизу меняют материал и освещение одной и той же остановленной сцены. Коснитесь самой сцены, чтобы скрыть или вернуть интерфейс. Треугольник продолжит полёт, стрелка вернёт меню паузы.

На [сводном изображении](docs/styles.jpg) и в [сравнительном видео](output/StyleComparison.mp4) три синхронных вида расположены рядом. Каждые десять секунд меняются мир и пилот. [Девять кадров в полном разрешении](output/FractalDescent-Frames.zip) можно скачать одним архивом или открыть по отдельности.

| Мир | Светящиеся прожилки | Перламутр | Камень и металл |
| --- | --- | --- | --- |
| Living Architecture | [Lumina](output/frames/1-LivingArchitecture-Lumina.png) | [Iridescence](output/frames/1-LivingArchitecture-Iridescence.png) | [Monolith](output/frames/1-LivingArchitecture-Monolith.png) |
| Organic Abyss | [Lumina](output/frames/2-OrganicAbyss-Lumina.png) | [Iridescence](output/frames/2-OrganicAbyss-Iridescence.png) | [Monolith](output/frames/2-OrganicAbyss-Monolith.png) |
| Geometric Labyrinth | [Lumina](output/frames/3-GeometricLabyrinth-Lumina.png) | [Iridescence](output/frames/3-GeometricLabyrinth-Iridescence.png) | [Monolith](output/frames/3-GeometricLabyrinth-Monolith.png) |

Исходники трёх версий отмечены локальными тегами `concept-01`, `concept-02` и `concept-03`. Изменения в игре можно посмотреть командой `git diff concept-02 concept-03 -- flight`.

## Запуск

- На Android установите [отладочную сборку для ARM64](output/FractalDescent.apk). На подключённом OnePlus она уже установлена.
- На компьютере откройте [автономную версию](output/FractalDescent.html) в Chromium с аппаратным ускорением. Все данные игры находятся внутри файла. Браузеру нужны WebGL 2, WebAssembly и DecompressionStream.
- Для размещения на сайте распакуйте [веб-сборку](output/FractalDescent-Web.zip) в одну папку на HTTP-сервере. Сервер должен отдавать файлы wasm с типом application/wasm. Локальный запуск из корня проекта возможен командой `python3 -m http.server 8264 --bind 127.0.0.1 --directory output/web`.

## Управление

| Действие | Телефон или мышь | Клавиатура |
| --- | --- | --- |
| Изменить курс | Потянуть в нужную сторону из любой точки | Стрелки |
| Продолжать полёт по инерции | Отпустить | Отпустить стрелки |
| Замедлиться | Удерживать неподвижно четверть секунды, затем можно рулить | Shift |
| Кувырок с ускорением | Короткое касание | Пробел |
| Сменить стиль | Visual style в меню или Compare styles на паузе | 1, 2, 3 в меню, в свободном полёте или на паузе |
| Пауза | Две полоски справа вверху или «Назад» на Android | P или Esc |

Свободный полёт начинается прямо с видимого в меню участка случайно созданного мира. В свободном полёте нет целей и ограничений по времени. В дополнительном режиме **Landmark expedition** подлетите к цветку, чтобы сохранить подход к нему в журнале. Пролетите сквозь центр, чтобы открыть золотой проход в другой мир. Кнопка с книгой возвращает к началу сохранённого участка. Журнал локален для устройства и профиля браузера.

## Сборка и диагностика

Проект открывается в Godot 4.7.2 по файлу [flight/project.godot](flight/project.godot). Подробности о геометрии, управлении и тестах собраны в [описании игры](docs/design.md).

Нужны шаблоны экспорта той же версии движка. Для Android используются JDK 17, Android SDK, platform-tools, build-tools и стандартный отладочный ключ в домашнем каталоге. Пути к JDK и SDK можно задать переменными FLIGHT_JAVA и FLIGHT_SDK. Скрипт хранит свои настройки Godot в .tools/config и не меняет настройки основного редактора. Для автономной веб-сборки нужен Node.js.

```sh
scripts/build.sh                 # Android и Web
scripts/build.sh android         # Только APK
scripts/build.sh web             # Веб-сборка и автономный HTML
scripts/deploy.sh                # Установка и запуск с сохранением данных по ADB USB
scripts/test.sh                  # Тесты с отдельным временным каталогом сохранений
scripts/continuity.sh            # 126 пар на границах масштаба, нужен GPU и экран
scripts/comparison.sh            # Видео и девять PNG, нужны FFmpeg, zip и около 6 ГБ места
scripts/comparison.sh stills     # Только девять PNG и архив
scripts/comparison.sh movie      # Только видео
adb -d logcat -s godot           # Диагностика подключённого устройства
```

Для записи отдельного пролёта с текущими материалами запустите `scripts/preview.sh` с установленным FFmpeg и доступным графическим ускорителем.

Использованы движок Godot и шрифт Space Grotesk. Лицензии находятся в [GODOT.txt](docs/GODOT.txt) и [OFL.txt](flight/fonts/OFL.txt).

[Измерения на телефоне и в браузере](docs/verification.md) включают ограничения и результаты проверки масштабирования.
