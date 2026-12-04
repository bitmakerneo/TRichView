unit RichViewCore.FMX;

{$I sgmVersions.inc}

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Contnrs,
  System.IniFiles, System.Math, FMX.Types, FMX.Controls, FMX.Graphics,
  FMX.Layouts, FMX.TextLayout, FMX.Platform, FMX.ImgList;

const
  // Специальные типы элементов документа
  rvsBreak      = -1;
  rvsCheckPoint = -2;
  rvsPicture    = -3;
  rvsHotSpot    = -4;
  rvsComponent  = -5;
  rvsBullet     = -6;
  rvsTable      = -7;

  // Индексы стандартных стилей текста
  rvsNormal     = 0;
  rvsHeading    = 1;
  rvsSubheading = 2;
  rvsKeyword    = 3;
  rvsJump1      = 4;
  rvsJump2      = 5;

  LAST_DEFAULT_STYLE_NO = rvsJump2;

type
  TRVSaveFormat = (rvsfText, rvsfHTML, rvsfRTF, rvsfRVF);
  TRVSaveOption = (rvsoOverrideImages);
  TRVSaveOptions = set of TRVSaveOption;

  TRVBackgroundStyle = (bsNoBitmap, bsStretched, bsTiled, bsTiledAndScrolled);
  TRVDisplayOption = (rvdoImages, rvdoComponents, rvdoBullets);
  TRVDisplayOptions = set of TRVDisplayOption;

  // Стили текста и общая таблица стилей

  TRVFontInfo = class(TCollectionItem)
  private
    fFontName: TFontName;
    fSize: Single;
    fColor: TAlphaColor;
    fStyle: TFontStyles;
  public
    constructor Create(aCollection: TCollection); override;
    procedure Assign(aSource: TPersistent); override;
  published
    property FontName: TFontName read fFontName write fFontName;
    property Size: Single read fSize write fSize;
    property Color: TAlphaColor read fColor write fColor default TAlphaColorRec.Black;
    property Style: TFontStyles read fStyle write fStyle default [];
  end;

  TRVFontInfos = class(TCollection)
  private
    function GetItem(const aIndex: Integer): TRVFontInfo;
    procedure SetItem(const aIndex: Integer; const aValue: TRVFontInfo);
  public
    constructor Create;

    function Add: TRVFontInfo;
    procedure Delete(const aIndex: Integer);
    procedure AddFont(const aName: TFontName; const aSize: Single; const aColor: TAlphaColor; const aStyle: TFontStyles);

    property Items[const aIndex: Integer]: TRVFontInfo read GetItem write SetItem; default;
  end;

  TRVStyle = class(TComponent)
  private
    fColor: TAlphaColor;
    fHoverColor: TAlphaColor;
    fSelColor: TAlphaColor;
    fSelTextColor: TAlphaColor;
    fCursor: TCursor;
    fTextStyles: TRVFontInfos;
    fFullRedraw: Boolean;
    procedure SetTextStyles(const aTextStyles: TRVFontInfos);
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;

    function AddTextStyle: Integer;
    procedure DeleteTextStyle(const aIndex: Integer);
    procedure SaveINI(const aFileName, aSection: string);
    procedure LoadINI(const aFileName, aSection: string);
  published
    property TextStyles: TRVFontInfos read fTextStyles write SetTextStyles;
    property JumpCursor: TCursor read fCursor write fCursor default crHandPoint;
    property Color: TAlphaColor read fColor write fColor default TAlphaColorRec.White;
    property HoverColor: TAlphaColor read fHoverColor write fHoverColor default TAlphaColorRec.Null;
    property FullRedraw: Boolean read fFullRedraw write fFullRedraw default False;
    property SelColor: TAlphaColor read fSelColor write fSelColor default TAlphaColorRec.Dodgerblue;
    property SelTextColor: TAlphaColor read fSelTextColor write fSelTextColor default TAlphaColorRec.White;
  end;

  // Элементы документа и результаты вёрстки (layout)

  TRVItem = class
  private
    fText: string;
    fStyleNo: Integer;
    fSameAsPrev: Boolean;
    fCenter: Boolean;
    fImgNo: Integer;
    fObj: TPersistent;
    fOwnsObj: Boolean;
  public
    destructor Destroy; override;

    property Text: string read fText write fText;
    property StyleNo: Integer read fStyleNo write fStyleNo;
    property SameAsPrev: Boolean read fSameAsPrev write fSameAsPrev;
    property Center: Boolean read fCenter write fCenter;
    property ImgNo: Integer read fImgNo write fImgNo;
    property Obj: TPersistent read fObj write fObj;
    property OwnsObj: Boolean read fOwnsObj write fOwnsObj;
  end;

  TRVDrawItem = class
  private
    fLeft: Integer;
    fTop: Integer;
    fWidth: Integer;
    fHeight: Integer;
    fItemNo: Integer;
    fOffs: Integer;
    fLen: Integer;
    fFromNewLine: Boolean;
  public
    property Left: Integer read fLeft write fLeft;
    property Top: Integer read fTop write fTop;
    property Width: Integer read fWidth write fWidth;
    property Height: Integer read fHeight write fHeight;
    property ItemNo: Integer read fItemNo write fItemNo;
    property Offs: Integer read fOffs write fOffs;
    property Len: Integer read fLen write fLen;
    property FromNewLine: Boolean read fFromNewLine write fFromNewLine;
  end;

  TRVCheckPointInfo = class
  private
    fY: Integer;
    fItemNo: Integer;
    fName: string;
  public
    property Y: Integer read fY write fY;
    property ItemNo: Integer read fItemNo write fItemNo;
    property Name: string read fName write fName;
  end;

  TRVJumpInfo = class
  private
    fBounds: TRect;
    fId: Integer;
    fDrawItemNo: Integer;
  public
    property Bounds: TRect read fBounds write fBounds;
    property Id: Integer read fId write fId;
    property DrawItemNo: Integer read fDrawItemNo write fDrawItemNo;
  end;

  // Таблицы и ячейки документа

  TRVCellSpan = class
  private
    fText: string;
    fStyleNo: Integer;
  public
    constructor Create(const aText: string; const aStyleNo: Integer);

    property Text: string read fText;
    property StyleNo: Integer read fStyleNo;
  end;

  TRVTableCell = class
  private
    fSpans: TObjectList;
    fAlignment: TAlignment;
    fIsHeader: Boolean;

    function GetSpan(const aIndex: Integer): TRVCellSpan;
    function GetSpanCount: Integer;
  public
    constructor Create(const aAlignment: TAlignment = taLeftJustify; const aIsHeader: Boolean = False);
    destructor Destroy; override;

    procedure AddText(const aText: string; const aStyleNo: Integer = rvsNormal);
    function GetPlainText: string;
    procedure AssignFrom(const aSource: TRVTableCell);

    property Spans[const aIndex: Integer]: TRVCellSpan read GetSpan;
    property SpanCount: Integer read GetSpanCount;
    property Alignment: TAlignment read fAlignment write fAlignment;
    property IsHeader: Boolean read fIsHeader write fIsHeader;
  end;

  TRVTableRow = class
  private
    fCells: TObjectList;
    fHeight: Integer;

    function GetCell(const aIndex: Integer): TRVTableCell;
    function GetCellCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;

    function AddCell(const aAlignment: TAlignment = taLeftJustify; const aIsHeader: Boolean = False): TRVTableCell;

    property Cells[const aIndex: Integer]: TRVTableCell read GetCell; default;
    property CellCount: Integer read GetCellCount;
    property Height: Integer read fHeight write fHeight;
  end;

  TRVTableItem = class(TPersistent)
  private
    fRows: TObjectList;
    fBorderColor: TAlphaColor;
    fHeaderBgColor: TAlphaColor;
    fEvenRowBgColor: TAlphaColor;
    fOddRowBgColor: TAlphaColor;
    fCellPaddingH: Integer;
    fCellPaddingV: Integer;
    fColWidths: array of Integer;
    fTotalWidth: Integer;
    fTotalHeight: Integer;

    function GetRow(const aIndex: Integer): TRVTableRow;
    function GetRowCount: Integer;
    function GetColCount: Integer;
    function GetColumnWidth(const aIndex: Integer): Integer;
    procedure SetColumnWidth(const aIndex, aValue: Integer);
  protected
    procedure SetColumnCount(const aValue: Integer);
    procedure ReduceColumnWidth(const aIndex, aValue: Integer);
    procedure SetTotalWidth(const aValue: Integer);
    procedure SetTotalHeight(const aValue: Integer);
    procedure IncTotalWidth(const aValue: Integer);
    procedure IncTotalHeight(const aValue: Integer);
  public
    constructor Create;
    destructor Destroy; override;

    procedure Assign(aSource: TPersistent); override;
    function AddRow: TRVTableRow;

    property Rows[const aIndex: Integer]: TRVTableRow read GetRow; default;
    property RowCount: Integer read GetRowCount;
    property ColCount: Integer read GetColCount;
    property BorderColor: TAlphaColor read fBorderColor write fBorderColor;
    property HeaderBgColor: TAlphaColor read fHeaderBgColor write fHeaderBgColor;
    property EvenRowBgColor: TAlphaColor read fEvenRowBgColor write fEvenRowBgColor;
    property OddRowBgColor: TAlphaColor read fOddRowBgColor write fOddRowBgColor;
    property CellPaddingH: Integer read fCellPaddingH write fCellPaddingH;
    property CellPaddingV: Integer read fCellPaddingV write fCellPaddingV;

    property TotalHeight: Integer read fTotalHeight;
    property TotalWidth: Integer read fTotalWidth;
    property ColumnWidth[const aIndex: Integer]: Integer read GetColumnWidth write SetColumnWidth;
  end;

  // Абстракция поверхности отрисовки (FMX)

  TRVRenderTarget = class
  public
    function ScaleX(const aScreenPixels: Integer): Integer; virtual; abstract;
    function ScaleY(const aScreenPixels: Integer): Integer; virtual; abstract;
    procedure SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TAlphaColor = TAlphaColorRec.Null); virtual; abstract;
    procedure GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer); virtual; abstract;
    procedure MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer); virtual; abstract;
    function GetTextWidth(const aText: string): Integer; virtual; abstract;
    procedure DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TAlphaColor; const aTransparent: Boolean); virtual; abstract;
    procedure DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aBitmap: TBitmap); virtual; abstract;
    procedure DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TCustomImageList; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TAlphaColor); virtual; abstract;
    procedure DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TAlphaColor); virtual; abstract;
    procedure FillRect(const aRect: TRect; const aColor: TAlphaColor); virtual; abstract;
  end;

  TRVFMXRenderTarget = class(TRVRenderTarget)
  private
    fCanvas: TCanvas;
    fLayout: TTextLayout;
    fFontColor: TAlphaColor;
    fFontSize: Single;
    fFontName: TFontName;
    fFontStyle: TFontStyles;
    procedure SyncLayoutFont;
  public
    constructor Create(const aCanvas: TCanvas);
    destructor Destroy; override;

    function ScaleX(const aScreenPixels: Integer): Integer; override;
    function ScaleY(const aScreenPixels: Integer): Integer; override;
    procedure SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TAlphaColor = TAlphaColorRec.Null); override;
    procedure GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer); override;
    procedure MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer); override;
    function GetTextWidth(const aText: string): Integer; override;
    procedure DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TAlphaColor; const aTransparent: Boolean); override;
    procedure DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aBitmap: TBitmap); override;
    procedure DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TCustomImageList; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TAlphaColor); override;
    procedure DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TAlphaColor); override;
    procedure FillRect(const aRect: TRect; const aColor: TAlphaColor); override;

    property Canvas: TCanvas read fCanvas;
  end;

  // Единый движок вёрстки и отрисовки

  TRVRenderState = record
    SelStartDrawItem: Integer;
    SelEndDrawItem: Integer;
    SelStartOffs: Integer;
    SelEndOffs: Integer;
    HoverJumpID: Integer;
    DrawHover: Boolean;
  end;

  TRVLayoutEngine = class
  private
    fItems: TObjectList;
    fDrawItems: TObjectList;
    fCheckPoints: TObjectList;
    fJumps: TObjectList;
    fStyle: TRVStyle;
    fDisplayOptions: TRVDisplayOptions;
    fTextWidth: Integer;
    fTextHeight: Integer;
    fLeftMargin: Integer;
    fRightMargin: Integer;
    fJumpCount: Integer;

    function GetItem(const aIndex: Integer): TRVItem;
    function GetItemCount: Integer;
    function GetDrawItem(const aIndex: Integer): TRVDrawItem;
    function GetDrawItemCount: Integer;
    function GetCheckPoint(const aIndex: Integer): TRVCheckPointInfo;
    function GetCheckPointCount: Integer;
    function GetJump(const aIndex: Integer): TRVJumpInfo;
    function GetJumpCount: Integer;
    procedure FormatItem(const aTarget: TRVRenderTarget; const aItemNo, aScaledLeftMargin: Integer; var aX, aBaseline, aPrevDesc, aPrevAbove: Integer);
    procedure AdjustJumpsCoords;
    procedure FormatTable(const aTarget: TRVRenderTarget; const aTable: TRVTableItem);
    procedure RenderTable(const aTarget: TRVRenderTarget; const aX, aY: Integer; const aTable: TRVTableItem; const aSelected: Boolean = False);
  public
    constructor Create(const aOwnsItems: Boolean = True);
    destructor Destroy; override;

    procedure ClearTemporal;
    procedure Clear;

    procedure Format(const aTarget: TRVRenderTarget; const aAreaWidth, aStartItem: Integer; var aBaseline: Integer);
    procedure Render(const aTarget: TRVRenderTarget; const aClipRect: TRect; const aOffsetX, aOffsetY: Integer; const aState: TRVRenderState);

    function GetFirstVisibleDrawItem(const aTopY: Integer): Integer;
    function AddCheckPoint(const aCheckPoint: TRVCheckPointInfo): Integer;

    property Style: TRVStyle read fStyle write fStyle;
    property DisplayOptions: TRVDisplayOptions read fDisplayOptions write fDisplayOptions;
    property TextWidth: Integer read fTextWidth write fTextWidth;
    property TextHeight: Integer read fTextHeight write fTextHeight;
    property LeftMargin: Integer read fLeftMargin write fLeftMargin;
    property RightMargin: Integer read fRightMargin write fRightMargin;

    property Items[const aIndex: Integer]: TRVItem read GetItem;
    property ItemCount: Integer read GetItemCount;
    property ItemList: TObjectList read fItems;

    property DrawItems[const aIndex: Integer]: TRVDrawItem read GetDrawItem;
    property DrawItemCount: Integer read GetDrawItemCount;

    property CheckPoints[const aIndex: Integer]: TRVCheckPointInfo read GetCheckPoint;
    property CheckPointCount: Integer read GetCheckPointCount;

    property Jumps[const aIndex: Integer]: TRVJumpInfo read GetJump;
    property JumpCount: Integer read GetJumpCount;
  end;

  // Основной визуальный компонент TRichView (FMX)

  TRichView = class;

  TRVJumpEvent = procedure(const aSender: TRichView; const aId: Integer) of object;
  TRVMouseMoveEvent = procedure(const aSender: TRichView; const aId: Integer) of object;
  TRVSaveComponentToFileEvent = procedure(const aSender: TRichView; const aPath: string; const aSaveMe: TPersistent; const aSaveFormat: TRVSaveFormat; var aOutStr: string) of object;
  TRVURLNeededEvent = procedure(const aSender: TRichView; const aId: Integer; var aUrl: string) of object;
  TRVDblClickEvent = procedure(const aSender: TRichView; const aClickedWord: string; const aStyle: Integer) of object;
  TRVRightClickEvent = procedure(const aSender: TRichView; const aClickedWord: string; const aStyle: Integer; const aX, aY: Single) of object;

  TRichView = class(TScrollBox)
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

    procedure ContentPaintingHandler(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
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

implementation

const
  RICHVIEW_FMX_VERSION = '1.0.0';

{ Вспомогательные функции }

function MakeHTMLStr(const aText: string): string;
begin
  Result := StringReplace(aText, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '  ', '&nbsp; ', [rfReplaceAll]);
end;

function ColorCode(const aColor: TAlphaColor): string;
var
  lRec: TAlphaColorRec;
begin
  lRec := TAlphaColorRec(aColor);
  Result := Format('"%.2x%.2x%.2x"', [lRec.R, lRec.G, lRec.B]);
  Result := '"#' + Copy(Result, 2, 6) + '"';
end;

function GetHTMLFontSize(const aPoints: Single): Integer;
var
  lPt: Integer;
begin
  lPt := Round(aPoints);
  if lPt <= 8 then
    Result := 1
  else
    case lPt of
      9..10: Result := 2;
      11..12: Result := 3;
      13..14: Result := 4;
      15..18: Result := 5;
      19..24: Result := 6;
    else
      Result := 7;
    end;
end;

function OpenFontTag(const aFont: TRVFontInfo; const aNormalStyle: TFontStyles; const aRelative: Boolean): string;
var
  lTag: string;
begin
  lTag := '<FONT size=' + IntToStr(GetHTMLFontSize(aFont.Size)) + ' color=' + ColorCode(aFont.Color) + ' face="' + aFont.FontName + '">';
  if aRelative then
  begin
    if not (TFontStyle.fsBold in aFont.Style) and (TFontStyle.fsBold in aNormalStyle) then lTag := lTag + '</B>';
    if not (TFontStyle.fsItalic in aFont.Style) and (TFontStyle.fsItalic in aNormalStyle) then lTag := lTag + '</I>';
    if not (TFontStyle.fsUnderline in aFont.Style) and (TFontStyle.fsUnderline in aNormalStyle) then lTag := lTag + '</U>';
    if not (TFontStyle.fsStrikeOut in aFont.Style) and (TFontStyle.fsStrikeOut in aNormalStyle) then lTag := lTag + '</S>';
    if (TFontStyle.fsBold in aFont.Style) and not (TFontStyle.fsBold in aNormalStyle) then lTag := lTag + '<B>';
    if (TFontStyle.fsItalic in aFont.Style) and not (TFontStyle.fsItalic in aNormalStyle) then lTag := lTag + '<I>';
    if (TFontStyle.fsUnderline in aFont.Style) and not (TFontStyle.fsUnderline in aNormalStyle) then lTag := lTag + '<U>';
    if (TFontStyle.fsStrikeOut in aFont.Style) and not (TFontStyle.fsStrikeOut in aNormalStyle) then lTag := lTag + '<S>';
  end
  else
  begin
    if TFontStyle.fsBold in aFont.Style then lTag := lTag + '<B>';
    if TFontStyle.fsItalic in aFont.Style then lTag := lTag + '<I>';
    if TFontStyle.fsUnderline in aFont.Style then lTag := lTag + '<U>';
    if TFontStyle.fsStrikeOut in aFont.Style then lTag := lTag + '<S>';
  end;
  Result := lTag;
end;

function CloseFontTag(const aFont: TRVFontInfo; const aNormalStyle: TFontStyles; const aRelative: Boolean): string;
var
  lTag: string;
begin
  lTag := '';
  if aRelative then
  begin
    if (TFontStyle.fsBold in aFont.Style) and not (TFontStyle.fsBold in aNormalStyle) then lTag := lTag + '</B>';
    if (TFontStyle.fsItalic in aFont.Style) and not (TFontStyle.fsItalic in aNormalStyle) then lTag := lTag + '</I>';
    if (TFontStyle.fsUnderline in aFont.Style) and not (TFontStyle.fsUnderline in aNormalStyle) then lTag := lTag + '</U>';
    if (TFontStyle.fsStrikeOut in aFont.Style) and not (TFontStyle.fsStrikeOut in aNormalStyle) then lTag := lTag + '</S>';
    if not (TFontStyle.fsBold in aFont.Style) and (TFontStyle.fsBold in aNormalStyle) then lTag := lTag + '<B>';
    if not (TFontStyle.fsItalic in aFont.Style) and (TFontStyle.fsItalic in aNormalStyle) then lTag := lTag + '<I>';
    if not (TFontStyle.fsUnderline in aFont.Style) and (TFontStyle.fsUnderline in aNormalStyle) then lTag := lTag + '<U>';
    if not (TFontStyle.fsStrikeOut in aFont.Style) and (TFontStyle.fsStrikeOut in aNormalStyle) then lTag := lTag + '<S>';
  end
  else
  begin
    if TFontStyle.fsBold in aFont.Style then lTag := lTag + '</B>';
    if TFontStyle.fsItalic in aFont.Style then lTag := lTag + '</I>';
    if TFontStyle.fsUnderline in aFont.Style then lTag := lTag + '</U>';
    if TFontStyle.fsStrikeOut in aFont.Style then lTag := lTag + '</S>';
  end;
  Result := lTag + '</FONT>';
end;

{ TRVFontInfo }

constructor TRVFontInfo.Create(aCollection: TCollection);
begin
  inherited Create(aCollection);
  fFontName := 'Arial';
  fSize := 13;
  fColor := TAlphaColorRec.Black;
  fStyle := [];
end;

procedure TRVFontInfo.Assign(aSource: TPersistent);
begin
  if aSource is TRVFontInfo then
  begin
    fFontName := TRVFontInfo(aSource).fFontName;
    fSize := TRVFontInfo(aSource).fSize;
    fColor := TRVFontInfo(aSource).fColor;
    fStyle := TRVFontInfo(aSource).fStyle;
  end
  else
    inherited Assign(aSource);
end;

{ TRVFontInfos }

constructor TRVFontInfos.Create;
begin
  inherited Create(TRVFontInfo);
end;

function TRVFontInfos.Add: TRVFontInfo;
begin
  Result := TRVFontInfo(inherited Add);
end;

procedure TRVFontInfos.AddFont(const aName: TFontName; const aSize: Single; const aColor: TAlphaColor; const aStyle: TFontStyles);
var
  lItem: TRVFontInfo;
begin
  lItem := Add;
  lItem.FontName := aName;
  lItem.Size := aSize;
  lItem.Color := aColor;
  lItem.Style := aStyle;
end;

function TRVFontInfos.GetItem(const aIndex: Integer): TRVFontInfo;
begin
  Result := TRVFontInfo(inherited GetItem(aIndex));
end;

procedure TRVFontInfos.SetItem(const aIndex: Integer; const aValue: TRVFontInfo);
begin
  inherited SetItem(aIndex, aValue);
end;

procedure TRVFontInfos.Delete(const aIndex: Integer);
begin
  if (aIndex <= LAST_DEFAULT_STYLE_NO) or (aIndex >= Count) then
    Exit;

  Items[aIndex].Free;
end;

{ TRVStyle }

constructor TRVStyle.Create(aOwner: TComponent);
var
  lFontInfo: TRVFontInfo;
  i: Integer;
begin
  inherited Create(aOwner);
  fFullRedraw := False;
  fCursor := crHandPoint;
  fColor := TAlphaColorRec.White;
  fHoverColor := TAlphaColorRec.Null;
  fSelColor := TAlphaColorRec.Dodgerblue;
  fSelTextColor := TAlphaColorRec.White;
  fTextStyles := TRVFontInfos.Create;

  for i := 0 to LAST_DEFAULT_STYLE_NO do
  begin
    lFontInfo := fTextStyles.Add;
    case i of
      rvsHeading:
        begin
          lFontInfo.Style := [TFontStyle.fsBold];
          lFontInfo.Color := TAlphaColorRec.Blue;
        end;
      rvsSubheading:
        begin
          lFontInfo.Style := [TFontStyle.fsBold];
          lFontInfo.Color := TAlphaColorRec.Navy;
        end;
      rvsKeyword:
        begin
          lFontInfo.Style := [TFontStyle.fsItalic];
          lFontInfo.Color := TAlphaColorRec.Maroon;
        end;
      rvsJump1, rvsJump2:
        begin
          lFontInfo.Style := [TFontStyle.fsUnderline];
          lFontInfo.Color := TAlphaColorRec.Green;
        end;
    end;
  end;
end;

destructor TRVStyle.Destroy;
begin
  fTextStyles.Free;
  inherited Destroy;
end;

procedure TRVStyle.SetTextStyles(const aTextStyles: TRVFontInfos);
begin
  fTextStyles.Assign(aTextStyles);
end;

function TRVStyle.AddTextStyle: Integer;
begin
  fTextStyles.Add;
  Result := fTextStyles.Count - 1;
end;

procedure TRVStyle.DeleteTextStyle(const aIndex: Integer);
begin
  fTextStyles.Delete(aIndex);
end;

procedure TRVStyle.SaveINI(const aFileName, aSection: string);
var
  i: Integer;
  lIni: TMemIniFile;
begin
  lIni := TMemIniFile.Create(aFileName);
  try
    lIni.EraseSection(aSection);
    lIni.WriteInteger(aSection, 'Color', Integer(fColor));
    lIni.WriteInteger(aSection, 'HoverColor', Integer(fHoverColor));
    lIni.WriteInteger(aSection, 'SelColor', Integer(fSelColor));
    lIni.WriteInteger(aSection, 'SelTextColor', Integer(fSelTextColor));
    lIni.WriteInteger(aSection, 'JumpCursor', fCursor);
    lIni.WriteInteger(aSection, 'FontsCount', fTextStyles.Count);
    for i := 0 to fTextStyles.Count - 1 do
    begin
      lIni.WriteString(aSection, 'FontName' + IntToStr(i), fTextStyles[i].FontName);
      lIni.WriteFloat(aSection, 'FontSize' + IntToStr(i), fTextStyles[i].Size);
      lIni.WriteInteger(aSection, 'FontColor' + IntToStr(i), Integer(fTextStyles[i].Color));
      lIni.WriteBool(aSection, 'FontBold' + IntToStr(i), TFontStyle.fsBold in fTextStyles[i].Style);
      lIni.WriteBool(aSection, 'FontUnderline' + IntToStr(i), TFontStyle.fsUnderline in fTextStyles[i].Style);
      lIni.WriteBool(aSection, 'FontStrikeOut' + IntToStr(i), TFontStyle.fsStrikeOut in fTextStyles[i].Style);
      lIni.WriteBool(aSection, 'FontItalic' + IntToStr(i), TFontStyle.fsItalic in fTextStyles[i].Style);
    end;
    lIni.UpdateFile;
  finally
    lIni.Free;
  end;
end;

procedure TRVStyle.LoadINI(const aFileName, aSection: string);
var
  i, lFontsCount: Integer;
  lIni: TMemIniFile;
  lStyle: TFontStyles;
begin
  lIni := TMemIniFile.Create(aFileName);
  try
    fColor := TAlphaColor(lIni.ReadInteger(aSection, 'Color', Integer(TAlphaColorRec.White)));
    fHoverColor := TAlphaColor(lIni.ReadInteger(aSection, 'HoverColor', Integer(TAlphaColorRec.Null)));
    fSelColor := TAlphaColor(lIni.ReadInteger(aSection, 'SelColor', Integer(TAlphaColorRec.Dodgerblue)));
    fSelTextColor := TAlphaColor(lIni.ReadInteger(aSection, 'SelTextColor', Integer(TAlphaColorRec.White)));
    fCursor := lIni.ReadInteger(aSection, 'JumpCursor', crHandPoint);
    lFontsCount := lIni.ReadInteger(aSection, 'FontsCount', LAST_DEFAULT_STYLE_NO + 1);
    if lFontsCount < LAST_DEFAULT_STYLE_NO + 1 then
      lFontsCount := LAST_DEFAULT_STYLE_NO + 1;

    while fTextStyles.Count > lFontsCount do
      DeleteTextStyle(fTextStyles.Count - 1);
    while fTextStyles.Count < lFontsCount do
      AddTextStyle;

    for i := 0 to lFontsCount - 1 do
    begin
      fTextStyles[i].FontName := lIni.ReadString(aSection, 'FontName' + IntToStr(i), 'Arial');
      fTextStyles[i].Size := lIni.ReadFloat(aSection, 'FontSize' + IntToStr(i), 13);
      fTextStyles[i].Color := TAlphaColor(lIni.ReadInteger(aSection, 'FontColor' + IntToStr(i), Integer(TAlphaColorRec.Black)));
      lStyle := [];
      if lIni.ReadBool(aSection, 'FontBold' + IntToStr(i), False) then
        Include(lStyle, TFontStyle.fsBold);
      if lIni.ReadBool(aSection, 'FontUnderline' + IntToStr(i), False) then
        Include(lStyle, TFontStyle.fsUnderline);
      if lIni.ReadBool(aSection, 'FontStrikeOut' + IntToStr(i), False) then
        Include(lStyle, TFontStyle.fsStrikeOut);
      if lIni.ReadBool(aSection, 'FontItalic' + IntToStr(i), False) then
        Include(lStyle, TFontStyle.fsItalic);
      fTextStyles[i].Style := lStyle;
    end;
  finally
    lIni.Free;
  end;
end;

{ TRVItem }

destructor TRVItem.Destroy;
begin
  if fOwnsObj and Assigned(fObj) then
    fObj.Free;
  inherited Destroy;
end;

{ TRVCellSpan }

constructor TRVCellSpan.Create(const aText: string; const aStyleNo: Integer);
begin
  inherited Create;
  fText := aText;
  fStyleNo := aStyleNo;
end;

{ TRVTableCell }

constructor TRVTableCell.Create(const aAlignment: TAlignment; const aIsHeader: Boolean);
begin
  inherited Create;
  fSpans := TObjectList.Create(True);
  fAlignment := aAlignment;
  fIsHeader := aIsHeader;
end;

destructor TRVTableCell.Destroy;
begin
  fSpans.Free;
  inherited Destroy;
end;

function TRVTableCell.GetSpan(const aIndex: Integer): TRVCellSpan;
begin
  Result := TRVCellSpan(fSpans[aIndex]);
end;

function TRVTableCell.GetSpanCount: Integer;
begin
  Result := fSpans.Count;
end;

procedure TRVTableCell.AddText(const aText: string; const aStyleNo: Integer);
begin
  if aText <> '' then
    fSpans.Add(TRVCellSpan.Create(aText, aStyleNo));
end;

function TRVTableCell.GetPlainText: string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to fSpans.Count - 1 do
    Result := Result + TRVCellSpan(fSpans[i]).Text;
end;

procedure TRVTableCell.AssignFrom(const aSource: TRVTableCell);
var
  i: Integer;
begin
  fSpans.Clear;
  fAlignment := aSource.fAlignment;
  fIsHeader := aSource.fIsHeader;
  for i := 0 to aSource.SpanCount - 1 do
    AddText(aSource.Spans[i].Text, aSource.Spans[i].StyleNo);
end;

{ TRVTableRow }

constructor TRVTableRow.Create;
begin
  inherited Create;
  fCells := TObjectList.Create(True);
  fHeight := 0;
end;

destructor TRVTableRow.Destroy;
begin
  fCells.Free;
  inherited Destroy;
end;

function TRVTableRow.GetCell(const aIndex: Integer): TRVTableCell;
begin
  Result := TRVTableCell(fCells[aIndex]);
end;

function TRVTableRow.GetCellCount: Integer;
begin
  Result := fCells.Count;
end;

function TRVTableRow.AddCell(const aAlignment: TAlignment; const aIsHeader: Boolean): TRVTableCell;
begin
  Result := TRVTableCell.Create(aAlignment, aIsHeader);
  fCells.Add(Result);
end;

{ TRVTableItem }
constructor TRVTableItem.Create;
begin
  inherited Create;
  fRows := TObjectList.Create(True);
  fBorderColor := $FFC8D0D8;
  fHeaderBgColor := $FFEAEFF3;
  fEvenRowBgColor := TAlphaColorRec.Null;
  fOddRowBgColor := $FFF6F8FA;
  fCellPaddingH := 8;
  fCellPaddingV := 5;
end;

destructor TRVTableItem.Destroy;
begin
  fRows.Free;
  inherited Destroy;
end;

procedure TRVTableItem.ReduceColumnWidth(const aIndex, aValue: Integer);
begin
  Dec(fColWidths[aIndex], aValue);
end;

procedure TRVTableItem.Assign(aSource: TPersistent);
var
  lNewRow: TRVTableRow;
  lSource: TRVTableItem;
  lNewCell: TRVTableCell;
  lRow, lColumn: Integer;
begin
  if aSource is TRVTableItem then
  begin
    lSource := TRVTableItem(aSource);
    fRows.Clear;
    fBorderColor := lSource.fBorderColor;
    fHeaderBgColor := lSource.fHeaderBgColor;
    fEvenRowBgColor := lSource.fEvenRowBgColor;
    fOddRowBgColor := lSource.fOddRowBgColor;
    fCellPaddingH := lSource.fCellPaddingH;
    fCellPaddingV := lSource.fCellPaddingV;
    for lRow := 0 to lSource.RowCount - 1 do
    begin
      lNewRow := AddRow;
      for lColumn := 0 to lSource[lRow].CellCount - 1 do
      begin
        lNewCell := lNewRow.AddCell;
        lNewCell.AssignFrom(lSource[lRow][lColumn]);
      end;
    end;
  end
  else
    inherited Assign(aSource);
end;

function TRVTableItem.AddRow: TRVTableRow;
begin
  Result := TRVTableRow.Create;
  fRows.Add(Result);
end;

function TRVTableItem.GetRow(const aIndex: Integer): TRVTableRow;
begin
  Result := TRVTableRow(fRows[aIndex]);
end;

function TRVTableItem.GetRowCount: Integer;
begin
  Result := fRows.Count;
end;

procedure TRVTableItem.IncTotalHeight(const aValue: Integer);
begin
  Inc(fTotalHeight, aValue);
end;

procedure TRVTableItem.IncTotalWidth(const aValue: Integer);
begin
  Inc(fTotalWidth, aValue);
end;

procedure TRVTableItem.SetColumnCount(const aValue: Integer);
begin
  SetLength(fColWidths, aValue);
end;

procedure TRVTableItem.SetColumnWidth(const aIndex, aValue: Integer);
begin
  fColWidths[aIndex] := aValue;
end;

procedure TRVTableItem.SetTotalHeight(const aValue: Integer);
begin
  fTotalHeight := aValue;
end;

procedure TRVTableItem.SetTotalWidth(const aValue: Integer);
begin
  fTotalWidth := aValue;
end;

function TRVTableItem.GetColCount: Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to fRows.Count - 1 do
    if TRVTableRow(fRows[i]).CellCount > Result then
      Result := TRVTableRow(fRows[i]).CellCount;
end;

function TRVTableItem.GetColumnWidth(const aIndex: Integer): Integer;
begin
  Result := fColWidths[aIndex];
end;

{ TRVFMXRenderTarget }

constructor TRVFMXRenderTarget.Create(const aCanvas: TCanvas);
begin
  inherited Create;
  fCanvas := aCanvas;
  fLayout := TTextLayoutManager.DefaultTextLayout.Create;
  fLayout.WordWrap := False;
  fFontName := 'Arial';
  fFontSize := 13;
  fFontStyle := [];
  fFontColor := TAlphaColorRec.Black;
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
  // FMX использует независимые от DPI логические координаты (DIP) на всех платформах
  Result := aScreenPixels;
end;

function TRVFMXRenderTarget.ScaleY(const aScreenPixels: Integer): Integer;
begin
  Result := aScreenPixels;
end;

procedure TRVFMXRenderTarget.SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TAlphaColor);
begin
  fFontName := aFontInfo.FontName;
  fFontSize := aFontInfo.Size;
  fFontStyle := aFontInfo.Style;
  if aColorOverride <> TAlphaColorRec.Null then
    fFontColor := aColorOverride
  else
    fFontColor := aFontInfo.Color;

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

  // Бинарный поиск максимального количества символов, помещающихся в aMaxWidth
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

