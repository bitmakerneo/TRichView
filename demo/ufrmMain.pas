unit ufrmMain;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, RichViewCore;

type
  TfrmMain = class(TForm)
    procedure FormCreate(Sender: TObject);
  private
    FRVStyle: TRVStyle;
    FRichView: TRichView;
    FRVPrint: TRVPrint;
    FTopPanel: TPanel;
    FStatusLabel: TLabel;
    procedure BuildDemoDocument;
    procedure OnRVJump(const aSender: TRichView; const aId: Integer);
    procedure OnRVMouseMove(const aSender: TRichView; const aId: Integer);
    procedure OnRVDblClick(const aSender: TRichView; const aClickedWord: string; const aStyle: Integer);
    procedure OnBtnSaveHTMLClick(Sender: TObject);
    procedure OnBtnSaveTextClick(Sender: TObject);
    procedure OnBtnPreviewClick(Sender: TObject);
    procedure OnBtnScrollTopClick(Sender: TObject);
    procedure OnBtnScrollBottomClick(Sender: TObject);
    procedure OnBtnEmbeddedClick(Sender: TObject);
  public
  end;

var
  frmMain: TfrmMain;

implementation

{$R *.dfm}

uses
  RichViewCoreEngine;

type
  TPreviewController = class
  public
    RVPrint: TRVPrint;
    PreviewForm: TForm;
    ScrollBox: TScrollBox;
    Img: TImage;
    LblPage: TLabel;
    BtnPrev, BtnNext: TButton;
    CbZoom: TComboBox;
    CurrentMF: TMetafile;
    CurrentPage, TotalPages: Integer;
    constructor Create;
    destructor Destroy; override;
    procedure RenderCurrentPage;
    procedure UpdateZoomLayout;
    procedure OnPrevClick(Sender: TObject);
    procedure OnNextClick(Sender: TObject);
    procedure OnZoomChange(Sender: TObject);
    procedure OnFormResize(Sender: TObject);
  end;

{ TPreviewController }

constructor TPreviewController.Create;
begin
  inherited Create;
  CurrentMF := TMetafile.Create;
end;

destructor TPreviewController.Destroy;
begin
  CurrentMF.Free;
  inherited Destroy;
end;

procedure TPreviewController.RenderCurrentPage;
begin
  RVPrint.MakeMetafilePreview(CurrentPage, CurrentMF);
  Img.Picture.Assign(CurrentMF);
  PreviewForm.Caption := Format('Print Preview - Page %d of %d', [CurrentPage, TotalPages]);
  LblPage.Caption := Format('Page %d / %d', [CurrentPage, TotalPages]);
  BtnPrev.Enabled := CurrentPage > 1;
  BtnNext.Enabled := CurrentPage < TotalPages;
  UpdateZoomLayout;
end;

procedure TPreviewController.UpdateZoomLayout;
const
  Margin = 12; // Отступ листа от краёв ScrollBox (сверху, снизу, слева, справа)
var
  AvailW, AvailH, TargetW, TargetH, PosX, PosY: Integer;
  Scale, ScaleX, ScaleY: Double;
