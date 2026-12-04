unit RichViewCore;

{$I sgmVersions.inc}
{$WARN UNSAFE_TYPE OFF}
{$WARN UNSAFE_CODE OFF}
{$WARN UNSAFE_CAST OFF}

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, Printers, ImgList, ExtCtrls, Contnrs, IniFiles,
  RichViewCoreEngine
  {$IFDEF DELPHI_XE2_UP}
  , System.Types
  {$ENDIF};

const
  // Специальные типы элементов документа
  rvsBreak      = RichViewCoreEngine.rvsBreak;
  rvsCheckPoint = RichViewCoreEngine.rvsCheckPoint;
  rvsPicture    = RichViewCoreEngine.rvsPicture;
  rvsHotSpot    = RichViewCoreEngine.rvsHotSpot;
  rvsComponent  = RichViewCoreEngine.rvsComponent;
  rvsBullet     = RichViewCoreEngine.rvsBullet;
  rvsTable      = RichViewCoreEngine.rvsTable;

  // Индексы стандартных стилей текста
  rvsNormal     = RichViewCoreEngine.rvsNormal;
  rvsHeading    = RichViewCoreEngine.rvsHeading;
  rvsSubheading = RichViewCoreEngine.rvsSubheading;
  rvsKeyword    = RichViewCoreEngine.rvsKeyword;
  rvsJump1      = RichViewCoreEngine.rvsJump1;
  rvsJump2      = RichViewCoreEngine.rvsJump2;

  LAST_DEFAULT_STYLE_NO = RichViewCoreEngine.LAST_DEFAULT_STYLE_NO;

  rvclNone = RichViewCoreEngine.rvclNone;

