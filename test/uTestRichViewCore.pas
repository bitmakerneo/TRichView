unit uTestRichViewCore;

interface

uses
  Windows, SysUtils, Classes, Contnrs, Graphics, Controls, Forms, Clipbrd, ImgList,
  TestFramework, RichViewCore;

type
  { Детерминированный рендер-таргет для точных модульных тестов вёрстки }
  TMockRenderTarget = class(TRVRenderTarget)
  private
    fCharWidth: Integer;
    fLineHeight: Integer;
    fDrawnTexts: TStringList;
    fDrawnLinesCount: Integer;
    fDrawnGraphicsCount: Integer;
  public
    constructor Create(aCharWidth: Integer = 8; aLineHeight: Integer = 16);
    destructor Destroy; override;

    function ScaleX(const aScreenPixels: Integer): Integer; override;
    function ScaleY(const aScreenPixels: Integer): Integer; override;
    procedure SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TRVColor = rvclNone); override;
    procedure GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer); override;
    procedure MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer); override;
    function GetTextWidth(const aText: string): Integer; override;
    procedure DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TRVColor; const aTransparent: Boolean); override;
    procedure GetObjectSize(const aStyleNo: Integer; const aObj: TPersistent; const aImgNo: Integer; var aWidth, aHeight: Integer); override;
    procedure DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aGraphic: TPersistent); override;
    procedure DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TPersistent; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TRVColor); override;
    procedure DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TRVColor); override;
    procedure FillRect(const aRect: TRect; const aColor: TRVColor); override;

    property DrawnTexts: TStringList read fDrawnTexts;
    property DrawnLinesCount: Integer read fDrawnLinesCount;
    property DrawnGraphicsCount: Integer read fDrawnGraphicsCount;
  end;

  TTestRVStyle = class(TTestCase)
  private
    fStyle: TRVStyle;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestDefaultStyles;
    procedure TestAddAndDeleteCustomStyle;
    procedure TestCannotDeleteDefaultStyles;
    procedure TestSaveAndLoadINI;
  end;

  TTestRVLayoutEngine = class(TTestCase)
  private
    fStyle: TRVStyle;
    fEngine: TRVLayoutEngine;
    fTarget: TMockRenderTarget;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestWordWrapBasic;
    procedure TestLongWordForcedWrap;
    procedure TestInlineContinuation;
    procedure TestCenterAlignment;
    procedure TestJumpsAndCheckPoints;
    procedure TestDisplayOptionsFiltering;
    procedure TestPagination;
    procedure TestRenderOutput;
    procedure TestTableLayoutAndRender;
  end;

  TTestTRichView = class(TTestCase)
  private
    fForm: TForm;
    fStyle: TRVStyle;
    fRichView: TRichView;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestAddTextMultiLine;
    procedure TestAppendFromAndClear;
    procedure TestDeleteLinesAndSection;
    procedure TestSelectionAndClipboard;
    procedure TestSaveTextExport;
    procedure TestSaveHTMLExport;
    procedure TestTableSelectionAppendAndHTML;
  end;

implementation

uses
  RichViewCoreEngine;

{ TMockRenderTarget }

constructor TMockRenderTarget.Create(aCharWidth, aLineHeight: Integer);
begin
  inherited Create;
  fCharWidth := aCharWidth;
  fLineHeight := aLineHeight;
  fDrawnTexts := TStringList.Create;
end;

destructor TMockRenderTarget.Destroy;
begin
  fDrawnTexts.Free;
  inherited Destroy;
end;

function TMockRenderTarget.ScaleX(const aScreenPixels: Integer): Integer;
begin
  Result := aScreenPixels;
end;

function TMockRenderTarget.ScaleY(const aScreenPixels: Integer): Integer;
begin
  Result := aScreenPixels;
end;

procedure TMockRenderTarget.SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TRVColor);
begin
  // В mock-таргете метрики фиксированы
end;

procedure TMockRenderTarget.GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer);
begin
  aAscent := fLineHeight - 4;
  aDescent := 4;
  aExternalLeading := 0;
end;

procedure TMockRenderTarget.MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer);
begin
  if (aText = '') or (aMaxWidth <= 0) then
  begin
    aFitCount := 0;
    aTextWidth := 0;
    aTextHeight := fLineHeight;
    Exit;
  end;
  aFitCount := aMaxWidth div fCharWidth;
  if aFitCount > Length(aText) then
    aFitCount := Length(aText);
  aTextWidth := aFitCount * fCharWidth;
  aTextHeight := fLineHeight;
