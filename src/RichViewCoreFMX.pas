unit RichViewCoreFMX;

{$I sgmVersions.inc}

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Contnrs,
  System.Math, FMX.Types, FMX.Controls, FMX.Graphics, FMX.Layouts,
  FMX.TextLayout, FMX.Platform, FMX.ImgList,
  RichViewCoreEngine;

const
  // Реэкспорт специальных типов элементов документа
  rvsBreak      = RichViewCoreEngine.rvsBreak;
  rvsCheckPoint = RichViewCoreEngine.rvsCheckPoint;
  rvsPicture    = RichViewCoreEngine.rvsPicture;
  rvsHotSpot    = RichViewCoreEngine.rvsHotSpot;
  rvsComponent  = RichViewCoreEngine.rvsComponent;
  rvsBullet     = RichViewCoreEngine.rvsBullet;
  rvsTable      = RichViewCoreEngine.rvsTable;

  // Реэкспорт индексов стандартных стилей текста
  rvsNormal     = RichViewCoreEngine.rvsNormal;
  rvsHeading    = RichViewCoreEngine.rvsHeading;
  rvsSubheading = RichViewCoreEngine.rvsSubheading;
  rvsKeyword    = RichViewCoreEngine.rvsKeyword;
  rvsJump1      = RichViewCoreEngine.rvsJump1;
  rvsJump2      = RichViewCoreEngine.rvsJump2;

  LAST_DEFAULT_STYLE_NO = RichViewCoreEngine.LAST_DEFAULT_STYLE_NO;

type
  TRVSaveFormat = RichViewCoreEngine.TRVSaveFormat;
  TRVSaveOption = RichViewCoreEngine.TRVSaveOption;
  TRVSaveOptions = RichViewCoreEngine.TRVSaveOptions;
  TRVBackgroundStyle = RichViewCoreEngine.TRVBackgroundStyle;
  TRVDisplayOption = RichViewCoreEngine.TRVDisplayOption;
  TRVDisplayOptions = RichViewCoreEngine.TRVDisplayOptions;

  TRVFontInfo = RichViewCoreEngine.TRVFontInfo;
  TRVFontInfos = RichViewCoreEngine.TRVFontInfos;

  TRVStyleFMX = class(RichViewCoreEngine.TRVStyle)
  end;

  TRVItem = RichViewCoreEngine.TRVItem;
  TRVDrawItem = RichViewCoreEngine.TRVDrawItem;
  TRVCheckPointInfo = RichViewCoreEngine.TRVCheckPointInfo;
  TRVJumpInfo = RichViewCoreEngine.TRVJumpInfo;
  TRVPageInfo = RichViewCoreEngine.TRVPageInfo;
  TRVPrintingStep = RichViewCoreEngine.TRVPrintingStep;
  TRVCellSpan = RichViewCoreEngine.TRVCellSpan;
  TRVTableCell = RichViewCoreEngine.TRVTableCell;
  TRVTableRow = RichViewCoreEngine.TRVTableRow;
  TRVTableItem = RichViewCoreEngine.TRVTableItem;
  TRVRenderTarget = RichViewCoreEngine.TRVRenderTarget;
  TRVRenderState = RichViewCoreEngine.TRVRenderState;
  TRVLayoutEngine = RichViewCoreEngine.TRVLayoutEngine;

  // Поверхность отрисовки FMX

  TRVFMXRenderTarget = class(TRVRenderTarget)
  private
    fCanvas: TCanvas;
    fLayout: TTextLayout;
    fFontColor: TAlphaColor;
    fFontSize: Single;
    fFontName: TFontName;
    fFontStyle: TFontStyles;
    fDpiScale: Single;
    procedure SyncLayoutFont;
  public
    constructor Create(const aCanvas: TCanvas; const aDpi: Integer = 96);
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

    property Canvas: TCanvas read fCanvas;
  end;

  // Основной визуальный компонент TRichView (FMX)

  TRichViewFMX = class;

  TRVJumpEvent = procedure(const aSender: TRichViewFMX; const aId: Integer) of object;
  TRVMouseMoveEvent = procedure(const aSender: TRichViewFMX; const aId: Integer) of object;
  TRVSaveComponentToFileEvent = procedure(const aSender: TRichViewFMX; const aPath: string; const aSaveMe: TPersistent; const aSaveFormat: TRVSaveFormat; var aOutStr: string) of object;
  TRVURLNeededEvent = procedure(const aSender: TRichViewFMX; const aId: Integer; var aUrl: string) of object;
  TRVDblClickEvent = procedure(const aSender: TRichViewFMX; const aClickedWord: string; const aStyle: Integer) of object;
  TRVRightClickEvent = procedure(const aSender: TRichViewFMX; const aClickedWord: string; const aStyle: Integer; const aX, aY: Single) of object;

  TRichViewFMX = class(TScrollBox)
  private
    fEngine: TRVLayoutEngine;
    fStyle: TRVStyleFMX;
    fDisplayOptions: TRVDisplayOptions;
    fClientTextWidth: Boolean;
    fAllowSelection: Boolean;
    fSingleClick: Boolean;
    fDelimiters: string;
    fFirstJumpNo: Integer;
    fMaxTextWidth: Integer;
    fMinTextWidth: Integer;
    fLeftMargin: Integer;
    fRightMargin: Integer;
    fBackBitmap: TBitmap;
    fBackgroundStyle: TRVBackgroundStyle;

    fOnJump: TRVJumpEvent;
    fOnRVMouseMove: TRVMouseMoveEvent;
    fOnSaveComponentToFile: TRVSaveComponentToFileEvent;
    fOnUrlNeeded: TRVURLNeededEvent;
    fOnRVDblClick: TRVDblClickEvent;
    fOnRVRightClick: TRVRightClickEvent;
    fOnSelect: TNotifyEvent;
    fOnResized: TNotifyEvent;
    fOnVScrolled: TNotifyEvent;

    fDrawHover: Boolean;
    fSelecting: Boolean;
    fSelStartNo, fSelEndNo, fSelStartOffs, fSelEndOffs: Integer;
    fLastJumpMovedAbove, fLastItemFormatted: Integer;
    fLastJumpDowned: Integer;
    fXClicked, fYClicked: Single;
    fSkipFormatting: Boolean;
    fLastBaseline: Integer;

    procedure InvalidateJumpRect(const aId: Integer);
    function FindDrawItemAtPos(const aX, aY: Integer): Integer;
    procedure FindItemForSel(const aX, aY: Integer; var aNo, aOffset: Integer);
    function GetLineCount: Integer;
    procedure GetSelBounds(var aStartNo, aEndNo, aStartOffset, aEndOffset: Integer);
    procedure StoreSelBounds(var aStartNo, aEndNo, aStartOffset, aEndOffset: Integer);
    procedure RestoreSelBounds(const aStartNo, aEndNo, aStartOffset, aEndOffs: Integer);
    function GetFirstLineVisible: Integer;
    function GetLastLineVisible: Integer;
    function GetDrawLineNo(const aBoundLine: Integer; const aIsFirst: Boolean): Integer;
    function GetVScrollPos: Integer;
    procedure SetVScrollPos(const aPos: Integer);
    function GetVScrollMax: Integer;

    procedure FormatInternal(const aOnlyResized: Boolean; const aDepth: Integer; const aOnlyTail: Boolean);
    procedure AdjustChildrenCoords;
    procedure SetBackBitmap(const aValue: TBitmap);
    procedure DrawBack(const aTarget: TRVFMXRenderTarget; const aViewRect: TRect; const aWidth, aHeight: Integer);
    procedure SetBackgroundStyle(const aValue: TRVBackgroundStyle);
    function FindClickedWord(var aClickedWord: string; var aStyleNo: Integer): Boolean;

    procedure ViewportPositionChangeHandler(Sender: TObject; const OldViewportPosition, NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
    procedure ContentPaintingHandler(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
    procedure Resize; override;
    procedure Paint; override;
    function DoCalcContentBounds: TRectF; override;
    procedure MouseMove(aShift: TShiftState; aX, aY: Single); override;
    procedure MouseUp(aButton: TMouseButton; aShift: TShiftState; aX, aY: Single); override;
    procedure MouseDown(aButton: TMouseButton; aShift: TShiftState; aX, aY: Single); override;
    procedure DblClick; override;
    procedure DoMouseLeave; override;
    procedure KeyDown(var aKey: Word; var aKeyChar: WideChar; aShift: TShiftState); override;
    procedure Loaded; override;

    function GetNextFileName(const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions): string; virtual;
    function GetDesignCaption: string; virtual;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;

    procedure ScrollToY(const aY: Integer);

    // Наполнение документа
    procedure AddFromNewLine(const aText: string; const aStyleNo: Integer);
    procedure Add(const aText: string; const aStyleNo: Integer);
    procedure AddCenterLine(const aText: string; const aStyleNo: Integer);
    procedure AddText(const aText: string; const aStyleNo: Integer);
    procedure AddTextFromNewLine(const aText: string; const aStyleNo: Integer);
    procedure AddBreak;
    function AddCheckPoint: Integer;
    function AddNamedCheckPoint(const aCpName: string): Integer;
    function GetCheckPointY(const aNo: Integer): Integer;
    function GetJumpPointY(const aNo: Integer): Integer;
    procedure AddPicture(const aBitmap: TBitmap; const aOwnsBitmap: Boolean = True);
    procedure AddHotSpot(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
    procedure AddBullet(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
    procedure AddControl(const aControl: TControl; const aCenter: Boolean; const aOwnsControl: Boolean = True);
    function AddTable: TRVTableItem;

    function GetMaxPictureWidth: Integer;
    procedure Clear;
    procedure Format;
    procedure FormatTail;
    procedure AppendFrom(const aSource: TRichViewFMX);
    function GetLastCP: Integer;
    procedure DeleteSection(const aCpName: string);
    procedure DeleteLines(const aFirstLine: Integer; aCount: Integer);

    // Выделение и буфер обмена
    procedure CopyText;
    function GetSelText: string;
    function SelectionExists: Boolean;
    procedure Deselect;
    procedure SelectAll;

    function SavePicture(const aDocumentSaveFormat: TRVSaveFormat; const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions; const aBitmap: TBitmap): string; virtual;
    function SaveHTML(const aFileName, aTitle, aImagesPrefix: string; const aOptions: TRVSaveOptions): Boolean;
    function SaveText(const aFileName: string; const aLineWidth: Integer): Boolean;

    property Engine: TRVLayoutEngine read fEngine;
    property DisplayOptions: TRVDisplayOptions read fDisplayOptions write fDisplayOptions;
    property ClientTextWidth: Boolean read fClientTextWidth write fClientTextWidth;
    property LineCount: Integer read GetLineCount;
    property FirstLineVisible: Integer read GetFirstLineVisible;
    property LastLineVisible: Integer read GetLastLineVisible;
    property VScrollPos: Integer read GetVScrollPos write SetVScrollPos;
    property VScrollMax: Integer read GetVScrollMax;
  published
    property Align;
    property Anchors;
    property Position;
    property Size;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property PopupMenu;
    property OnClick;
    property OnKeyDown;
    property OnKeyUp;
    property FirstJumpNo: Integer read fFirstJumpNo write fFirstJumpNo default 0;
    property OnJump: TRVJumpEvent read fOnJump write fOnJump;
    property OnRVMouseMove: TRVMouseMoveEvent read fOnRVMouseMove write fOnRVMouseMove;
    property OnSaveComponentToFile: TRVSaveComponentToFileEvent read fOnSaveComponentToFile write fOnSaveComponentToFile;
    property OnURLNeeded: TRVURLNeededEvent read fOnUrlNeeded write fOnUrlNeeded;
    property OnRVDblClick: TRVDblClickEvent read fOnRVDblClick write fOnRVDblClick;
    property OnRVRightClick: TRVRightClickEvent read fOnRVRightClick write fOnRVRightClick;
    property OnSelect: TNotifyEvent read fOnSelect write fOnSelect;
    property OnResized: TNotifyEvent read fOnResized write fOnResized;
    property OnVScrolled: TNotifyEvent read fOnVScrolled write fOnVScrolled;
    property Style: TRVStyleFMX read fStyle write fStyle;
    property MaxTextWidth: Integer read fMaxTextWidth write fMaxTextWidth default 0;
    property MinTextWidth: Integer read fMinTextWidth write fMinTextWidth default 0;
    property LeftMargin: Integer read fLeftMargin write fLeftMargin default 5;
    property RightMargin: Integer read fRightMargin write fRightMargin default 5;
    property BackgroundBitmap: TBitmap read fBackBitmap write SetBackBitmap;
    property BackgroundStyle: TRVBackgroundStyle read fBackgroundStyle write SetBackgroundStyle default bsNoBitmap;
    property Delimiters: string read fDelimiters write fDelimiters;
    property AllowSelection: Boolean read fAllowSelection write fAllowSelection default True;
    property SingleClick: Boolean read fSingleClick write fSingleClick default False;
  end;

  // Кроссплатформенный компонент постраничной разбивки и предпросмотра (FMX)

  TRVPrintPreviewEvent = procedure(const aSender: TObject; const aPageCompleted: Integer; const aStep: TRVPrintingStep) of object;

  TRVPrintFMX = class(TComponent)
  private
    fEngine: TRVLayoutEngine;
    fPages: TObjectList;
    fOnFormatting: TRVPrintPreviewEvent;
    fLeftMarginMM: Integer;
    fRightMarginMM: Integer;
    fTopMarginMM: Integer;
    fBottomMarginMM: Integer;
    fPageWidthMM: Integer;
    fPageHeightMM: Integer;
    fPageWidthPx: Integer;
    fPageHeightPx: Integer;
    fMarginLeftPx: Integer;
    fMarginTopPx: Integer;

    function GetPagesCount: Integer;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;

    procedure AssignSource(const aSource: TRichViewFMX);
    function FormatPages(const aDisplayOptions: TRVDisplayOptions; const aDpi: Integer = 96): Integer;
    procedure MakePreview(const aPageNo: Integer; const aBmp: TBitmap; const aDpi: Integer = 96);
    procedure Clear;

    property PagesCount: Integer read GetPagesCount;
  published
    property LeftMarginMM: Integer read fLeftMarginMM write fLeftMarginMM default 20;
    property RightMarginMM: Integer read fRightMarginMM write fRightMarginMM default 20;
    property TopMarginMM: Integer read fTopMarginMM write fTopMarginMM default 20;
    property BottomMarginMM: Integer read fBottomMarginMM write fBottomMarginMM default 20;
    property PageWidthMM: Integer read fPageWidthMM write fPageWidthMM default 210;
    property PageHeightMM: Integer read fPageHeightMM write fPageHeightMM default 297;
    property OnFormatting: TRVPrintPreviewEvent read fOnFormatting write fOnFormatting;
  end;


function RVColorToAlphaColor(const aColor: TRVColor): TAlphaColor;
function AlphaColorToRVColor(const aColor: TAlphaColor): TRVColor;

implementation

function RVFontSizePtToDip(const aPoints: Integer): Single;
begin
  Result := aPoints * (96.0 / 72.0);
end;

{ Конвертация платформенно-независимого TRVColor (0x00BBGGRR) <-> TAlphaColor (0xAARRGGBB) }

function RVColorToAlphaColor(const aColor: TRVColor): TAlphaColor;
var
  lRec: TAlphaColorRec;
begin
  if aColor = rvclNone then
  begin
    Result := TAlphaColorRec.Null;
    Exit;
  end;

  lRec.R := aColor and $FF;
  lRec.G := (aColor shr 8) and $FF;
  lRec.B := (aColor shr 16) and $FF;
  lRec.A := $FF;
  Result := TAlphaColor(lRec);
end;

function AlphaColorToRVColor(const aColor: TAlphaColor): TRVColor;
var
  lRec: TAlphaColorRec;
begin
  if aColor = TAlphaColorRec.Null then
  begin
    Result := rvclNone;
    Exit;
  end;

  lRec := TAlphaColorRec(aColor);
  Result := TRVColor(lRec.R) or (TRVColor(lRec.G) shl 8) or (TRVColor(lRec.B) shl 16);
end;

{ TRVFMXRenderTarget }

constructor TRVFMXRenderTarget.Create(const aCanvas: TCanvas; const aDpi: Integer);
begin
  inherited Create;
  fCanvas := aCanvas;
  fLayout := TTextLayoutManager.DefaultTextLayout.Create;
  fLayout.WordWrap := False;
  fFontName := 'Arial';
  fFontSize := RVFontSizePtToDip(10) * fDpiScale;
  fFontStyle := [];
  fFontColor := TAlphaColorRec.Black;
  fDpiScale := aDpi / 96.0;
end;

destructor TRVFMXRenderTarget.Destroy;
begin
  fLayout.Free;
  inherited Destroy;
end;

procedure TRVFMXRenderTarget.SyncLayoutFont;
begin
  fLayout.BeginUpdate;
  try
    fLayout.Font.Family := fFontName;
    fLayout.Font.Size := fFontSize;
    fLayout.Font.Style := fFontStyle;
    fLayout.Color := fFontColor;
  finally
    fLayout.EndUpdate;
  end;

  if Assigned(fCanvas) then
  begin
    fCanvas.Font.Family := fFontName;
    fCanvas.Font.Size := fFontSize;
    fCanvas.Font.Style := fFontStyle;
  end;
end;

function TRVFMXRenderTarget.ScaleX(const aScreenPixels: Integer): Integer;
begin
  Result := Round(aScreenPixels * fDpiScale);
end;

function TRVFMXRenderTarget.ScaleY(const aScreenPixels: Integer): Integer;
begin
  Result := Round(aScreenPixels * fDpiScale);
end;

procedure TRVFMXRenderTarget.SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TRVColor);
var
  lStyle: TFontStyles;
begin
  fFontName := aFontInfo.FontName;
  fFontSize := RVFontSizePtToDip(aFontInfo.Size) * fDpiScale;
  lStyle := [];
  if aFontInfo.Bold then Include(lStyle, TFontStyle.fsBold);
  if aFontInfo.Italic then Include(lStyle, TFontStyle.fsItalic);
  if aFontInfo.Underline then Include(lStyle, TFontStyle.fsUnderline);
  if aFontInfo.StrikeOut then Include(lStyle, TFontStyle.fsStrikeOut);
  fFontStyle := lStyle;

  if aColorOverride <> rvclNone then
    fFontColor := RVColorToAlphaColor(aColorOverride)
  else
    fFontColor := RVColorToAlphaColor(aFontInfo.Color);

  SyncLayoutFont;
end;

procedure TRVFMXRenderTarget.GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer);
var
  lTotalH: Integer;
begin
  fLayout.BeginUpdate;
  try
    fLayout.Text := 'Ay';
  finally
    fLayout.EndUpdate;
  end;

  lTotalH := Ceil(fLayout.TextHeight);
  if lTotalH <= 0 then
    lTotalH := Ceil(fFontSize * 1.35);

  aDescent := Max(2, Round(lTotalH * 0.22));
  aAscent := lTotalH - aDescent;
  aExternalLeading := 0;
end;

procedure TRVFMXRenderTarget.MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer);
var
  lLow, lHigh, lMid, lLen: Integer;
  lSub: string;
  lW: Single;
begin
  aFitCount := 0;
  aTextWidth := 0;
  aTextHeight := 0;
  lLen := Length(aText);
  if lLen = 0 then
    Exit;

  fLayout.BeginUpdate;
  try
    fLayout.Text := aText;
  finally
    fLayout.EndUpdate;
  end;

  aTextHeight := Ceil(fLayout.TextHeight);
  lW := fLayout.TextWidth;

  if (aMaxWidth <= 0) or (Ceil(lW) <= aMaxWidth) then
  begin
    aFitCount := lLen;
    aTextWidth := Ceil(lW);
    Exit;
  end;

  lLow := 1;
  lHigh := lLen;
  while lLow <= lHigh do
  begin
    lMid := (lLow + lHigh) div 2;
    lSub := Copy(aText, 1, lMid);
    fLayout.BeginUpdate;
    try
      fLayout.Text := lSub;
    finally
      fLayout.EndUpdate;
    end;

    if Ceil(fLayout.TextWidth) <= aMaxWidth then
    begin
      aFitCount := lMid;
      aTextWidth := Ceil(fLayout.TextWidth);
      lLow := lMid + 1;
    end
    else
      lHigh := lMid - 1;
  end;
end;

function TRVFMXRenderTarget.GetTextWidth(const aText: string): Integer;
begin
  if aText = '' then
  begin
    Result := 0;
    Exit;
  end;

  fLayout.BeginUpdate;
  try
    fLayout.Text := aText;
  finally
    fLayout.EndUpdate;
  end;

  Result := Ceil(fLayout.TextWidth);
end;

procedure TRVFMXRenderTarget.DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TRVColor; const aTransparent: Boolean);
var
  lRect: TRectF;
  lW, lH: Single;