begin
  if (CurrentMF.Width = 0) or (CurrentMF.Height = 0) then
    Exit;

  // Сбрасываем прокрутку перед пересчётом координат
  ScrollBox.HorzScrollBar.Position := 0;
  ScrollBox.VertScrollBar.Position := 0;

  AvailW := ScrollBox.ClientWidth - Margin * 2;
  AvailH := ScrollBox.ClientHeight - Margin * 2;
  if AvailW < 50 then AvailW := 50;
  if AvailH < 50 then AvailH := 50;

  case CbZoom.ItemIndex of
    0: // Fit Page (Страница целиком)
      begin
        ScaleX := AvailW / CurrentMF.Width;
        ScaleY := AvailH / CurrentMF.Height;
        if ScaleX < ScaleY then
          Scale := ScaleX
        else
          Scale := ScaleY;
      end;
    1: // Page Width (По ширине страницы)
      begin
        // Небольшой запас под вертикальный скроллбар
        Scale := (AvailW - 18) / CurrentMF.Width;
      end;
    2: Scale := 1.0;  // 100%
    3: Scale := 1.5;  // 150%
    4: Scale := 2.0;  // 200%
  else
    Scale := 1.0;
  end;

  TargetW := Round(CurrentMF.Width * Scale);
  TargetH := Round(CurrentMF.Height * Scale);

  // Центрируем лист, если он меньше области просмотра, или ставим отступ Margin
  if TargetW < ScrollBox.ClientWidth - Margin * 2 then
    PosX := (ScrollBox.ClientWidth - TargetW) div 2
  else
    PosX := Margin;

  if TargetH < ScrollBox.ClientHeight - Margin * 2 then
    PosY := (ScrollBox.ClientHeight - TargetH) div 2
  else
    PosY := Margin;

  Img.SetBounds(PosX, PosY, TargetW, TargetH);

  // Задаём диапазон скроллбаров с учётом нижнего и правого отступов Margin
  ScrollBox.HorzScrollBar.Range := PosX + TargetW + Margin;
  ScrollBox.VertScrollBar.Range := PosY + TargetH + Margin;
end;

procedure TPreviewController.OnPrevClick(Sender: TObject);
begin
  if CurrentPage > 1 then
  begin
    Dec(CurrentPage);
    RenderCurrentPage;
  end;
end;

procedure TPreviewController.OnNextClick(Sender: TObject);
begin
  if CurrentPage < TotalPages then
  begin
    Inc(CurrentPage);
    RenderCurrentPage;
  end;
end;

procedure TPreviewController.OnZoomChange(Sender: TObject);
begin
  UpdateZoomLayout;
end;

procedure TPreviewController.OnFormResize(Sender: TObject);
begin
  // Пересчитываем масштаб только для режимов "Страница целиком" и "По ширине"
  if CbZoom.ItemIndex in [0, 1] then
    UpdateZoomLayout;
end;

{ TfrmMain}

procedure TfrmMain.FormCreate(Sender: TObject);
var
  Btn: TButton;
begin
  Caption := 'TRichView Modernized Core - Dynamic Demo';
  Width := 820;
  Height := 600;
  Position := poScreenCenter;

  // Верхняя панель управления
  FTopPanel := TPanel.Create(Self);
  FTopPanel.Parent := Self;
  FTopPanel.Align := alTop;
  FTopPanel.Height := 40;
  FTopPanel.BevelOuter := bvNone;

  Btn := TButton.Create(Self);
  Btn.Parent := FTopPanel;
  Btn.SetBounds(8, 8, 100, 25);
  Btn.Caption := 'Save HTML';
  Btn.OnClick := OnBtnSaveHTMLClick;

  Btn := TButton.Create(Self);
  Btn.Parent := FTopPanel;
  Btn.SetBounds(114, 8, 100, 25);
  Btn.Caption := 'Save Text';
  Btn.OnClick := OnBtnSaveTextClick;

  Btn := TButton.Create(Self);
  Btn.Parent := FTopPanel;
  Btn.SetBounds(220, 8, 110, 25);
  Btn.Caption := 'Print Preview';
  Btn.OnClick := OnBtnPreviewClick;

  Btn := TButton.Create(Self);
  Btn.Parent := FTopPanel;
  Btn.SetBounds(336, 8, 70, 25);
  Btn.Caption := 'Top';
  Btn.OnClick := OnBtnScrollTopClick;

  Btn := TButton.Create(Self);
  Btn.Parent := FTopPanel;
  Btn.SetBounds(412, 8, 70, 25);
  Btn.Caption := 'Bottom';
  Btn.OnClick := OnBtnScrollBottomClick;

  FStatusLabel := TLabel.Create(Self);
  FStatusLabel.Parent := FTopPanel;
  FStatusLabel.SetBounds(495, 13, 300, 16);
  FStatusLabel.Caption := 'Ready';

  // Создание компонентов ядра RichView
  FRVStyle := TRVStyle.Create(Self);
  FRVStyle.HoverColor := clRed;

  FRichView := TRichView.Create(Self);
  FRichView.Parent := Self;
  FRichView.Align := alClient;
  FRichView.Style := FRVStyle;
  FRichView.LeftMargin := 16;
  FRichView.RightMargin := 16;
  FRichView.OnJump := OnRVJump;
  FRichView.OnRVMouseMove := OnRVMouseMove;
  FRichView.OnRVDblClick := OnRVDblClick;

  FRVPrint := TRVPrint.Create(Self);

  BuildDemoDocument;