type
  TRVColor = RichViewCoreEngine.TRVColor;

  TRVSaveFormat = RichViewCoreEngine.TRVSaveFormat;
  TRVSaveOption = RichViewCoreEngine.TRVSaveOption;
  TRVSaveOptions = RichViewCoreEngine.TRVSaveOptions;

  TRVBackgroundStyle = RichViewCoreEngine.TRVBackgroundStyle;
  TRVDisplayOption = RichViewCoreEngine.TRVDisplayOption;
  TRVDisplayOptions = RichViewCoreEngine.TRVDisplayOptions;
  TRVPrintingStep = RichViewCoreEngine.TRVPrintingStep;

  TRVFontInfo = RichViewCoreEngine.TRVFontInfo;
  TRVFontInfos = RichViewCoreEngine.TRVFontInfos;
  TRVStyle = RichViewCoreEngine.TRVStyle;
  TRVItem = RichViewCoreEngine.TRVItem;
  TRVDrawItem = RichViewCoreEngine.TRVDrawItem;
  TRVCheckPointInfo = RichViewCoreEngine.TRVCheckPointInfo;
  TRVJumpInfo = RichViewCoreEngine.TRVJumpInfo;
  TRVPageInfo = RichViewCoreEngine.TRVPageInfo;
  TRVCellSpan = RichViewCoreEngine.TRVCellSpan;
  TRVTableCell = RichViewCoreEngine.TRVTableCell;
  TRVTableRow = RichViewCoreEngine.TRVTableRow;
  TRVTableItem = RichViewCoreEngine.TRVTableItem;
  TRVRenderTarget = RichViewCoreEngine.TRVRenderTarget;
  TRVRenderState = RichViewCoreEngine.TRVRenderState;
  TRVLayoutEngine = RichViewCoreEngine.TRVLayoutEngine;

  {$IFDEF DELPHI_2006_UP}
  // Расширения для совместимости VCL TFontStyles в Delphi 2006 - Delphi 13
  TRVVCLFontInfoHelper = class helper for TRVFontInfo
  private
    function GetVCLStyle: TFontStyles;
    procedure SetVCLStyle(const aValue: TFontStyles);
  public
    property Style: TFontStyles read GetVCLStyle write SetVCLStyle;
  end;

  TRVVCLFontInfosHelper = class helper for TRVFontInfos
  public
    procedure AddFont(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aStyle: TFontStyles); overload;
    procedure AddFontEx(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aCharSet: TFontCharSet; const aStyle: TFontStyles); overload;
  end;
  {$ENDIF}

  // Поверхности отрисовки VCL (Экран / Принтер / Метафайл)

  TRVVCLRenderTarget = class(TRVRenderTarget)
  private
    fCanvas: TCanvas;
    fPixelsPerInchX: Integer;
    fPixelsPerInchY: Integer;
  public
    constructor Create(const aCanvas: TCanvas; const aPixelsPerInchX: Integer = 96; const aPixelsPerInchY: Integer = 96);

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
    property PixelsPerInchX: Integer read fPixelsPerInchX;
    property PixelsPerInchY: Integer read fPixelsPerInchY;
  end;

  // Базовый прокручиваемый контрол

  TRVScroller = class(TCustomControl)
  private
    fVScrollVisible: Boolean;
    fHScrollVisible: Boolean;
    fVScrollPos: Integer;
    fHScrollPos: Integer;
    fVScrollMax: Integer;
    fHScrollMax: Integer;
    fVScrollPage: Integer;
    fHScrollPage: Integer;
    fOnVScrolled: TNotifyEvent;

    procedure SetVScrollPos(const aPos: Integer);
    procedure SetHScrollPos(const aPos: Integer);
    procedure SetVScrollVisible(const aVisible: Boolean);
    procedure SetHScrollVisible(const aVisible: Boolean);
    procedure WMHScroll(var aMessage: TWMHScroll); message WM_HSCROLL;
    procedure WMVScroll(var aMessage: TWMVScroll); message WM_VSCROLL;
    procedure WMGetDlgCode(var aMessage: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure CMShowingChanged(var aMessage: TMessage); message CM_SHOWINGCHANGED;
    function GetVScrollMax: Integer;
    function GetHScrollMax: Integer;
    procedure UpdateVScrollBar;
    procedure UpdateHScrollBar;
  protected
    fSmallStep: Integer;

    procedure CreateParams(var aParams: TCreateParams); override;
    procedure CreateWnd; override;
    procedure AfterCreateWnd; virtual;
    procedure UpdateScrollBars(const aContentWidth, aContentHeight: Integer);
    procedure ScrollChildren(const aDx, aDy: Integer);
    procedure Paint; override;

    property OnVScrolled: TNotifyEvent read fOnVScrolled write fOnVScrolled;
  public
    constructor Create(aOwner: TComponent); override;

    procedure ScrollTo(const aY: Integer);

    property VScrollPos: Integer read fVScrollPos write SetVScrollPos;
    property HScrollPos: Integer read fHScrollPos write SetHScrollPos;
    property VScrollMax: Integer read GetVScrollMax;
    property HScrollMax: Integer read GetHScrollMax;
    property VScrollVisible: Boolean read fVScrollVisible write SetVScrollVisible;
    property HScrollVisible: Boolean read fHScrollVisible write SetHScrollVisible;
  end;

  // Основной визуальный компонент TRichView

  TRichView = class;

  TRVJumpEvent = procedure(const aSender: TRichView; const aId: Integer) of object;
  TRVMouseMoveEvent = procedure(const aSender: TRichView; const aId: Integer) of object;
  TRVSaveComponentToFileEvent = procedure(const aSender: TRichView; const aPath: string; const aSaveMe: TComponent; const aSaveFormat: TRVSaveFormat; var aOutStr: string) of object;
  TRVURLNeededEvent = procedure(const aSender: TRichView; const aId: Integer; var aUrl: string) of object;
  TRVDblClickEvent = procedure(const aSender: TRichView; const aClickedWord: string; const aStyle: Integer) of object;
  TRVRightClickEvent = procedure(const aSender: TRichView; const aClickedWord: string; const aStyle: Integer; const aX, aY: Integer) of object;

  TRichView = class(TRVScroller)
  private
    fEngine: TRVLayoutEngine;
    fStyle: TRVStyle;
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

    fDrawHover: Boolean;
    fSelecting: Boolean;
    fSelStartNo, fSelEndNo, fSelStartOffs, fSelEndOffs: Integer;
    fLastJumpMovedAbove, fLastItemFormatted: Integer;
    fLastJumpDowned, fXClicked, fYClicked: Integer;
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

    procedure FormatInternal(const aOnlyResized: Boolean; const aDepth: Integer; const aOnlyTail: Boolean);
    procedure AdjustChildrenCoords;
    procedure SetBackBitmap(const aValue: TBitmap);
    procedure DrawBack(const aDC: HDC; const aRect: TRect; const aWidth, aHeight: Integer);
    procedure SetBackgroundStyle(const aValue: TRVBackgroundStyle);
    function FindClickedWord(var aClickedWord: string; var aStyleNo: Integer): Boolean;

    procedure CMMouseLeave(var aMessage: TMessage); message CM_MOUSELEAVE;
    procedure WMEraseBkgnd(var aMessage: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMSize(var aMessage: TWMSize); message WM_SIZE;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
    procedure Paint; override;
    procedure MouseMove(aShift: TShiftState; aX, aY: Integer); override;
    procedure MouseUp(aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer); override;
    procedure MouseDown(aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer); override;
    procedure DblClick; override;
    procedure KeyDown(var aKey: Word; aShift: TShiftState); override;
    function DoMouseWheel(aShift: TShiftState; aWheelDelta: Integer; aMousePos: TPoint): Boolean; override;
    procedure AfterCreateWnd; override;

    function GetNextFileName(const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions): string; virtual;
    function GetDesignCaption: string; virtual;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;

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
    procedure AddPicture(const aGraphic: TGraphic; const aOwnsGraphic: Boolean = True);
    procedure AddHotSpot(const aImageNo: Integer; const aImageList: TImageList; const aFromNewLine: Boolean);
    procedure AddBullet(const aImageNo: Integer; const aImageList: TImageList; const aFromNewLine: Boolean);
    procedure AddControl(const aControl: TControl; const aCenter: Boolean; const aOwnsControl: Boolean = True);
    function AddTable: TRVTableItem;

    function GetMaxPictureWidth: Integer;
    procedure Clear;
    procedure Format;
    procedure FormatTail;
    procedure AppendFrom(const aSource: TRichView);
    function GetLastCP: Integer;
    procedure DeleteSection(const aCpName: string);
    procedure DeleteLines(const aFirstLine: Integer; aCount: Integer);

    // Выделение и буфер обмена
    procedure CopyText;
    function GetSelText: string;
    function SelectionExists: Boolean;
    procedure Deselect;
    procedure SelectAll;

    function SavePicture(const aDocumentSaveFormat: TRVSaveFormat; const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions; const aGraphic: TGraphic): string; virtual;
    function SaveHTML(const aFileName, aTitle, aImagesPrefix: string; const aOptions: TRVSaveOptions): Boolean;
    function SaveText(const aFileName: string; const aLineWidth: Integer): Boolean;

    property Engine: TRVLayoutEngine read fEngine;
    property DisplayOptions: TRVDisplayOptions read fDisplayOptions write fDisplayOptions;
    property ClientTextWidth: Boolean read fClientTextWidth write fClientTextWidth;
    property LineCount: Integer read GetLineCount;
    property FirstLineVisible: Integer read GetFirstLineVisible;
    property LastLineVisible: Integer read GetLastLineVisible;
  published
    property Align;
    property Color;
    property Ctl3D;
    property DragCursor;
    property DragMode;
    property Enabled;
    property HelpContext;
    property ParentColor;
    property ParentCtl3D;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property OnClick;
    property OnDblClick;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDrag;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseMove;
    property OnMouseWheel;
    property OnMouseWheelDown;
    property OnMouseWheelUp;
    property OnStartDrag;
    property FirstJumpNo: Integer read fFirstJumpNo write fFirstJumpNo default 0;
    property OnJump: TRVJumpEvent read fOnJump write fOnJump;
    property OnRVMouseMove: TRVMouseMoveEvent read fOnRVMouseMove write fOnRVMouseMove;
    property OnSaveComponentToFile: TRVSaveComponentToFileEvent read fOnSaveComponentToFile write fOnSaveComponentToFile;
    property OnURLNeeded: TRVURLNeededEvent read fOnUrlNeeded write fOnUrlNeeded;
    property OnRVDblClick: TRVDblClickEvent read fOnRVDblClick write fOnRVDblClick;
    property OnRVRightClick: TRVRightClickEvent read fOnRVRightClick write fOnRVRightClick;
    property OnSelect: TNotifyEvent read fOnSelect write fOnSelect;
    property OnResized: TNotifyEvent read fOnResized write fOnResized;
    property OnVScrolled;
    property Style: TRVStyle read fStyle write fStyle;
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

  // Компонент предварительного просмотра и печати (VCL)

  TRVPrintPreviewEvent = procedure(const aSender: TObject; const aPageCompleted: Integer; const aStep: TRVPrintingStep) of object;

  TRVPrint = class(TComponent)
  private
    fEngine: TRVLayoutEngine;
    fPages: TObjectList;
    fOnFormatting: TRVPrintPreviewEvent;
    fOnSendingToPrinter: TRVPrintPreviewEvent;
    fLeftMarginMM: Integer;
    fRightMarginMM: Integer;
    fTopMarginMM: Integer;
    fBottomMarginMM: Integer;
    fPreviewCorrection: Boolean;
    fPageWidth: Integer;
    fPageHeight: Integer;
    fStartAt: Integer;
    fEndAt: Integer;
    fFormattingStarted: Boolean;
    fTmpL, fTmpT, fTmpR, fTmpB: Integer;
    fLastPreviewPage: Integer;

    function GetPagesCount: Integer;
    procedure PreformatPage(const aPageNo: Integer; const aPreview: Boolean);
    procedure DrawPage(const aPageNo: Integer; const aCanvas: TCanvas; const aPageRect: TRect; const aPreview: Boolean);
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;

    procedure AssignSource(const aSource: TRichView);
    function FormatPages(const aDisplayOptions: TRVDisplayOptions): Integer;
    procedure PrintPages(const aFirstPageNo, aLastPageNo: Integer; const aTitle: string; const aCopies: Integer; const aCollate: Boolean);
    procedure Print(const aTitle: string; const aCopies: Integer; const aCollate: Boolean);
    procedure MakePreview(const aPageNo: Integer; const aBmp: TBitmap);
    procedure MakeMetafilePreview(const aPageNo: Integer; const aMetafile: TMetafile);
    procedure Clear;

    property PagesCount: Integer read GetPagesCount;
  published
    property LeftMarginMM: Integer read fLeftMarginMM write fLeftMarginMM default 20;
    property RightMarginMM: Integer read fRightMarginMM write fRightMarginMM default 20;
    property TopMarginMM: Integer read fTopMarginMM write fTopMarginMM default 20;
    property BottomMarginMM: Integer read fBottomMarginMM write fBottomMarginMM default 20;
    property PreviewCorrection: Boolean read fPreviewCorrection write fPreviewCorrection default True;
    property OnFormatting: TRVPrintPreviewEvent read fOnFormatting write fOnFormatting;
    property OnSendingToPrinter: TRVPrintPreviewEvent read fOnSendingToPrinter write fOnSendingToPrinter;
  end;

implementation

{$IFDEF DELPHI_2006_UP}
{ TRVVCLFontInfoHelper }

function TRVVCLFontInfoHelper.GetVCLStyle: TFontStyles;
begin
  Result := [];
  if Bold then Include(Result, fsBold);
  if Italic then Include(Result, fsItalic);
  if Underline then Include(Result, fsUnderline);
  if StrikeOut then Include(Result, fsStrikeOut);
end;

procedure TRVVCLFontInfoHelper.SetVCLStyle(const aValue: TFontStyles);
begin
  Bold := fsBold in aValue;
  Italic := fsItalic in aValue;
  Underline := fsUnderline in aValue;
  StrikeOut := fsStrikeOut in aValue;
end;

{ TRVVCLFontInfosHelper }

procedure TRVVCLFontInfosHelper.AddFont(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aStyle: TFontStyles);
begin
  AddFont(aName, aSize, TRVColor(ColorToRGB(aColor)),
    fsBold in aStyle, fsItalic in aStyle, fsUnderline in aStyle, fsStrikeOut in aStyle);
end;

procedure TRVVCLFontInfosHelper.AddFontEx(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aCharSet: TFontCharSet; const aStyle: TFontStyles);
begin
  AddFontEx(aName, aSize, TRVColor(ColorToRGB(aColor)), aCharSet,
    fsBold in aStyle, fsItalic in aStyle, fsUnderline in aStyle, fsStrikeOut in aStyle);
end;
{$ENDIF}

{ TRVVCLRenderTarget }

constructor TRVVCLRenderTarget.Create(const aCanvas: TCanvas; const aPixelsPerInchX, aPixelsPerInchY: Integer);
begin
  inherited Create;
  fCanvas := aCanvas;
  fPixelsPerInchX := aPixelsPerInchX;
  fPixelsPerInchY := aPixelsPerInchY;
end;

function TRVVCLRenderTarget.ScaleX(const aScreenPixels: Integer): Integer;
begin
  if fPixelsPerInchX = 96 then
    Result := aScreenPixels
  else
    Result := MulDiv(aScreenPixels, fPixelsPerInchX, 96);
end;

function TRVVCLRenderTarget.ScaleY(const aScreenPixels: Integer): Integer;
begin
  if fPixelsPerInchY = 96 then
    Result := aScreenPixels
  else
    Result := MulDiv(aScreenPixels, fPixelsPerInchY, 96);
end;

procedure TRVVCLRenderTarget.SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TRVColor);
var
  lStyle: TFontStyles;
begin
  fCanvas.Font.Name := aFontInfo.FontName;
  if fPixelsPerInchY = 96 then
    fCanvas.Font.Size := aFontInfo.Size
  else
    fCanvas.Font.Height := -MulDiv(aFontInfo.Size, fPixelsPerInchY, 72);
  lStyle := [];
  if aFontInfo.Bold then Include(lStyle, fsBold);
  if aFontInfo.Italic then Include(lStyle, fsItalic);
  if aFontInfo.Underline then Include(lStyle, fsUnderline);
  if aFontInfo.StrikeOut then Include(lStyle, fsStrikeOut);
  fCanvas.Font.Style := lStyle;
  fCanvas.Font.Charset := aFontInfo.CharSet;
  if aColorOverride <> rvclNone then
    fCanvas.Font.Color := TColor(aColorOverride)
  else
    fCanvas.Font.Color := TColor(aFontInfo.Color);
end;

procedure TRVVCLRenderTarget.GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer);
var
  lMetrics: TTextMetric;