procedure TRVFMXRenderTarget.DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TAlphaColor; const aTransparent: Boolean);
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

  if (not aTransparent) and (aBgColor <> TAlphaColorRec.Null) then
  begin
    fCanvas.Fill.Kind := TBrushKind.Solid;
    fCanvas.Fill.Color := aBgColor;
    fCanvas.FillRect(RectF(aX, aY, aX + Ceil(fLayout.TextWidth), aY + Ceil(fLayout.TextHeight)), 0, 0, [], 1.0);
  end;

  fCanvas.Fill.Kind := TBrushKind.Solid;
  fCanvas.Fill.Color := fFontColor;
  fCanvas.FillText(lRect, aText, False, 1.0, [], TTextAlign.Leading, TTextAlign.Leading);
end;

procedure TRVFMXRenderTarget.DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aBitmap: TBitmap);
begin
  if Assigned(fCanvas) and Assigned(aBitmap) and not aBitmap.IsEmpty then
    fCanvas.DrawBitmap(
      aBitmap,
      RectF(0, 0, aBitmap.Width, aBitmap.Height),
      RectF(aX, aY, aX + aWidth, aY + aHeight),
      1.0);
end;

procedure TRVFMXRenderTarget.DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TCustomImageList; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TAlphaColor);
begin
  if not Assigned(fCanvas) or not Assigned(aImageList) then
    Exit;

  if aSelected and (aSelColor <> TAlphaColorRec.Null) then
    FillRect(Rect(aX, aY, aX + aWidth, aY + aHeight), aSelColor);

  aImageList.Draw(fCanvas, RectF(aX, aY, aX + aWidth, aY + aHeight), aImageIndex, 1.0);
