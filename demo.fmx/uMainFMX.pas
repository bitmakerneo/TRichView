unit uMainFMX;

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs,
  FMX.StdCtrls, FMX.Layouts, FMX.Controls.Presentation,
  RichViewCoreFMX;

type
  TfrmFMXForm = class(TForm)
    TopBar: TLayout;
    BtnHTML: TButton;
    BtnText: TButton;
    BtnSelectAll: TButton;
    BtnCopy: TButton;
    BottomBar: TLayout;
    StatusLabel: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure OnExportHTMLClick(Sender: TObject);
    procedure OnExportTextClick(Sender: TObject);
    procedure OnSelectAllClick(Sender: TObject);
    procedure OnCopyClick(Sender: TObject);
    procedure OnPreviewClick(Sender: TObject);
  private
    fRVStyle: TRVStyleFMX;
    fRichView: TRichViewFMX;
    fRVPrint: TRVPrintFMX;
    procedure BuildSampleDocument;
    procedure OnRichViewJump(const aSender: TRichViewFMX; const aId: Integer);
    procedure OnEmbeddedBtnClick(Sender: TObject);
  end;

var
  frmFMXForm: TfrmFMXForm;

implementation

{$R *.fmx}

uses
  System.Math, FMX.Objects, FMX.ListBox, RichViewCoreEngine;

const
  rvsCode = LAST_DEFAULT_STYLE_NO + 1;

{ Контроллер предварительного просмотра }

type
  TFMXPreviewController = class
  public
    RVPrint: TRVPrintFMX;
    PreviewForm: TForm;
    ScrollBox: TScrollBox;
    BgRect: TRectangle;
    Img: TImage;
    LblPage: TLabel;
    BtnPrev, BtnNext: TButton;
    CbZoom: TComboBox;
    PageBmp: TBitmap;
    CurrentPage, TotalPages: Integer;
    constructor Create;
    destructor Destroy; override;
    procedure RenderCurrentPage;
    procedure UpdateZoomLayout(Sender: TObject);
    procedure OnPrevClick(Sender: TObject);
    procedure OnNextClick(Sender: TObject);
  end;

constructor TFMXPreviewController.Create;
begin
  inherited Create;
  PageBmp := TBitmap.Create;
end;

destructor TFMXPreviewController.Destroy;
begin
  PageBmp.Free;
  inherited Destroy;
end;

procedure TFMXPreviewController.RenderCurrentPage;
begin
  RVPrint.MakePreview(CurrentPage, PageBmp, 96);
  Img.Bitmap.Assign(PageBmp);
  PreviewForm.Caption := Format('FMX Print Preview - Page %d of %d', [CurrentPage, TotalPages]);
  LblPage.Text := Format('Page %d / %d', [CurrentPage, TotalPages]);
  BtnPrev.Enabled := CurrentPage > 1;
  BtnNext.Enabled := CurrentPage < TotalPages;
  UpdateZoomLayout(nil);
end;

procedure TFMXPreviewController.UpdateZoomLayout(Sender: TObject);
const
  Margin = 14.0;
var
  AvailW, AvailH, TargetW, TargetH, PosX, PosY: Single;
  Scale, ScaleX, ScaleY: Single;
begin
  if PageBmp.IsEmpty then
    Exit;

  ScrollBox.ViewportPosition := PointF(0, 0);
  AvailW := Max(50.0, ScrollBox.Width - Margin * 2);
  AvailH := Max(50.0, ScrollBox.Height - Margin * 2);

  case CbZoom.ItemIndex of
    0: // Fit Page
      begin
        ScaleX := AvailW / PageBmp.Width;
        ScaleY := AvailH / PageBmp.Height;
        Scale := Min(ScaleX, ScaleY);
      end;
    1: // Page Width
      Scale := (AvailW - 18.0) / PageBmp.Width;
    2: Scale := 1.0; // 100% (1:1 с контролом TRichViewFMX)
    3: Scale := 1.5; // 150%
    4: Scale := 2.0; // 200%
  else
    Scale := 1.0;
  end;

  TargetW := PageBmp.Width * Scale;
  TargetH := PageBmp.Height * Scale;

  if TargetW < ScrollBox.Width - Margin * 2 then
    PosX := (ScrollBox.Width - TargetW) * 0.5
  else
    PosX := Margin;

  if TargetH < ScrollBox.Height - Margin * 2 then
    PosY := (ScrollBox.Height - TargetH) * 0.5
  else
    PosY := Margin;

  Img.SetBounds(PosX, PosY, TargetW, TargetH);
  ScrollBox.RealignContent;