begin
  GetTextMetrics(fCanvas.Handle, lMetrics);
  aAscent := lMetrics.tmAscent;
  aDescent := lMetrics.tmDescent;
  aExternalLeading := lMetrics.tmExternalLeading;
end;

procedure TRVVCLRenderTarget.MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer);
var
  lSize: TSize;
begin
  GetTextExtentExPoint(fCanvas.Handle, PChar(aText), Length(aText), aMaxWidth, @aFitCount, nil, lSize);
  if aFitCount < Length(aText) then
    GetTextExtentPoint32(fCanvas.Handle, PChar(aText), aFitCount, lSize);
  aTextWidth := lSize.cx;
  aTextHeight := lSize.cy;
end;

function TRVVCLRenderTarget.GetTextWidth(const aText: string): Integer;
begin
  Result := fCanvas.TextWidth(aText);
end;

procedure TRVVCLRenderTarget.DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TRVColor; const aTransparent: Boolean);
begin
  if aTransparent then
    SetBkMode(fCanvas.Handle, TRANSPARENT)
  else
  begin
    SetBkMode(fCanvas.Handle, OPAQUE);
    fCanvas.Brush.Color := TColor(aBgColor);
  end;
  fCanvas.TextOut(aX, aY, aText);
end;

procedure TRVVCLRenderTarget.GetObjectSize(const aStyleNo: Integer; const aObj: TPersistent; const aImgNo: Integer; var aWidth, aHeight: Integer);
begin
  aWidth := 0;
  aHeight := 0;
  if not Assigned(aObj) then
    Exit;

  case aStyleNo of
    rvsComponent:
      begin
        aWidth := TControl(aObj).Width;
        aHeight := TControl(aObj).Height;
      end;
    rvsPicture:
      begin
        aWidth := TGraphic(aObj).Width;
        aHeight := TGraphic(aObj).Height;
      end;
    rvsHotSpot, rvsBullet:
      begin
        aWidth := TImageList(aObj).Width;
        aHeight := TImageList(aObj).Height;
      end;
  end;
end;

procedure TRVVCLRenderTarget.DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aGraphic: TPersistent);
begin
  if aGraphic is TGraphic then
    fCanvas.StretchDraw(Rect(aX, aY, aX + aWidth, aY + aHeight), TGraphic(aGraphic));
end;

procedure TRVVCLRenderTarget.DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TPersistent; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TRVColor);
var
  lImageList: TImageList;
begin
  if not (aImageList is TImageList) then
    Exit;

  lImageList := TImageList(aImageList);
  if aSelected then
  begin
    lImageList.DrawingStyle := dsSelected;
    lImageList.BlendColor := TColor(aSelColor);
  end
  else
    lImageList.DrawingStyle := ImgList.dsNormal;
  lImageList.Draw(fCanvas, aX, aY, aImageIndex);
end;

procedure TRVVCLRenderTarget.DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TRVColor);
begin
  fCanvas.Pen.Color := TColor(aColor);
  fCanvas.MoveTo(aX1, aY1);
  fCanvas.LineTo(aX2, aY2);
end;

procedure TRVVCLRenderTarget.FillRect(const aRect: TRect; const aColor: TRVColor);
begin
  fCanvas.Brush.Color := TColor(aColor);
  fCanvas.FillRect(aRect);
end;

{ TRVScroller }

constructor TRVScroller.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);
  fSmallStep := 1;
  TabStop := True;
end;

procedure TRVScroller.CreateParams(var aParams: TCreateParams);
begin
  inherited CreateParams(aParams);
  with aParams do
    Style := Style or WS_CLIPCHILDREN or WS_HSCROLL or WS_VSCROLL;
end;

procedure TRVScroller.CreateWnd;
begin
  inherited CreateWnd;
  fVScrollVisible := True;
  fHScrollVisible := True;
  AfterCreateWnd;
end;

procedure TRVScroller.AfterCreateWnd;
begin
  UpdateVScrollBar;
  UpdateHScrollBar;
end;

function TRVScroller.GetVScrollMax: Integer;
begin
  if fVScrollPage > 0 then
    Result := fVScrollMax - fVScrollPage + 1
  else
    Result := fVScrollMax;
  if Result < 0 then
    Result := 0;
end;

function TRVScroller.GetHScrollMax: Integer;
begin
  if fHScrollPage > 0 then
    Result := fHScrollMax - fHScrollPage + 1
  else
    Result := fHScrollMax;
  if Result < 0 then
    Result := 0;
end;

procedure TRVScroller.UpdateScrollBars(const aContentWidth, aContentHeight: Integer);
begin
  fHScrollMax := aContentWidth - 1;
  fHScrollPage := ClientWidth;
  if fHScrollPos > GetHScrollMax then
    fHScrollPos := GetHScrollMax;
  if fHScrollPos < 0 then
    fHScrollPos := 0;
  UpdateHScrollBar;

  fVScrollMax := aContentHeight - 1;
  fVScrollPage := ClientHeight;
  if fVScrollPos > GetVScrollMax then
    fVScrollPos := GetVScrollMax;
  if fVScrollPos < 0 then
    fVScrollPos := 0;
  UpdateVScrollBar;
end;

procedure TRVScroller.UpdateVScrollBar;
var
  lScrollInfo: TScrollInfo;
begin
  if not HandleAllocated then
    Exit;

  FillChar(lScrollInfo, SizeOf(lScrollInfo), 0);
  lScrollInfo.cbSize := SizeOf(lScrollInfo);
  lScrollInfo.fMask := SIF_ALL;
  lScrollInfo.nMin := 0;
  lScrollInfo.nPage := fVScrollPage;
  lScrollInfo.nMax := fVScrollMax;
  lScrollInfo.nPos := fVScrollPos;
  lScrollInfo.nTrackPos := 0;
  SetScrollInfo(Handle, SB_VERT, lScrollInfo, True);
  if fVScrollMax >= fVScrollPage then
    VScrollVisible := True;
end;

procedure TRVScroller.UpdateHScrollBar;
var
  lScrollInfo: TScrollInfo;
begin
  if not HandleAllocated then
    Exit;

  FillChar(lScrollInfo, SizeOf(lScrollInfo), 0);
  lScrollInfo.cbSize := SizeOf(lScrollInfo);
  lScrollInfo.fMask := SIF_ALL;
  lScrollInfo.nMin := 0;
  lScrollInfo.nPage := fHScrollPage;
  lScrollInfo.nMax := fHScrollMax;
  lScrollInfo.nPos := fHScrollPos;
  lScrollInfo.nTrackPos := 0;
  SetScrollInfo(Handle, SB_HORZ, lScrollInfo, True);
  if fHScrollMax >= fHScrollPage then
    HScrollVisible := True;
end;

procedure TRVScroller.ScrollChildren(const aDx, aDy: Integer);
var
  i: Integer;
begin
  if (aDx = 0) and (aDy = 0) then
    Exit;

  for i := 0 to ControlCount - 1 do
    with Controls[i] do
      SetBounds(Left + aDx, Top + aDy, Width, Height);
end;

procedure TRVScroller.WMHScroll(var aMessage: TWMHScroll);
begin
  with aMessage do
    case ScrollCode of
      SB_LINEUP: SetHScrollPos(fHScrollPos - fSmallStep);
      SB_LINEDOWN: SetHScrollPos(fHScrollPos + fSmallStep);
      SB_PAGEUP: SetHScrollPos(fHScrollPos - fHScrollPage);
      SB_PAGEDOWN: SetHScrollPos(fHScrollPos + fHScrollPage);
      SB_THUMBPOSITION, SB_THUMBTRACK: SetHScrollPos(Pos);
      SB_TOP: SetHScrollPos(0);
      SB_BOTTOM: SetHScrollPos(GetHScrollMax);
    end;