end;

procedure TRVFMXRenderTarget.DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TAlphaColor);
begin
  if not Assigned(fCanvas) or (aColor = TAlphaColorRec.Null) then
    Exit;

  fCanvas.Stroke.Kind := TBrushKind.Solid;
  fCanvas.Stroke.Color := aColor;
  fCanvas.Stroke.Thickness := 1.0;
  // Смещение +0.5 для чётких линий толщиной 1 px в FMX
  fCanvas.DrawLine(PointF(aX1 + 0.5, aY1 + 0.5), PointF(aX2 + 0.5, aY2 + 0.5), 1.0);
end;

procedure TRVFMXRenderTarget.FillRect(const aRect: TRect; const aColor: TAlphaColor);
begin
  if not Assigned(fCanvas) or (aColor = TAlphaColorRec.Null) then
    Exit;

  fCanvas.Fill.Kind := TBrushKind.Solid;
  fCanvas.Fill.Color := aColor;
  fCanvas.FillRect(RectF(aRect.Left, aRect.Top, aRect.Right, aRect.Bottom), 0, 0, [], 1.0);
end;

{ TRVLayoutEngine }

constructor TRVLayoutEngine.Create(const aOwnsItems: Boolean);
begin
  inherited Create;
  fItems := TObjectList.Create(aOwnsItems);
  fDrawItems := TObjectList.Create(True);
  fCheckPoints := TObjectList.Create(True);
  fJumps := TObjectList.Create(True);
  fDisplayOptions := [rvdoImages, rvdoComponents, rvdoBullets];
  fLeftMargin := 5;
  fRightMargin := 5;
