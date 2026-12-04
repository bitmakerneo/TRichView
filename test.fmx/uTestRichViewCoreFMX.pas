unit uTestRichViewCoreFMX;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.StdCtrls, FMX.Platform,
  DUnitX.TestFramework,
  RichViewCoreEngine, RichViewCoreFMX;

type
  [TestFixture]
  TTestFMXRenderTarget = class
  private
    fBitmap: TBitmap;
    fTarget: TRVFMXRenderTarget;
    fStyle: TRVStyle;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestColorConversionRoundTrip;
    [Test]
    procedure TestFontMetricsAndMeasureText;
    [Test]
    procedure TestObjectSizeForBitmapAndControl;
  end;

  [TestFixture]
  TTestRichViewFMX = class
  private
    fForm: TForm;
    fStyle: TRVStyleFMX;
    fRichView: TRichViewFMX;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure TestAddTextMultiLine;
    [Test]
    procedure TestAppendFromAndClear;
    [Test]
    procedure TestDeleteLinesAndSection;
    [Test]
    procedure TestSelectionAndClipboard;
    [Test]
    procedure TestSaveTextUTF8Export;
    [Test]
    procedure TestSaveHTMLUTF8Export;
    [Test]
    procedure TestTableLayoutSelectionAndHTML;
    [Test]
    procedure TestPrintFMXPaginationAndPreview;
  end;

implementation

{ TTestFMXRenderTarget }

procedure TTestFMXRenderTarget.Setup;
begin
  fBitmap := TBitmap.Create(400, 200);
  fTarget := TRVFMXRenderTarget.Create(fBitmap.Canvas);
  fStyle := TRVStyle.Create(nil);
end;

procedure TTestFMXRenderTarget.TearDown;
begin
  fStyle.Free;
  fTarget.Free;
  fBitmap.Free;
end;

procedure TTestFMXRenderTarget.TestColorConversionRoundTrip;
var
  lAlpha: TAlphaColor;
  lRVColor: TRVColor;
begin
  Assert.AreEqual(TAlphaColorRec.Null, RVColorToAlphaColor(rvclNone));
  Assert.AreEqual(rvclNone, AlphaColorToRVColor(TAlphaColorRec.Null));

  lAlpha := TAlphaColorRec.Crimson;
  lRVColor := AlphaColorToRVColor(lAlpha);
  Assert.AreEqual(lAlpha, RVColorToAlphaColor(lRVColor));
end;

procedure TTestFMXRenderTarget.TestFontMetricsAndMeasureText;
var
  lAsc, lDesc, lExtL, lFit, lW, lH, lFullW: Integer;
begin
  fTarget.SetFont(fStyle.TextStyles[rvsNormal]);
  fTarget.GetFontMetrics(lAsc, lDesc, lExtL);
  Assert.IsTrue(lAsc > 0, 'Ascent must be positive');
  Assert.IsTrue(lDesc > 0, 'Descent must be positive');

  lFullW := fTarget.GetTextWidth('Hello FMX World');
  Assert.IsTrue(lFullW > 0, 'Text width must be positive');

  fTarget.MeasureText('Hello FMX World', lFullW div 2, lFit, lW, lH);
  Assert.IsTrue((lFit > 0) and (lFit < Length('Hello FMX World')), 'Text must be partially fitted');
  Assert.IsTrue(lW <= lFullW div 2, 'Fitted width must not exceed max width');
end;

procedure TTestFMXRenderTarget.TestObjectSizeForBitmapAndControl;
var
  lBmp: TBitmap;
  lBtn: TButton;
  lW, lH: Integer;
begin
  lBmp := TBitmap.Create(120, 45);
  try
    fTarget.GetObjectSize(rvsPicture, lBmp, 0, lW, lH);
    Assert.AreEqual(120, lW);
    Assert.AreEqual(45, lH);
  finally
    lBmp.Free;
  end;

  lBtn := TButton.Create(nil);
  try
    lBtn.Width := 180;
    lBtn.Height := 34;
    fTarget.GetObjectSize(rvsComponent, lBtn, 0, lW, lH);
    Assert.AreEqual(180, lW);
    Assert.AreEqual(34, lH);
  finally
    lBtn.Free;
  end;
end;

{ TTestRichViewFMX }

procedure TTestRichViewFMX.Setup;
begin
  fForm := TForm.CreateNew(nil);
  fForm.Width := 420;
  fForm.Height := 320;
  fStyle := TRVStyleFMX.Create(fForm);
  fRichView := TRichViewFMX.Create(fForm);
  fRichView.Parent := fForm;
  fRichView.Width := 380;
  fRichView.Height := 260;
  fRichView.Style := fStyle;
end;