end;

function TMockRenderTarget.GetTextWidth(const aText: string): Integer;
begin
  Result := Length(aText) * fCharWidth;
end;

procedure TMockRenderTarget.DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TRVColor; const aTransparent: Boolean);
begin
  fDrawnTexts.Add(Format('%d,%d:%s', [aX, aY, aText]));
end;

procedure TMockRenderTarget.GetObjectSize(const aStyleNo: Integer; const aObj: TPersistent; const aImgNo: Integer; var aWidth, aHeight: Integer);
begin
  if aObj is TGraphic then
  begin
    aWidth := TGraphic(aObj).Width;
    aHeight := TGraphic(aObj).Height;
  end
  else if aObj is TControl then
  begin
    aWidth := TControl(aObj).Width;
    aHeight := TControl(aObj).Height;
  end
  else
  begin
    aWidth := 16;
    aHeight := 16;
  end;
end;

procedure TMockRenderTarget.DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aGraphic: TPersistent);
begin
  Inc(fDrawnGraphicsCount);
end;

procedure TMockRenderTarget.DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TPersistent; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TRVColor);
begin
  Inc(fDrawnGraphicsCount);
end;

procedure TMockRenderTarget.DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TRVColor);
begin
  Inc(fDrawnLinesCount);
end;

procedure TMockRenderTarget.FillRect(const aRect: TRect; const aColor: TRVColor);
begin
  // No-op
end;

{==================================================================}
{ TTestRVStyle                                                     }
{==================================================================}
procedure TTestRVStyle.SetUp;
begin
  fStyle := TRVStyle.Create(nil);
end;

procedure TTestRVStyle.TearDown;
begin
  fStyle.Free;
end;

procedure TTestRVStyle.TestDefaultStyles;
begin
  CheckEquals(LAST_DEFAULT_STYLE_NO + 1, fStyle.TextStyles.Count, 'Default styles count');
  CheckEquals(crHandPoint, fStyle.JumpCursor, 'Default jump cursor');
  CheckTrue(fStyle.TextStyles[rvsHeading].Bold, 'Heading must be bold');
  CheckTrue(fStyle.TextStyles[rvsJump1].Underline, 'Jump1 must be underlined');
end;

procedure TTestRVStyle.TestAddAndDeleteCustomStyle;
var
  Idx: Integer;
begin
  Idx := fStyle.AddTextStyle;
  CheckEquals(LAST_DEFAULT_STYLE_NO + 2, fStyle.TextStyles.Count);
  fStyle.TextStyles[Idx].FontName := 'Consolas';
  fStyle.TextStyles[Idx].Size := 12;
  CheckEquals('Consolas', fStyle.TextStyles[Idx].FontName);

  fStyle.DeleteTextStyle(Idx);
  CheckEquals(LAST_DEFAULT_STYLE_NO + 1, fStyle.TextStyles.Count);
end;

procedure TTestRVStyle.TestCannotDeleteDefaultStyles;
begin
  fStyle.DeleteTextStyle(0);
  fStyle.DeleteTextStyle(LAST_DEFAULT_STYLE_NO);
  CheckEquals(LAST_DEFAULT_STYLE_NO + 1, fStyle.TextStyles.Count, 'Default styles must not be deleted');
end;

procedure TTestRVStyle.TestSaveAndLoadINI;
var
  IniPath: string;
  LoadedStyle: TRVStyle;
  Idx: Integer;