end;

destructor TRVLayoutEngine.Destroy;
begin
  fJumps.Free;
  fCheckPoints.Free;
  fDrawItems.Free;
  fItems.Free;
  inherited Destroy;
end;

function TRVLayoutEngine.AddCheckPoint(const aCheckPoint: TRVCheckPointInfo): Integer;
begin
  Result := fCheckPoints.Add(aCheckPoint);
end;

function TRVLayoutEngine.GetItem(const aIndex: Integer): TRVItem;
begin
  Result := TRVItem(fItems[aIndex]);
end;

function TRVLayoutEngine.GetItemCount: Integer;
begin
  Result := fItems.Count;
end;

function TRVLayoutEngine.GetDrawItem(const aIndex: Integer): TRVDrawItem;
begin
  Result := TRVDrawItem(fDrawItems[aIndex]);
end;

function TRVLayoutEngine.GetDrawItemCount: Integer;
begin
  Result := fDrawItems.Count;
end;

function TRVLayoutEngine.GetCheckPoint(const aIndex: Integer): TRVCheckPointInfo;
begin
  Result := TRVCheckPointInfo(fCheckPoints[aIndex]);
end;

function TRVLayoutEngine.GetCheckPointCount: Integer;
begin
  Result := fCheckPoints.Count;
end;