end;

procedure TRVScroller.WMVScroll(var aMessage: TWMVScroll);
begin
  with aMessage do
    case ScrollCode of
      SB_LINEUP: SetVScrollPos(fVScrollPos - fSmallStep);
      SB_LINEDOWN: SetVScrollPos(fVScrollPos + fSmallStep);
      SB_PAGEUP: SetVScrollPos(fVScrollPos - fVScrollPage);
      SB_PAGEDOWN: SetVScrollPos(fVScrollPos + fVScrollPage);
      SB_THUMBPOSITION, SB_THUMBTRACK: SetVScrollPos(Pos);
      SB_TOP: SetVScrollPos(0);
      SB_BOTTOM: SetVScrollPos(GetVScrollMax);
    end;
end;

procedure TRVScroller.WMGetDlgCode(var aMessage: TWMGetDlgCode);
begin
  aMessage.Result := DLGC_WANTARROWS;
end;

procedure TRVScroller.CMShowingChanged(var aMessage: TMessage);
begin
  inherited;
  UpdateVScrollBar;
  UpdateHScrollBar;
end;

procedure TRVScroller.SetVScrollPos(const aPos: Integer);
var
  lNewPos, lDelta: Integer;
begin
  if not HandleAllocated then
    Exit;

  lNewPos := aPos;
  if lNewPos > GetVScrollMax then
    lNewPos := GetVScrollMax;
  if lNewPos < 0 then
    lNewPos := 0;
  lDelta := fVScrollPos - lNewPos;
  fVScrollPos := lNewPos;
  SetScrollPos(Handle, SB_VERT, fVScrollPos, True);
  ScrollChildren(0, lDelta);
  ScrollWindow(Handle, 0, lDelta, nil, nil);
  if Assigned(fOnVScrolled) then
    fOnVScrolled(Self);
end;

procedure TRVScroller.ScrollTo(const aY: Integer);
begin
  SetVScrollPos(aY);
end;

procedure TRVScroller.SetHScrollPos(const aPos: Integer);
var
  lNewPos, lDelta: Integer;
begin
  if not HandleAllocated then
    Exit;

  lNewPos := aPos;
  if lNewPos > GetHScrollMax then
    lNewPos := GetHScrollMax;
  if lNewPos < 0 then
    lNewPos := 0;
  lDelta := fHScrollPos - lNewPos;
  fHScrollPos := lNewPos;
  SetScrollPos(Handle, SB_HORZ, fHScrollPos, True);
  ScrollChildren(lDelta, 0);
  ScrollWindow(Handle, lDelta, 0, nil, nil);
end;

procedure TRVScroller.SetVScrollVisible(const aVisible: Boolean);
begin
  fVScrollVisible := aVisible;
  if HandleAllocated then
    ShowScrollBar(Handle, SB_VERT, aVisible);
end;

procedure TRVScroller.SetHScrollVisible(const aVisible: Boolean);
begin
  fHScrollVisible := aVisible;
  if HandleAllocated then
    ShowScrollBar(Handle, SB_HORZ, aVisible);
end;

procedure TRVScroller.Paint;
begin
  Canvas.Brush.Color := Color;
  Canvas.FillRect(Canvas.ClipRect);
end;

{ TRichView }

constructor TRichView.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);
  fEngine := TRVLayoutEngine.Create(True);
  fClientTextWidth := False;
  fLeftMargin := 5;
  fRightMargin := 5;
  fMaxTextWidth := 0;
  fMinTextWidth := 0;
  fBackgroundStyle := bsNoBitmap;
  fBackBitmap := TBitmap.Create;
  fLastJumpMovedAbove := -1;
  fLastJumpDowned := -1;
  fLastItemFormatted := -1;
  fFirstJumpNo := 0;
  fSkipFormatting := False;
  fDisplayOptions := [rvdoImages, rvdoComponents, rvdoBullets];
  fDelimiters := ' .;,:(){}"';
  fDrawHover := False;
  fAllowSelection := True;
  fSingleClick := False;
  Width := 100;
  Height := 40;
  Deselect;
end;

destructor TRichView.Destroy;
begin
  Clear;
  fBackBitmap.Free;
  fEngine.Free;
  inherited Destroy;
end;

function TRichView.GetDesignCaption: string;
begin
  Result := ClassName + ' v' + RICHVIEW_VERSION;
end;

procedure TRichView.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fStyle) then
    Style := nil;
end;

procedure TRichView.Clear;
var
  i: Integer;
  lItem: TRVItem;
begin
  Deselect;
  for i := 0 to fEngine.ItemCount - 1 do
  begin
    lItem := fEngine.Items[i];
    if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) and (not lItem.OwnsObj) then
      RemoveControl(TControl(lItem.Obj));
  end;
  fEngine.Clear;
  fLastItemFormatted := -1;
  fLastBaseline := 0;
  fVScrollPos := 0;
  fHScrollPos := 0;
end;

procedure TRichView.AddFromNewLine(const aText: string; const aStyleNo: Integer);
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

procedure TRichView.Add(const aText: string; const aStyleNo: Integer);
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

procedure TRichView.AddCenterLine(const aText: string; const aStyleNo: Integer);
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

procedure TRichView.AddText(const aText: string; const aStyleNo: Integer);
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

procedure TRichView.AddTextFromNewLine(const aText: string; const aStyleNo: Integer);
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

procedure TRichView.AddBreak;
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsBreak;
  fEngine.ItemList.Add(lItem);
end;

function TRichView.AddNamedCheckPoint(const aCpName: string): Integer;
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

function TRichView.AddCheckPoint: Integer;
begin
  Result := AddNamedCheckPoint('');
end;

function TRichView.GetCheckPointY(const aNo: Integer): Integer;
begin
  if (aNo >= 0) and (aNo < fEngine.CheckPointCount) then
    Result := fEngine.CheckPoints[aNo].Y
  else
    Result := 0;
end;

function TRichView.GetJumpPointY(const aNo: Integer): Integer;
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

procedure TRichView.AddPicture(const aGraphic: TGraphic; const aOwnsGraphic: Boolean);
var
  lItem: TRVItem;
begin
  lItem := TRVItem.Create;
  lItem.StyleNo := rvsPicture;
  lItem.Obj := aGraphic;
  lItem.OwnsObj := aOwnsGraphic;
  lItem.SameAsPrev := False;
  lItem.Center := False;
  fEngine.ItemList.Add(lItem);
end;

procedure TRichView.AddHotSpot(const aImageNo: Integer; const aImageList: TImageList; const aFromNewLine: Boolean);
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

procedure TRichView.AddBullet(const aImageNo: Integer; const aImageList: TImageList; const aFromNewLine: Boolean);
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

procedure TRichView.AddControl(const aControl: TControl; const aCenter: Boolean; const aOwnsControl: Boolean);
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
  InsertControl(aControl);
end;

function TRichView.AddTable: TRVTableItem;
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

function TRichView.GetMaxPictureWidth: Integer;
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
      lWidth := TGraphic(lItem.Obj).Width;
      if lWidth > Result then
        Result := lWidth;
    end
    else if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) then
    begin
      lWidth := TControl(lItem.Obj).Width;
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

function TRichView.GetLineCount: Integer;
begin
  Result := fEngine.ItemCount;
end;

function TRichView.GetLastCP: Integer;
begin
  Result := fEngine.CheckPointCount - 1;
end;

procedure TRichView.AppendFrom(const aSource: TRichView);
var
  i: Integer;
  lGraphic: TGraphic;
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
          lGraphic := TGraphic(TGraphicClass(lItem.Obj.ClassType).Create);
          lGraphic.Assign(lItem.Obj);
          AddPicture(lGraphic, True);
        end;
      rvsHotSpot: AddHotSpot(lItem.ImgNo, TImageList(lItem.Obj), not lItem.SameAsPrev);
      rvsBullet: AddBullet(lItem.ImgNo, TImageList(lItem.Obj), not lItem.SameAsPrev);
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

procedure TRichView.DeleteLines(const aFirstLine: Integer; aCount: Integer);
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
    if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) and (not lItem.OwnsObj) then
      RemoveControl(TControl(lItem.Obj));
  end;

  for i := 1 to aCount do
    fEngine.ItemList.Delete(aFirstLine);

  fLastItemFormatted := -1;
  fLastBaseline := 0;
end;

procedure TRichView.DeleteSection(const aCpName: string);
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

procedure TRichView.WMSize(var aMessage: TWMSize);
begin
  inherited;
  FormatInternal(True, 0, False);
  if Assigned(fOnResized) then
    fOnResized(Self);
end;

procedure TRichView.Format;
begin
  FormatInternal(False, 0, False);