begin
  if (aText = '') or not Assigned(fCanvas) then
    Exit;

  fLayout.BeginUpdate;
  try
    fLayout.Text := aText;
  finally
    fLayout.EndUpdate;
  end;

  lW := fLayout.TextWidth + 2;
  lH := fLayout.TextHeight + 2;
  lRect := RectF(aX, aY, aX + lW, aY + lH);

  if (not aTransparent) and (aBgColor <> rvclNone) then
  begin
    fCanvas.Fill.Kind := TBrushKind.Solid;
    fCanvas.Fill.Color := RVColorToAlphaColor(aBgColor);
    fCanvas.FillRect(RectF(aX, aY, aX + Ceil(fLayout.TextWidth), aY + Ceil(fLayout.TextHeight)), 0, 0, [], 1.0);
  end;

  fCanvas.Fill.Kind := TBrushKind.Solid;
  fCanvas.Fill.Color := fFontColor;
  fCanvas.FillText(lRect, aText, False, 1.0, [], TTextAlign.Leading, TTextAlign.Leading);
end;

procedure TRVFMXRenderTarget.GetObjectSize(const aStyleNo: Integer; const aObj: TPersistent; const aImgNo: Integer; var aWidth, aHeight: Integer);
var
  lImgSize: TSizeF;
begin
  aWidth := 0;
  aHeight := 0;
  if not Assigned(aObj) then
    Exit;

  case aStyleNo of
    rvsComponent:
      begin
        aWidth := Round(TControl(aObj).Width);
        aHeight := Round(TControl(aObj).Height);
      end;
    rvsPicture:
      begin
        aWidth := TBitmap(aObj).Width;
        aHeight := TBitmap(aObj).Height;
      end;
    rvsHotSpot, rvsBullet:
      begin
        lImgSize := TSizeF.Create(16, 16);
        TCustomImageList(aObj).BestSize(aImgNo, lImgSize);
        aWidth := Round(lImgSize.cx);
        aHeight := Round(lImgSize.cy);
      end;
  end;
end;

procedure TRVFMXRenderTarget.DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aGraphic: TPersistent);
var
  lBitmap: TBitmap;