function TRVLayoutEngine.GetJump(const aIndex: Integer): TRVJumpInfo;
begin
  Result := TRVJumpInfo(fJumps[aIndex]);
end;

function TRVLayoutEngine.GetJumpCount: Integer;
begin
  Result := fJumps.Count;
end;

procedure TRVLayoutEngine.ClearTemporal;
begin
  fDrawItems.Clear;
  fCheckPoints.Clear;
  fJumps.Clear;
  fJumpCount := 0;
end;

procedure TRVLayoutEngine.Clear;
begin
  fItems.Clear;
  ClearTemporal;
  fTextHeight := 0;
end;

procedure TRVLayoutEngine.AdjustJumpsCoords;
var
  i: Integer;
  lJump: TRVJumpInfo;
  lDrawItem: TRVDrawItem;
begin
  for i := 0 to fJumps.Count - 1 do
  begin
    lJump := Jumps[i];
    lDrawItem := DrawItems[lJump.DrawItemNo];
    lJump.Bounds := Rect(lDrawItem.Left, lDrawItem.Top, lDrawItem.Left + lDrawItem.Width, lDrawItem.Top + lDrawItem.Height);
  end;
end;

procedure TRVLayoutEngine.FormatItem(const aTarget: TRVRenderTarget;
  const aItemNo, aScaledLeftMargin: Integer; var aX, aBaseline, aPrevDesc, aPrevAbove: Integer);
var
  lItem: TRVItem;
  lDrawItem: TRVDrawItem;
  lCheckPoint: TRVCheckPointInfo;
  lJump: TRVJumpInfo;
  lCtrlW, lCtrlH, lY, lY5, j: Integer;
  lRemaining, lChunk: string;
  lCurOffs, lFitCount, lChunkW, lChunkH, lSpacePos: Integer;
  lAscent, lDescent, lExtLeading: Integer;
  lNewLine, lIsJump: Boolean;
  lImgSize: TSizeF;
begin
  lItem := Items[aItemNo];
  case lItem.StyleNo of
    rvsComponent:
      begin
        lCtrlW := aTarget.ScaleX(Round(TControl(lItem.Obj).Width));
        lCtrlH := aTarget.ScaleY(Round(TControl(lItem.Obj).Height));
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.ItemNo := aItemNo;
        lDrawItem.Top := aBaseline + aPrevDesc + 1;
        lDrawItem.Width := lCtrlW;
        lDrawItem.Height := lCtrlH + 1;
        lDrawItem.FromNewLine := True;
        if lItem.Center then
        begin
          lDrawItem.Left := (fTextWidth - lCtrlW) div 2;
          if lDrawItem.Left < 0 then
            lDrawItem.Left := 0;
          lDrawItem.Left := lDrawItem.Left + aScaledLeftMargin;
        end
        else
          lDrawItem.Left := aScaledLeftMargin;
        fDrawItems.Add(lDrawItem);
        Inc(aBaseline, aPrevDesc + lCtrlH + 1);
        aPrevDesc := 1;
        aPrevAbove := lCtrlH + 1;
      end;

    rvsHotSpot, rvsBullet:
      begin
        lImgSize := TSizeF.Create(16, 16);
        TCustomImageList(lItem.Obj).BestSize(lItem.ImgNo, lImgSize);
        lCtrlW := aTarget.ScaleX(Round(lImgSize.cx));
        lCtrlH := aTarget.ScaleY(Round(lImgSize.cy));
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.Width := lCtrlW + 1;
        lDrawItem.Height := lCtrlH + 1;
        if (not lItem.SameAsPrev) or (aX + lCtrlW + 2 > fTextWidth) then
        begin
          aX := 0;
          lY := aBaseline + aPrevDesc;
          Inc(aBaseline, aPrevDesc + lCtrlH + 1);
          aPrevDesc := 1;
          aPrevAbove := lCtrlH + 1;
        end
        else
        begin
          if aPrevAbove < lCtrlH + 1 then
          begin
            j := fDrawItems.Count - 1;
            if j >= 0 then
              repeat
                DrawItems[j].Top := DrawItems[j].Top + (lCtrlH + 1 - aPrevAbove);
                Dec(j);
              until (j < 0) or DrawItems[j + 1].FromNewLine;
            Inc(aBaseline, lCtrlH + 1 - aPrevAbove);
            aPrevAbove := lCtrlH + 1;
          end;
          lY := aBaseline - (lCtrlH + 1);
        end;

        if lItem.StyleNo = rvsHotSpot then
        begin
          lJump := TRVJumpInfo.Create;
          lJump.Bounds := Bounds(aX + 1 + aScaledLeftMargin, lY + 1, lCtrlW, lCtrlH);
          lJump.Id := fJumpCount;
          lJump.DrawItemNo := fDrawItems.Count;
          fJumps.Add(lJump);
          Inc(fJumpCount);
        end;

        lDrawItem.Left := aX + 1 + aScaledLeftMargin;
        Inc(aX, lCtrlW + 2);
        lDrawItem.Top := lY + 1;
        lDrawItem.ItemNo := aItemNo;
        lDrawItem.FromNewLine := not lItem.SameAsPrev;
        fDrawItems.Add(lDrawItem);
      end;

    rvsPicture:
      begin
        lCtrlW := aTarget.ScaleX(TBitmap(lItem.Obj).Width);
        lCtrlH := aTarget.ScaleY(TBitmap(lItem.Obj).Height);
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.Width := lCtrlW;
        lDrawItem.Height := lCtrlH + 1;
        lDrawItem.FromNewLine := True;
        if lItem.Center then
        begin
          lDrawItem.Left := (fTextWidth - lCtrlW) div 2;
          if lDrawItem.Left < 0 then
            lDrawItem.Left := 0;
          lDrawItem.Left := lDrawItem.Left + aScaledLeftMargin;
        end
        else
          lDrawItem.Left := aScaledLeftMargin;
        lDrawItem.Top := aBaseline + aPrevDesc + 1;
        lDrawItem.ItemNo := aItemNo;
        fDrawItems.Add(lDrawItem);
        Inc(aBaseline, aPrevDesc + lCtrlH + 1);
        aPrevDesc := 1;
        aPrevAbove := lCtrlH + 1;
      end;

    rvsCheckPoint:
      begin
        lCheckPoint := TRVCheckPointInfo.Create;
        lCheckPoint.Y := aBaseline + aPrevDesc;
        lCheckPoint.ItemNo := aItemNo;
        lCheckPoint.Name := lItem.Text;
        fCheckPoints.Add(lCheckPoint);
      end;

    rvsBreak:
      begin
        lY5 := aTarget.ScaleY(5);
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.Left := aScaledLeftMargin;
        lDrawItem.Top := aBaseline + aPrevDesc;
        lDrawItem.ItemNo := aItemNo;
        lDrawItem.Width := fTextWidth;
        lDrawItem.Height := lY5 + lY5 + 1;
        lDrawItem.FromNewLine := True;
        fDrawItems.Add(lDrawItem);
        Inc(aBaseline, aPrevDesc + lY5 + lY5 + 1);
        aPrevDesc := lY5;
        aPrevAbove := lY5;
      end;

    rvsTable:
      begin
        FormatTable(aTarget, TRVTableItem(lItem.Obj));
        lY5 := aTarget.ScaleY(4);
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.Left := aScaledLeftMargin;
        lDrawItem.Top := aBaseline + aPrevDesc + lY5;
        lDrawItem.ItemNo := aItemNo;
        lDrawItem.Width := TRVTableItem(lItem.Obj).TotalWidth;
        lDrawItem.Height := TRVTableItem(lItem.Obj).TotalHeight + lY5 * 2;
        lDrawItem.FromNewLine := True;
        fDrawItems.Add(lDrawItem);
        Inc(aBaseline, aPrevDesc + lDrawItem.Height);
        aPrevDesc := lY5;
        aPrevAbove := lDrawItem.Height;
      end;

  else
    begin
      if (lItem.StyleNo < 0) or (lItem.StyleNo >= fStyle.TextStyles.Count) then
        Exit;

      aTarget.SetFont(fStyle.TextStyles[lItem.StyleNo]);
      aTarget.GetFontMetrics(lAscent, lDescent, lExtLeading);

      lRemaining := lItem.Text;
      lCurOffs := 1;
      lNewLine := not lItem.SameAsPrev;
      lIsJump := (lItem.StyleNo = rvsJump1) or (lItem.StyleNo = rvsJump2);

      while lRemaining <> '' do
      begin
        if lNewLine then
          aX := 0;

        aTarget.MeasureText(lRemaining, fTextWidth - aX, lFitCount, lChunkW, lChunkH);
        if lFitCount = 0 then
          lFitCount := 1;

        lChunk := Copy(lRemaining, 1, lFitCount);
        if lFitCount < Length(lRemaining) then
        begin
          lSpacePos := lFitCount;
          while (lSpacePos > 0) and (lChunk[lSpacePos] <> ' ') do
            Dec(lSpacePos);

          if lSpacePos > 0 then
          begin
            lFitCount := lSpacePos - 1;
            lChunk := Copy(lRemaining, 1, lFitCount);
            aTarget.MeasureText(lChunk, fTextWidth - aX, lSpacePos, lChunkW, lChunkH);
            Inc(lFitCount);
          end
          else if not lNewLine then
          begin
            aX := 0;
            lNewLine := True;
            Continue;
          end;
        end;

        lDrawItem := TRVDrawItem.Create;
        lDrawItem.ItemNo := aItemNo;
        lDrawItem.Offs := lCurOffs;
        lDrawItem.Len := Length(lChunk);

        if not lNewLine then
        begin
          if aPrevAbove < lExtLeading + lAscent then
          begin
            j := fDrawItems.Count - 1;
            if j >= 0 then
              repeat
                DrawItems[j].Top := DrawItems[j].Top + (lExtLeading + lAscent - aPrevAbove);
                Dec(j);
              until (j < 0) or DrawItems[j + 1].FromNewLine;
            Inc(aBaseline, lExtLeading + lAscent - aPrevAbove);
            aPrevAbove := lExtLeading + lAscent;
          end;
          lY := aBaseline - lAscent;
          lDrawItem.FromNewLine := False;
        end
        else
        begin
          lDrawItem.FromNewLine := True;
          if lItem.Center then
            aX := (fTextWidth - lChunkW) div 2
          else
            aX := 0;
          lY := aBaseline + aPrevDesc + lExtLeading;
          Inc(aBaseline, aPrevDesc + lExtLeading + lAscent);
          aPrevAbove := lExtLeading + lAscent;
        end;

        lDrawItem.Left := aX + aScaledLeftMargin;
        lDrawItem.Top := lY;
        lDrawItem.Width := lChunkW;
        lDrawItem.Height := lChunkH;
        fDrawItems.Add(lDrawItem);
        if lIsJump then
        begin
          lJump := TRVJumpInfo.Create;
          lJump.Bounds := Bounds(lDrawItem.Left, lDrawItem.Top, lDrawItem.Width, lDrawItem.Height);
          lJump.Id := fJumpCount;
          lJump.DrawItemNo := fDrawItems.Count - 1;
          lItem.ImgNo := fJumpCount;
          fJumps.Add(lJump);
        end;
        Delete(lRemaining, 1, lFitCount);
        Inc(lCurOffs, lFitCount);
        if lNewLine or (aPrevDesc < lDescent) then
          aPrevDesc := lDescent;
        Inc(aX, lChunkW);
        lNewLine := True;
      end;
      if lIsJump then
        Inc(fJumpCount);
    end;
  end;