end;

procedure TfrmMain.BuildDemoDocument;
var
  CodeStyleIdx, i: Integer;
  Bmp: TBitmap;
  EmbeddedBtn: TButton;
  lTable: TRVTableItem;
  lRow: TRVTableRow;
begin
  // Добавляем пользовательский моноширинный стиль (индекс = LAST_DEFAULT_STYLE_NO + 1)
  CodeStyleIdx := FRVStyle.AddTextStyle;
  FRVStyle.TextStyles[CodeStyleIdx].FontName := 'Courier New';
  FRVStyle.TextStyles[CodeStyleIdx].Size := 10;
  FRVStyle.TextStyles[CodeStyleIdx].Color := clTeal;

  FRichView.Clear;
  FRichView.AddNamedCheckPoint('top');

  // Заголовки и базовый текст
  FRichView.AddCenterLine('TRichView Modernized Core (Delphi 7+)', rvsHeading);
  FRichView.AddBreak;

  // <1>
  FRichView.AddFromNewLine('1. Text Formatting & Inline Styles', rvsSubheading);
  FRichView.AddFromNewLine('This component renders ', rvsNormal);
  FRichView.Add('normal text', rvsNormal);
  FRichView.Add(', ', rvsNormal);
  FRichView.Add('highlighted keywords', rvsKeyword);
  FRichView.Add(', ', rvsNormal);
  FRichView.Add('monospace code blocks', CodeStyleIdx);
  FRichView.Add(', and interactive ', rvsNormal);
  FRichView.Add('hyperlinks (Jump #0)', rvsJump1);
  FRichView.Add(' inside a single paragraph with automatic word wrapping.', rvsNormal);

  // <2>
  // Многострочный текст через AddTextFromNewLine
  FRichView.AddFromNewLine('', rvsNormal);
  FRichView.AddFromNewLine('2. Multi-line Text & Selection', rvsSubheading);
  FRichView.AddTextFromNewLine(
    'You can select any text with the mouse and press Ctrl+C to copy it.'#13#10 +
    'Double-clicking on any word triggers OnRVDblClick with the clicked word.',
    rvsNormal);

  // <3>
  // Динамическая картинка
  FRichView.AddFromNewLine('', rvsNormal);
  FRichView.AddFromNewLine('3. Embedded Graphics', rvsSubheading);
  Bmp := TBitmap.Create;
  Bmp.Width := 240;
  Bmp.Height := 60;
  Bmp.Canvas.Brush.Color := $00F5EFE6;
  Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
  Bmp.Canvas.Pen.Color := clNavy;
  Bmp.Canvas.Rectangle(2, 2, Bmp.Width - 2, Bmp.Height - 2);
  Bmp.Canvas.Font.Color := clNavy;
  Bmp.Canvas.Font.Style := [fsBold];
  Bmp.Canvas.TextOut(32, 22, 'Generated TBitmap (240x60)');
  FRichView.AddPicture(Bmp, True); // OwnsGraphic = True -> освободится автоматически

  // <4>
  // Встроенный VCL-контрол
  FRichView.AddFromNewLine('', rvsNormal);
  FRichView.AddFromNewLine('4. Embedded VCL Control', rvsSubheading);
  EmbeddedBtn := TButton.Create(FRichView);
  EmbeddedBtn.Width := 180;
  EmbeddedBtn.Height := 28;
  EmbeddedBtn.Caption := 'Click Embedded Button';
  EmbeddedBtn.OnClick := OnBtnEmbeddedClick;
  FRichView.AddControl(EmbeddedBtn, True, True);

  // <5>
  // Встроенная таблица
  FRichView.AddFromNewLine('', rvsNormal);
  FRichView.AddFromNewLine('5. Embedded Table & Cell Formatting', rvsSubheading);

  lTable := FRichView.AddTable;

  // Строка заголовка (IsHeader = True)
  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify, True).AddText('Delphi Version', rvsSubheading);
  lRow.AddCell(taCenter, True).AddText('Compiler Define', rvsSubheading);
  lRow.AddCell(taRightJustify, True).AddText('Release Year', rvsSubheading);

  // Строка 1
  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify).AddText('Delphi 7', rvsNormal);
  lRow.AddCell(taCenter).AddText('VER150 / DELPHI_7', CodeStyleIdx);
  lRow.AddCell(taRightJustify).AddText('2002', rvsNormal);

  // Строка 2
  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify).AddText('Delphi XE2 (x64)', rvsNormal);
  lRow.AddCell(taCenter).AddText('VER230 / DELPHI_XE2', CodeStyleIdx);
  lRow.AddCell(taRightJustify).AddText('2011', rvsNormal);

  // Строка 3
  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify).AddText('Delphi 13', rvsKeyword);
  lRow.AddCell(taCenter).AddText('VER370 / DELPHI_13', CodeStyleIdx);
  lRow.AddCell(taRightJustify).AddText('2025', rvsNormal);

  // <6>
  // Ссылка на нижний чекпойнт и длинный блок для проверки скролла и печати
  FRichView.AddFromNewLine('', rvsNormal);
  FRichView.AddFromNewLine('6. Scroll & Pagination Test - ', rvsSubheading);
  FRichView.Add('Jump to Bottom Checkpoint (#1)', rvsJump2);

  for i := 1 to 25 do
    FRichView.AddFromNewLine(
      Format('Paragraph #%d: Lorem ipsum dolor sit amet, consectetur adipiscing elit. ' +
             'Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.', [i]),
      rvsNormal);

  FRichView.AddBreak;
  FRichView.AddNamedCheckPoint('bottom');
  FRichView.AddCenterLine('--- End of Document (Checkpoint "bottom") ---', rvsKeyword);

  FRichView.Format;