begin
  if Assigned(fCanvas) and (aGraphic is TBitmap) then
  begin
    lBitmap := TBitmap(aGraphic);
    if not lBitmap.IsEmpty then
      fCanvas.DrawBitmap(
        lBitmap,
        RectF(0, 0, lBitmap.Width, lBitmap.Height),
        RectF(aX, aY, aX + aWidth, aY + aHeight),
        1.0);
  end;
end;

procedure TRVFMXRenderTarget.DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TPersistent; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TRVColor);
begin
  if not Assigned(fCanvas) or not (aImageList is TCustomImageList) then
    Exit;

  if aSelected and (aSelColor <> rvclNone) then
    FillRect(Rect(aX, aY, aX + aWidth, aY + aHeight), aSelColor);

  TCustomImageList(aImageList).Draw(fCanvas, RectF(aX, aY, aX + aWidth, aY + aHeight), aImageIndex, 1.0);
end;

procedure TRVFMXRenderTarget.DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TRVColor);
begin
  if not Assigned(fCanvas) or (aColor = rvclNone) then
    Exit;

  fCanvas.Stroke.Kind := TBrushKind.Solid;
  fCanvas.Stroke.Color := RVColorToAlphaColor(aColor);
  fCanvas.Stroke.Thickness := 1.0;
  fCanvas.DrawLine(PointF(aX1 + 0.5, aY1 + 0.5), PointF(aX2 + 0.5, aY2 + 0.5), 1.0);
end;

procedure TRVFMXRenderTarget.FillRect(const aRect: TRect; const aColor: TRVColor);
begin
  if not Assigned(fCanvas) or (aColor = rvclNone) then
    Exit;

  fCanvas.Fill.Kind := TBrushKind.Solid;
  fCanvas.Fill.Color := RVColorToAlphaColor(aColor);
  fCanvas.FillRect(RectF(aRect.Left, aRect.Top, aRect.Right, aRect.Bottom), 0, 0, [], 1.0);
end;

{ TRichViewFMX }

constructor TRichViewFMX.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);

  fEngine := TRVLayoutEngine.Create(True);
  fBackBitmap := TBitmap.Create;
  fDisplayOptions := [rvdoImages, rvdoComponents, rvdoBullets];
  fClientTextWidth := False;
  fLeftMargin := 5;
  fRightMargin := 5;
  fMaxTextWidth := 0;
  fMinTextWidth := 0;
  fBackgroundStyle := bsNoBitmap;
  fFirstJumpNo := 0;
  fDelimiters := ' .;,:(){}"';
  fAllowSelection := True;
  fSingleClick := False;

  fLastJumpMovedAbove := -1;
  fLastJumpDowned := -1;
  fLastItemFormatted := -1;
  fLastBaseline := 0;
  fSkipFormatting := False;
  fDrawHover := False;
  fSelecting := False;
  fSelStartNo := -1;
  fSelEndNo := -1;
  fSelStartOffs := 0;
  fSelEndOffs := 0;

  CanFocus := True;
  TabStop := True;
  Width := 200;
  Height := 120;

  OnViewportPositionChange := ViewportPositionChangeHandler;
  if Assigned(Content) then
    Content.OnPainting := ContentPaintingHandler;
end;

destructor TRichViewFMX.Destroy;
begin
  Clear;
  fBackBitmap.Free;
  fEngine.Free;
  inherited Destroy;
end;

function TRichViewFMX.GetDesignCaption: string;
begin
  Result := ClassName + ' FMX v' + RICHVIEW_VERSION;
end;

procedure TRichViewFMX.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fStyle) then
    Style := nil;
end;

procedure TRichViewFMX.Loaded;
begin
  inherited Loaded;
  Format;
end;

procedure TRichViewFMX.Clear;
var
  i: Integer;
  lItem: TRVItem;
begin
  Deselect;
  for i := 0 to fEngine.ItemCount - 1 do
  begin
    lItem := fEngine.Items[i];
    if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) then
      TControl(lItem.Obj).Parent := nil;
  end;
  fEngine.Clear;
  fLastItemFormatted := -1;
  fLastBaseline := 0;
  ViewportPosition := PointF(0, 0);
  RealignContent;
  Repaint;
end;

procedure TRichViewFMX.AddFromNewLine(const aText: string; const aStyleNo: Integer);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.Text := aText;
  lItem.StyleNo := aStyleNo;
  lItem.SameAsPrev := False;
  lItem.Center := False;
  fEngine.ItemList.Add(lItem);
end;

procedure TRichViewFMX.Add(const aText: string; const aStyleNo: Integer);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.Text := aText;
  lItem.StyleNo := aStyleNo;
  lItem.SameAsPrev := (fEngine.ItemCount <> 0);
  lItem.Center := False;
  fEngine.ItemList.Add(lItem);
end;

procedure TRichViewFMX.AddCenterLine(const aText: string; const aStyleNo: Integer);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.Text := aText;
  lItem.StyleNo := aStyleNo;
  lItem.SameAsPrev := False;
  lItem.Center := True;
  fEngine.ItemList.Add(lItem);
end;

procedure TRichViewFMX.AddText(const aText: string; const aStyleNo: Integer);
var
  lTemp: string;
  p: Integer;