end;

procedure TFMXPreviewController.OnPrevClick(Sender: TObject);
begin
  if CurrentPage > 1 then
  begin
    Dec(CurrentPage);
    RenderCurrentPage;
  end;
end;

procedure TFMXPreviewController.OnNextClick(Sender: TObject);
begin
  if CurrentPage < TotalPages then
  begin
    Inc(CurrentPage);
    RenderCurrentPage;
  end;
end;

{ TMainFMXForm }

procedure TfrmFMXForm.FormCreate(Sender: TObject);
var
  lBtnPreview: TButton;
begin
  fRVStyle := TRVStyleFMX.Create(Self);
  fRVStyle.HoverColor := AlphaColorToRVColor(TAlphaColorRec.Crimson);
  fRVStyle.TextStyles[rvsHeading].Size := 20;
  fRVStyle.TextStyles[rvsSubheading].Size := 15;
  fRVStyle.TextStyles.AddFont('Courier New', 13, AlphaColorToRVColor(TAlphaColorRec.Darkslateblue));

  fRichView := TRichViewFMX.Create(Self);
  fRichView.Parent := Self;
  fRichView.Align := TAlignLayout.Client;
  fRichView.Margins.Rect := RectF(8, 0, 8, 0);
  fRichView.Style := fRVStyle;
  fRichView.LeftMargin := 12;
  fRichView.RightMargin := 12;
  fRichView.OnJump := OnRichViewJump;

  fRVPrint := TRVPrintFMX.Create(Self);

  lBtnPreview := TButton.Create(Self);
  lBtnPreview.Parent := TopBar;
  lBtnPreview.Align := TAlignLayout.Left;
  lBtnPreview.Width := 115;
  lBtnPreview.Margins.Right := 6;
  lBtnPreview.Text := 'Print Preview';
  lBtnPreview.OnClick := OnPreviewClick;

  BuildSampleDocument;
end;

procedure TfrmFMXForm.BuildSampleDocument;
var
  lTable: TRVTableItem;
  lRow: TRVTableRow;
  lBmp: TBitmap;
  lEmbeddedBtn: TButton;