end;

procedure TRVLayoutEngine.Format(const aTarget: TRVRenderTarget; const aAreaWidth, aStartItem: Integer; var aBaseline: Integer);
var
  i, lX, lPrevDesc, lPrevAbove, lScaledLM, lStyleNo: Integer;
begin
  if not Assigned(fStyle) then
    Exit;

  fTextWidth := aAreaWidth;
  if aStartItem = 0 then
  begin
    ClearTemporal;
    aBaseline := 0;
  end;

  lX := 0;
  lPrevDesc := 0;
  lPrevAbove := 0;
  lScaledLM := aTarget.ScaleX(fLeftMargin);
  for i := aStartItem to fItems.Count - 1 do
  begin
    lStyleNo := Items[i].StyleNo;
    if ((lStyleNo = rvsPicture) and not (rvdoImages in fDisplayOptions)) or
       ((lStyleNo = rvsComponent) and not (rvdoComponents in fDisplayOptions)) or
       (((lStyleNo = rvsBullet) or (lStyleNo = rvsHotSpot)) and not (rvdoBullets in fDisplayOptions)) then
      Continue;

    FormatItem(aTarget, i, lScaledLM, lX, aBaseline, lPrevDesc, lPrevAbove);
  end;

  fTextHeight := aBaseline + lPrevDesc + 1;
  AdjustJumpsCoords;
end;

procedure TRVLayoutEngine.FormatTable(const aTarget: TRVRenderTarget; const aTable: TRVTableItem);
var
  lCols, lRows, r, c, s, lPadH, lPadV, lSumW, lMinColW, lExcess, lReduce, lLineH, lLinesCount: Integer;
  lCell: TRVTableCell;
  lSpan: TRVCellSpan;
  lAsc, lDesc, lExtL, lLineW, lMaxLineW: Integer;
  lPlain, lRem, lChunk: string;
  lFitCnt, lCW, lCH, lSpPos: Integer;
begin
  lCols := aTable.ColCount;
  lRows := aTable.RowCount;
  aTable.SetColumnCount(lCols);
  aTable.SetTotalWidth(0);
  aTable.SetTotalHeight(0);
  if (lCols = 0) or (lRows = 0) then
    Exit;

  lPadH := aTarget.ScaleX(aTable.CellPaddingH);
  lPadV := aTarget.ScaleY(aTable.CellPaddingV);
  lMinColW := aTarget.ScaleX(32);

  for c := 0 to lCols - 1 do
    aTable.ColumnWidth[c] := lMinColW;

  for r := 0 to lRows - 1 do
    for c := 0 to aTable[r].CellCount - 1 do
    begin
      lCell := aTable[r][c];
      lLineW := 0;
      for s := 0 to lCell.SpanCount - 1 do
      begin
        lSpan := lCell.Spans[s];
        if (lSpan.StyleNo >= 0) and (lSpan.StyleNo < fStyle.TextStyles.Count) then
          aTarget.SetFont(fStyle.TextStyles[lSpan.StyleNo])
        else
          aTarget.SetFont(fStyle.TextStyles[rvsNormal]);
        Inc(lLineW, aTarget.GetTextWidth(lSpan.Text));
      end;
      if lLineW + lPadH * 2 > aTable.ColumnWidth[c] then
        aTable.ColumnWidth[c] := lLineW + lPadH * 2;
    end;

  lSumW := 0;
  for c := 0 to lCols - 1 do
    Inc(lSumW, aTable.ColumnWidth[c]);

  if (fTextWidth > 0) and (lSumW > fTextWidth) then
  begin
    lExcess := lSumW - fTextWidth;
    for c := 0 to lCols - 1 do
      if aTable.ColumnWidth[c] > lMinColW then
      begin
        lReduce := Round((Int64(lExcess) * aTable.ColumnWidth[c]) / lSumW);
        if aTable.ColumnWidth[c] - lReduce < lMinColW then
          lReduce := aTable.ColumnWidth[c] - lMinColW;
        aTable.ReduceColumnWidth(c, lReduce);
      end;

    lSumW := 0;
    for c := 0 to lCols - 1 do
      Inc(lSumW, aTable.ColumnWidth[c]);

    if lSumW > fTextWidth then
    begin
      lExcess := lSumW - fTextWidth;
      for c := 0 to lCols - 1 do
        if (lExcess > 0) and (aTable.ColumnWidth[c] > lMinColW) then
        begin
          lReduce := aTable.ColumnWidth[c] - lMinColW;
          if lReduce > lExcess then
            lReduce := lExcess;
          aTable.ReduceColumnWidth(c, lReduce);
          Dec(lExcess, lReduce);
        end;
    end;
  end;

  aTable.SetTotalWidth(0);
  for c := 0 to lCols - 1 do
    aTable.IncTotalWidth(aTable.ColumnWidth[c]);

  aTarget.SetFont(fStyle.TextStyles[rvsNormal]);
  aTarget.GetFontMetrics(lAsc, lDesc, lExtL);
  lLineH := lAsc + lDesc + lExtL;
  if lLineH <= 0 then
    lLineH := 16;

  aTable.SetTotalHeight(0);
  for r := 0 to lRows - 1 do
  begin
    lLinesCount := 1;
    for c := 0 to aTable[r].CellCount - 1 do
    begin
      lCell := aTable[r][c];
      lMaxLineW := aTable.ColumnWidth[c] - lPadH * 2;
      if lMaxLineW < 10 then
        lMaxLineW := 10;
      lPlain := lCell.GetPlainText;
      if lPlain <> '' then
      begin
        if lCell.SpanCount > 0 then
          aTarget.SetFont(fStyle.TextStyles[lCell.Spans[0].StyleNo])
        else
          aTarget.SetFont(fStyle.TextStyles[rvsNormal]);

        lRem := lPlain;
        s := 0;
        while lRem <> '' do
        begin
          aTarget.MeasureText(lRem, lMaxLineW, lFitCnt, lCW, lCH);
          if lFitCnt = 0 then
            lFitCnt := 1;
          if lFitCnt < Length(lRem) then
          begin
            lChunk := Copy(lRem, 1, lFitCnt);
            lSpPos := lFitCnt;
            while (lSpPos > 0) and (lChunk[lSpPos] <> ' ') do
              Dec(lSpPos);
            if lSpPos > 0 then
              lFitCnt := lSpPos;
          end;
          Delete(lRem, 1, lFitCnt);
          Inc(s);
        end;
        if s > lLinesCount then
          lLinesCount := s;
      end;
    end;
    aTable[r].Height := lLinesCount * lLineH + lPadV * 2;
    aTable.IncTotalHeight(aTable[r].Height);
  end;
end;

procedure TRVLayoutEngine.RenderTable(const aTarget: TRVRenderTarget; const aX, aY: Integer; const aTable: TRVTableItem; const aSelected: Boolean);
var
  lCols, lRows, r, c, s, lCurX, lCurY, lCellW, lCellH, lPadH, lPadV: Integer;
  lCell: TRVTableCell;
  lSpan: TRVCellSpan;
  lBgColor: TAlphaColor;
  lCellRect: TRect;
  lTextW, lDrawX, lDrawY, lLineH, lAsc, lDesc, lExtL, lMaxW, lFitCnt, lCW, lCH, lSpPos: Integer;
  lRem, lChunk: string;