begin
  lTemp := AdjustLineBreaks(aText);
  p := Pos(#13#10, lTemp);
  if p = 0 then
  begin
    if lTemp <> '' then
      Add(lTemp, aStyleNo);
    Exit;
  end;
  Add(Copy(lTemp, 1, p - 1), aStyleNo);
  Delete(lTemp, 1, p + 1);
  while lTemp <> '' do
  begin
    p := Pos(#13#10, lTemp);
    if p = 0 then
    begin
      AddFromNewLine(lTemp, aStyleNo);
      Break;
    end;
    AddFromNewLine(Copy(lTemp, 1, p - 1), aStyleNo);
    Delete(lTemp, 1, p + 1);
  end;
end;

procedure TRichViewFMX.AddTextFromNewLine(const aText: string; const aStyleNo: Integer);
var
  lTemp: string;
  p: Integer;
begin
  lTemp := AdjustLineBreaks(aText);
  p := Pos(#13#10, lTemp);
  if p = 0 then
  begin
    AddFromNewLine(lTemp, aStyleNo);
    Exit;
  end;
  while lTemp <> '' do
  begin
    p := Pos(#13#10, lTemp);
    if p = 0 then
    begin
      AddFromNewLine(lTemp, aStyleNo);
      Break;
    end;
    AddFromNewLine(Copy(lTemp, 1, p - 1), aStyleNo);
    Delete(lTemp, 1, p + 1);
  end;
end;

procedure TRichViewFMX.AddBreak;
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsBreak;
  fEngine.ItemList.Add(lItem);
end;

function TRichViewFMX.AddNamedCheckPoint(const aCpName: string): Integer;
var
  lItem: TRVItem;
  lCp: TRVCheckPointInfo;
begin
  lItem := TRVItem.Create;
  lItem.Text := aCpName;
  lItem.StyleNo := rvsCheckPoint;
  fEngine.ItemList.Add(lItem);

  lCp := TRVCheckPointInfo.Create;
  lCp.Y := 0;
  lCp.ItemNo := fEngine.ItemCount - 1;
  lCp.Name := aCpName;
  Result := fEngine.AddCheckPoint(lCp);
end;

function TRichViewFMX.AddCheckPoint: Integer;
begin
  Result := AddNamedCheckPoint('');
end;

function TRichViewFMX.GetCheckPointY(const aNo: Integer): Integer;
begin
  if (aNo >= 0) and (aNo < fEngine.CheckPointCount) then
    Result := fEngine.CheckPoints[aNo].Y
  else
    Result := 0;
end;

function TRichViewFMX.GetJumpPointY(const aNo: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to fEngine.JumpCount - 1 do
    if fEngine.Jumps[i].Id = aNo - fFirstJumpNo then
    begin
      Result := fEngine.Jumps[i].Bounds.Top;
      Exit;
    end;
end;

procedure TRichViewFMX.AddPicture(const aBitmap: TBitmap; const aOwnsBitmap: Boolean);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsPicture;
  lItem.Obj := aBitmap;
  lItem.OwnsObj := aOwnsBitmap;
  lItem.SameAsPrev := False;
  lItem.Center := False;
  fEngine.ItemList.Add(lItem);
end;

procedure TRichViewFMX.AddHotSpot(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsHotSpot;
  lItem.Obj := aImageList;
  lItem.OwnsObj := False;
  lItem.ImgNo := aImageNo;
  lItem.SameAsPrev := not aFromNewLine;
  fEngine.ItemList.Add(lItem);
end;

procedure TRichViewFMX.AddBullet(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsBullet;
  lItem.Obj := aImageList;
  lItem.OwnsObj := False;
  lItem.ImgNo := aImageNo;
  lItem.SameAsPrev := not aFromNewLine;
  fEngine.ItemList.Add(lItem);
end;

procedure TRichViewFMX.AddControl(const aControl: TControl; const aCenter: Boolean; const aOwnsControl: Boolean);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsComponent;
  lItem.Obj := aControl;
  lItem.OwnsObj := aOwnsControl;
  lItem.SameAsPrev := False;
  lItem.Center := aCenter;
  fEngine.ItemList.Add(lItem);

  aControl.Parent := Self;
end;

function TRichViewFMX.AddTable: TRVTableItem;
var
  lItem: TRVItem;
begin
  Result := TRVTableItem.Create;
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsTable;
  lItem.Obj := Result;
  lItem.OwnsObj := True;
  lItem.SameAsPrev := False;
  lItem.Center := False;
  fEngine.ItemList.Add(lItem);
end;

function TRichViewFMX.GetMaxPictureWidth: Integer;
var
  lItem: TRVItem;
  i, lWidth: Integer;
begin
  Result := 0;
  for i := 0 to fEngine.ItemCount - 1 do
  begin
    lItem := fEngine.Items[i];
    if (lItem.StyleNo = rvsPicture) and Assigned(lItem.Obj) then
    begin
      lWidth := TBitmap(lItem.Obj).Width;
      if lWidth > Result then
        Result := lWidth;
    end
    else if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) then
    begin
      lWidth := Round(TControl(lItem.Obj).Width);
      if lWidth > Result then
        Result := lWidth;
    end
    else if (lItem.StyleNo = rvsTable) and Assigned(lItem.Obj) then
    begin
      lWidth := TRVTableItem(lItem.Obj).TotalWidth;
      if lWidth > Result then
        Result := lWidth;
    end;
  end;
end;

function TRichViewFMX.GetLineCount: Integer;
begin
  Result := fEngine.ItemCount;
end;

function TRichViewFMX.GetLastCP: Integer;
begin
  Result := fEngine.CheckPointCount - 1;
end;

procedure TRichViewFMX.AppendFrom(const aSource: TRichViewFMX);
var
  i: Integer;
  lBmp: TBitmap;
  lItem: TRVItem;
begin
  fEngine.ClearTemporal;
  for i := 0 to aSource.Engine.ItemCount - 1 do
  begin
    lItem := aSource.Engine.Items[i];
    case lItem.StyleNo of
      rvsBreak: AddBreak;
      rvsCheckPoint: AddNamedCheckPoint(lItem.Text);
      rvsPicture:
        begin
          lBmp := TBitmap.Create;
          lBmp.Assign(lItem.Obj);
          AddPicture(lBmp, True);
        end;
      rvsHotSpot: AddHotSpot(lItem.ImgNo, TCustomImageList(lItem.Obj), not lItem.SameAsPrev);
      rvsBullet: AddBullet(lItem.ImgNo, TCustomImageList(lItem.Obj), not lItem.SameAsPrev);
      rvsComponent: ;
      rvsTable:
        AddTable.Assign(lItem.Obj);
    else
      if lItem.Center then
        AddCenterLine(lItem.Text, lItem.StyleNo)
      else if lItem.SameAsPrev then
        Add(lItem.Text, lItem.StyleNo)
      else
        AddFromNewLine(lItem.Text, lItem.StyleNo);
    end;
  end;
end;

procedure TRichViewFMX.DeleteLines(const aFirstLine: Integer; aCount: Integer);
var
  i: Integer;
  lItem: TRVItem;
begin
  if (aFirstLine < 0) or (aFirstLine >= fEngine.ItemCount) or (aCount <= 0) then
    Exit;
  Deselect;
  if aFirstLine + aCount > fEngine.ItemCount then
    aCount := fEngine.ItemCount - aFirstLine;

  for i := aFirstLine to aFirstLine + aCount - 1 do
  begin
    lItem := fEngine.Items[i];
    if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) then
      TControl(lItem.Obj).Parent := nil;
  end;

  for i := 1 to aCount do
    fEngine.ItemList.Delete(aFirstLine);

  fLastItemFormatted := -1;
  fLastBaseline := 0;
end;

procedure TRichViewFMX.DeleteSection(const aCpName: string);
var
  i, j, lStartNo, lEndNo: Integer;
begin
  for i := 0 to fEngine.CheckPointCount - 1 do
    if fEngine.CheckPoints[i].Name = aCpName then
    begin
      lStartNo := fEngine.CheckPoints[i].ItemNo;
      lEndNo := fEngine.ItemCount - 1;
      for j := i + 1 to fEngine.CheckPointCount - 1 do
        if fEngine.CheckPoints[j].Name <> '' then
        begin
          lEndNo := fEngine.CheckPoints[j].ItemNo - 1;
          Break;
        end;
      DeleteLines(lStartNo, lEndNo - lStartNo + 1);
      Exit;
    end;
end;

procedure TRichViewFMX.Resize;
begin
  inherited Resize;
  FormatInternal(True, 0, False);
  if Assigned(fOnResized) then
    fOnResized(Self);
end;

function TRichViewFMX.DoCalcContentBounds: TRectF;
var
  lContentW, lContentH: Single;
begin
  lContentW := Max(Width, fEngine.TextWidth + fLeftMargin + fRightMargin);
  lContentH := Max(Height, fEngine.TextHeight);
  Result := RectF(0, 0, lContentW, lContentH);
end;

procedure TRichViewFMX.ScrollToY(const aY: Integer);
var
  lTargetY: Single;
begin
  lTargetY := EnsureRange(aY, 0, Max(0, fEngine.TextHeight - Height));
  ViewportPosition := PointF(ViewportPosition.X, lTargetY);
end;

function TRichViewFMX.GetVScrollPos: Integer;
begin
  Result := Round(ViewportPosition.Y);
end;

procedure TRichViewFMX.SetVScrollPos(const aPos: Integer);
begin
  ScrollToY(aPos);
end;

function TRichViewFMX.GetVScrollMax: Integer;
begin
  Result := Max(0, Round(fEngine.TextHeight - Height));
end;

procedure TRichViewFMX.Format;
begin
  FormatInternal(False, 0, False);
end;

procedure TRichViewFMX.FormatTail;
begin
  FormatInternal(False, 0, True);
end;

procedure TRichViewFMX.FormatInternal(const aOnlyResized: Boolean; const aDepth: Integer; const aOnlyTail: Boolean);
var
  lTarget: TRVFMXRenderTarget;
  lMaxW, lOldY, lOldTextWidth, lStartItem, lClientW: Integer;
  lStartNo, lEndNo, lStartOffs, lEndOffs: Integer;
begin
  if (csDesigning in ComponentState) or (not Assigned(fStyle)) or fSkipFormatting or (aDepth > 1) then
    Exit;

  fSkipFormatting := True;
  try
    if aDepth = 0 then
      StoreSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);

    lOldY := Round(ViewportPosition.Y);
    lOldTextWidth := fEngine.TextWidth;
    lClientW := Round(Width);
    if Assigned(VScrollBar) and VScrollBar.Visible then
      Dec(lClientW, Round(VScrollBar.Width));

    lMaxW := lClientW - (fLeftMargin + fRightMargin);
    if GetMaxPictureWidth > lMaxW then
      lMaxW := GetMaxPictureWidth;
    if lMaxW < fMinTextWidth then
      lMaxW := fMinTextWidth;

    if fClientTextWidth then
    begin
      fEngine.TextWidth := lClientW - (fLeftMargin + fRightMargin);
      if fEngine.TextWidth < fMinTextWidth then
        fEngine.TextWidth := fMinTextWidth;
    end
    else
    begin
      if (lMaxW > fMaxTextWidth) and (fMaxTextWidth > 0) then
        fEngine.TextWidth := fMaxTextWidth
      else
        fEngine.TextWidth := lMaxW;
    end;

    fEngine.Style := fStyle;
    fEngine.DisplayOptions := fDisplayOptions;
    fEngine.LeftMargin := fLeftMargin;
    fEngine.RightMargin := fRightMargin;

    if not (aOnlyResized and (fEngine.TextWidth = lOldTextWidth)) then
    begin
      if aOnlyTail then
        lStartItem := fLastItemFormatted + 1
      else
      begin
        lStartItem := 0;
        fLastBaseline := 0;
      end;

      lTarget := TRVFMXRenderTarget.Create(Canvas);
      try
        fEngine.Format(lTarget, fEngine.TextWidth, lStartItem, fLastBaseline);
      finally
        lTarget.Free;
      end;
    end;

    RealignContent;
    AdjustChildrenCoords;

    if aOnlyResized then
      ScrollToY(lOldY);
    if aOnlyTail then
      ScrollToY(fEngine.TextHeight);
    if aDepth = 0 then
      RestoreSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);

    fLastItemFormatted := fEngine.ItemCount - 1;
    Repaint;
  finally
    fSkipFormatting := False;
  end;
end;

procedure TRichViewFMX.AdjustChildrenCoords;
var
  i: Integer;
  lDrawItem: TRVDrawItem;
  lItem: TRVItem;
begin
  for i := 0 to fEngine.DrawItemCount - 1 do
  begin
    lDrawItem := fEngine.DrawItems[i];
    lItem := fEngine.Items[lDrawItem.ItemNo];
    if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) then
    begin
      TControl(lItem.Obj).Position.X := lDrawItem.Left;
      TControl(lItem.Obj).Position.Y := lDrawItem.Top;
    end;
  end;
end;

function TRichViewFMX.GetDrawLineNo(const aBoundLine: Integer; const aIsFirst: Boolean): Integer;
var
  a, b, lMid: Integer;
begin
  if fEngine.DrawItemCount = 0 then
  begin
    Result := 0;
    Exit;
  end;

  if fEngine.DrawItems[0].Top >= aBoundLine then
  begin
    Result := 0;
    Exit;
  end;

  if not aIsFirst and (fEngine.DrawItems[fEngine.DrawItemCount - 1].Top < aBoundLine) then
  begin
    Result := fEngine.DrawItemCount - 1;
    Exit;
  end;

  a := 1;
  b := fEngine.DrawItemCount - 1;
  lMid := a;
  while (b - a) > 1 do
  begin
    lMid := (a + b) div 2;
    if fEngine.DrawItems[lMid].Top >= aBoundLine then
    begin
      if fEngine.DrawItems[lMid - 1].Top < aBoundLine then
        Break;
      b := lMid;
    end
    else
      a := lMid;
  end;

  if lMid >= fEngine.DrawItemCount then
    lMid := fEngine.DrawItemCount - 1;

  if aIsFirst then
  begin
    while (lMid > 0) and not fEngine.DrawItems[lMid].FromNewLine do
      Dec(lMid);
    if lMid > 0 then
      Dec(lMid);
    while (lMid > 0) and not fEngine.DrawItems[lMid].FromNewLine do
      Dec(lMid);
    if lMid > 0 then
      Dec(lMid);
  end
  else
  begin
    while (lMid < fEngine.DrawItemCount - 1) and (fEngine.DrawItems[lMid].Top < aBoundLine) do
      Inc(lMid);
  end;
  Result := lMid;
end;

function TRichViewFMX.GetFirstLineVisible: Integer;
var
  lVisibleIndex: Integer;
begin
  lVisibleIndex := GetDrawLineNo(Round(ViewportPosition.Y), True);
  if lVisibleIndex >= fEngine.DrawItemCount then
    lVisibleIndex := fEngine.DrawItemCount - 1;
  if lVisibleIndex < 0 then
    Result := -1
  else
    Result := fEngine.DrawItems[lVisibleIndex].ItemNo;
end;

function TRichViewFMX.GetLastLineVisible: Integer;
var
  lVisibleIndex: Integer;
begin
  lVisibleIndex := GetDrawLineNo(Round(ViewportPosition.Y + Height), False);
  if lVisibleIndex >= fEngine.DrawItemCount then
    lVisibleIndex := fEngine.DrawItemCount - 1;
  if lVisibleIndex < 0 then
    Result := -1
  else
    Result := fEngine.DrawItems[lVisibleIndex].ItemNo;
end;

procedure TRichViewFMX.SetBackBitmap(const aValue: TBitmap);
begin
  fBackBitmap.Assign(aValue);
  Repaint;
end;

procedure TRichViewFMX.SetBackgroundStyle(const aValue: TRVBackgroundStyle);
begin
  fBackgroundStyle := aValue;
  Repaint;
end;

procedure TRichViewFMX.DrawBack(const aTarget: TRVFMXRenderTarget; const aViewRect: TRect; const aWidth, aHeight: Integer);
var
  i, j, lScrollX, lScrollY: Integer;
  lSrcRect, lDstRect: TRectF;
begin
  if not Assigned(fStyle) then
    Exit;

  if fBackBitmap.IsEmpty or (fBackgroundStyle = bsNoBitmap) then
  begin
    aTarget.FillRect(aViewRect, fStyle.Color);
    Exit;
  end;

  lSrcRect := RectF(0, 0, fBackBitmap.Width, fBackBitmap.Height);
  case fBackgroundStyle of
    bsTiled:
      begin
        lScrollX := Round(ViewportPosition.X);
        lScrollY := Round(ViewportPosition.Y);
        for i := 0 to aHeight div fBackBitmap.Height do
          for j := 0 to aWidth div fBackBitmap.Width do
          begin
            lDstRect := RectF(
              lScrollX + j * fBackBitmap.Width,
              lScrollY + i * fBackBitmap.Height,
              lScrollX + (j + 1) * fBackBitmap.Width,
              lScrollY + (i + 1) * fBackBitmap.Height);
            aTarget.Canvas.DrawBitmap(fBackBitmap, lSrcRect, lDstRect, 1.0);
          end;
      end;

    bsStretched:
      aTarget.Canvas.DrawBitmap(
        fBackBitmap,
        lSrcRect,
        RectF(ViewportPosition.X, ViewportPosition.Y, ViewportPosition.X + aWidth, ViewportPosition.Y + aHeight),
        1.0);

    bsTiledAndScrolled:
      for i := aViewRect.Top div fBackBitmap.Height to aViewRect.Bottom div fBackBitmap.Height do
        for j := aViewRect.Left div fBackBitmap.Width to aViewRect.Right div fBackBitmap.Width do
        begin
          lDstRect := RectF(
            j * fBackBitmap.Width,
            i * fBackBitmap.Height,
            (j + 1) * fBackBitmap.Width,
            (i + 1) * fBackBitmap.Height);
          aTarget.Canvas.DrawBitmap(fBackBitmap, lSrcRect, lDstRect, 1.0);
        end;
  end;
end;

procedure TRichViewFMX.Paint;
begin
  inherited Paint;

  if (csDesigning in ComponentState) or (not Assigned(fStyle)) then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    if Assigned(fStyle) then
      Canvas.Fill.Color := RVColorToAlphaColor(fStyle.Color)
    else
      Canvas.Fill.Color := TAlphaColorRec.White;
    Canvas.FillRect(LocalRect, 0, 0, [], 1.0);

    Canvas.Fill.Color := TAlphaColorRec.Black;
    Canvas.Font.Family := 'Arial';
    Canvas.Font.Size := 12;
    if csDesigning in ComponentState then
      Canvas.FillText(RectF(4, 4, Width - 4, Height - 4), GetDesignCaption, False, 1.0, [], TTextAlign.Leading, TTextAlign.Leading)
    else
      Canvas.FillText(RectF(4, 4, Width - 4, Height - 4), 'Error: Style is not assigned', False, 1.0, [], TTextAlign.Leading, TTextAlign.Leading);

    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := TAlphaColorRec.Silver;
    Canvas.DrawRect(LocalRect, 0, 0, [], 1.0);
  end;
end;

procedure TRichViewFMX.ViewportPositionChangeHandler(Sender: TObject; const OldViewportPosition, NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
begin
  AdjustChildrenCoords;
  Repaint;
  if (OldViewportPosition.Y <> NewViewportPosition.Y) and Assigned(fOnVScrolled) then
    fOnVScrolled(Self);
end;

procedure TRichViewFMX.ContentPaintingHandler(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
var
  lViewRect: TRect;
  lState: TRVRenderState;
  lTarget: TRVFMXRenderTarget;
begin
  if (csDesigning in ComponentState) or (not Assigned(fStyle)) then
    Exit;

  lViewRect := Rect(
    Round(ViewportPosition.X),
    Round(ViewportPosition.Y),
    Round(ViewportPosition.X + Width),
    Round(ViewportPosition.Y + Height));

  lTarget := TRVFMXRenderTarget.Create(Canvas);
  try
    DrawBack(lTarget, lViewRect, Round(Width), Round(Height));

    GetSelBounds(lState.SelStartDrawItem, lState.SelEndDrawItem, lState.SelStartOffs, lState.SelEndOffs);
    lState.HoverJumpID := fLastJumpMovedAbove;
    lState.DrawHover := fDrawHover;

    fEngine.Render(lTarget, lViewRect, 0, 0, lState);
  finally
    lTarget.Free;
  end;
end;

procedure TRichViewFMX.InvalidateJumpRect(const aId: Integer);
begin
  if Assigned(fStyle) then
    Repaint;
end;

procedure TRichViewFMX.DoMouseLeave;
begin
  inherited DoMouseLeave;

  if fDrawHover and (fLastJumpMovedAbove <> -1) then
  begin
    fDrawHover := False;
    InvalidateJumpRect(fLastJumpMovedAbove);
  end;

  if Assigned(fOnRVMouseMove) and (fLastJumpMovedAbove <> -1) then
  begin
    fLastJumpMovedAbove := -1;
    fOnRVMouseMove(Self, -1);
  end;
end;

procedure TRichViewFMX.MouseMove(aShift: TShiftState; aX, aY: Single);
var
  i, lNo, lOffs, lScrollX, lScrollY: Integer;
  lYClamped: Single;
  lJump: TRVJumpInfo;
begin
  inherited MouseMove(aShift, aX, aY);

  lScrollX := Round(ViewportPosition.X);
  lScrollY := Round(ViewportPosition.Y);

  if fSelecting then
  begin
    if aY < 0 then
      ScrollToY(lScrollY - 12)
    else if aY > Height then
      ScrollToY(lScrollY + 12);

    lScrollY := Round(ViewportPosition.Y);
    lYClamped := EnsureRange(aY, 0, Height);
    FindItemForSel(Round(aX) + lScrollX, Round(lYClamped) + lScrollY, lNo, lOffs);
    fSelEndNo := lNo;
    fSelEndOffs := lOffs;
    Repaint;
  end;

  for i := 0 to fEngine.JumpCount - 1 do
  begin
    lJump := fEngine.Jumps[i];
    if (aX >= lJump.Bounds.Left - lScrollX) and (aX <= lJump.Bounds.Right - lScrollX) and
       (aY >= lJump.Bounds.Top - lScrollY) and (aY <= lJump.Bounds.Bottom - lScrollY) then
    begin
      if Assigned(fStyle) then
        Cursor := fStyle.JumpCursor;
      if Assigned(fOnRVMouseMove) and (fLastJumpMovedAbove <> lJump.Id) then
        fOnRVMouseMove(Self, lJump.Id + fFirstJumpNo);

      if fDrawHover and (fLastJumpMovedAbove <> -1) and (fLastJumpMovedAbove <> lJump.Id) then
      begin
        fDrawHover := False;
        InvalidateJumpRect(fLastJumpMovedAbove);
      end;

      fLastJumpMovedAbove := lJump.Id;
      if Assigned(fStyle) and (fStyle.HoverColor <> rvclNone) and (not fDrawHover) then
      begin
        fDrawHover := True;
        InvalidateJumpRect(fLastJumpMovedAbove);
      end;
      Exit;
    end;
  end;

  Cursor := crDefault;
  if fDrawHover and (fLastJumpMovedAbove <> -1) then
  begin
    fDrawHover := False;
    InvalidateJumpRect(fLastJumpMovedAbove);
  end;
  if Assigned(fOnRVMouseMove) and (fLastJumpMovedAbove <> -1) then
  begin
    fLastJumpMovedAbove := -1;
    fOnRVMouseMove(Self, -1);
  end;
  if fSelecting then
    Repaint;
end;

procedure TRichViewFMX.MouseDown(aButton: TMouseButton; aShift: TShiftState; aX, aY: Single);
var
  i, lNo, lStyleNo, lScrollX, lScrollY: Integer;
  lClickedWord: string;
  lJump: TRVJumpInfo;
begin
  if CanFocus then
    SetFocus;

  if aButton <> TMouseButton.mbLeft then
  begin
    inherited MouseDown(aButton, aShift, aX, aY);
    Exit;
  end;

  fXClicked := aX;
  fYClicked := aY;
  fLastJumpDowned := -1;
  lScrollX := Round(ViewportPosition.X);
  lScrollY := Round(ViewportPosition.Y);

  for i := 0 to fEngine.JumpCount - 1 do
  begin
    lJump := fEngine.Jumps[i];
    if (aX >= lJump.Bounds.Left - lScrollX) and (aX <= lJump.Bounds.Right - lScrollX) and
       (aY >= lJump.Bounds.Top - lScrollY) and (aY <= lJump.Bounds.Bottom - lScrollY) then
    begin
      fLastJumpDowned := lJump.Id;
      Break;
    end;
  end;

  if fAllowSelection then
  begin
    FindItemForSel(Round(fXClicked) + lScrollX, Round(fYClicked) + lScrollY, lNo, fSelStartOffs);
    fSelStartNo := lNo;
    fSelEndNo := lNo;
    fSelecting := (lNo <> -1);
    fSelEndOffs := fSelStartOffs;
    Repaint;
  end;

  if fSingleClick and Assigned(fOnRVDblClick) and FindClickedWord(lClickedWord, lStyleNo) then
    fOnRVDblClick(Self, lClickedWord, lStyleNo);

  inherited MouseDown(aButton, aShift, aX, aY);
end;

procedure TRichViewFMX.MouseUp(aButton: TMouseButton; aShift: TShiftState; aX, aY: Single);
var
  i, lStyleNo, lNo, lOffs, lScrollX, lScrollY: Integer;
  lYClamped: Single;
  lClickedWord: string;
  lScreenPt: TPointF;
  lJump: TRVJumpInfo;
begin
  fXClicked := aX;
  fYClicked := aY;
  lScrollX := Round(ViewportPosition.X);
  lScrollY := Round(ViewportPosition.Y);

  if fSelecting and (aButton = TMouseButton.mbLeft) then
  begin
    lYClamped := EnsureRange(aY, 0, Height);
    FindItemForSel(Round(fXClicked) + lScrollX, Round(lYClamped) + lScrollY, lNo, lOffs);
    fSelEndNo := lNo;
    fSelEndOffs := lOffs;
    fSelecting := False;
    Repaint;
    if Assigned(fOnSelect) then
      fOnSelect(Self);
  end;

  if aButton = TMouseButton.mbRight then
  begin
    inherited MouseUp(aButton, aShift, aX, aY);

    if not Assigned(fOnRVRightClick) then
      Exit;

    lScreenPt := LocalToAbsolute(PointF(aX, aY));
    if FindClickedWord(lClickedWord, lStyleNo) then
      fOnRVRightClick(Self, lClickedWord, lStyleNo, lScreenPt.X, lScreenPt.Y);

    Exit;
  end;

  if aButton <> TMouseButton.mbLeft then
  begin
    inherited MouseUp(aButton, aShift, aX, aY);
    Exit;
  end;

  if (fLastJumpDowned <> -1) and Assigned(fOnJump) then
  begin
    for i := 0 to fEngine.JumpCount - 1 do
    begin
      lJump := fEngine.Jumps[i];
      if (fLastJumpDowned = lJump.Id) and
         (aX >= lJump.Bounds.Left - lScrollX) and (aX <= lJump.Bounds.Right - lScrollX) and
         (aY >= lJump.Bounds.Top - lScrollY) and (aY <= lJump.Bounds.Bottom - lScrollY) then
      begin
        fOnJump(Self, lJump.Id + fFirstJumpNo);
        Break;
      end;
    end;
  end;

  fLastJumpDowned := -1;
  inherited MouseUp(aButton, aShift, aX, aY);
end;

procedure TRichViewFMX.DblClick;
var
  lStyleNo: Integer;
  lClickedWord: string;
begin
  inherited DblClick;

  if fSingleClick or (not Assigned(fOnRVDblClick)) then
    Exit;

  if FindClickedWord(lClickedWord, lStyleNo) then
    fOnRVDblClick(Self, lClickedWord, lStyleNo);
end;

function TRichViewFMX.FindDrawItemAtPos(const aX, aY: Integer): Integer;
var
  i, a, b, lMid, lMidTop: Integer;
  lDrawItem: TRVDrawItem;
begin
  Result := -1;
  if fEngine.DrawItemCount = 0 then
    Exit;

  lDrawItem := fEngine.DrawItems[0];
  if (lDrawItem.Top <= aY) and (lDrawItem.Top + lDrawItem.Height > aY) and
     (lDrawItem.Left <= aX) and (lDrawItem.Left + lDrawItem.Width > aX) then
  begin
    Result := 0;
    Exit;
  end;

  a := 1;
  b := fEngine.DrawItemCount - 1;
  while (b - a) > 1 do
  begin
    lMid := (a + b) div 2;
    if fEngine.DrawItems[lMid].Top <= aY then
      a := lMid
    else
      b := lMid;
  end;

  lMid := a;
  lMidTop := fEngine.DrawItems[lMid].Top;
  while (lMid >= 1) and (fEngine.DrawItems[lMid - 1].Top + fEngine.DrawItems[lMid - 1].Height > lMidTop) do
    Dec(lMid);

  for i := 1 to 2 do
  begin
    if lMid >= fEngine.DrawItemCount then
      Break;
    lMidTop := fEngine.DrawItems[lMid].Top + fEngine.DrawItems[lMid].Height - 1;
    while lMid < fEngine.DrawItemCount do
    begin
      lDrawItem := fEngine.DrawItems[lMid];
      if lDrawItem.Top > lMidTop then
        Break;
      if (lDrawItem.Top <= aY) and (lDrawItem.Top + lDrawItem.Height > aY) and
         (lDrawItem.Left <= aX) and (lDrawItem.Left + lDrawItem.Width > aX) then
      begin
        Result := lMid;
        Exit;
      end;
      Inc(lMid);
    end;
  end;
end;

procedure TRichViewFMX.FindItemForSel(const aX, aY: Integer; var aNo, aOffset: Integer);
var
  lStyleNo, i, a, b, lMid, lMidTop, lMidBottom, lMidLeft, lMidRight, lBeginLine, lEndLine: Integer;
  lFitCount, lTextW, lTextH: Integer;
  lDrawItem: TRVDrawItem;
  lItem: TRVItem;
  lSubStr: string;
  lTarget: TRVFMXRenderTarget;
begin
  if fEngine.DrawItemCount = 0 then
  begin
    aNo := -1;
    aOffset := 0;
    Exit;
  end;

  lDrawItem := fEngine.DrawItems[0];
  if lDrawItem.Top + lDrawItem.Height > aY then
    lMid := 0
  else
  begin
    a := 1;
    b := fEngine.DrawItemCount - 1;
    while (b - a) > 1 do
    begin
      lMid := (a + b) div 2;
      if fEngine.DrawItems[lMid].Top <= aY then
        a := lMid
      else
        b := lMid;
    end;
    lMid := a;
    if fEngine.DrawItems[b].Top <= aY then
      lMid := b;
  end;

  lMidTop := fEngine.DrawItems[lMid].Top;
  lMidBottom := lMidTop + fEngine.DrawItems[lMid].Height;

  lBeginLine := lMid;
  while (lBeginLine >= 1) and
        (fEngine.DrawItems[lBeginLine - 1].Top + fEngine.DrawItems[lBeginLine - 1].Height > lMidTop) do
    Dec(lBeginLine);

  lEndLine := lMid;
  while (lEndLine < fEngine.DrawItemCount - 1) and
        (fEngine.DrawItems[lEndLine + 1].Top < lMidBottom) do
    Inc(lEndLine);

  lMidLeft := fEngine.DrawItems[lMid].Left;
  lMidRight := lMidLeft + fEngine.DrawItems[lMid].Width;
  for i := lBeginLine to lEndLine do
  begin
    lDrawItem := fEngine.DrawItems[i];
    if lDrawItem.Top < lMidTop then lMidTop := lDrawItem.Top;
    if lDrawItem.Top + lDrawItem.Height > lMidBottom then lMidBottom := lDrawItem.Top + lDrawItem.Height;
    if lDrawItem.Left < lMidLeft then lMidLeft := lDrawItem.Left;
    if lDrawItem.Left + lDrawItem.Width > lMidRight then lMidRight := lDrawItem.Left + lDrawItem.Width;
  end;

  if (aY < lMidTop) or (aX < lMidLeft) then
  begin
    aNo := lBeginLine;
    if fEngine.Items[fEngine.DrawItems[aNo].ItemNo].StyleNo < 0 then
      aOffset := 0
    else
      aOffset := 1;
    Exit;
  end;

  if (aY > lMidBottom) or (aX > lMidRight) then
  begin
    aNo := lEndLine + 1;
    aOffset := 1;

    if aNo >= fEngine.DrawItemCount then
    begin
      aNo := fEngine.DrawItemCount - 1;
      aOffset := fEngine.DrawItems[aNo].Len + 1;
    end
    else if fEngine.Items[fEngine.DrawItems[aNo].ItemNo].StyleNo < 0 then
      aOffset := 0;

    Exit;
  end;

  for i := lBeginLine to lEndLine do
  begin
    lDrawItem := fEngine.DrawItems[i];
    if (lDrawItem.Left <= aX) and (lDrawItem.Left + lDrawItem.Width >= aX) then
    begin
      lItem := fEngine.Items[lDrawItem.ItemNo];
      lStyleNo := lItem.StyleNo;
      aNo := i;
      if (lStyleNo >= 0) and Assigned(fStyle) then
      begin
        lSubStr := Copy(lItem.Text, lDrawItem.Offs, lDrawItem.Len);
        lTarget := TRVFMXRenderTarget.Create(Canvas);
        try
          lTarget.SetFont(fStyle.TextStyles[lStyleNo]);
          lTarget.MeasureText(lSubStr, aX - lDrawItem.Left, lFitCount, lTextW, lTextH);
        finally
          lTarget.Free;
        end;

        aOffset := lFitCount + 1;
        if aOffset > Length(lSubStr) then
          aOffset := Length(lSubStr);
        if (aOffset < 1) and (Length(lSubStr) > 0) then
          aOffset := 1;
      end
      else
        aOffset := 1;
    end;
  end;
end;

function TRichViewFMX.FindClickedWord(var aClickedWord: string; var aStyleNo: Integer): Boolean;
var
  lNo, lFitCount, lTextWidth, lTextHeight, lMaxIndex, lFirstIndex, lLength: Integer;
  lItem: TRVItem;
  lDrawItem: TRVDrawItem;
  lTarget: TRVFMXRenderTarget;
begin
  Result := False;
  lNo := FindDrawItemAtPos(Round(fXClicked + ViewportPosition.X), Round(fYClicked + ViewportPosition.Y));
  if (lNo = -1) or not Assigned(fStyle) then
    Exit;

  lDrawItem := fEngine.DrawItems[lNo];
  lItem := fEngine.Items[lDrawItem.ItemNo];
  aStyleNo := lItem.StyleNo;
  aClickedWord := Copy(lItem.Text, lDrawItem.Offs, lDrawItem.Len);

  if aStyleNo >= 0 then
  begin
    lTarget := TRVFMXRenderTarget.Create(Canvas);
    try
      lTarget.SetFont(fStyle.TextStyles[aStyleNo]);
      lTarget.MeasureText(aClickedWord, Round(fXClicked + ViewportPosition.X) - lDrawItem.Left, lFitCount, lTextWidth, lTextHeight);
    finally
      lTarget.Free;
    end;

    lMaxIndex := lFitCount + 1;
    if lMaxIndex > Length(aClickedWord) then
      lMaxIndex := Length(aClickedWord);
    if lMaxIndex < 1 then
      Exit;

    lFirstIndex := lMaxIndex;
    if Pos(aClickedWord[lFirstIndex], fDelimiters) <> 0 then
    begin
      aClickedWord := '';
      Result := True;
      Exit;
    end;

    while (lFirstIndex > 1) and (Pos(aClickedWord[lFirstIndex - 1], fDelimiters) = 0) do
      Dec(lFirstIndex);

    lLength := lMaxIndex - lFirstIndex + 1;
    while (lFirstIndex + lLength - 1 < Length(aClickedWord)) and
          (Pos(aClickedWord[lFirstIndex + lLength], fDelimiters) = 0) do
      Inc(lLength);

    aClickedWord := Copy(aClickedWord, lFirstIndex, lLength);
  end;

  Result := True;
end;

procedure TRichViewFMX.Deselect;
begin
  fSelecting := False;
  fSelStartNo := -1;
  fSelEndNo := -1;
  fSelStartOffs := 0;
  fSelEndOffs := 0;
  Repaint;
  if Assigned(fOnSelect) then
    fOnSelect(Self);
end;

procedure TRichViewFMX.SelectAll;
begin
  if fEngine.DrawItemCount = 0 then
    Exit;

  fSelStartNo := 0;
  fSelEndNo := fEngine.DrawItemCount - 1;
  fSelStartOffs := 0;
  fSelEndOffs := 0;

  if fEngine.Items[fEngine.DrawItems[fSelEndNo].ItemNo].StyleNo >= 0 then
    fSelEndOffs := fEngine.DrawItems[fSelEndNo].Len + 1;

  Repaint;

  if Assigned(fOnSelect) then
    fOnSelect(Self);
end;

procedure TRichViewFMX.GetSelBounds(var aStartNo, aEndNo, aStartOffset, aEndOffset: Integer);
begin
  if fSelStartNo <= fSelEndNo then
  begin
    aStartNo := fSelStartNo;
    aEndNo := fSelEndNo;
    if not ((aStartNo = aEndNo) and (fSelStartOffs > fSelEndOffs)) then
    begin
      aStartOffset := fSelStartOffs;
      aEndOffset := fSelEndOffs;
    end
    else
    begin
      aStartOffset := fSelEndOffs;
      aEndOffset := fSelStartOffs;
    end;
  end
  else
  begin
    aStartNo := fSelEndNo;
    aEndNo := fSelStartNo;
    aStartOffset := fSelEndOffs;
    aEndOffset := fSelStartOffs;
  end;
end;

procedure TRichViewFMX.StoreSelBounds(var aStartNo, aEndNo, aStartOffset, aEndOffset: Integer);
var
  lDrawItem: TRVDrawItem;
begin
  GetSelBounds(aStartNo, aEndNo, aStartOffset, aEndOffset);
  if aStartNo <> -1 then
  begin
    lDrawItem := fEngine.DrawItems[aStartNo];
    if fEngine.Items[lDrawItem.ItemNo].StyleNo >= 0 then
      Inc(aStartOffset, lDrawItem.Offs - 1);
    aStartNo := lDrawItem.ItemNo;

    lDrawItem := fEngine.DrawItems[aEndNo];
    if fEngine.Items[lDrawItem.ItemNo].StyleNo >= 0 then
      Inc(aEndOffset, lDrawItem.Offs - 1);
    aEndNo := lDrawItem.ItemNo;
  end;
end;

procedure TRichViewFMX.RestoreSelBounds(const aStartNo, aEndNo, aStartOffset, aEndOffs: Integer);
var
  i: Integer;
  lDrawItem1, lDrawItem2, lDrawItem3: TRVDrawItem;
begin
  if aStartNo = -1 then
    Exit;

  for i := 0 to fEngine.DrawItemCount - 1 do
  begin
    lDrawItem1 := fEngine.DrawItems[i];
    if lDrawItem1.ItemNo = aStartNo then
    begin
      if fEngine.Items[lDrawItem1.ItemNo].StyleNo < 0 then
      begin
        fSelStartNo := i;
        fSelStartOffs := aStartOffset;
      end
      else
      begin
        if i <> fEngine.DrawItemCount - 1 then
          lDrawItem2 := fEngine.DrawItems[i + 1]
        else
          lDrawItem2 := nil;
        if i <> 0 then
          lDrawItem3 := fEngine.DrawItems[i - 1]
        else
          lDrawItem3 := nil;
        if ((lDrawItem1.Offs <= aStartOffset) and (lDrawItem1.Len + lDrawItem1.Offs > aStartOffset)) or
           ((aStartOffset > Length(fEngine.Items[lDrawItem1.ItemNo].Text)) and ((lDrawItem2 = nil) or (lDrawItem2.ItemNo <> lDrawItem1.ItemNo))) or
           ((lDrawItem1.Offs > aStartOffset) and ((lDrawItem3 = nil) or (lDrawItem3.ItemNo <> lDrawItem1.ItemNo))) then
        begin
          fSelStartNo := i;
          fSelStartOffs := aStartOffset - lDrawItem1.Offs + 1;
          if fSelStartOffs < 0 then fSelStartOffs := 0;
          if fSelStartOffs > lDrawItem1.Offs + lDrawItem1.Len then fSelStartOffs := lDrawItem1.Offs + lDrawItem1.Len;
        end;
      end;
    end;

    if lDrawItem1.ItemNo = aEndNo then
    begin
      if fEngine.Items[lDrawItem1.ItemNo].StyleNo < 0 then
      begin
        fSelEndNo := i;
        fSelEndOffs := aEndOffs;
      end
      else
      begin
        if i <> fEngine.DrawItemCount - 1 then
          lDrawItem2 := fEngine.DrawItems[i + 1]
        else
          lDrawItem2 := nil;
        if i <> 0 then
          lDrawItem3 := fEngine.DrawItems[i - 1]
        else
          lDrawItem3 := nil;
        if ((lDrawItem1.Offs <= aEndOffs) and (lDrawItem1.Len + lDrawItem1.Offs > aEndOffs)) or
           ((aEndOffs > Length(fEngine.Items[lDrawItem1.ItemNo].Text)) and ((lDrawItem2 = nil) or (lDrawItem2.ItemNo <> lDrawItem1.ItemNo))) or
           ((lDrawItem1.Offs > aEndOffs) and ((lDrawItem3 = nil) or (lDrawItem3.ItemNo <> lDrawItem1.ItemNo))) then
        begin
          fSelEndNo := i;
          fSelEndOffs := aEndOffs - lDrawItem1.Offs + 1;
          if fSelEndOffs < 0 then fSelEndOffs := 0;
          if fSelEndOffs > lDrawItem1.Offs + lDrawItem1.Len then fSelEndOffs := lDrawItem1.Offs + lDrawItem1.Len;
        end;
      end;
    end;
  end;
end;

function TRichViewFMX.SelectionExists: Boolean;
var
  lStartNo, lEndNo, lStartOffs, lEndOffs: Integer;
begin
  GetSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);
  Result := not ((lStartNo = -1) or (lEndNo = -1) or ((lStartNo = lEndNo) and (lStartOffs = lEndOffs)));
end;

function TRichViewFMX.GetSelText: string;

  function _TableToPlainText(const aTable: TRVTableItem): string;
  var
    r, c: Integer;
  begin
    Result := '';
    for r := 0 to aTable.RowCount - 1 do
    begin
      if r > 0 then
        Result := Result + #13;
      for c := 0 to aTable[r].CellCount - 1 do
      begin
        if c > 0 then
          Result := Result + #9;
        Result := Result + aTable[r][c].GetPlainText;
      end;
    end;
  end;

var
  lStartNo, lEndNo, lStartOffs, lEndOffs, i: Integer;
  lBuf: string;
  lItem: TRVItem;
begin
  Result := '';
  if not SelectionExists then
    Exit;

  StoreSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);
  if lStartNo = lEndNo then
  begin
    lItem := fEngine.Items[lStartNo];
    if lItem.StyleNo = rvsTable then
      Result := AdjustLineBreaks(_TableToPlainText(TRVTableItem(lItem.Obj)))
    else if lItem.StyleNo >= 0 then
      Result := Copy(lItem.Text, lStartOffs, lEndOffs - lStartOffs);
    Exit;
  end;

  lItem := fEngine.Items[lStartNo];
  if lItem.StyleNo = rvsTable then
    lBuf := _TableToPlainText(TRVTableItem(lItem.Obj))
  else if lItem.StyleNo < 0 then
    lBuf := ''
  else
    lBuf := Copy(lItem.Text, lStartOffs, Length(lItem.Text));

  for i := lStartNo + 1 to lEndNo do
  begin
    lItem := fEngine.Items[i];
    if (lItem.StyleNo <> rvsCheckPoint) and (not lItem.SameAsPrev) then
      lBuf := lBuf + #13;
    if lItem.StyleNo >= 0 then
    begin
      if i <> lEndNo then
        lBuf := lBuf + lItem.Text
      else
        lBuf := lBuf + Copy(lItem.Text, 1, lEndOffs - 1);
    end
    else if lItem.StyleNo = rvsTable then
      lBuf := lBuf + _TableToPlainText(TRVTableItem(lItem.Obj));
  end;
  Result := AdjustLineBreaks(lBuf);
end;

procedure TRichViewFMX.CopyText;
var
  lClipboard: IFMXClipboardService;
begin
  if SelectionExists and TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, lClipboard) then
    lClipboard.SetClipboard(GetSelText);
end;

procedure TRichViewFMX.KeyDown(var aKey: Word; var aKeyChar: WideChar; aShift: TShiftState);
begin
  if SelectionExists and ((ssCtrl in aShift) or (ssCommand in aShift)) and
     ((aKey = vkC) or (aKey = vkInsert)) then
  begin
    CopyText;
    aKey := 0;
  end
  else if ((ssCtrl in aShift) or (ssCommand in aShift)) and (aKey = vkA) then
  begin
    SelectAll;
    aKey := 0;
  end
  else
    case aKey of
      vkUp:
        begin
          ScrollToY(Round(ViewportPosition.Y) - 24);
          aKey := 0;
        end;
      vkDown:
        begin
          ScrollToY(Round(ViewportPosition.Y) + 24);
          aKey := 0;
        end;
      vkPrior:
        begin
          ScrollToY(Round(ViewportPosition.Y - Height));
          aKey := 0;
        end;
      vkNext:
        begin
          ScrollToY(Round(ViewportPosition.Y + Height));
          aKey := 0;
        end;
      vkHome:
        begin
          ScrollToY(0);
          aKey := 0;
        end;
      vkEnd:
        begin
          ScrollToY(fEngine.TextHeight);
          aKey := 0;
        end;
    else
      inherited KeyDown(aKey, aKeyChar, aShift);
    end;
end;

function TRichViewFMX.GetNextFileName(const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions): string;
var
  lFileName: string;
begin
  while True do
  begin
    Inc(aImageNo);
    lFileName := IncludeTrailingPathDelimiter(aPath) + aPrefix + IntToStr(aImageNo) + '.png';
    Result := lFileName;

    if not FileExists(lFileName) then
      Exit;

    if rvsoOverrideImages in aOptions then
      Exit;
  end;
end;

function TRichViewFMX.SavePicture(const aDocumentSaveFormat: TRVSaveFormat; const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions; const aBitmap: TBitmap): string;
var
  lFileName: string;
begin
  lFileName := GetNextFileName(aPath, aPrefix, aImageNo, aOptions);
  Result := ExtractFileName(lFileName);
  if Assigned(aBitmap) and not aBitmap.IsEmpty then
    aBitmap.SaveToFile(lFileName);
end;

function TRichViewFMX.SaveHTML(const aFileName, aTitle, aImagesPrefix: string; const aOptions: TRVSaveOptions): Boolean;
var
  lNeedBR: Boolean;
  lBitmap: TBitmap;
  lBullets: TStringList;
  lRow, lColumn: Integer;
  lOutStrings: TStringList;
  lItem, lBulletItem: TRVItem;
  lLineBuf, lStr, lFileName, lBasePath: string;
  i, j, lCheckpointNo, lJumpNo, lImageNo: Integer;
  lImgSize: TSizeF;
begin
  Result := False;
  if not Assigned(fStyle) then
    Exit;

  lBasePath := ExtractFilePath(aFileName);
  lImageNo := 0;
  lCheckpointNo := 0;
  lJumpNo := fFirstJumpNo;
  lLineBuf := '';

  lOutStrings := TStringList.Create;
  lBullets := TStringList.Create;
  try
    try
      lOutStrings.Add('<HTML><HEAD><META charset="utf-8"><TITLE>' + RVMakeHTMLStr(aTitle) + '</TITLE></HEAD>');
      lOutStrings.Add('<BODY bgcolor=' + RVColorToHTML(fStyle.Color));
      if (fBackgroundStyle <> bsNoBitmap) and (not fBackBitmap.IsEmpty) then
      begin
        lOutStrings.Add('      background="' + SavePicture(rvsfHTML, lBasePath, aImagesPrefix, lImageNo, aOptions, fBackBitmap) + '"');
        if fBackgroundStyle <> bsTiledAndScrolled then
          lOutStrings.Add('      bgproperties=fixed');
      end;
      lOutStrings.Add('      leftmargin=' + IntToStr(fLeftMargin) + '>');
      lOutStrings.Add(RVOpenFontTag(fStyle.TextStyles[rvsNormal], fStyle.TextStyles[rvsNormal], fStyle.TextStyles[rvsNormal].Color, False));

      lNeedBR := False;
      for i := 0 to fEngine.ItemCount - 1 do
      begin
        lItem := fEngine.Items[i];
        case lItem.StyleNo of
          rvsBreak:
            begin
              if lLineBuf <> '' then
              begin
                lOutStrings.Add(lLineBuf);
                lLineBuf := '';
              end;
              lOutStrings.Add('<HR noshade size=1>');
              lNeedBR := False;
            end;

          rvsComponent:
            if Assigned(fOnSaveComponentToFile) then
            begin
              lStr := '';
              fOnSaveComponentToFile(Self, lBasePath, lItem.Obj, rvsfHTML, lStr);
              if lStr <> '' then
              begin
                if lLineBuf <> '' then
                begin
                  lOutStrings.Add(lLineBuf);
                  lLineBuf := '';
                end;
                lOutStrings.Add(lStr);
                lNeedBR := True;
              end;
            end;

          rvsCheckPoint:
            begin
              if lLineBuf <> '' then
              begin
                lOutStrings.Add(lLineBuf);
                lLineBuf := '';
              end;
              lOutStrings.Add('<A name="RichViewCheckPoint' + IntToStr(lCheckpointNo) + '"></A>');
              Inc(lCheckpointNo);
            end;

          rvsPicture:
            begin
              if (not lItem.Center) and (not lItem.SameAsPrev) then
              begin
                lOutStrings.Add(lLineBuf + '<BR>');
                lLineBuf := '';
              end;
              if lItem.Center then
                lLineBuf := lLineBuf + '<CENTER>';
              lLineBuf := lLineBuf + '<IMG src="' +
                SavePicture(rvsfHTML, lBasePath, aImagesPrefix, lImageNo, aOptions, TBitmap(lItem.Obj)) + '">';
              if lItem.Center then
              begin
                lLineBuf := lLineBuf + '</CENTER>';
                lOutStrings.Add(lLineBuf);
                lLineBuf := '';
              end;
              lNeedBR := True;
            end;

          rvsBullet, rvsHotSpot:
            begin
              if (not lItem.SameAsPrev) and lNeedBR then
              begin
                lOutStrings.Add(lLineBuf + '<BR>');
                lLineBuf := '';
              end;

              lFileName := '';
              for j := 0 to lBullets.Count - 1 do
              begin
                lBulletItem := TRVItem(lBullets.Objects[j]);
                if (lItem.Obj = lBulletItem.Obj) and (lItem.ImgNo = lBulletItem.ImgNo) then
                begin
                  lFileName := lBullets[j];
                  Break;
                end;
              end;

              if lFileName = '' then
              begin
                lImgSize := TSizeF.Create(16, 16);
                TCustomImageList(lItem.Obj).BestSize(lItem.ImgNo, lImgSize);
                lBitmap := TBitmap.Create(Round(lImgSize.cx), Round(lImgSize.cy));
                try
                  lBitmap.Clear(RVColorToAlphaColor(fStyle.Color));
                  if lBitmap.Canvas.BeginScene then
                  try
                    TCustomImageList(lItem.Obj).Draw(lBitmap.Canvas, RectF(0, 0, lBitmap.Width, lBitmap.Height), lItem.ImgNo, 1.0);
                  finally
                    lBitmap.Canvas.EndScene;
                  end;
                  lFileName := SavePicture(rvsfHTML, lBasePath, aImagesPrefix, lImageNo, aOptions, lBitmap);
                finally
                  lBitmap.Free;
                end;
                lBullets.AddObject(lFileName, lItem);
              end;

              lStr := '';
              if lItem.StyleNo = rvsHotSpot then
              begin
                if Assigned(fOnUrlNeeded) then
                  fOnUrlNeeded(Self, lJumpNo, lStr);
                Inc(lJumpNo);
                if lStr <> '' then
                  lLineBuf := lLineBuf + '<A href="' + lStr + '">';
              end;
              lLineBuf := lLineBuf + '<IMG src="' + lFileName + '">';
              if lStr <> '' then
                lLineBuf := lLineBuf + '</A>';
              lNeedBR := True;
            end;

          rvsJump1, rvsJump2:
            begin
              if (not lItem.Center) and (not lItem.SameAsPrev) and lNeedBR then
              begin
                lOutStrings.Add(lLineBuf + '<BR>');
                lLineBuf := '';
              end;
              if lItem.Center then
                lLineBuf := lLineBuf + '<CENTER>';

              lStr := '';
              if Assigned(fOnUrlNeeded) then
                fOnUrlNeeded(Self, lJumpNo, lStr);
              Inc(lJumpNo);
              if lStr <> '' then
                lLineBuf := lLineBuf + '<A href="' + lStr + '">';

              lLineBuf := lLineBuf +
                RVOpenFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal], fStyle.TextStyles[lItem.StyleNo].Color, True) +
                RVMakeHTMLStr(lItem.Text) +
                RVCloseFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal], True);

              if lStr <> '' then
                lLineBuf := lLineBuf + '</A>';
              if lItem.Center then
              begin
                lLineBuf := lLineBuf + '</CENTER>';
                lOutStrings.Add(lLineBuf);
                lLineBuf := '';
              end;
              lNeedBR := not lItem.Center;
            end;

          rvsNormal:
            begin
              if (not lItem.Center) and (not lItem.SameAsPrev) and lNeedBR then
              begin
                lOutStrings.Add(lLineBuf + '<BR>');
                lLineBuf := '';
              end;
              if lItem.Center then
              begin
                lOutStrings.Add(lLineBuf + '<CENTER>' + RVMakeHTMLStr(lItem.Text) + '</CENTER>');
                lLineBuf := '';
              end
              else
                lLineBuf := lLineBuf + RVMakeHTMLStr(lItem.Text);
              lNeedBR := not lItem.Center;
            end;

          rvsTable:
            begin
              if lLineBuf <> '' then
              begin
                lOutStrings.Add(lLineBuf);
                lLineBuf := '';
              end;
              lOutStrings.Add('<TABLE border="1" cellspacing="0" cellpadding="6" style="border-collapse:collapse;">');
              for lRow := 0 to TRVTableItem(lItem.Obj).RowCount - 1 do
              begin
                lOutStrings.Add('  <TR>');
                for lColumn := 0 to TRVTableItem(lItem.Obj)[lRow].CellCount - 1 do
                begin
                  case TRVTableItem(lItem.Obj)[lRow][lColumn].Alignment of
                    taCenter: lStr := ' align="center"';
                    taRightJustify: lStr := ' align="right"';
                  else
                    lStr := ' align="left"';
                  end;
                  if TRVTableItem(lItem.Obj)[lRow][lColumn].IsHeader then
                    lOutStrings.Add('    <TH' + lStr + '>' + RVMakeHTMLStr(TRVTableItem(lItem.Obj)[lRow][lColumn].GetPlainText) + '</TH>')
                  else
                    lOutStrings.Add('    <TD' + lStr + '>' + RVMakeHTMLStr(TRVTableItem(lItem.Obj)[lRow][lColumn].GetPlainText) + '</TD>');
                end;
                lOutStrings.Add('  </TR>');
              end;
              lOutStrings.Add('</TABLE>');
              lNeedBR := False;
            end;

        else
          begin
            if (not lItem.Center) and (not lItem.SameAsPrev) and lNeedBR then
            begin
              lOutStrings.Add(lLineBuf + '<BR>');
              lLineBuf := '';
            end;
            if lItem.Center then
              lLineBuf := lLineBuf + '<CENTER>';

            lLineBuf := lLineBuf +
              RVOpenFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal], fStyle.TextStyles[lItem.StyleNo].Color, True) +
              RVMakeHTMLStr(lItem.Text) +
              RVCloseFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal], True);

            if lItem.Center then
            begin
              lLineBuf := lLineBuf + '</CENTER>';
              lOutStrings.Add(lLineBuf);
              lLineBuf := '';
            end;
            lNeedBR := not lItem.Center;
          end;
        end;
      end;

      if lLineBuf <> '' then
        lOutStrings.Add(lLineBuf);
      lOutStrings.Add(RVCloseFontTag(fStyle.TextStyles[rvsNormal], fStyle.TextStyles[rvsNormal], False));
      lOutStrings.Add('</BODY></HTML>');

      lOutStrings.SaveToFile(aFileName, TEncoding.UTF8);
      Result := True;
    except
      Result := False;
    end;
  finally
    lBullets.Free;
    lOutStrings.Free;
  end;
