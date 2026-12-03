# TRichView Modernized Core (Delphi 7 - Delphi 13, x86 / x64)

[English](README.md) | [Русский](README.ru.md)

Модернизированный одномодульный рефакторинг классического бесплатного VCL-компонента **TRichView 0.5.x**, изначально созданного **Сергеем Ткаченко** (1997-2001).

Проект служит чистой, лёгкой и не имеющей внешних зависимостей основой для отображения форматированного текста, печати и дальнейших расширений (таких как [TMarkdownView](https://github.com/bitmakerneo/TMarkdownView) и будущая поддержка FireMonkey).

![Демонстрация TRichView](docs/preview.jpg)

## Ключевые улучшения по сравнению с оригиналом 0.5.x
* **Одномодульная архитектура (`src/RichViewCore.pas`):** модули `RichView.pas`, `RVStyle.pas`, `RVScroll.pas`, `PtblRV.pas` и `RV_Save.inc` объединены в единый чистый runtime-модуль.
* **Единый движок вёрстки и печати (`TRVLayoutEngine` + `TRVRenderTarget`):** устранено дублирование логики отрисовки между экраном и `TRVPrint`. Отображение в окне и предпросмотр/печать используют один и тот же конвейер вёрстки.
* **Встроенная поддержка таблиц (`TRVTableItem`):** добавлен нативный рендеринг таблиц (`AddTable`) с выравниванием столбцов (`taLeftJustify`, `taCenter`, `taRightJustify`), стилизацией фрагментов внутри ячеек, автоматическим сжатием столбцов с переносом слов, выделением/копированием в буфер обмена и экспортом в HTML `<TABLE>`.
* **Поддержка Unicode и 64-бит:** удалены устаревшие 1000-байтные ANSI-буферы на стеке, 16-битные костыли координат Win9x и deprecated API. Компилируется без единой ошибки, предупреждения или подсказки (**0 errors, 0 warnings, 0 hints**) от **Delphi 7** до **Delphi 13 (Win32 и Win64)** с использованием [sgmVersions](https://github.com/bitmakerneo/sgmVersions).
* **Векторный предпросмотр печати:** добавлен метод `TRVPrint.MakeMetafilePreview` для чёткого масштабирования страниц при любом зуме.
* **Экспорт в UTF-8:** исправлено экранирование HTML-сущностей и добавлена поддержка кодировки UTF-8 в `SaveHTML` и `SaveText`.
* **Покрытие модульными тестами:** проект включает набор тестов DUnit (`test/RichViewTests.dpr`) из **20 тестов**, проверяющих стили, перенос слов, таблицы, пагинацию, выделение, буфер обмена и экспорт в HTML/текст.

## Связанные проекты

* **[TMarkdownView](https://github.com/bitmakerneo/TMarkdownView)** - нативный VCL-компонент для рендеринга Markdown, построенный на базе `TRichView`.
* **[MarkdownView TC Plugin](https://github.com/bitmakerneo/MarkdownViewTCPlugin)** - быстрый нативный LS-плагин (`wlx` / `wlx64`) для **Total Commander** (`F3` / `Ctrl+Q`).
* **[sgmVersions](https://github.com/bitmakerneo/sgmVersions)** - подключаемый файл директив условной компиляции для определения версий Delphi (`Delphi 2` - `Delphi 13`).

## Структура репозитория
```text
├── bin/          # Скомпилированные исполняемые файлы и пакеты (Win32 / x64)
├── dcu/          # Скомпилированные модули (.dcu)
├── demo/         # Демо-приложение с динамическим созданием компонентов (без установки в IDE)
├── docs/         # Скриншоты и материалы документации
├── pkg/          # Пакеты IDE (RichView_D7.dpk, RichView_D13.dpk) и регистрация компонентов
├── res/          # Иконки для палитры компонентов (.res) и утилита их генерации
├── src/          # Исходный код ядра (RichViewCore.pas)
├── test/         # Набор модульных тестов DUnit (RichViewTests.dpr)
├── LICENSE       # Лицензия MIT
├── README.md     # Документация на английском языке
└── README.ru.md  # Документация на русском языке
```

## Быстрый старт

### 1. Динамическое использование (без установки в IDE)
Вы можете создавать `TRichView`, `TRVStyle` и `TRVPrint` прямо в коде, добавив каталог `src/` и [sgmVersions](https://github.com/bitmakerneo/sgmVersions) в путь поиска проекта (см. `demo/RichViewDemo.dpr`):

```pascal
uses
  RichViewCore;

var
  RVStyle: TRVStyle;
  RichView: TRichView;
  Table: TRVTableItem;
  Row: TRVTableRow;
begin
  RVStyle := TRVStyle.Create(Self);
  RichView := TRichView.Create(Self);
  RichView.Parent := Self;
  RichView.Align := alClient;
  RichView.Style := RVStyle;

  RichView.AddCenterLine('Привет, TRichView!', rvsHeading);
  RichView.AddFromNewLine('Обычный текст и ', rvsNormal);
  RichView.Add('кликабельная ссылка', rvsJump1);

  Table := RichView.AddTable;
  Row := Table.AddRow;
  Row.AddCell(taLeftJustify, True).AddText('Колонка 1', rvsSubheading);
  Row.AddCell(taRightJustify, True).AddText('Колонка 2', rvsSubheading);

  RichView.Format;
end;
```

### 2. Установка в Delphi IDE
1. Убедитесь, что путь к [sgmVersions](https://github.com/bitmakerneo/sgmVersions) добавлен в **Search Path** вашей IDE.
2. Откройте пакет, соответствующий вашей версии Delphi, из папки `pkg/`:
   * **Delphi 7:** `pkg/RichView_D7.dpk`
   * **Delphi 13:** `pkg/RichView_D13.dpk`
3. Нажмите **Compile**, затем **Install**.
4. Компоненты `TRichView`, `TRVStyle` и `TRVPrint` появятся на вкладке **RichView** в палитре компонентов.

## Запуск модульных тестов
Откройте `test/RichViewTests.dpr` в Delphi 7 или Delphi 13 (Win32 / Win64), выполните сборку и запустите скомпилированный `RichViewTests.exe` из папки `bin/` (Win32) или `bin/x64/` (Win64). Все **20 тестов** проверяют работу со стилями, вёрстку и перенос слов, таблицы, разбивку на страницы, выделение текста и экспорт в HTML/текст.

## Авторы и лицензия
* **Оригинальная архитектура и базовый код TRichView 0.5.x:** Copyright © 1997-2001 Сергей Ткаченко ([TRichView](http://trichview.com)).
* **Модернизация, рефакторинг и расширения:** Copyright © Максим Груша / StudioGM Software ([studiogm.us](https://studiogm.us)), распространяется под лицензией MIT (см. `LICENSE`).