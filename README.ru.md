# TRichView Modernized Core (Delphi 7 - Delphi 13, VCL & FireMonkey)

[English](README.md) | [Русский](README.ru.md)

Модернизированный кроссплатформенный рефакторинг классического бесплатного компонента **TRichView 0.5.x**, изначально созданного **Сергеем Ткаченко** (1997-2001).

Проект служит чистой, лёгкой и не имеющей внешних зависимостей основой для отображения форматированного текста, таблиц, печати и дальнейших расширений (таких как [TMarkdownView](https://github.com/bitmakerneo/TMarkdownView)) под **VCL** и **FireMonkey (FMX)**.

![Демонстрация TRichView](docs/preview.jpg)

## Ключевые улучшения по сравнению с оригиналом 0.5.x
* **Общее кроссплатформенное ядро (`src/RichViewCoreEngine.pas`):** модули `RichView.pas`, `RVStyle.pas`, `RVScroll.pas`, `PtblRV.pas` и `RV_Save.inc` переработаны в единое платформенно-независимое ядро (`TRVLayoutEngine`, `TRVRenderTarget`, `TRVTableItem`, `TRVStyle`), общее для VCL (`src/RichViewCore.pas`) и FireMonkey (`src/RichViewCoreFMX.pas`).
* **Поддержка FireMonkey (`TRichViewFMX`, `TRVStyleFMX`, `TRVPrintFMX`):** полноценная реализация для FMX на базе `TTextLayout`, `TScrollBox`, `IFMXClipboardService`, экспорта в UTF-8 HTML/текст и кроссплатформенного предпросмотра страниц A4 (`TRVPrintFMX`).
* **Единый конвейер вёрстки и печати:** устранено дублирование логики отрисовки между экраном и печатью/предпросмотром. Отображение в окне и предпросмотр страниц используют один и тот же движок.
* **Встроенная поддержка таблиц (`TRVTableItem`):** нативный рендеринг таблиц (`AddTable`) с выравниванием столбцов (`taLeftJustify`, `taCenter`, `taRightJustify`), стилизацией фрагментов внутри ячеек, автоматическим сжатием столбцов с переносом слов, выделением/копированием в буфер обмена и экспортом в HTML `<TABLE>`.
* **Поддержка Unicode и 64-бит:** удалены устаревшие 1000-байтные ANSI-буферы на стеке, 16-битные костыли координат Win9x и deprecated API. Компилируется без единой ошибки, предупреждения или подсказки (**0 errors, 0 warnings, 0 hints**) от **Delphi 7** до **Delphi 13 (Win32 и Win64)** с использованием [sgmVersions](https://github.com/bitmakerneo/sgmVersions).
* **Предпросмотр печати:** добавлены методы `TRVPrint.MakeMetafilePreview` (VCL) и `TRVPrintFMX.MakePreview` (FMX) для чёткого масштабирования страниц при любом зуме (`Fit Page`, `Page Width`, `100%`–`200%`).
* **Покрытие модульными тестами:** проект включает набор из **20 тестов DUnit** для VCL (`test/RichViewTests.dpr`) и **11 тестов DUnitX** для FMX (`tests.fmx/RichViewFMXTests.dpr`).

## Связанные проекты

* **[TMarkdownView](https://github.com/bitmakerneo/TMarkdownView)** - нативный VCL-компонент для рендеринга Markdown, построенный на базе `TRichView`.
* **[MarkdownView TC Plugin](https://github.com/bitmakerneo/MarkdownViewTCPlugin)** - быстрый нативный LS-плагин (`wlx` / `wlx64`) для **Total Commander** (`F3` / `Ctrl+Q`).
* **[sgmVersions](https://github.com/bitmakerneo/sgmVersions)** - подключаемый файл директив условной компиляции для определения версий Delphi (`Delphi 2` - `Delphi 13`).

## Структура репозитория
```text
├── bin/          # Скомпилированные исполняемые файлы и пакеты (Win32 / x64)
├── dcu/          # Скомпилированные модули (.dcu)
├── demo/         # VCL демо-приложение с динамическим созданием компонентов (без установки в IDE)
├── demo.fmx/     # FireMonkey демо-приложение с динамическим созданием компонентов
├── docs/         # Скриншоты и материалы документации
├── pkg/          # Пакеты IDE для VCL (RichView_D7.dpk, RichView_D13.dpk)
├── pkg.fmx/      # Пакет IDE для FireMonkey (RichViewFMX_D13.dpk)
├── res/          # Иконки для палитры компонентов (.res) и утилита их генерации
├── src/          # Общее ядро (RichViewCoreEngine.pas), VCL- и FMX-компоненты и модули регистрации
├── test/         # Набор модульных тестов DUnit для VCL (RichViewTests.dpr - 20 тестов)
├── tests.fmx/    # Набор модульных тестов DUnitX для FMX (RichViewFMXTests.dpr - 11 тестов)
├── LICENSE       # Лицензия MIT
├── README.md     # Документация на английском языке
└── README.ru.md  # Документация на русском языке
```

## Быстрый старт

### 1. Динамическое использование (без установки в IDE)
Добавьте каталог `src/` в путь поиска проекта (он уже содержит `sgmVersions.inc`) и подключите `RichViewCore` (для VCL) или `RichViewCoreFMX` (для FireMonkey):

```pascal
// Пример для VCL (см. также demo.fmx/uMainFMX.pas для TRichViewFMX)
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
1. Откройте пакет(ы), соответствующие вашей версии Delphi и библиотеке:
   * **VCL (Delphi 7):** `pkg/RichView_D7.dpk`
   * **VCL (Delphi 13):** `pkg/RichView_D13.dpk`
   * **FireMonkey (Delphi 13):** `pkg.fmx/RichViewFMX_D13.dpk`
2. Нажмите **Compile**, затем **Install**.
3. Компоненты `TRichView`, `TRVStyle` и `TRVPrint` появятся на вкладке **RichView**, а `TRichViewFMX`, `TRVStyleFMX` и `TRVPrintFMX` — на вкладке **RichView FMX** (оба пакета могут быть установлены в IDE одновременно).

## Запуск модульных тестов
* **VCL (DUnit):** Откройте `test/RichViewTests.dpr` в Delphi 7 или Delphi 13 (Win32 / Win64), выполните сборку и запустите `RichViewTests.exe` (**20 тестов**).
* **FireMonkey (DUnitX):** Откройте `tests.fmx/RichViewFMXTests.dpr` (или группу проектов `pgMainFMX`) в Delphi 13, выполните сборку и запустите `RichViewFMXTests.exe` (**11 тестов**).

## Авторы и лицензия
* **Оригинальная архитектура и базовый код TRichView 0.5.x:** Copyright © 1997-2001 Сергей Ткаченко ([TRichView](http://trichview.com)).
* **Модернизация, рефакторинг и расширения:** Copyright © Максим Груша / StudioGM Software ([studiogm.us](https://studiogm.us)), распространяется под лицензией MIT (см. `LICENSE`).