end;

procedure TfrmMain.OnRVJump(const aSender: TRichView; const aId: Integer);
begin
  case aId of
    0: ShowMessage('Clicked Jump #0!');
    1: FRichView.ScrollTo(FRichView.GetCheckPointY(1));
  else
    ShowMessage('Clicked Jump #' + IntToStr(aId));
  end;
end;

procedure TfrmMain.OnRVMouseMove(const aSender: TRichView; const aId: Integer);
begin
  if aId = -1 then
    FStatusLabel.Caption := 'Ready'
  else
    FStatusLabel.Caption := 'Hovering Jump ID: ' + IntToStr(aId);
end;

procedure TfrmMain.OnRVDblClick(const aSender: TRichView; const aClickedWord: string; const aStyle: Integer);
begin
  if aClickedWord <> '' then
    FStatusLabel.Caption := Format('Double-clicked word: "%s" (Style %d)', [aClickedWord, aStyle]);
end;

procedure TfrmMain.OnBtnSaveHTMLClick(Sender: TObject);
var
  FileName: string;
begin
  FileName := ExtractFilePath(Application.ExeName) + 'demo_export.html';
  if FRichView.SaveHTML(FileName, 'RichView Demo Export', 'rv_img_', [rvsoOverrideImages]) then
    ShowMessage('Saved to: ' + FileName)
  else
    ShowMessage('Failed to save HTML');
end;

procedure TfrmMain.OnBtnSaveTextClick(Sender: TObject);
var
  FileName: string;
begin
  FileName := ExtractFilePath(Application.ExeName) + 'demo_export.txt';
  if FRichView.SaveText(FileName, 80) then
    ShowMessage('Saved to: ' + FileName)
  else
    ShowMessage('Failed to save Text');
end;

procedure TfrmMain.OnBtnPreviewClick(Sender: TObject);
var
  PagesCount: Integer;
  Ctrl: TPreviewController;
  TopBar: TPanel;