end;

procedure TRichView.FormatTail;
begin
  FormatInternal(False, 0, True);
end;

procedure TRichView.FormatInternal(const aOnlyResized: Boolean; const aDepth: Integer; const aOnlyTail: Boolean);
var
  lTarget: TRVVCLRenderTarget;
  lMaxW, lOldY, lOldTextWidth, lStartItem: Integer;
  lStartNo, lEndNo, lStartOffs, lEndOffs: Integer;
begin
  if (csDesigning in ComponentState) or (not Assigned(fStyle)) or fSkipFormatting or (aDepth > 1) then
    Exit;

  fSkipFormatting := True;
  try
    if not HandleAllocated then
      HandleNeeded;

    if aDepth = 0 then
      StoreSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);

    lOldY := fVScrollPos;
    lOldTextWidth := fEngine.TextWidth;

    lMaxW := ClientWidth - (fLeftMargin + fRightMargin);
    if GetMaxPictureWidth > lMaxW then
      lMaxW := GetMaxPictureWidth;
    if lMaxW < fMinTextWidth then
      lMaxW := fMinTextWidth;

    if fClientTextWidth then
    begin
      fEngine.TextWidth := ClientWidth - (fLeftMargin + fRightMargin);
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

      lTarget := TRVVCLRenderTarget.Create(Canvas);
      try
        fEngine.Format(lTarget, fEngine.TextWidth, lStartItem, fLastBaseline);
      finally
        lTarget.Free;
      end;
    end;

    if fClientTextWidth then
      UpdateScrollBars(lMaxW + fLeftMargin + fRightMargin, fEngine.TextHeight)
    else
      UpdateScrollBars(fEngine.TextWidth + fLeftMargin + fRightMargin, fEngine.TextHeight);

    AdjustChildrenCoords;

    if (lMaxW <> ClientWidth - (fLeftMargin + fRightMargin)) and
       (lOldTextWidth <> fEngine.TextWidth) and
       (not fClientTextWidth) then
      FormatInternal(aOnlyResized, aDepth + 1, aOnlyTail);

    if aOnlyResized then
      ScrollTo(lOldY);
    if aOnlyTail then
      ScrollTo(fEngine.TextHeight);
    if aDepth = 0 then
      RestoreSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);

    fLastItemFormatted := fEngine.ItemCount - 1;
  finally
    fSkipFormatting := False;
  end;
end;

procedure TRichView.AdjustChildrenCoords;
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
      TControl(lItem.Obj).Left := lDrawItem.Left - fHScrollPos;
      TControl(lItem.Obj).Top := lDrawItem.Top - fVScrollPos;
    end;
  end;
end;

function TRichView.GetDrawLineNo(const aBoundLine: Integer; const aIsFirst: Boolean): Integer;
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

function TRichView.GetFirstLineVisible: Integer;
var
  lVisibleIndex: Integer;
begin
  lVisibleIndex := GetDrawLineNo(fVScrollPos, True);
  if lVisibleIndex >= fEngine.DrawItemCount then
    lVisibleIndex := fEngine.DrawItemCount - 1;
  if lVisibleIndex < 0 then
    Result := -1
  else
    Result := fEngine.DrawItems[lVisibleIndex].ItemNo;
end;

function TRichView.GetLastLineVisible: Integer;
var
  lVisibleIndex: Integer;
begin
  lVisibleIndex := GetDrawLineNo(fVScrollPos + ClientHeight, False);
  if lVisibleIndex >= fEngine.DrawItemCount then
    lVisibleIndex := fEngine.DrawItemCount - 1;
  if lVisibleIndex < 0 then
    Result := -1
  else
    Result := fEngine.DrawItems[lVisibleIndex].ItemNo;
end;

procedure TRichView.SetBackBitmap(const aValue: TBitmap);
begin
  fBackBitmap.Assign(aValue);
  Invalidate;
end;

procedure TRichView.SetBackgroundStyle(const aValue: TRVBackgroundStyle);
begin
  fBackgroundStyle := aValue;
  Invalidate;
end;

procedure TRichView.DrawBack(const aDC: HDC; const aRect: TRect; const aWidth, aHeight: Integer);
var
  i, j: Integer;
  lBrush: HBRUSH;
  lBmpDC: HDC;
begin
  if not Assigned(fStyle) then
    Exit;

  if fBackBitmap.Empty or (fBackgroundStyle = bsNoBitmap) then
  begin
    lBrush := CreateSolidBrush(ColorToRGB(TColor(fStyle.Color)));
    FillRect(aDC, aRect, lBrush);
    DeleteObject(lBrush);
    Exit;
  end;

  case fBackgroundStyle of
    bsTiled:
      begin
        lBmpDC := CreateCompatibleDC(aDC);
        SelectObject(lBmpDC, fBackBitmap.Handle);
        for i := aRect.Top div fBackBitmap.Height to aRect.Bottom div fBackBitmap.Height do
          for j := aRect.Left div fBackBitmap.Width to aRect.Right div fBackBitmap.Width do
            BitBlt(aDC, j * fBackBitmap.Width, i * fBackBitmap.Height,
              fBackBitmap.Width, fBackBitmap.Height, lBmpDC, 0, 0, SRCCOPY);
        DeleteDC(lBmpDC);
      end;

    bsStretched:
      begin
        lBmpDC := CreateCompatibleDC(aDC);
        SelectObject(lBmpDC, fBackBitmap.Handle);
        StretchBlt(aDC, 0, 0, aWidth, aHeight,
          lBmpDC, 0, 0, fBackBitmap.Width, fBackBitmap.Height, SRCCOPY);
        DeleteDC(lBmpDC);
      end;

    bsTiledAndScrolled:
      begin
        lBmpDC := CreateCompatibleDC(aDC);
        SelectObject(lBmpDC, fBackBitmap.Handle);
        for i := (aRect.Top + fVScrollPos) div fBackBitmap.Height to (aRect.Bottom + fVScrollPos) div fBackBitmap.Height do
          for j := (aRect.Left + fHScrollPos) div fBackBitmap.Width to (aRect.Right + fHScrollPos) div fBackBitmap.Width do
            BitBlt(aDC, j * fBackBitmap.Width - fHScrollPos, i * fBackBitmap.Height - fVScrollPos,
              fBackBitmap.Width, fBackBitmap.Height, lBmpDC, 0, 0, SRCCOPY);
        DeleteDC(lBmpDC);
      end;
  end;
end;

procedure TRichView.Paint;
var
  lClipRect: TRect;
  lState: TRVRenderState;
  lMemDC: HDC;
  lMemBmp, lOldBmp: HBITMAP;
  lTarget: TRVVCLRenderTarget;
begin
  lClipRect := Canvas.ClipRect;

  if (csDesigning in ComponentState) or (not Assigned(fStyle)) then
  begin
    if Assigned(fStyle) then
      Canvas.Brush.Color := TColor(fStyle.Color)
    else
      Canvas.Brush.Color := clWindow;
    Canvas.FillRect(lClipRect);
    Canvas.Font.Color := clWindowText;
    Canvas.Font.Name := 'Arial';
    Canvas.Font.Size := 8;
    if csDesigning in ComponentState then
      Canvas.TextOut(4, 4, GetDesignCaption)
    else
      Canvas.TextOut(4, 4, 'Error: Style is not assigned');
    Canvas.Pen.Color := clBtnShadow;
    Canvas.Rectangle(0, 0, ClientWidth, ClientHeight);
    Exit;
  end;

  lMemDC := CreateCompatibleDC(Canvas.Handle);
  lMemBmp := CreateCompatibleBitmap(Canvas.Handle, lClipRect.Right - lClipRect.Left, lClipRect.Bottom - lClipRect.Top);
  lOldBmp := SelectObject(lMemDC, lMemBmp);
  SetWindowOrgEx(lMemDC, lClipRect.Left, lClipRect.Top, nil);

  DrawBack(lMemDC, lClipRect, ClientWidth, ClientHeight);

  Canvas.Handle := lMemDC;
  lTarget := TRVVCLRenderTarget.Create(Canvas);
  try
    GetSelBounds(lState.SelStartDrawItem, lState.SelEndDrawItem, lState.SelStartOffs, lState.SelEndOffs);
    lState.HoverJumpID := fLastJumpMovedAbove;
    lState.DrawHover := fDrawHover;

    fEngine.Render(
      lTarget,
      lClipRect,
      fHScrollPos,
      fVScrollPos,
      lState);
  finally
    lTarget.Free;
  end;

  Canvas.Handle := 0;
  BitBlt(Canvas.Handle, lClipRect.Left, lClipRect.Top, lClipRect.Right - lClipRect.Left, lClipRect.Bottom - lClipRect.Top,
    lMemDC, lClipRect.Left, lClipRect.Top, SRCCOPY);
  SelectObject(lMemDC, lOldBmp);
  DeleteObject(lMemBmp);
  DeleteDC(lMemDC);