begin
  fRichView.Clear;

  fRichView.AddCenterLine('TRichViewFMX FMX - Cross-Platform Core', rvsHeading);
  fRichView.AddBreak;

  fRichView.AddFromNewLine('This document is rendered natively via ', rvsNormal);
  fRichView.Add('FMX.Graphics.TCanvas', rvsKeyword);
  fRichView.Add(' and ', rvsNormal);
  fRichView.Add('TTextLayout', rvsCode);
  fRichView.Add(' with zero WinAPI dependencies. Click ', rvsNormal);
  fRichView.Add('this interactive link', rvsJump1);
  fRichView.Add(' or ', rvsNormal);
  fRichView.Add('another link', rvsJump2);
  fRichView.Add(' to test jump events.', rvsNormal);

  fRichView.AddFromNewLine('', rvsNormal);
  fRichView.AddFromNewLine('1. Built-in GFM-Compatible Tables', rvsSubheading);

  lTable := fRichView.AddTable;
  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify, True).AddText('Platform', rvsSubheading);
  lRow.AddCell(taCenter, True).AddText('Rendering Backend', rvsSubheading);
  lRow.AddCell(taRightJustify, True).AddText('Status', rvsSubheading);

  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify).AddText('Windows (x86 / x64)', rvsNormal);
  lRow.AddCell(taCenter).AddText('Direct2D / GDI+', rvsCode);
  lRow.AddCell(taRightJustify).AddText('Supported', rvsKeyword);

  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify).AddText('macOS / iOS', rvsNormal);
  lRow.AddCell(taCenter).AddText('Metal / CoreText', rvsCode);
  lRow.AddCell(taRightJustify).AddText('Supported', rvsKeyword);

  lRow := lTable.AddRow;
  lRow.AddCell(taLeftJustify).AddText('Android / Linux', rvsNormal);
  lRow.AddCell(taCenter).AddText('Skia / OpenGL', rvsCode);
  lRow.AddCell(taRightJustify).AddText('Supported', rvsKeyword);

  fRichView.AddFromNewLine('', rvsNormal);
  fRichView.AddFromNewLine('2. Embedded Bitmap & Native FMX Control', rvsSubheading);

  lBmp := TBitmap.Create(260, 56);
  if lBmp.Canvas.BeginScene then
  try
    lBmp.Clear($FFEAF2F8);
    lBmp.Canvas.Stroke.Kind := TBrushKind.Solid;
    lBmp.Canvas.Stroke.Color := TAlphaColorRec.Steelblue;
    lBmp.Canvas.Stroke.Thickness := 2;
    lBmp.Canvas.DrawRect(RectF(1, 1, lBmp.Width - 1, lBmp.Height - 1), 6, 6, AllCorners, 1.0);
    lBmp.Canvas.Fill.Kind := TBrushKind.Solid;
    lBmp.Canvas.Fill.Color := TAlphaColorRec.Navy;
    lBmp.Canvas.Font.Family := 'Arial';
    lBmp.Canvas.Font.Size := 14;
    lBmp.Canvas.FillText(RectF(0, 0, lBmp.Width, lBmp.Height), 'Generated FMX TBitmap', False, 1.0, [], TTextAlign.Center, TTextAlign.Center);
  finally
    lBmp.Canvas.EndScene;
  end;
  fRichView.AddPicture(lBmp, True);

  lEmbeddedBtn := TButton.Create(Self);
  lEmbeddedBtn.Width := 200;
  lEmbeddedBtn.Height := 32;
  lEmbeddedBtn.Text := 'Click Embedded FMX Button';
  lEmbeddedBtn.OnClick := OnEmbeddedBtnClick;
  fRichView.AddControl(lEmbeddedBtn, True, False);

  fRichView.AddBreak;
  fRichView.AddFromNewLine('Multi-line word wrapping test: ', rvsSubheading);
  fRichView.Add('Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.', rvsNormal);

  fRichView.Format;
end;

procedure TfrmFMXForm.OnRichViewJump(const aSender: TRichViewFMX; const aId: Integer);
begin
  StatusLabel.Text := Format('Jump link clicked! ID = %d', [aId]);
end;

procedure TfrmFMXForm.OnEmbeddedBtnClick(Sender: TObject);
begin
  StatusLabel.Text := 'Embedded FMX TButton clicked!';
end;

procedure TfrmFMXForm.OnExportHTMLClick(Sender: TObject);
var
  lPath: string;
begin
  lPath := ExtractFilePath(ParamStr(0)) + 'fmx_export.html';
  if fRichView.SaveHTML(lPath, 'TRichViewFMX FMX Export', 'img_', [TRVSaveOption.rvsoOverrideImages]) then
    StatusLabel.Text := 'Exported HTML: ' + lPath;
end;

procedure TfrmFMXForm.OnExportTextClick(Sender: TObject);
var
  lPath: string;
begin
  lPath := ExtractFilePath(ParamStr(0)) + 'fmx_export.txt';
  if fRichView.SaveText(lPath, 80) then
    StatusLabel.Text := 'Exported Text: ' + lPath;
end;

procedure TfrmFMXForm.OnPreviewClick(Sender: TObject);
var
  lPages: Integer;
  lCtrl: TFMXPreviewController;
  lTopBar: TLayout;