procedure TTestRichViewFMX.TearDown;
begin
  fForm.Free;
end;

procedure TTestRichViewFMX.TestAddTextMultiLine;
begin
  fRichView.AddTextFromNewLine('Line 1'#13#10'Line 2'#10'Line 3', rvsNormal);
  Assert.AreEqual(3, fRichView.LineCount);
  Assert.AreEqual('Line 1', fRichView.Engine.Items[0].Text);
  Assert.AreEqual('Line 2', fRichView.Engine.Items[1].Text);
  Assert.AreEqual('Line 3', fRichView.Engine.Items[2].Text);
end;

procedure TTestRichViewFMX.TestAppendFromAndClear;
var
  lSrc: TRichViewFMX;
begin
  lSrc := TRichViewFMX.Create(fForm);
  lSrc.Parent := fForm;
  lSrc.Style := fStyle;
  lSrc.AddFromNewLine('First', rvsNormal);
  lSrc.Add(' second', rvsKeyword);
  lSrc.AddBreak;

  fRichView.AppendFrom(lSrc);
  Assert.AreEqual(3, fRichView.LineCount);
  Assert.AreEqual('First', fRichView.Engine.Items[0].Text);
  Assert.IsTrue(fRichView.Engine.Items[1].SameAsPrev);
  Assert.AreEqual(rvsBreak, fRichView.Engine.Items[2].StyleNo);

  fRichView.Clear;
  Assert.AreEqual(0, fRichView.LineCount);
end;

procedure TTestRichViewFMX.TestDeleteLinesAndSection;
begin
  fRichView.AddFromNewLine('Header', rvsHeading);
  fRichView.AddNamedCheckPoint('part1');
  fRichView.AddFromNewLine('Part 1 text', rvsNormal);
  fRichView.AddNamedCheckPoint('part2');
  fRichView.AddFromNewLine('Part 2 text', rvsNormal);
  fRichView.Format;

  fRichView.DeleteSection('part1');
  fRichView.Format;

  Assert.AreEqual(3, fRichView.LineCount);
  Assert.AreEqual('Header', fRichView.Engine.Items[0].Text);
  Assert.AreEqual('part2', fRichView.Engine.Items[1].Text);
  Assert.AreEqual('Part 2 text', fRichView.Engine.Items[2].Text);
end;

procedure TTestRichViewFMX.TestSelectionAndClipboard;
var
  lClipboard: IFMXClipboardService;
begin
  fRichView.AddFromNewLine('Alpha', rvsNormal);
  fRichView.AddFromNewLine('Beta', rvsNormal);
  fRichView.Format;

  Assert.IsFalse(fRichView.SelectionExists);
  fRichView.SelectAll;
  Assert.IsTrue(fRichView.SelectionExists);
  Assert.AreEqual('Alpha'#13#10'Beta', fRichView.GetSelText);

  fRichView.CopyText;
  if TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, lClipboard) then
    Assert.AreEqual('Alpha'#13#10'Beta', lClipboard.GetClipboard.AsString);

  fRichView.Deselect;
  Assert.IsFalse(fRichView.SelectionExists);
  Assert.AreEqual('', fRichView.GetSelText);
end;

procedure TTestRichViewFMX.TestSaveTextUTF8Export;
var
  lTxtPath: string;
  lStrings: TStringList;
begin
  lTxtPath := ExtractFilePath(ParamStr(0)) + 'test_fmx_export.txt';
  if FileExists(lTxtPath) then
    DeleteFile(lTxtPath);

  lStrings := TStringList.Create;
  try
    fRichView.AddFromNewLine('Привет FMX', rvsHeading);
    fRichView.AddBreak;
    fRichView.AddFromNewLine('Текст документа', rvsNormal);

    Assert.IsTrue(fRichView.SaveText(lTxtPath, 10));
    Assert.IsTrue(FileExists(lTxtPath));

    lStrings.LoadFromFile(lTxtPath, TEncoding.UTF8);
    Assert.AreEqual(3, lStrings.Count);
    Assert.AreEqual('Привет FMX', lStrings[0]);
    Assert.AreEqual('----------', lStrings[1]);
    Assert.AreEqual('Текст документа', lStrings[2]);
  finally
    lStrings.Free;
    if FileExists(lTxtPath) then
      DeleteFile(lTxtPath);
  end;
end;

procedure TTestRichViewFMX.TestSaveHTMLUTF8Export;
var
  lStrings: TStringList;
  lHtmlPath, lHtmlContent: string;
begin
  lHtmlPath := ExtractFilePath(ParamStr(0)) + 'test_fmx_export.html';
  if FileExists(lHtmlPath) then
    DeleteFile(lHtmlPath);

  lStrings := TStringList.Create;
  try
    fRichView.AddFromNewLine('A < B & C > D — Юникод', rvsNormal);
    Assert.IsTrue(fRichView.SaveHTML(lHtmlPath, 'Test <Title>', 'img_', [TRVSaveOption.rvsoOverrideImages]));
    Assert.IsTrue(FileExists(lHtmlPath));

    lStrings.LoadFromFile(lHtmlPath, TEncoding.UTF8);
    lHtmlContent := lStrings.Text;
    Assert.IsTrue(Pos('<META charset="utf-8">', lHtmlContent) > 0, 'Must include UTF-8 meta tag');
    Assert.IsTrue(Pos('Test &lt;Title&gt;', lHtmlContent) > 0, 'Title must be HTML-escaped');
    Assert.IsTrue(Pos('A &lt; B &amp; C &gt; D — Юникод', lHtmlContent) > 0, 'UTF-8 body must be preserved and escaped');
  finally
    lStrings.Free;
    if FileExists(lHtmlPath) then
      DeleteFile(lHtmlPath);
  end;
end;

procedure TTestRichViewFMX.TestTableLayoutSelectionAndHTML;
var
  lTable: TRVTableItem;
  lRow: TRVTableRow;
  lCopyRV: TRichViewFMX;
  lSelText, lHtmlPath, lHtmlContent: string;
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

  fRichView.SelectAll;
  Assert.IsTrue(fRichView.SelectionExists);
  lSelText := fRichView.GetSelText;
  Assert.AreEqual('Intro'#13#10'Name'#9'Val'#13#10'Alpha'#9'100', lSelText);

  lCopyRV := TRichViewFMX.Create(fForm);
  lCopyRV.Parent := fForm;
  lCopyRV.Style := fStyle;
  lCopyRV.AppendFrom(fRichView);
  Assert.AreEqual(2, lCopyRV.LineCount);
  Assert.AreEqual(rvsTable, lCopyRV.Engine.Items[1].StyleNo);
  Assert.IsTrue(lCopyRV.Engine.Items[1].Obj <> lTable, 'AppendFrom must clone TRVTableItem instance');
  Assert.AreEqual(2, TRVTableItem(lCopyRV.Engine.Items[1].Obj).RowCount);

  lHtmlPath := ExtractFilePath(ParamStr(0)) + 'test_fmx_table_export.html';
  if FileExists(lHtmlPath) then
    DeleteFile(lHtmlPath);

  lStrings := TStringList.Create;
  try
    Assert.IsTrue(fRichView.SaveHTML(lHtmlPath, 'Table Test', 'img_', [TRVSaveOption.rvsoOverrideImages]));
    lStrings.LoadFromFile(lHtmlPath, TEncoding.UTF8);
    lHtmlContent := lStrings.Text;
    Assert.IsTrue(Pos('<TABLE', lHtmlContent) > 0, 'HTML must contain TABLE tag');
    Assert.IsTrue(Pos('<TH align="center">Name</TH>', lHtmlContent) > 0, 'Header cell with center alignment');
    Assert.IsTrue(Pos('<TD align="right">100</TD>', lHtmlContent) > 0, 'Data cell with right alignment');
  finally
    lStrings.Free;
    if FileExists(lHtmlPath) then
      DeleteFile(lHtmlPath);
  end;
end;

procedure TTestRichViewFMX.TestPrintFMXPaginationAndPreview;
var
  lPrint: TRVPrintFMX;
  lPageBmp: TBitmap;
  i, lPages: Integer;
begin
  for i := 1 to 80 do
    fRichView.AddFromNewLine('Line #' + IntToStr(i) + ' — pagination test content', rvsNormal);
  fRichView.Format;

  lPrint := TRVPrintFMX.Create(fForm);
  lPageBmp := TBitmap.Create;
  try
    lPrint.AssignSource(fRichView);
    lPages := lPrint.FormatPages([TRVDisplayOption.rvdoImages, TRVDisplayOption.rvdoBullets], 96);
    Assert.IsTrue(lPages >= 2, '60 lines must span across at least 2 A4 pages');
    Assert.AreEqual(lPages, lPrint.PagesCount);

    lPrint.MakePreview(1, lPageBmp, 96);
    Assert.IsFalse(lPageBmp.IsEmpty, 'Rendered preview bitmap must not be empty');
    Assert.AreEqual(Round(210 * 96 / 25.4), lPageBmp.Width);
    Assert.AreEqual(Round(297 * 96 / 25.4), lPageBmp.Height);
  finally
    lPageBmp.Free;
    lPrint.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestFMXRenderTarget);
  TDUnitX.RegisterTestFixture(TTestRichViewFMX);

end.