end;

procedure TRichView.WMEraseBkgnd(var aMessage: TWMEraseBkgnd);
begin
  aMessage.Result := 1;
end;

procedure TRichView.AfterCreateWnd;
begin
  inherited AfterCreateWnd;
  if fClientTextWidth then
    UpdateScrollBars(fMaxTextWidth + fLeftMargin + fRightMargin, fEngine.TextHeight)
  else
    UpdateScrollBars(fEngine.TextWidth + fLeftMargin + fRightMargin, fEngine.TextHeight);
end;

procedure TRichView.InvalidateJumpRect(const aId: Integer);
var
  lRect: TRect;
  i: Integer;
begin
  if not Assigned(fStyle) then
    Exit;

  if fStyle.FullRedraw then
  begin
    Invalidate;
    Exit;
  end;

  for i := 0 to fEngine.JumpCount - 1 do
    if fEngine.Jumps[i].Id = aId then
    begin
      lRect := fEngine.Jumps[i].Bounds;
      OffsetRect(lRect, -fHScrollPos, -fVScrollPos);
      InvalidateRect(Handle, @lRect, False);
    end;
end;

procedure TRichView.CMMouseLeave(var aMessage: TMessage);
begin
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

procedure TRichView.MouseMove(aShift: TShiftState; aX, aY: Integer);
var
  i, lNo, lOffs, lYClamped: Integer;
  lJump: TRVJumpInfo;
begin
  inherited MouseMove(aShift, aX, aY);

  if fSelecting then
  begin
    if aY < 0 then
      SetVScrollPos(fVScrollPos - 10)
    else if aY > ClientHeight then
      SetVScrollPos(fVScrollPos + 10);

    lYClamped := aY;
    if lYClamped < 0 then
      lYClamped := 0;
    if lYClamped > ClientHeight then
      lYClamped := ClientHeight;

    FindItemForSel(aX + fHScrollPos, lYClamped + fVScrollPos, lNo, lOffs);
    fSelEndNo := lNo;
    fSelEndOffs := lOffs;
    Invalidate;
  end;

  for i := 0 to fEngine.JumpCount - 1 do
  begin
    lJump := fEngine.Jumps[i];
    if (aX >= lJump.Bounds.Left - fHScrollPos) and (aX <= lJump.Bounds.Right - fHScrollPos) and
       (aY >= lJump.Bounds.Top - fVScrollPos) and (aY <= lJump.Bounds.Bottom - fVScrollPos) then
    begin
      if Assigned(fStyle) then
        Cursor := TCursor(fStyle.JumpCursor);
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
    Invalidate;
end;