end;

function TRichViewFMX.SaveText(const aFileName: string; const aLineWidth: Integer): Boolean;
var
  i: Integer;
  lItem: TRVItem;
  lOutStrings: TStringList;
  lFixedLineWidth: Integer;
  lBreakStr, lLineBuf, lPadStr: string;
begin
  if aLineWidth < 1 then
    lFixedLineWidth := 80
  else
    lFixedLineWidth := aLineWidth;
  lBreakStr := StringOfChar('-', lFixedLineWidth);
  lLineBuf := '';

  lOutStrings := TStringList.Create;
  try
    try
      for i := 0 to fEngine.ItemCount - 1 do
      begin
        lItem := fEngine.Items[i];
        case lItem.StyleNo of
          rvsBreak:
            begin
              if lLineBuf <> '' then
              begin
                lOutStrings.Add(lLineBuf);
                lLineBuf := '';
              end;
              lOutStrings.Add(lBreakStr);
            end;

          rvsCheckPoint: ;

          rvsComponent:
            begin
              if (not lItem.SameAsPrev) and (lLineBuf <> '') then
              begin
                lOutStrings.Add(lLineBuf);
                lLineBuf := '';
              end;
              if Assigned(fOnSaveComponentToFile) then
              begin
                lPadStr := '';
                fOnSaveComponentToFile(Self, ExtractFilePath(aFileName), lItem.Obj, rvsfText, lPadStr);
                if lPadStr <> '' then
                  lLineBuf := lLineBuf + lPadStr;
              end;
            end;

          rvsPicture, rvsHotSpot, rvsBullet:
            if (not lItem.SameAsPrev) and (lLineBuf <> '') then
            begin
              lOutStrings.Add(lLineBuf);
              lLineBuf := '';
            end;

        else
          begin
            if not lItem.SameAsPrev then
            begin
              if (i > 0) and (fEngine.Items[i - 1].StyleNo >= 0) then
                lOutStrings.Add(lLineBuf);
              lLineBuf := '';
            end;

            if lItem.Center then
            begin
              if lFixedLineWidth > Length(lItem.Text) then
                lPadStr := StringOfChar(' ', (lFixedLineWidth - Length(lItem.Text)) div 2)
              else
                lPadStr := '';
              lLineBuf := lLineBuf + lPadStr + lItem.Text;
            end
            else
              lLineBuf := lLineBuf + lItem.Text;
          end;
        end;
      end;

      if lLineBuf <> '' then
        lOutStrings.Add(lLineBuf);

      lOutStrings.SaveToFile(aFileName, TEncoding.UTF8);
      Result := True;
    except
      Result := False;
    end;
  finally
    lOutStrings.Free;
  end;