begin
  fRVPrint.AssignSource(fRichView);
  lPages := fRVPrint.FormatPages([TRVDisplayOption.rvdoImages, TRVDisplayOption.rvdoBullets], 96);
  if lPages = 0 then
    Exit;

  lCtrl := TFMXPreviewController.Create;
  try
    lCtrl.RVPrint := fRVPrint;
    lCtrl.TotalPages := lPages;
    lCtrl.CurrentPage := 1;

    lCtrl.PreviewForm := TForm.CreateNew(Self);
    try
      lCtrl.PreviewForm.Width := 680;
      lCtrl.PreviewForm.Height := 820;
      lCtrl.PreviewForm.Position := TFormPosition.ScreenCenter;
      lCtrl.PreviewForm.OnResize := lCtrl.UpdateZoomLayout;

      lTopBar := TLayout.Create(lCtrl.PreviewForm);
      lTopBar.Parent := lCtrl.PreviewForm;
      lTopBar.Align := TAlignLayout.Top;
      lTopBar.Height := 40;
      lTopBar.Padding.Rect := RectF(8, 6, 8, 6);

      lCtrl.BtnPrev := TButton.Create(lCtrl.PreviewForm);
      lCtrl.BtnPrev.Parent := lTopBar;
      lCtrl.BtnPrev.Align := TAlignLayout.Left;
      lCtrl.BtnPrev.Width := 80;
      lCtrl.BtnPrev.Margins.Right := 6;
      lCtrl.BtnPrev.Text := '< Prev';
      lCtrl.BtnPrev.OnClick := lCtrl.OnPrevClick;

      lCtrl.BtnNext := TButton.Create(lCtrl.PreviewForm);
      lCtrl.BtnNext.Parent := lTopBar;
      lCtrl.BtnNext.Align := TAlignLayout.Left;
      lCtrl.BtnNext.Width := 80;
      lCtrl.BtnNext.Margins.Right := 10;
      lCtrl.BtnNext.Text := 'Next >';
      lCtrl.BtnNext.OnClick := lCtrl.OnNextClick;

      lCtrl.LblPage := TLabel.Create(lCtrl.PreviewForm);
      lCtrl.LblPage.Parent := lTopBar;
      lCtrl.LblPage.Align := TAlignLayout.Left;
      lCtrl.LblPage.Width := 95;

      lCtrl.CbZoom := TComboBox.Create(lCtrl.PreviewForm);
      lCtrl.CbZoom.Parent := lTopBar;
      lCtrl.CbZoom.Align := TAlignLayout.Left;
      lCtrl.CbZoom.Width := 130;
      lCtrl.CbZoom.Items.Add('Fit Page');
      lCtrl.CbZoom.Items.Add('Page Width');
      lCtrl.CbZoom.Items.Add('100%');
      lCtrl.CbZoom.Items.Add('150%');
      lCtrl.CbZoom.Items.Add('200%');
      lCtrl.CbZoom.ItemIndex := 0;
      lCtrl.CbZoom.OnChange := lCtrl.UpdateZoomLayout;

      lCtrl.BgRect := TRectangle.Create(lCtrl.PreviewForm);
      lCtrl.BgRect.Parent := lCtrl.PreviewForm;
      lCtrl.BgRect.Align := TAlignLayout.Client;
      lCtrl.BgRect.Fill.Color := TAlphaColorRec.Gray;
      lCtrl.BgRect.Stroke.Kind := TBrushKind.None;

      lCtrl.ScrollBox := TScrollBox.Create(lCtrl.PreviewForm);
      lCtrl.ScrollBox.Parent := lCtrl.BgRect;
      lCtrl.ScrollBox.Align := TAlignLayout.Client;

      lCtrl.Img := TImage.Create(lCtrl.PreviewForm);
      lCtrl.Img.Parent := lCtrl.ScrollBox;
      lCtrl.Img.WrapMode := TImageWrapMode.Stretch;

      lCtrl.BtnPrev.Position.X := 8;
      lCtrl.BtnNext.Position.X := 94;
      lCtrl.LblPage.Position.X := 180;
      lCtrl.CbZoom.Position.X := 280;

      lCtrl.RenderCurrentPage;
      lCtrl.PreviewForm.ShowModal;
    finally
      lCtrl.PreviewForm.Free;
    end;
  finally
    lCtrl.Free;
  end;
end;

procedure TfrmFMXForm.OnSelectAllClick(Sender: TObject);
begin
  fRichView.SelectAll;
end;

procedure TfrmFMXForm.OnCopyClick(Sender: TObject);
begin
  fRichView.CopyText;
  StatusLabel.Text := 'Selected text copied to clipboard.';
end;

end.