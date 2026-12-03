# TRichView Modernized Core (Delphi 7 - Delphi 13, x86 / x64)

[English](README.md) | [Русский](README.ru.md)

A modernized, single-unit, open-source refactoring of the classic freeware **TRichView 0.5.x** VCL component originally created by **Sergey Tkachenko** (1997-2001).

This project serves as a clean, lightweight, dependency-free foundation for rich text rendering, printing, and extensions (such as [TMarkdownView](https://github.com/bitmakerneo/TMarkdownView) and future FireMonkey targets).

![TRichView Demo](docs/preview.jpg)

## Key Improvements over Original 0.5.x
* **Single-Unit Architecture (`src/RichViewCore.pas`):** Consolidated `RichView.pas`, `RVStyle.pas`, `RVScroll.pas`, `PtblRV.pas`, and `RV_Save.inc` into one clean runtime unit.
* **Unified Rendering & Printing Engine (`TRVLayoutEngine` + `TRVRenderTarget`):** Eliminated duplicate drawing logic between screen rendering and `TRVPrint`. Both screen controls and printer/metafile previews use the exact same layout and rendering pipeline.
* **Built-in Table Support (`TRVTableItem`):** Added native table rendering (`AddTable`) with column alignment (`taLeftJustify`, `taCenter`, `taRightJustify`), multi-span cell styling, automatic column shrinking with word-wrap, selection/clipboard export, and HTML `<TABLE>` generation.
* **Unicode & 64-bit Ready:** Removed legacy ANSI 1000-byte stack buffers, Win9x 16-bit coordinate hacks, and deprecated APIs. Compiles cleanly with **0 errors, 0 warnings, and 0 hints** from **Delphi 7** up to **Delphi 13 (Win32 & Win64)** using [sgmVersions](https://github.com/bitmakerneo/sgmVersions).
* **Vector Print Preview:** Added `TRVPrint.MakeMetafilePreview` for crisp, scalable vector page previews at any zoom level.
* **UTF-8 Export:** Fixed HTML entity escaping and added UTF-8 encoding support in `SaveHTML` and `SaveText`.
* **Unit Tested:** Covered by a DUnit test suite (`test/RichViewTests.dpr`) with **20 test cases** verifying styles, word wrapping, tables, pagination, selection, clipboard, and HTML/Text export.

## Related Projects

* **[TMarkdownView](https://github.com/bitmakerneo/TMarkdownView)** - Native VCL Markdown viewer component built on top of `TRichView`.
* **[MarkdownView TC Plugin](https://github.com/bitmakerneo/MarkdownViewTCPlugin)** - Fast native Lister plugin (`wlx` / `wlx64`) for **Total Commander** (`F3` / `Ctrl+Q`).
* **[sgmVersions](https://github.com/bitmakerneo/sgmVersions)** - Cross-version compiler directives include file (`Delphi 2` - `Delphi 13`).

## Repository Structure
```text
├── bin/          # Compiled executables and packages (Win32 / x64)
├── dcu/          # Compiled unit files
├── demo/         # Dynamic runtime demo application (no IDE installation required)
├── docs/         # Documentation assets and screenshots
├── pkg/          # IDE packages (RichView_D7.dpk, RichView_D13.dpk) and component registration
├── res/          # Component palette icons (.res) and icon generator utility
├── src/          # Core runtime source code (RichViewCore.pas)
├── test/         # DUnit test suite (RichViewTests.dpr)
├── LICENSE       # MIT License
├── README.md     # English documentation
└── README.ru.md  # Russian documentation
```

## Quick Start

### 1. Dynamic Usage (Without Installing into IDE)
You can use `TRichView`, `TRVStyle`, and `TRVPrint` directly in code by adding `src/` and [sgmVersions](https://github.com/bitmakerneo/sgmVersions) to your project search path (see `demo/RichViewDemo.dpr`):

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

  RichView.AddCenterLine('Hello, TRichView!', rvsHeading);
  RichView.AddFromNewLine('Normal text and ', rvsNormal);
  RichView.Add('clickable link', rvsJump1);

  Table := RichView.AddTable;
  Row := Table.AddRow;
  Row.AddCell(taLeftJustify, True).AddText('Column 1', rvsSubheading);
  Row.AddCell(taRightJustify, True).AddText('Column 2', rvsSubheading);

  RichView.Format;
end;
```

### 2. Installing into Delphi IDE
1. Ensure [sgmVersions](https://github.com/bitmakerneo/sgmVersions) is available in your Delphi Search Path.
2. Open the package matching your Delphi version from the `pkg/` folder:
   * **Delphi 7:** `pkg/RichView_D7.dpk`
   * **Delphi 13:** `pkg/RichView_D13.dpk`
3. Click **Compile**, then **Install**.
4. The components `TRichView`, `TRVStyle`, and `TRVPrint` will appear on the **RichView** tab of the Component Palette.

## Running Unit Tests
Open `test/RichViewTests.dpr` in Delphi 7 or Delphi 13 (Win32 / Win64), build, and run the compiled `RichViewTests.exe` from `bin/` (Win32) or `bin/x64/` (Win64). All **20 test cases** cover styling, layout engine word-wrapping, tables, pagination, text selection, and HTML/Text export.

## Credits & License
* **Original TRichView 0.5.x Freeware Concept & Base Code:** Copyright © 1997-2001 Sergey Tkachenko ([TRichView](http://trichview.com)).
* **Modernization, Refactoring & Extensions:** Copyright © Maksim Grusha / StudioGM Software ([studiogm.us](https://studiogm.us)), licensed under the MIT License (see `LICENSE`).