begin
  FRVPrint.AssignSource(FRichView);
  PagesCount := FRVPrint.FormatPages([rvdoImages, rvdoBullets]);
  if PagesCount = 0 then
  begin
    ShowMessage('Nothing to print (or no default printer installed).');
    Exit;
  end;

  Ctrl := TPreviewController.Create;
  try
    Ctrl.RVPrint := FRVPrint;
    Ctrl.TotalPages := PagesCount;
    Ctrl.CurrentPage := 1;

    Ctrl.PreviewForm := TForm.Create(Self);
    try
      Ctrl.PreviewForm.Width := 680;
      Ctrl.PreviewForm.Height := 820;
      Ctrl.PreviewForm.Position := poScreenCenter;
      Ctrl.PreviewForm.OnResize := Ctrl.OnFormResize;

      TopBar := TPanel.Create(Ctrl.PreviewForm);
      TopBar.Parent := Ctrl.PreviewForm;
      TopBar.Align := alTop;
      TopBar.Height := 38;
      TopBar.BevelOuter := bvNone;

      Ctrl.BtnPrev := TButton.Create(Ctrl.PreviewForm);
      Ctrl.BtnPrev.Parent := TopBar;
      Ctrl.BtnPrev.SetBounds(8, 6, 80, 25);
      Ctrl.BtnPrev.Caption := '< Prev';
      Ctrl.BtnPrev.OnClick := Ctrl.OnPrevClick;

      Ctrl.BtnNext := TButton.Create(Ctrl.PreviewForm);
      Ctrl.BtnNext.Parent := TopBar;
      Ctrl.BtnNext.SetBounds(94, 6, 80, 25);
      Ctrl.BtnNext.Caption := 'Next >';
      Ctrl.BtnNext.OnClick := Ctrl.OnNextClick;

      Ctrl.LblPage := TLabel.Create(Ctrl.PreviewForm);
      Ctrl.LblPage.Parent := TopBar;
      Ctrl.LblPage.SetBounds(188, 11, 100, 16);

      Ctrl.CbZoom := TComboBox.Create(Ctrl.PreviewForm);
      Ctrl.CbZoom.Parent := TopBar;
      Ctrl.CbZoom.SetBounds(300, 7, 140, 21);
      Ctrl.CbZoom.Style := csDropDownList;
      Ctrl.CbZoom.Items.Add('Fit Page');
      Ctrl.CbZoom.Items.Add('Page Width');
      Ctrl.CbZoom.Items.Add('100%');
      Ctrl.CbZoom.Items.Add('150%');
      Ctrl.CbZoom.Items.Add('200%');
      Ctrl.CbZoom.ItemIndex := 0;
      Ctrl.CbZoom.OnChange := Ctrl.OnZoomChange;

      Ctrl.ScrollBox := TScrollBox.Create(Ctrl.PreviewForm);
      Ctrl.ScrollBox.Parent := Ctrl.PreviewForm;
      Ctrl.ScrollBox.Align := alClient;
      Ctrl.ScrollBox.Color := clBtnShadow;
      Ctrl.ScrollBox.BorderStyle := bsNone;
      Ctrl.ScrollBox.HorzScrollBar.Tracking := True;
      Ctrl.ScrollBox.VertScrollBar.Tracking := True;

      Ctrl.Img := TImage.Create(Ctrl.PreviewForm);
      Ctrl.Img.Parent := Ctrl.ScrollBox;
      Ctrl.Img.Stretch := True;
      Ctrl.Img.Proportional := False; // Размеры рассчитываются точно в UpdateZoomLayout

      Ctrl.RenderCurrentPage;
      Ctrl.PreviewForm.ShowModal;
    finally
      Ctrl.PreviewForm.Free;
    end;
  finally
    Ctrl.Free;
  end;
end;

procedure TfrmMain.OnBtnScrollTopClick(Sender: TObject);
begin
  FRichView.ScrollTo(FRichView.GetCheckPointY(0));
end;

procedure TfrmMain.OnBtnScrollBottomClick(Sender: TObject);
begin
  FRichView.ScrollTo(FRichView.GetCheckPointY(1));
end;

procedure TfrmMain.OnBtnEmbeddedClick(Sender: TObject);
begin
  ShowMessage('Clicked ''Embedded Button''');
end;

end.