procedure TRichView.MouseDown(aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
var
  i, lNo, lStyleNo: Integer;
  lClickedWord: string;
  lJump: TRVJumpInfo;
begin
  if CanFocus then
    SetFocus;

  if aButton <> mbLeft then
  begin
    inherited MouseDown(aButton, aShift, aX, aY);
    Exit;
  end;

  fXClicked := aX;
  fYClicked := aY;
  fLastJumpDowned := -1;
  for i := 0 to fEngine.JumpCount - 1 do
  begin
    lJump := fEngine.Jumps[i];
    if (aX >= lJump.Bounds.Left - fHScrollPos) and (aX <= lJump.Bounds.Right - fHScrollPos) and
       (aY >= lJump.Bounds.Top - fVScrollPos) and (aY <= lJump.Bounds.Bottom - fVScrollPos) then
    begin
      fLastJumpDowned := lJump.Id;
      Break;
    end;
  end;

  if fAllowSelection then
  begin
    FindItemForSel(fXClicked + fHScrollPos, fYClicked + fVScrollPos, lNo, fSelStartOffs);
    fSelStartNo := lNo;
    fSelEndNo := lNo;
    fSelecting := (lNo <> -1);
    fSelEndOffs := fSelStartOffs;
    Invalidate;
  end;

  if fSingleClick and Assigned(fOnRVDblClick) and FindClickedWord(lClickedWord, lStyleNo) then
    fOnRVDblClick(Self, lClickedWord, lStyleNo);

  inherited MouseDown(aButton, aShift, aX, aY);
end;

procedure TRichView.MouseUp(aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
var
  i, lStyleNo, lNo, lOffs, lYClamped: Integer;
  lClickedWord: string;
  lPoint: TPoint;
  lJump: TRVJumpInfo;
begin
  fXClicked := aX;
  fYClicked := aY;

  if fSelecting and (aButton = mbLeft) then
  begin
    lYClamped := aY;
    if lYClamped < 0 then
      lYClamped := 0;
    if lYClamped > ClientHeight then
      lYClamped := ClientHeight;

    FindItemForSel(fXClicked + fHScrollPos, lYClamped + fVScrollPos, lNo, lOffs);
    fSelEndNo := lNo;
    fSelEndOffs := lOffs;
    fSelecting := False;
    Invalidate;
    if Assigned(fOnSelect) then
      fOnSelect(Self);
  end;

  if aButton = mbRight then
  begin
    inherited MouseUp(aButton, aShift, aX, aY);

    if not Assigned(fOnRVRightClick) then
      Exit;

    lPoint.X := fXClicked;
    lPoint.Y := fYClicked;
    lPoint := ClientToScreen(lPoint);
    if FindClickedWord(lClickedWord, lStyleNo) then
      fOnRVRightClick(Self, lClickedWord, lStyleNo, lPoint.X, lPoint.Y);

    Exit;
  end;

  if aButton <> mbLeft then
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
         (aX >= lJump.Bounds.Left - fHScrollPos) and (aX <= lJump.Bounds.Right - fHScrollPos) and
         (aY >= lJump.Bounds.Top - fVScrollPos) and (aY <= lJump.Bounds.Bottom - fVScrollPos) then
      begin
        fOnJump(Self, lJump.Id + fFirstJumpNo);
        Break;
      end;
    end;
  end;

  fLastJumpDowned := -1;
  inherited MouseUp(aButton, aShift, aX, aY);
end;

procedure TRichView.DblClick;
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

function TRichView.FindDrawItemAtPos(const aX, aY: Integer): Integer;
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

procedure TRichView.FindItemForSel(const aX, aY: Integer; var aNo, aOffset: Integer);
var
  lStyleNo, i, a, b, lMid, lMidTop, lMidBottom, lMidLeft, lMidRight, lBeginLine, lEndLine: Integer;
  lFitCount, lTextW, lTextH: Integer;
  lDrawItem: TRVDrawItem;
  lItem: TRVItem;
  lSubStr: string;
  lTarget: TRVVCLRenderTarget;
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
        lTarget := TRVVCLRenderTarget.Create(Canvas);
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

function TRichView.FindClickedWord(var aClickedWord: string; var aStyleNo: Integer): Boolean;
var
  lNo, lFitCount, lTextWidth, lTextHeight, lMaxIndex, lFirstIndex, lLength: Integer;
  lItem: TRVItem;
  lDrawItem: TRVDrawItem;
  lTarget: TRVVCLRenderTarget;
begin
  Result := False;
  lNo := FindDrawItemAtPos(fXClicked + fHScrollPos, fYClicked + fVScrollPos);
  if (lNo = -1) or not Assigned(fStyle) then
    Exit;

  lDrawItem := fEngine.DrawItems[lNo];
  lItem := fEngine.Items[lDrawItem.ItemNo];
  aStyleNo := lItem.StyleNo;
  aClickedWord := Copy(lItem.Text, lDrawItem.Offs, lDrawItem.Len);

  if aStyleNo >= 0 then
  begin
    lTarget := TRVVCLRenderTarget.Create(Canvas);
    try
      lTarget.SetFont(fStyle.TextStyles[aStyleNo]);
      lTarget.MeasureText(aClickedWord, fXClicked + fHScrollPos - lDrawItem.Left, lFitCount, lTextWidth, lTextHeight);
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

procedure TRichView.Deselect;
begin
  fSelecting := False;
  fSelStartNo := -1;
  fSelEndNo := -1;
  fSelStartOffs := 0;
  fSelEndOffs := 0;
  if HandleAllocated then
    Invalidate;
  if Assigned(fOnSelect) then
    fOnSelect(Self);
end;

procedure TRichView.SelectAll;
begin
  if fEngine.DrawItemCount = 0 then
    Exit;

  fSelStartNo := 0;
  fSelEndNo := fEngine.DrawItemCount - 1;
  fSelStartOffs := 0;
  fSelEndOffs := 0;

  if fEngine.Items[fEngine.DrawItems[fSelEndNo].ItemNo].StyleNo >= 0 then
    fSelEndOffs := fEngine.DrawItems[fSelEndNo].Len + 1;

  if HandleAllocated then
    Invalidate;

  if Assigned(fOnSelect) then
    fOnSelect(Self);
end;

procedure TRichView.GetSelBounds(var aStartNo, aEndNo, aStartOffset, aEndOffset: Integer);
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

procedure TRichView.StoreSelBounds(var aStartNo, aEndNo, aStartOffset, aEndOffset: Integer);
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

procedure TRichView.RestoreSelBounds(const aStartNo, aEndNo, aStartOffset, aEndOffs: Integer);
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

function TRichView.SelectionExists: Boolean;
var
  lStartNo, lEndNo, lStartOffs, lEndOffs: Integer;
begin
  GetSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);
  Result := not ((lStartNo = -1) or (lEndNo = -1) or ((lStartNo = lEndNo) and (lStartOffs = lEndOffs)));
end;

function TRichView.GetSelText: string;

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

procedure TRichView.CopyText;
var
  lMem: HGLOBAL;
  lText: string;
  lPtr: Pointer;
begin
  if SelectionExists then
  begin
    lText := GetSelText;
    if OpenClipboard(Handle) then
    begin
      EmptyClipboard;
      lMem := GlobalAlloc(GMEM_MOVEABLE or GMEM_DDESHARE, (Length(lText) + 1) * SizeOf(Char));
      if lMem <> 0 then
      begin
        lPtr := GlobalLock(lMem);
        Move(PChar(lText)^, lPtr^, (Length(lText) + 1) * SizeOf(Char));
        GlobalUnlock(lMem);
        {$IFDEF UNICODE}
        SetClipboardData(CF_UNICODETEXT, lMem);
        {$ELSE}
        SetClipboardData(CF_TEXT, lMem);
        {$ENDIF}
      end;
      CloseClipboard;
    end;
  end;
end;

procedure TRichView.KeyDown(var aKey: Word; aShift: TShiftState);
begin
  if SelectionExists and (ssCtrl in aShift) and ((aKey = Ord('C')) or (aKey = VK_INSERT)) then
    CopyText
  else if (ssCtrl in aShift) and (aKey = Ord('A')) then
    SelectAll
  else
    case aKey of
      VK_UP: SetVScrollPos(fVScrollPos - 10);
      VK_DOWN: SetVScrollPos(fVScrollPos + 10);
      VK_PRIOR: SetVScrollPos(fVScrollPos - fVScrollPage);
      VK_NEXT: SetVScrollPos(fVScrollPos + fVScrollPage);
      VK_HOME: SetVScrollPos(0);
      VK_END: SetVScrollPos(GetVScrollMax);
    else
      inherited KeyDown(aKey, aShift);
    end;
end;

function TRichView.DoMouseWheel(aShift: TShiftState; aWheelDelta: Integer; aMousePos: TPoint): Boolean;
begin
  SetVScrollPos(fVScrollPos - aWheelDelta div 4);
  Result := True;
end;

function TRichView.GetNextFileName(const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions): string;
var
  lFileName: string;
begin
  while True do
  begin
    Inc(aImageNo);
    lFileName := aPath + aPrefix + IntToStr(aImageNo) + '.bmp';
    Result := lFileName;

    if not FileExists(lFileName) then
      Exit;

    if rvsoOverrideImages in aOptions then
      Exit;
  end;
end;

function TRichView.SavePicture(const aDocumentSaveFormat: TRVSaveFormat; const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions; const aGraphic: TGraphic): string;
var
  lFileName: string;
  lBitmap: TBitmap;
begin
  lFileName := GetNextFileName(aPath, aPrefix, aImageNo, aOptions);
  Result := ExtractFileName(lFileName);
  if aGraphic is TBitmap then
    aGraphic.SaveToFile(lFileName)
  else
  begin
    lBitmap := TBitmap.Create;
    try
      lBitmap.Width := aGraphic.Width;
      lBitmap.Height := aGraphic.Height;
      lBitmap.Canvas.Draw(0, 0, aGraphic);
      lBitmap.SaveToFile(lFileName);
    finally
      lBitmap.Free;
    end;
  end;
end;

function TRichView.SaveHTML(const aFileName, aTitle, aImagesPrefix: string; const aOptions: TRVSaveOptions): Boolean;
var
  lNeedBR: Boolean;
  lBitmap: TBitmap;
  lBullets: TStringList;
  lRow, lColumn: Integer;
  lOutStrings: TStringList;
  lItem, lBulletItem: TRVItem;
  lLineBuf, lStr, lFileName, lBasePath: string;
  i, j, lCheckpointNo, lJumpNo, lImageNo: Integer;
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
      lOutStrings.Add('<HTML><HEAD><TITLE>' + RVMakeHTMLStr(aTitle) + '</TITLE></HEAD>');
      lOutStrings.Add('<BODY bgcolor=' + RVColorToHTML(ColorToRGB(TColor(fStyle.Color))));
      if (fBackgroundStyle <> bsNoBitmap) and (not fBackBitmap.Empty) then
      begin
        lOutStrings.Add('      background="' + SavePicture(rvsfHTML, lBasePath, aImagesPrefix, lImageNo, aOptions, fBackBitmap) + '"');
        if fBackgroundStyle <> bsTiledAndScrolled then
          lOutStrings.Add('      bgproperties=fixed');
      end;
      lOutStrings.Add('      leftmargin=' + IntToStr(fLeftMargin) + '>');
      lOutStrings.Add(RVOpenFontTag(fStyle.TextStyles[rvsNormal], fStyle.TextStyles[rvsNormal], ColorToRGB(TColor(fStyle.TextStyles[rvsNormal].Color)), False));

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
              fOnSaveComponentToFile(Self, lBasePath, TComponent(lItem.Obj), rvsfHTML, lStr);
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
                SavePicture(rvsfHTML, lBasePath, aImagesPrefix, lImageNo, aOptions, TGraphic(lItem.Obj)) + '">';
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
                lBitmap := TBitmap.Create;
                try
                  lBitmap.Width := TImageList(lItem.Obj).Width;
                  lBitmap.Height := TImageList(lItem.Obj).Height;
                  lBitmap.Canvas.Brush.Color := TColor(fStyle.Color);
                  lBitmap.Canvas.FillRect(Rect(0, 0, lBitmap.Width, lBitmap.Height));
                  TImageList(lItem.Obj).DrawingStyle := ImgList.dsNormal;
                  TImageList(lItem.Obj).Draw(lBitmap.Canvas, 0, 0, lItem.ImgNo);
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
                RVOpenFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal], ColorToRGB(TColor(fStyle.TextStyles[lItem.StyleNo].Color)), True) +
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
              RVOpenFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal], ColorToRGB(TColor(fStyle.TextStyles[lItem.StyleNo].Color)), True) +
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

      lOutStrings.SaveToFile(aFileName);
      Result := True;
    except
      Result := False;
    end;
  finally
    lBullets.Free;
    lOutStrings.Free;
  end;
end;

function TRichView.SaveText(const aFileName: string; const aLineWidth: Integer): Boolean;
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
                fOnSaveComponentToFile(Self, ExtractFilePath(aFileName), TComponent(lItem.Obj), rvsfText, lPadStr);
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

      lOutStrings.SaveToFile(aFileName);
      Result := True;
    except
      Result := False;
    end;
  finally
    lOutStrings.Free;
  end;
end;

{ TRVPrint }

constructor TRVPrint.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);
  fEngine := TRVLayoutEngine.Create(False);
  fPages := TObjectList.Create(True);
  fLeftMarginMM := 20;
  fRightMarginMM := 20;
  fTopMarginMM := 20;
  fBottomMarginMM := 20;
  fPreviewCorrection := True;
  fFormattingStarted := False;
end;

destructor TRVPrint.Destroy;
begin
  fPages.Free;
  fEngine.Free;
  inherited Destroy;
end;

procedure TRVPrint.Clear;
begin
  fPages.Clear;
  fEngine.Clear;
  fFormattingStarted := False;
end;

procedure TRVPrint.AssignSource(const aSource: TRichView);
begin
  fEngine.ShareItemsFrom(aSource.Engine);
  fPages.Clear;
  fFormattingStarted := False;
end;

function TRVPrint.GetPagesCount: Integer;
begin
  Result := fPages.Count;
end;

function TRVPrint.FormatPages(const aDisplayOptions: TRVDisplayOptions): Integer;
var
  lPpiX, lPpiY, lPhW, lPhH, lOffX, lOffY, lBaseline: Integer;
  lTarget: TRVVCLRenderTarget;
  lMeasureDC: HDC;
  lMeasureCanvas: TCanvas;