end;

{ TRVPrintFMX }

constructor TRVPrintFMX.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);
  fEngine := TRVLayoutEngine.Create(False);
  fPages := TObjectList.Create(True);
  fLeftMarginMM := 20;
  fRightMarginMM := 20;
  fTopMarginMM := 20;
  fBottomMarginMM := 20;
  fPageWidthMM := 210;  // A4
  fPageHeightMM := 297; // A4
end;

destructor TRVPrintFMX.Destroy;
begin
  fPages.Free;
  fEngine.Free;
  inherited Destroy;
end;

procedure TRVPrintFMX.Clear;
begin
  fPages.Clear;
  fEngine.Clear;
end;

procedure TRVPrintFMX.AssignSource(const aSource: TRichViewFMX);
begin
  if Assigned(aSource) then
    fEngine.ShareItemsFrom(aSource.Engine)
  else
    fEngine.Clear;
  fPages.Clear;
end;

function TRVPrintFMX.GetPagesCount: Integer;
begin
  Result := fPages.Count;
end;

function TRVPrintFMX.FormatPages(const aDisplayOptions: TRVDisplayOptions; const aDpi: Integer): Integer;
var
  lTmpBmp: TBitmap;
  lTarget: TRVFMXRenderTarget;
  lTotalW, lTotalH, lMarginR, lMarginB, lBaseline: Integer;