begin
  lCols := aTable.ColCount;
  lRows := aTable.RowCount;
  if (lCols = 0) or (lRows = 0) then
    Exit;

  lPadH := aTarget.ScaleX(aTable.CellPaddingH);
  lPadV := aTarget.ScaleY(aTable.CellPaddingV);

  if aSelected then
    aTarget.SetFont(fStyle.TextStyles[rvsNormal], fStyle.SelTextColor)
  else
    aTarget.SetFont(fStyle.TextStyles[rvsNormal]);

  aTarget.GetFontMetrics(lAsc, lDesc, lExtL);
  lLineH := lAsc + lDesc + lExtL;

  lCurY := aY;
  for r := 0 to lRows - 1 do
  begin
    lCellH := aTable[r].Height;
    lCurX := aX;
    for c := 0 to lCols - 1 do
    begin
      lCellW := aTable.ColumnWidth[c];
      lCellRect := Rect(lCurX, lCurY, lCurX + lCellW, lCurY + lCellH);

      if c < aTable[r].CellCount then
        lCell := aTable[r][c]
      else
        lCell := nil;

      lBgColor := TAlphaColorRec.Null;
      if aSelected then
        lBgColor := fStyle.SelColor
      else if Assigned(lCell) and lCell.IsHeader then
        lBgColor := aTable.HeaderBgColor
      else if (r mod 2 = 0) and (aTable.OddRowBgColor <> TAlphaColorRec.Null) then
        lBgColor := aTable.OddRowBgColor
      else if (r mod 2 = 1) and (aTable.EvenRowBgColor <> TAlphaColorRec.Null) then
        lBgColor := aTable.EvenRowBgColor;

      if lBgColor <> TAlphaColorRec.Null then
        aTarget.FillRect(lCellRect, lBgColor);

      aTarget.DrawLine(lCellRect.Left, lCellRect.Top, lCellRect.Right, lCellRect.Top, aTable.BorderColor);
      aTarget.DrawLine(lCellRect.Left, lCellRect.Top, lCellRect.Left, lCellRect.Bottom, aTable.BorderColor);
      if c = lCols - 1 then
        aTarget.DrawLine(lCellRect.Right, lCellRect.Top, lCellRect.Right, lCellRect.Bottom, aTable.BorderColor);
      if r = lRows - 1 then
        aTarget.DrawLine(lCellRect.Left, lCellRect.Bottom, lCellRect.Right, lCellRect.Bottom, aTable.BorderColor);

      if Assigned(lCell) and (lCell.SpanCount > 0) then
      begin
        lMaxW := lCellW - lPadH * 2;
        if lMaxW < 10 then
          lMaxW := 10;

        lTextW := 0;
        for s := 0 to lCell.SpanCount - 1 do
        begin
          lSpan := lCell.Spans[s];
          if aSelected then
            aTarget.SetFont(fStyle.TextStyles[lSpan.StyleNo], fStyle.SelTextColor)
          else
            aTarget.SetFont(fStyle.TextStyles[lSpan.StyleNo]);

          Inc(lTextW, aTarget.GetTextWidth(lSpan.Text));
        end;

        if lTextW <= lMaxW then
        begin
          case lCell.Alignment of
            taCenter: lDrawX := lCurX + (lCellW - lTextW) div 2;
            taRightJustify: lDrawX := lCurX + lCellW - lPadH - lTextW;
          else
            lDrawX := lCurX + lPadH;
          end;
          lDrawY := lCurY + lPadV;
          for s := 0 to lCell.SpanCount - 1 do
          begin
            lSpan := lCell.Spans[s];
            if aSelected then
              aTarget.SetFont(fStyle.TextStyles[lSpan.StyleNo], fStyle.SelTextColor)
            else
              aTarget.SetFont(fStyle.TextStyles[lSpan.StyleNo]);

            aTarget.DrawText(lDrawX, lDrawY, lSpan.Text, TAlphaColorRec.Null, True);
            Inc(lDrawX, aTarget.GetTextWidth(lSpan.Text));
          end;
        end
        else
        begin
          lRem := lCell.GetPlainText;
          if aSelected then
            aTarget.SetFont(fStyle.TextStyles[lCell.Spans[0].StyleNo], fStyle.SelTextColor)
          else
            aTarget.SetFont(fStyle.TextStyles[lCell.Spans[0].StyleNo]);

          lDrawY := lCurY + lPadV;
          while lRem <> '' do
          begin
            aTarget.MeasureText(lRem, lMaxW, lFitCnt, lCW, lCH);
            if lFitCnt = 0 then
              lFitCnt := 1;
            lChunk := Copy(lRem, 1, lFitCnt);
            if lFitCnt < Length(lRem) then
            begin
              lSpPos := lFitCnt;
              while (lSpPos > 0) and (lChunk[lSpPos] <> ' ') do
                Dec(lSpPos);
              if lSpPos > 0 then
              begin
                lFitCnt := lSpPos;
                lChunk := TrimRight(Copy(lRem, 1, lFitCnt));
                lCW := aTarget.GetTextWidth(lChunk);
              end;
            end;
            case lCell.Alignment of
              taCenter: lDrawX := lCurX + (lCellW - lCW) div 2;
              taRightJustify: lDrawX := lCurX + lCellW - lPadH - lCW;
            else
              lDrawX := lCurX + lPadH;
            end;
            aTarget.DrawText(lDrawX, lDrawY, lChunk, TAlphaColorRec.Null, True);
            Delete(lRem, 1, lFitCnt);
            Inc(lDrawY, lLineH);
          end;
        end;
      end;

      Inc(lCurX, lCellW);
    end;
    Inc(lCurY, lCellH);
  end;
end;
function TRVLayoutEngine.GetFirstVisibleDrawItem(const aTopY: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  if fDrawItems.Count = 0 then
    Exit;
  for i := 0 to fDrawItems.Count - 1 do
    if DrawItems[i].Top + DrawItems[i].Height >= aTopY then
    begin
      Result := i;
      while (Result > 0) and not DrawItems[Result].FromNewLine do
        Dec(Result);
      Exit;
    end;
  Result := fDrawItems.Count - 1;
end;
procedure TRVLayoutEngine.Render(const aTarget: TRVRenderTarget; const aClipRect: TRect; const aOffsetX, aOffsetY: Integer; const aState: TRVRenderState);
var
  lItem: TRVItem;
  lTextColor: TAlphaColor;
  lDrawItem: TRVDrawItem;
  lFullStr, s1, s2, s3: string;
  i, lStyleNo, lLineEndX: Integer;
  lLastLine, lHoverNow, lIsSelected: Boolean;
begin
  if not Assigned(fStyle) or (fDrawItems.Count = 0) then
    Exit;
  lLastLine := False;
  for i := GetFirstVisibleDrawItem(aClipRect.Top + aOffsetY) to fDrawItems.Count - 1 do
  begin
    lDrawItem := DrawItems[i];
    if lLastLine and (lDrawItem.Left <= DrawItems[i - 1].Left) then
      Break;
    if lDrawItem.Top > aClipRect.Bottom + aOffsetY then
      lLastLine := True;
    lItem := Items[lDrawItem.ItemNo];
    lStyleNo := lItem.StyleNo;
    if lStyleNo >= 0 then
    begin
      lFullStr := Copy(lItem.Text, lDrawItem.Offs, lDrawItem.Len);
      lHoverNow := (lStyleNo in [rvsJump1, rvsJump2]) and aState.DrawHover and (aState.HoverJumpID <> -1) and (lItem.ImgNo = aState.HoverJumpID);
      if lHoverNow and (fStyle.HoverColor <> TAlphaColorRec.Null) then
        lTextColor := fStyle.HoverColor
      else
        lTextColor := fStyle.TextStyles[lStyleNo].Color;
      if (aState.SelStartDrawItem = -1) or (aState.SelStartDrawItem > i) or (aState.SelEndDrawItem < i) then
      begin
        aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor);
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, lFullStr, TAlphaColorRec.Null, True);
      end
      else if ((aState.SelStartDrawItem < i) and (aState.SelEndDrawItem > i))
          or ((aState.SelStartDrawItem = i) and (aState.SelEndDrawItem <> i) and (aState.SelStartOffs <= 1))
          or ((aState.SelStartDrawItem <> i) and (aState.SelEndDrawItem = i) and (aState.SelEndOffs > Length(lFullStr))) then
      begin
        if lHoverNow then
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor)
        else
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], fStyle.SelTextColor);
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, lFullStr, fStyle.SelColor, False);
      end
      else if aState.SelStartDrawItem = i then
      begin
        s1 := Copy(lFullStr, 1, aState.SelStartOffs - 1);
        aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor);
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, s1, TAlphaColorRec.Null, True);
        if lHoverNow then
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor)
        else
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], fStyle.SelTextColor);
        if (i <> aState.SelEndDrawItem) or (aState.SelEndOffs > Length(lFullStr)) then
        begin
          s2 := Copy(lFullStr, aState.SelStartOffs, Length(lFullStr));
          aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1), lDrawItem.Top - aOffsetY, s2, fStyle.SelColor, False);
        end
        else
        begin
          s2 := Copy(lFullStr, aState.SelStartOffs, aState.SelEndOffs - aState.SelStartOffs);
          aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1), lDrawItem.Top - aOffsetY, s2, fStyle.SelColor, False);
          s3 := Copy(lFullStr, aState.SelEndOffs, Length(lFullStr));
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor);
          aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1 + s2), lDrawItem.Top - aOffsetY, s3, TAlphaColorRec.Null, True);
        end;
      end
      else if aState.SelEndDrawItem = i then
      begin
        s1 := Copy(lFullStr, 1, aState.SelEndOffs - 1);
        if lHoverNow then
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor)
        else
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], fStyle.SelTextColor);
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, s1, fStyle.SelColor, False);
        s2 := Copy(lFullStr, aState.SelEndOffs, Length(lFullStr));
        aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor);
        aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1), lDrawItem.Top - aOffsetY, s2, TAlphaColorRec.Null, True);
      end;
    end
    else
      case lStyleNo of
        rvsPicture: aTarget.DrawGraphic(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, lDrawItem.Width, lDrawItem.Height - 1, TBitmap(lItem.Obj));
        rvsHotSpot, rvsBullet:
        begin
          lIsSelected :=
              (aState.SelStartDrawItem <> -1)
                  and (aState.SelStartDrawItem <= i)
                  and (aState.SelEndDrawItem >= i)
                  and not ((aState.SelEndDrawItem = i) and (aState.SelEndOffs = 0))
                  and not ((aState.SelStartDrawItem = i) and (aState.SelStartOffs = 2));
          aTarget.DrawImageList(
              lDrawItem.Left - aOffsetX,
              lDrawItem.Top - aOffsetY,
              lDrawItem.Width - 1,
              lDrawItem.Height - 1,
              TCustomImageList(lItem.Obj),
              lItem.ImgNo,
              lIsSelected,
              fStyle.SelColor
          );
        end;
        rvsBreak:
        begin
          lLineEndX := lDrawItem.Left + lDrawItem.Width - aTarget.ScaleX(5) - aOffsetX;
          aTarget.DrawLine(
              lDrawItem.Left + aTarget.ScaleX(5) - aOffsetX,
              lDrawItem.Top + aTarget.ScaleY(5) - aOffsetY,
              lLineEndX,
              lDrawItem.Top + aTarget.ScaleY(5) - aOffsetY,
              fStyle.TextStyles[0].Color
          );
        end;
        rvsTable:
        begin
          lIsSelected :=
              (aState.SelStartDrawItem <> -1)
                  and (aState.SelStartDrawItem <= i)
                  and (aState.SelEndDrawItem >= i)
                  and not ((aState.SelEndDrawItem = i) and (aState.SelEndOffs = 0))
                  and not ((aState.SelStartDrawItem = i) and (aState.SelStartOffs = 2));
          RenderTable(aTarget, lDrawItem.Left - aOffsetX, lDrawItem.Top + aTarget.ScaleY(4) - aOffsetY, TRVTableItem(lItem.Obj), lIsSelected);
        end;
      end;
  end;