begin
  IniPath := ExtractFilePath(ParamStr(0)) + 'test_rvstyle.ini';
  if FileExists(IniPath) then
    DeleteFile(IniPath);

  LoadedStyle := TRVStyle.Create(nil);
  try
    fStyle.Color := clCream;
    fStyle.HoverColor := clRed;
    Idx := fStyle.AddTextStyle;
    fStyle.TextStyles[Idx].FontName := 'Courier New';
    fStyle.TextStyles[Idx].Size := 14;
    fStyle.TextStyles[Idx].Bold := True;
    fStyle.TextStyles[Idx].Italic := True;

    fStyle.SaveINI(IniPath, 'Styles');
    CheckTrue(FileExists(IniPath), 'INI file should be created');

    LoadedStyle.LoadINI(IniPath, 'Styles');
    CheckEquals(clCream, LoadedStyle.Color);
    CheckEquals(clRed, LoadedStyle.HoverColor);
    CheckEquals(fStyle.TextStyles.Count, LoadedStyle.TextStyles.Count);
    CheckEquals('Courier New', LoadedStyle.TextStyles[Idx].FontName);
    CheckEquals(14, LoadedStyle.TextStyles[Idx].Size);
    CheckTrue(LoadedStyle.TextStyles[Idx].Bold and LoadedStyle.TextStyles[Idx].Italic);
  finally
    LoadedStyle.Free;
    if FileExists(IniPath) then
      DeleteFile(IniPath);
  end;
end;

{ TTestRVLayoutEngine }

procedure TTestRVLayoutEngine.SetUp;
begin
  fStyle := TRVStyle.Create(nil);
  fEngine := TRVLayoutEngine.Create(True);
  fEngine.Style := fStyle;
  fEngine.LeftMargin := 0;
  fEngine.RightMargin := 0;
  fTarget := TMockRenderTarget.Create(8, 16); // 1 символ = 8x16 px
end;

procedure TTestRVLayoutEngine.TearDown;
begin
  fTarget.Free;
  fEngine.Free;
  fStyle.Free;
end;

procedure TTestRVLayoutEngine.TestWordWrapBasic;
var
  Item: TRVItem;
  Baseline: Integer;
begin
  // "Hello world test" = 16 символов = 128 px.
  // При ширине области 96 px (12 символов) должно разбиться на 2 строки:
  // "Hello world" (12 символов) и "test" (4 символа)
  Item := TRVItem.Create;
  Item.Text := 'Hello world test';
  Item.StyleNo := rvsNormal;
  fEngine.ItemList.Add(Item);

  Baseline := 0;
  fEngine.Format(fTarget, 96, 0, Baseline);

  CheckEquals(2, fEngine.DrawItemCount, 'Should wrap into 2 draw items');
  CheckEquals('Hello world', Copy(Item.Text, fEngine.DrawItems[0].Offs, fEngine.DrawItems[0].Len));
  CheckEquals('test', Copy(Item.Text, fEngine.DrawItems[1].Offs, fEngine.DrawItems[1].Len));
  CheckTrue(fEngine.DrawItems[0].FromNewLine);
  CheckTrue(fEngine.DrawItems[1].FromNewLine);
end;

procedure TTestRVLayoutEngine.TestLongWordForcedWrap;
var
  Item: TRVItem;
  Baseline: Integer;
begin
  // Слово из 10 символов (80 px) при ширине области 40 px (5 символов) -> 2 куска по 5 символов
  Item := TRVItem.Create;
  Item.Text := 'ABCDEFGHIJ';
  Item.StyleNo := rvsNormal;
  fEngine.ItemList.Add(Item);

  Baseline := 0;
  fEngine.Format(fTarget, 40, 0, Baseline);

  CheckEquals(2, fEngine.DrawItemCount);
  CheckEquals('ABCDE', Copy(Item.Text, fEngine.DrawItems[0].Offs, fEngine.DrawItems[0].Len));
  CheckEquals('FGHIJ', Copy(Item.Text, fEngine.DrawItems[1].Offs, fEngine.DrawItems[1].Len));
end;

procedure TTestRVLayoutEngine.TestInlineContinuation;
var
  Item1, Item2: TRVItem;
  Baseline: Integer;
begin
  // Два элемента в одной строке ("Hello " = 48 px, "World" = 40 px -> всего 88 px при ширине 200 px)
  Item1 := TRVItem.Create;
  Item1.Text := 'Hello ';
  Item1.StyleNo := rvsNormal;
  Item1.SameAsPrev := False;
  fEngine.ItemList.Add(Item1);

  Item2 := TRVItem.Create;
  Item2.Text := 'World';
  Item2.StyleNo := rvsKeyword;
  Item2.SameAsPrev := True;
  fEngine.ItemList.Add(Item2);

  Baseline := 0;
  fEngine.Format(fTarget, 200, 0, Baseline);

  CheckEquals(2, fEngine.DrawItemCount);
  CheckEquals(0, fEngine.DrawItems[0].Left);
  CheckEquals(48, fEngine.DrawItems[1].Left, 'Second inline item must start right after first');
  CheckEquals(fEngine.DrawItems[0].Top, fEngine.DrawItems[1].Top, 'Both items must share baseline');
  CheckFalse(fEngine.DrawItems[1].FromNewLine);