begin
  fFormattingStarted := True;
  if Assigned(fOnFormatting) then
    fOnFormatting(Self, 0, rvpsStarting);

  lPpiX := GetDeviceCaps(Printer.Handle, LOGPIXELSX);
  lPpiY := GetDeviceCaps(Printer.Handle, LOGPIXELSY);
  lPhW := GetDeviceCaps(Printer.Handle, PHYSICALWIDTH);
  lPhH := GetDeviceCaps(Printer.Handle, PHYSICALHEIGHT);
  lOffX := GetDeviceCaps(Printer.Handle, PHYSICALOFFSETX);
  lOffY := GetDeviceCaps(Printer.Handle, PHYSICALOFFSETY);

  fStartAt := MulDiv(fLeftMarginMM, 5 * lPpiX, 127) - lOffX;
  fEndAt := lPhW - MulDiv(fRightMarginMM, 5 * lPpiX, 127) - lOffX;
  fPageWidth := fEndAt - fStartAt;

  fTmpT := MulDiv(fTopMarginMM, 5 * lPpiY, 127) - lOffY;
  fTmpB := lPhH - MulDiv(fBottomMarginMM, 5 * lPpiY, 127) - lOffY;
  fPageHeight := fTmpB - fTmpT;

  fTmpL := fStartAt;
  fTmpR := fEndAt;

  fEngine.DisplayOptions := aDisplayOptions - [rvdoComponents];
  fEngine.LeftMargin := 0;
  fEngine.RightMargin := 0;

  lMeasureDC := CreateCompatibleDC(Printer.Handle);
  lMeasureCanvas := TCanvas.Create;
  try
    lMeasureCanvas.Handle := lMeasureDC;
    lMeasureCanvas.Font.PixelsPerInch := lPpiY;
    lTarget := TRVVCLRenderTarget.Create(lMeasureCanvas, lPpiX, lPpiY);
    try
      lBaseline := 0;
      fEngine.Format(lTarget, fPageWidth, 0, lBaseline);
    finally
      lTarget.Free;
    end;
  finally
    lMeasureCanvas.Handle := 0;
    lMeasureCanvas.Free;
    DeleteDC(lMeasureDC);
  end;

  fEngine.Paginate(fPageHeight, fPages);
  Result := fPages.Count;

  if Assigned(fOnFormatting) then
    fOnFormatting(Self, 0, rvpsFinished);
end;

procedure TRVPrint.PreformatPage(const aPageNo: Integer; const aPreview: Boolean);
var
  lPpiX, lPpiY, lPhW, lPhH, lOffX, lOffY: Integer;
begin
  if not fFormattingStarted then
    Exit;

  lPpiX := GetDeviceCaps(Printer.Handle, LOGPIXELSX);
  lPpiY := GetDeviceCaps(Printer.Handle, LOGPIXELSY);
  lPhW := GetDeviceCaps(Printer.Handle, PHYSICALWIDTH);
  lPhH := GetDeviceCaps(Printer.Handle, PHYSICALHEIGHT);
  lOffX := GetDeviceCaps(Printer.Handle, PHYSICALOFFSETX);
  lOffY := GetDeviceCaps(Printer.Handle, PHYSICALOFFSETY);

  fStartAt := MulDiv(fLeftMarginMM, 5 * lPpiX, 127) - lOffX;
  fEndAt := lPhW - MulDiv(fRightMarginMM, 5 * lPpiX, 127) - lOffX;

  fTmpL := fStartAt;
  fTmpT := MulDiv(fTopMarginMM, 5 * lPpiY, 127) - lOffY;
  fTmpR := fEndAt;
  fTmpB := lPhH - MulDiv(fBottomMarginMM, 5 * lPpiY, 127) - lOffY;

  if aPreview then
  begin
    if fPreviewCorrection then
      fLastPreviewPage := aPageNo;
  end;
end;

procedure TRVPrint.DrawPage(const aPageNo: Integer; const aCanvas: TCanvas; const aPageRect: TRect; const aPreview: Boolean);
var
  lPpiX, lPpiY: Integer;
  lPage: TRVPageInfo;
  lState: TRVRenderState;
  lTarget: TRVVCLRenderTarget;
begin
  if (aPageNo < 1) or (aPageNo > fPages.Count) then
    Exit;

  lPage := TRVPageInfo(fPages[aPageNo - 1]);
  lPpiX := GetDeviceCaps(Printer.Handle, LOGPIXELSX);
  lPpiY := GetDeviceCaps(Printer.Handle, LOGPIXELSY);

  if not aPreview then
    aCanvas.Font.PixelsPerInch := lPpiY;

  lTarget := TRVVCLRenderTarget.Create(aCanvas, lPpiX, lPpiY);
  try
    lState.SelStartDrawItem := -1;
    lState.SelEndDrawItem := -1;
    lState.SelStartOffs := 0;
    lState.SelEndOffs := 0;
    lState.HoverJumpID := -1;
    lState.DrawHover := False;

    fEngine.Render(
      lTarget,
      Bounds(0, lPage.StartY, fPageWidth, fPageHeight),
      -fTmpL,
      lPage.StartY - fTmpT,
      lState);
  finally
    lTarget.Free;
  end;
end;

procedure TRVPrint.PrintPages(const aFirstPageNo, aLastPageNo: Integer; const aTitle: string; const aCopies: Integer; const aCollate: Boolean);
var
  i, lFirst, lLast: Integer;
begin
  if fPages.Count = 0 then
    Exit;

  lFirst := aFirstPageNo;
  lLast := aLastPageNo;
  if lFirst < 1 then
    lFirst := 1;
  if lLast > fPages.Count then
    lLast := fPages.Count;

  Printer.Title := aTitle;
  Printer.Copies := aCopies;
  Printer.BeginDoc;
  try
    for i := lFirst to lLast do
    begin
      if i > lFirst then
        Printer.NewPage;

      PreformatPage(i, False);
      DrawPage(i, Printer.Canvas, Rect(0, 0, Printer.PageWidth, Printer.PageHeight), False);
      if Assigned(fOnSendingToPrinter) then
        fOnSendingToPrinter(Self, i, rvpsProceeding);
    end;
  finally
    Printer.EndDoc;
  end;

  if Assigned(fOnSendingToPrinter) then
    fOnSendingToPrinter(Self, 0, rvpsFinished);
end;

procedure TRVPrint.Print(const aTitle: string; const aCopies: Integer; const aCollate: Boolean);
begin
  PrintPages(1, fPages.Count, aTitle, aCopies, aCollate);
end;

procedure TRVPrint.MakePreview(const aPageNo: Integer; const aBmp: TBitmap);
var
  lPhW, lPhH: Integer;
begin
  if (aPageNo < 1) or (aPageNo > fPages.Count) then
    Exit;

  lPhW := GetDeviceCaps(Printer.Handle, PHYSICALWIDTH);
  lPhH := GetDeviceCaps(Printer.Handle, PHYSICALHEIGHT);

  aBmp.Canvas.Brush.Color := clWhite;
  aBmp.Canvas.FillRect(Rect(0, 0, aBmp.Width, aBmp.Height));
  SetMapMode(aBmp.Canvas.Handle, MM_ISOTROPIC);
  SetWindowExtEx(aBmp.Canvas.Handle, lPhW, lPhH, nil);
  SetViewportExtEx(aBmp.Canvas.Handle, aBmp.Width, aBmp.Height, nil);

  PreformatPage(aPageNo, True);
  DrawPage(aPageNo, aBmp.Canvas, Rect(0, 0, aBmp.Width, aBmp.Height), True);
end;

procedure TRVPrint.MakeMetafilePreview(const aPageNo: Integer; const aMetafile: TMetafile);
var
  lMetaCanvas: TMetafileCanvas;
  lPhW, lPhH, lPpiX, lPpiY: Integer;
begin
  if (aPageNo < 1) or (aPageNo > fPages.Count) then
    Exit;

  lPpiX := GetDeviceCaps(Printer.Handle, LOGPIXELSX);
  lPpiY := GetDeviceCaps(Printer.Handle, LOGPIXELSY);
  lPhW := GetDeviceCaps(Printer.Handle, PHYSICALWIDTH);
  lPhH := GetDeviceCaps(Printer.Handle, PHYSICALHEIGHT);

  aMetafile.Width := lPhW;
  aMetafile.Height := lPhH;
  lMetaCanvas := TMetafileCanvas.Create(aMetafile, Printer.Handle);
  try
    lMetaCanvas.Brush.Color := clWhite;
    lMetaCanvas.FillRect(Rect(0, 0, lPhW, lPhH));

    PreformatPage(aPageNo, True);
    DrawPage(aPageNo, lMetaCanvas, Rect(0, 0, lPhW, lPhH), True);
  finally
    lMetaCanvas.Free;
  end;

  aMetafile.Width := MulDiv(lPhW, 96, lPpiX);
  aMetafile.Height := MulDiv(lPhH, 96, lPpiY);
end;

end.