end;

{ TRichView }

constructor TRichView.Create(aOwner: TComponent);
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
//  AutoCalculateContentSize := False;
  Width := 200;
  Height := 120;

  OnViewportPositionChange := ViewportPositionChangeHandler;
  if Assigned(Content) then
    Content.OnPainting := ContentPaintingHandler;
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
  Result := ClassName + ' FMX v' + RICHVIEW_FMX_VERSION;
end;

procedure TRichView.Notification(aComponent: TComponent; aOperation: TOperation);
begin
  inherited Notification(aComponent, aOperation);
  if (aOperation = opRemove) and (aComponent = fStyle) then
    Style := nil;
end;

procedure TRichView.Loaded;
begin
  inherited Loaded;
  Format;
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

procedure TRichView.AddPicture(const aBitmap: TBitmap; const aOwnsBitmap: Boolean);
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

procedure TRichView.AddHotSpot(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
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

procedure TRichView.AddBullet(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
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

  if Assigned(Content) then
    Content.AddObject(aControl)
  else
    AddObject(aControl);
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
    if (lItem.StyleNo = rvsComponent) and Assigned(lItem.Obj) then
      TControl(lItem.Obj).Parent := nil;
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

procedure TRichView.Resize;
begin
  inherited Resize;
  FormatInternal(True, 0, False);
  if Assigned(fOnResized) then
    fOnResized(Self);
end;

function TRichView.DoCalcContentBounds: TRectF;
var
  lContentW, lContentH: Single;
begin
  lContentW := Max(Width, fEngine.TextWidth + fLeftMargin + fRightMargin);
  lContentH := Max(Height, fEngine.TextHeight);
  Result := RectF(0, 0, lContentW, lContentH);
end;

procedure TRichView.ScrollToY(const aY: Integer);
var
  lTargetY: Single;
begin
  lTargetY := EnsureRange(aY, 0, Max(0, fEngine.TextHeight - Height));
  ViewportPosition := PointF(ViewportPosition.X, lTargetY);
end;

function TRichView.GetVScrollPos: Integer;
begin
  Result := Round(ViewportPosition.Y);
end;

procedure TRichView.SetVScrollPos(const aPos: Integer);
begin
  ScrollToY(aPos);
end;

function TRichView.GetVScrollMax: Integer;
begin
  Result := Max(0, Round(fEngine.TextHeight - Height));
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
      TControl(lItem.Obj).Position.X := lDrawItem.Left;
      TControl(lItem.Obj).Position.Y := lDrawItem.Top;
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
  lVisibleIndex := GetDrawLineNo(Round(ViewportPosition.Y), True);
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
  lVisibleIndex := GetDrawLineNo(Round(ViewportPosition.Y + Height), False);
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
  Repaint;
end;

procedure TRichView.SetBackgroundStyle(const aValue: TRVBackgroundStyle);
begin
  fBackgroundStyle := aValue;
  Repaint;
end;

procedure TRichView.DrawBack(const aTarget: TRVFMXRenderTarget; const aViewRect: TRect; const aWidth, aHeight: Integer);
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

procedure TRichView.Paint;
begin
  inherited Paint;

  if (csDesigning in ComponentState) or (not Assigned(fStyle)) then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    if Assigned(fStyle) then
      Canvas.Fill.Color := fStyle.Color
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

procedure TRichView.InvalidateJumpRect(const aId: Integer);
begin
  if Assigned(fStyle) then
    Repaint;
end;

procedure TRichView.DoMouseLeave;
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

procedure TRichView.MouseMove(aShift: TShiftState; aX, aY: Single);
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
      if Assigned(fStyle) and (fStyle.HoverColor <> TAlphaColorRec.Null) and (not fDrawHover) then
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

procedure TRichView.MouseDown(aButton: TMouseButton; aShift: TShiftState; aX, aY: Single);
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

procedure TRichView.MouseUp(aButton: TMouseButton; aShift: TShiftState; aX, aY: Single);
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
function TRichView.FindClickedWord(var aClickedWord: string; var aStyleNo: Integer): Boolean;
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
    while (lFirstIndex + lLength - 1 < Length(aClickedWord)) and (Pos(aClickedWord[lFirstIndex + lLength], fDelimiters) = 0) do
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
  Repaint;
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

  Repaint;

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

procedure TRichView.ViewportPositionChangeHandler(Sender: TObject; const OldViewportPosition,
  NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
begin
  AdjustChildrenCoords;
  Repaint;
  if (OldViewportPosition.Y <> NewViewportPosition.Y) and Assigned(fOnVScrolled) then
    fOnVScrolled(Self);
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

procedure TRichView.ContentPaintingHandler(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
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

procedure TRichView.CopyText;
var
  lClipboard: IFMXClipboardService;
begin
  if SelectionExists and TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, lClipboard) then
    lClipboard.SetClipboard(GetSelText);
end;

procedure TRichView.KeyDown(var aKey: Word; var aKeyChar: WideChar; aShift: TShiftState);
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

function TRichView.GetNextFileName(const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions): string;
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

function TRichView.SavePicture(const aDocumentSaveFormat: TRVSaveFormat; const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions; const aBitmap: TBitmap): string;
var
  lFileName: string;
begin
  lFileName := GetNextFileName(aPath, aPrefix, aImageNo, aOptions);
  Result := ExtractFileName(lFileName);
  if Assigned(aBitmap) and not aBitmap.IsEmpty then
    aBitmap.SaveToFile(lFileName);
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
      lOutStrings.Add('<HTML><HEAD><META charset="utf-8"><TITLE>' + MakeHTMLStr(aTitle) + '</TITLE></HEAD>');
      lOutStrings.Add('<BODY bgcolor=' + ColorCode(fStyle.Color));
      if (fBackgroundStyle <> bsNoBitmap) and (not fBackBitmap.IsEmpty) then
      begin
        lOutStrings.Add('      background="' + SavePicture(rvsfHTML, lBasePath, aImagesPrefix, lImageNo, aOptions, fBackBitmap) + '"');
        if fBackgroundStyle <> bsTiledAndScrolled then
          lOutStrings.Add('      bgproperties=fixed');
      end;
      lOutStrings.Add('      leftmargin=' + IntToStr(fLeftMargin) + '>');
      lOutStrings.Add(OpenFontTag(fStyle.TextStyles[rvsNormal], fStyle.TextStyles[rvsNormal].Style, False));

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
                  lBitmap.Clear(fStyle.Color);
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
                OpenFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal].Style, True) +
                MakeHTMLStr(lItem.Text) +
                CloseFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal].Style, True);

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
                lOutStrings.Add(lLineBuf + '<CENTER>' + MakeHTMLStr(lItem.Text) + '</CENTER>');
                lLineBuf := '';
              end
              else
                lLineBuf := lLineBuf + MakeHTMLStr(lItem.Text);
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
                    lOutStrings.Add('    <TH' + lStr + '>' + MakeHTMLStr(TRVTableItem(lItem.Obj)[lRow][lColumn].GetPlainText) + '</TH>')
                  else
                    lOutStrings.Add('    <TD' + lStr + '>' + MakeHTMLStr(TRVTableItem(lItem.Obj)[lRow][lColumn].GetPlainText) + '</TD>');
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
              OpenFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal].Style, True) +
              MakeHTMLStr(lItem.Text) +
              CloseFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal].Style, True);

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
      lOutStrings.Add(CloseFontTag(fStyle.TextStyles[rvsNormal], fStyle.TextStyles[rvsNormal].Style, False));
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
          rvsCheckPoint:;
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

end.