end;

procedure TTestRVLayoutEngine.TestCenterAlignment;
var
  Item: TRVItem;
  Baseline: Integer;
begin
  // "Test" = 4 символа = 32 px. При ширине 132 px отступ слева должен быть (132 - 32) / 2 = 50 px
  Item := TRVItem.Create;
  Item.Text := 'Test';
  Item.StyleNo := rvsHeading;
  Item.Center := True;
  fEngine.ItemList.Add(Item);

  Baseline := 0;
  fEngine.Format(fTarget, 132, 0, Baseline);

  CheckEquals(1, fEngine.DrawItemCount);
  CheckEquals(50, fEngine.DrawItems[0].Left, 'Centered item Left coordinate');
end;

procedure TTestRVLayoutEngine.TestJumpsAndCheckPoints;
var
  CpItem, JumpItem: TRVItem;
  Baseline: Integer;
begin
  CpItem := TRVItem.Create;
  CpItem.Text := 'sec1';
  CpItem.StyleNo := rvsCheckPoint;
  fEngine.ItemList.Add(CpItem);

  JumpItem := TRVItem.Create;
  JumpItem.Text := 'ClickMe';
  JumpItem.StyleNo := rvsJump1;
  fEngine.ItemList.Add(JumpItem);

  Baseline := 0;
  fEngine.Format(fTarget, 200, 0, Baseline);

  CheckEquals(1, fEngine.CheckPointCount);
  CheckEquals('sec1', fEngine.CheckPoints[0].Name);
  CheckEquals(1, fEngine.JumpCount);
  CheckEquals(0, fEngine.Jumps[0].ID);
  CheckEquals(56, fEngine.Jumps[0].Bounds.Right - fEngine.Jumps[0].Bounds.Left);
end;

procedure TTestRVLayoutEngine.TestDisplayOptionsFiltering;
var
  Bmp: TBitmap;
  PicItem, TextItem: TRVItem;
  Baseline: Integer;
begin
  Bmp := TBitmap.Create;
  Bmp.Width := 50;
  Bmp.Height := 30;

  PicItem := TRVItem.Create;
  PicItem.StyleNo := rvsPicture;
  PicItem.Obj := Bmp;
  PicItem.OwnsObj := True;
  fEngine.ItemList.Add(PicItem);

  TextItem := TRVItem.Create;
  TextItem.Text := 'Visible';
  TextItem.StyleNo := rvsNormal;
  fEngine.ItemList.Add(TextItem);

  // Отключаем отображение картинок
  fEngine.DisplayOptions := [];
  Baseline := 0;
  fEngine.Format(fTarget, 200, 0, Baseline);

  CheckEquals(1, fEngine.DrawItemCount, 'Picture must be skipped when rvdoImages is excluded');
  CheckEquals(1, fEngine.DrawItems[0].ItemNo);
end;

procedure TTestRVLayoutEngine.TestPagination;
var
  i, Baseline: Integer;
  Item: TRVItem;
  Pages: TObjectList;
begin
  // Добавляем 10 строк высотой 16 px каждая (итого ~160 px)
  for i := 1 to 10 do
  begin
    Item := TRVItem.Create;
    Item.Text := 'Line ' + IntToStr(i);
    Item.StyleNo := rvsNormal;
    fEngine.ItemList.Add(Item);
  end;

  Baseline := 0;
  fEngine.Format(fTarget, 200, 0, Baseline);

  Pages := TObjectList.Create(True);
  try
    // Высота страницы 50 px -> помещается по 3 строки (3 * 16 = 48 <= 50), итого 4 страницы (3+3+3+1)
    fEngine.Paginate(50, Pages);
    CheckEquals(4, Pages.Count, '10 lines of 16px in 50px page should produce 4 pages');
    CheckEquals(0, TRVPageInfo(Pages[0]).StartDrawItem);
    CheckEquals(2, TRVPageInfo(Pages[0]).EndDrawItem);
    CheckEquals(9, TRVPageInfo(Pages[3]).StartDrawItem);
    CheckEquals(9, TRVPageInfo(Pages[3]).EndDrawItem);
  finally
    Pages.Free;
  end;