begin
  if Assigned(fOnFormatting) then
    fOnFormatting(Self, 0, TRVPrintingStep.rvpsStarting);

  lTotalW := Round(fPageWidthMM * aDpi / 25.4);
  lTotalH := Round(fPageHeightMM * aDpi / 25.4);
  fMarginLeftPx := Round(fLeftMarginMM * aDpi / 25.4);
  fMarginTopPx := Round(fTopMarginMM * aDpi / 25.4);
  lMarginR := Round(fRightMarginMM * aDpi / 25.4);
  lMarginB := Round(fBottomMarginMM * aDpi / 25.4);

  fPageWidthPx := Max(32, lTotalW - fMarginLeftPx - lMarginR);
  fPageHeightPx := Max(32, lTotalH - fMarginTopPx - lMarginB);

  fEngine.DisplayOptions := aDisplayOptions - [TRVDisplayOption.rvdoComponents];
  fEngine.LeftMargin := 0;
  fEngine.RightMargin := 0;

  lTmpBmp := TBitmap.Create(16, 16);
  try
    lTarget := TRVFMXRenderTarget.Create(lTmpBmp.Canvas, aDpi);
    try
      lBaseline := 0;
      fEngine.Format(lTarget, fPageWidthPx, 0, lBaseline);
    finally
      lTarget.Free;
    end;
  finally
    lTmpBmp.Free;
  end;

  fEngine.Paginate(fPageHeightPx, fPages);
  Result := fPages.Count;

  if Assigned(fOnFormatting) then
    fOnFormatting(Self, 0, TRVPrintingStep.rvpsFinished);