end;

procedure TTestRVLayoutEngine.TestRenderOutput;
var
  Item: TRVItem;
  Baseline: Integer;
  State: TRVRenderState;
begin
  Item := TRVItem.Create;
  Item.Text := 'Hello';
  Item.StyleNo := rvsNormal;
  fEngine.ItemList.Add(Item);

  Baseline := 0;
  fEngine.Format(fTarget, 200, 0, Baseline);

  FillChar(State, SizeOf(State), 0);
  State.SelStartDrawItem := -1;
  State.SelEndDrawItem := -1;
  State.HoverJumpID := -1;

  fEngine.Render(fTarget, Rect(0, 0, 200, 100), 0, 0, State);
  CheckEquals(1, fTarget.DrawnTexts.Count);
  CheckEquals('0,0:Hello', fTarget.DrawnTexts[0]);
end;

procedure TTestRVLayoutEngine.TestTableLayoutAndRender;
var
  lItem: TRVItem;
  lTable: TRVTableItem;
  lRow: TRVTableRow;
  lBaseline: Integer;
  lState: TRVRenderState;
begin
  lTable := TRVTableItem.Create;
  lTable.CellPaddingH := 4;
  lTable.CellPaddingV := 2;

  // Заголовок: "Col1" (32 + 8 = 40 px) и "Header 2" (64 + 8 = 72 px)
  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify, True).AddText('Col1', rvsSubheading);
  lRow.AddCell(taRightJustify, True).AddText('Header 2', rvsSubheading);

  // Строка данных: "A" и "Long text wrap" (14 * 8 + 8 = 120 px)
  lRow := lTable.AddRow;
  lRow.AddCell(taCenter, False).AddText('A', rvsNormal);
  lRow.AddCell(taLeftJustify, False).AddText('Long text wrap', rvsNormal);

  lItem := TRVItem.Create;
  lItem.StyleNo := rvsTable;
  lItem.Obj := lTable;
  lItem.OwnsObj := True;
  fEngine.ItemList.Add(lItem);

  // 1. Форматирование при достаточной ширине (300 px) -> ничего не сжимается
  lBaseline := 0;
  fEngine.Format(fTarget, 300, 0, lBaseline);

  CheckEquals(1, fEngine.DrawItemCount, 'lTable must produce 1 draw lItem');
  CheckEquals(2, lTable.ColCount);
  CheckEquals(2, lTable.RowCount);
  CheckEquals(40, lTable.ColumnWidth[0], 'Col 0 width = 4*8 + 4*2');
  CheckEquals(120, lTable.ColumnWidth[1], 'Col 1 width = 14*8 + 4*2');
  CheckEquals(160, lTable.TotalWidth);
  // Каждая строка высотой 1 * 16 + 2*2 = 20 px -> итого 40 px
  CheckEquals(20, lTable[0].Height);
  CheckEquals(20, lTable[1].Height);
  CheckEquals(40, lTable.TotalHeight);

  // Проверяем отрисовку на MockRenderTarget (4 ячейки + линии сетки)
  FillChar(lState, SizeOf(lState), 0);
  lState.SelStartDrawItem := -1;
  lState.SelEndDrawItem := -1;
  lState.HoverJumpID := -1;
  fEngine.Render(fTarget, Rect(0, 0, 300, 200), 0, 0, lState);

  CheckEquals(4, fTarget.DrawnTexts.Count, 'All 4 cells must be drawn');
  CheckTrue(fTarget.DrawnLinesCount >= 10, 'lTable grid lines must be drawn');

  // 2. Форматирование при узкой ширине (110 px) -> второй столбец ужимается и переносит строки
  lBaseline := 0;
  fEngine.Format(fTarget, 110, 0, lBaseline);
  CheckTrue(lTable.TotalWidth <= 110, 'lTable must shrink to fit narrow AreaWidth');
  CheckTrue(lTable[1].Height > 20, 'Wrapped cell must increase lRow height');
end;

{ TTestTRichView }