end;

procedure TRVPrintFMX.MakePreview(const aPageNo: Integer; const aBmp: TBitmap; const aDpi: Integer);
var
  lPage: TRVPageInfo;
  lState: TRVRenderState;
  lTarget: TRVFMXRenderTarget;
  lTotalW, lTotalH: Integer;
begin
  if (aPageNo < 1) or (aPageNo > fPages.Count) or not Assigned(aBmp) then
    Exit;

  lTotalW := Round(fPageWidthMM * aDpi / 25.4);
  lTotalH := Round(fPageHeightMM * aDpi / 25.4);
  aBmp.SetSize(lTotalW, lTotalH);

  lPage := TRVPageInfo(fPages[aPageNo - 1]);
  if aBmp.Canvas.BeginScene then
  try
    aBmp.Clear(TAlphaColorRec.White);

    lTarget := TRVFMXRenderTarget.Create(aBmp.Canvas, aDpi);
    try
      lState.SelStartDrawItem := -1;
      lState.SelEndDrawItem := -1;
      lState.SelStartOffs := 0;
      lState.SelEndOffs := 0;
      lState.HoverJumpID := -1;
      lState.DrawHover := False;

      fEngine.Render(
        lTarget,
        Bounds(0, lPage.StartY, fPageWidthPx, fPageHeightPx),
        -fMarginLeftPx,
        lPage.StartY - fMarginTopPx,
        lState);
    finally
      lTarget.Free;
    end;
  finally
    aBmp.Canvas.EndScene;
  end;
end;

end.