procedure TTestTRichView.SetUp;
begin
  fForm := TForm.Create(nil{aOwner});
  fForm.Width := 400;
  fForm.Height := 300;
  fStyle := TRVStyle.Create(fForm);
  fRichView := TRichView.Create(fForm);
  fRichView.Parent := fForm;
  fRichView.Width := 360;
  fRichView.Height := 240;
  fRichView.Style := fStyle;
end;

procedure TTestTRichView.TearDown;
begin
  fForm.Free;
end;

procedure TTestTRichView.TestAddTextMultiLine;
begin
  fRichView.AddTextFromNewLine('Line 1'#13#10'Line 2'#10'Line 3', rvsNormal);
  CheckEquals(3, fRichView.LineCount, '3 lines must be created from CRLF/LF text');
  CheckEquals('Line 1', fRichView.Engine.Items[0].Text);
  CheckEquals('Line 2', fRichView.Engine.Items[1].Text);
  CheckEquals('Line 3', fRichView.Engine.Items[2].Text);
end;

procedure TTestTRichView.TestAppendFromAndClear;
var
  SrcRV: TRichView;
begin
  SrcRV := TRichView.Create(fForm);
  SrcRV.Parent := fForm;
  SrcRV.Style := fStyle;
  SrcRV.AddFromNewLine('First', rvsNormal);
  SrcRV.Add(' second', rvsKeyword);
  SrcRV.AddBreak;

  fRichView.AppendFrom(SrcRV);
  CheckEquals(3, fRichView.LineCount);
  CheckEquals('First', fRichView.Engine.Items[0].Text);
  CheckTrue(fRichView.Engine.Items[1].SameAsPrev);
  CheckEquals(rvsBreak, fRichView.Engine.Items[2].StyleNo);

  fRichView.Clear;
  CheckEquals(0, fRichView.LineCount);
end;

procedure TTestTRichView.TestDeleteLinesAndSection;
begin
  fRichView.AddFromNewLine('Header', rvsHeading);
  fRichView.AddNamedCheckPoint('part1');
  fRichView.AddFromNewLine('Part 1 text', rvsNormal);
  fRichView.AddNamedCheckPoint('part2');
  fRichView.AddFromNewLine('Part 2 text', rvsNormal);
  fRichView.Format;

  fRichView.DeleteSection('part1');
  fRichView.Format;

  CheckEquals(3, fRichView.LineCount, 'Checkpoint part1 and its line must be deleted');
  CheckEquals('Header', fRichView.Engine.Items[0].Text);
  CheckEquals('part2', fRichView.Engine.Items[1].Text);
  CheckEquals('Part 2 text', fRichView.Engine.Items[2].Text);
end;

procedure TTestTRichView.TestSelectionAndClipboard;
begin
  fRichView.AddFromNewLine('Alpha', rvsNormal);
  fRichView.AddFromNewLine('Beta', rvsNormal);
  fRichView.Format;

  CheckFalse(fRichView.SelectionExists);
  fRichView.SelectAll;
  CheckTrue(fRichView.SelectionExists);
  CheckEquals('Alpha'#13#10'Beta', fRichView.GetSelText);

  fRichView.CopyText;
  CheckEquals('Alpha'#13#10'Beta', Clipboard.AsText);

  fRichView.Deselect;
  CheckFalse(fRichView.SelectionExists);
  CheckEquals('', fRichView.GetSelText);
end;

procedure TTestTRichView.TestSaveTextExport;
var
  lTxtPath: string;
  lStrings: TStringList;
begin
  lTxtPath := ExtractFilePath(ParamStr(0)) + 'test_export.txt';
  if FileExists(lTxtPath) then
    DeleteFile(lTxtPath);

  lStrings := TStringList.Create;
  try
    fRichView.AddFromNewLine('Title', rvsHeading);
    fRichView.AddBreak;
    fRichView.AddFromNewLine('Body text', rvsNormal);

    CheckTrue(fRichView.SaveText(lTxtPath, 10));
    CheckTrue(FileExists(lTxtPath));

    lStrings.LoadFromFile(lTxtPath);
    CheckEquals(3, lStrings.Count);
    CheckEquals('Title', lStrings[0]);
    CheckEquals('----------', lStrings[1]);
    CheckEquals('Body text', lStrings[2]);
  finally
    lStrings.Free;
    if FileExists(lTxtPath) then
      DeleteFile(lTxtPath);
  end;
end;

procedure TTestTRichView.TestSaveHTMLExport;
var
  lStrings: TStringList;
  lHtmlPath, HtmlContent: string;
begin
  lHtmlPath := ExtractFilePath(ParamStr(0)) + 'test_export.html';
  if FileExists(lHtmlPath) then
    DeleteFile(lHtmlPath);

  lStrings := TStringList.Create;
  try
    fRichView.AddFromNewLine('A < B & C > D', rvsNormal);
    CheckTrue(fRichView.SaveHTML(lHtmlPath, 'Test <Title>', 'img_', [rvsoOverrideImages]));
    CheckTrue(FileExists(lHtmlPath));

    lStrings.LoadFromFile(lHtmlPath);
    HtmlContent := lStrings.Text;
    //CheckTrue(Pos('<META charset="utf-8">', HtmlContent) > 0, 'Must include UTF-8 meta tag');
    CheckTrue(Pos('<HTML><HEAD><TITLE>', HtmlContent) > 0, 'Must include HTML header');
    CheckTrue(Pos('Test &lt;Title&gt;', HtmlContent) > 0, 'Title must be HTML-escaped');
    CheckTrue(Pos('A &lt; B &amp; C &gt; D', HtmlContent) > 0, 'Body text must be HTML-escaped');
  finally
    lStrings.Free;
    if FileExists(lHtmlPath) then
      DeleteFile(lHtmlPath);
  end;
end;

procedure TTestTRichView.TestTableSelectionAppendAndHTML;
var
  lTable: TRVTableItem;
  lRow: TRVTableRow;
  CopyRV: TRichView;
  SelText, lHtmlPath, HtmlContent: string;
  lStrings: TStringList;
begin
  fRichView.AddFromNewLine('Intro', rvsNormal);

  lTable := fRichView.AddTable;
  lRow := lTable.AddRow;
  lRow.AddCell(taCenter, True).AddText('Name', rvsSubheading);
  lRow.AddCell(taRightJustify, True).AddText('Val', rvsSubheading);

  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify, False).AddText('Alpha', rvsNormal);
  lRow.AddCell(taRightJustify, False).AddText('100', rvsNormal);

  fRichView.Format;

  // 1. Проверка выделения и копирования в текст (разделители #9 и #13#10)
  fRichView.SelectAll;
  CheckTrue(fRichView.SelectionExists);
  SelText := fRichView.GetSelText;
  CheckEquals('Intro'#13#10'Name'#9'Val'#13#10'Alpha'#9'100', SelText);

  // 2. Проверка глубокого копирования таблицы через AppendFrom
  CopyRV := TRichView.Create(fForm);
  CopyRV.Parent := fForm;
  CopyRV.Style := fStyle;
  CopyRV.AppendFrom(fRichView);
  CheckEquals(2, CopyRV.LineCount);
  CheckEquals(rvsTable, CopyRV.Engine.Items[1].StyleNo);
  CheckTrue(CopyRV.Engine.Items[1].Obj <> lTable, 'AppendFrom must clone TRVTableItem instance');
  CheckEquals(2, TRVTableItem(CopyRV.Engine.Items[1].Obj).RowCount);

  // 3. Проверка экспорта таблицы в HTML
  lHtmlPath := ExtractFilePath(ParamStr(0)) + 'test_table_export.html';
  if FileExists(lHtmlPath) then
    DeleteFile(lHtmlPath);

  lStrings := TStringList.Create;
  try
    CheckTrue(fRichView.SaveHTML(lHtmlPath, 'Table Test', 'img_', [rvsoOverrideImages]));
    lStrings.LoadFromFile(lHtmlPath);
    HtmlContent := lStrings.Text;
    CheckTrue(Pos('<TABLE', HtmlContent) > 0, 'HTML must contain TABLE tag');
    CheckTrue(Pos('<TH align="center">Name</TH>', HtmlContent) > 0, 'Header cell with center alignment');
    CheckTrue(Pos('<TD align="right">100</TD>', HtmlContent) > 0, 'Data cell with right alignment');
  finally
    lStrings.Free;
    if FileExists(lHtmlPath) then
      DeleteFile(lHtmlPath);
  end;
end;

initialization
  RegisterTests('TRichView', [
    TTestRVStyle.Suite,
    TTestRVLayoutEngine.Suite,
    TTestTRichView.Suite
  ]);

end.
