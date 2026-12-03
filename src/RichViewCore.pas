unit RichViewCore;

{$I sgmVersions.inc}
{$WARN UNSAFE_TYPE OFF}
{$WARN UNSAFE_CODE OFF}
{$WARN UNSAFE_CAST OFF}

interface

uses
  Windows, Messages, SysUtils, Classes, Contnrs, Graphics, Controls, Forms,
  ExtCtrls, Clipbrd, Printers, ImgList, IniFiles;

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
  TRVPrintingStep = (rvpsStarting, rvpsProceeding, rvpsFinished);

  //  Стили текста и общая таблица стилей

  TRVFontInfo = class(TCollectionItem)
  private
    fFontName: TFontName;
    fSize: Integer;
    fColor: TColor;
    fStyle: TFontStyles;
    fCharSet: TFontCharSet;
  public
    constructor Create(aCollection: TCollection); override;
    procedure Assign(aSource: TPersistent); override;
  published
    property CharSet: TFontCharSet read fCharSet write fCharSet default DEFAULT_CHARSET;
    property FontName: TFontName read fFontName write fFontName;
    property Size: Integer read fSize write fSize default 10;
    property Color: TColor read fColor write fColor default clWindowText;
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
    procedure AddFont(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aStyle: TFontStyles);
    procedure AddFontEx(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aStyle: TFontStyles; const aCharSet: TFontCharSet);

    property Items[const aIndex: Integer]: TRVFontInfo read GetItem write SetItem; default;
  end;

  TRVStyle = class(TComponent)
  private
    fColor: TColor;
    fHoverColor: TColor;
    fSelColor: TColor;
    fSelTextColor: TColor;
    fCursor: TCursor;
    fTextStyles: TRVFontInfos;
    fFullRedraw: Boolean;
    procedure SetTextStyles(const aTextStyles: TRVFontInfos);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    function AddTextStyle: Integer;
    procedure DeleteTextStyle(Index: Integer);
    procedure SaveINI(const aFileName, aSection: string);
    procedure LoadINI(const aFileName, aSection: string);
  published
    property TextStyles: TRVFontInfos read fTextStyles write SetTextStyles;
    property JumpCursor: TCursor read fCursor write fCursor default crHandPoint;
    property Color: TColor read fColor write fColor default clWindow;
    property HoverColor: TColor read fHoverColor write fHoverColor default clNone;
    property FullRedraw: Boolean read fFullRedraw write fFullRedraw default False;
    property SelColor: TColor read fSelColor write fSelColor default clHighlight;
    property SelTextColor: TColor read fSelTextColor write fSelTextColor default clHighlightText;
  end;

  //  Элементы документа и результаты вёрстки (layout)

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
    // Индекс в ImageList или ID ссылки для текста
    property ImgNo: Integer read fImgNo write fImgNo;
    // TGraphic, TImageList или TControl
    property Obj: TPersistent read fObj write fObj;
    // Освобождать ли Obj при удалении элемента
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
    // Индекс в списке TRVItem
    property ItemNo: Integer read fItemNo write fItemNo;
    // Смещение подстроки в TRVItem.Text (1-based)
    property Offs: Integer read fOffs write fOffs;
    // Длина подстроки в TRVItem.Text (1-based)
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

  TRVPageInfo = class
  private
    fStartY: Integer;
    fStartDrawItem: Integer;
    fEndDrawItem: Integer;
  public
    property StartY: Integer read fStartY write fStartY;
    property StartDrawItem: Integer read fStartDrawItem write fStartDrawItem;
    property EndDrawItem: Integer read fEndDrawItem write fEndDrawItem;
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
    constructor Create(AAlignment: TAlignment = taLeftJustify; AIsHeader: Boolean = False);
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
    fBorderColor: TColor;
    fHeaderBgColor: TColor;
    fEvenRowBgColor: TColor;
    fOddRowBgColor: TColor;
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
    property BorderColor: TColor read fBorderColor write fBorderColor;
    property HeaderBgColor: TColor read fHeaderBgColor write fHeaderBgColor;
    property EvenRowBgColor: TColor read fEvenRowBgColor write fEvenRowBgColor;
    property OddRowBgColor: TColor read fOddRowBgColor write fOddRowBgColor;
    property CellPaddingH: Integer read fCellPaddingH write fCellPaddingH;
    property CellPaddingV: Integer read fCellPaddingV write fCellPaddingV;

    property TotalHeight: Integer read fTotalHeight;
    property TotalWidth: Integer read fTotalWidth;
    property ColumnWidth[const aIndex: Integer]: Integer read GetColumnWidth write SetColumnWidth;
  end;

  // Абстракция поверхности отрисовки (Экран / Принтер / в будущем FMX)

  TRVRenderTarget = class
  public
    function ScaleX(const aScreenPixels: Integer): Integer; virtual; abstract;
    function ScaleY(const aScreenPixels: Integer): Integer; virtual; abstract;
    procedure SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TColor = clNone); virtual; abstract;
    procedure GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer); virtual; abstract;
    procedure MeasureText(const aText: string; const aMaxWidth: Integer;  var aFitCount, aTextWidth, aTextHeight: Integer); virtual; abstract;
    function GetTextWidth(const aText: string): Integer; virtual; abstract;
    procedure DrawText(const aX, aY: Integer; const Text: string; const aBgColor: TColor; const aTransparent: Boolean); virtual; abstract;
    procedure DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const Graphic: TGraphic); virtual; abstract;
    procedure DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TCustomImageList; const aImageIndex: Integer; const aSelected: Boolean; aSelColor: TColor); virtual; abstract;
    procedure DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TColor); virtual; abstract;
    procedure FillRect(const aRect: TRect; const aColor: TColor); virtual; abstract;
  end;

  TRVVCLRenderTarget = class(TRVRenderTarget)
  private
    fCanvas: TCanvas;
    fPpiXScreen, fPpiYScreen: Integer;
    fPpiXDevice, fPpiYDevice: Integer;
  public
    constructor Create(const aCanvas: TCanvas);

    function ScaleX(const aScreenPixels: Integer): Integer; override;
    function ScaleY(const aScreenPixels: Integer): Integer; override;
    procedure SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TColor = clNone); override;
    procedure GetFontMetrics(var Ascent, Descent, ExternalLeading: Integer); override;
    procedure MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer); override;
    function GetTextWidth(const aText: string): Integer; override;
    procedure DrawText(const aX, aY: Integer; const Text: string; const aBgColor: TColor; const aTransparent: Boolean); override;
    procedure DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aGraphic: TGraphic); override;
    procedure DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TCustomImageList; const aImageIndex: Integer; const aSelected: Boolean; aSelColor: TColor); override;
    procedure DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TColor); override;
    procedure FillRect(const aRect: TRect; const aColor: TColor); override;
    property Canvas: TCanvas read fCanvas;

    property PpiXScreen: Integer read fPpiXScreen;
    property PpiYScreen: Integer read fPpiYScreen;
    property PpiXDevice: Integer read fPpiXDevice;
    property PpiYDevice: Integer read fPpiYDevice;
  end;

  //  Единый движок вёрстки, пагинации и отрисовки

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
    fItems: TObjectList;       // владеет TRVItem, если OwnsItems = True
    fDrawItems: TObjectList;   // владеет TRVDrawItem
    fCheckPoints: TObjectList; // владеет TRVCheckPointInfo
    fJumps: TObjectList;       // владеет TRVJumpInfo
    fStyle: TRVStyle;
    fDisplayOptions: TRVDisplayOptions;
    fTextWidth: Integer;
    fTextHeight: Integer;
    fLeftMargin: Integer;
    fRightMargin: Integer;
    fJumpCount: Integer;
    fClonedItems: TObjectList;

    function GetItem(const aIndex: Integer): TRVItem;
    function GetItemCount: Integer;
    function GetDrawItem(const aIndex: Integer): TRVDrawItem;
    function GetDrawItemCount: Integer;
    function GetCheckPoint(const aIndex: Integer): TRVCheckPointInfo;
    function GetCheckPointCount: Integer;
    function GetJump(const aIndex: Integer): TRVJumpInfo;
    function GetJumpCount: Integer;
    procedure FormatItem(Target: TRVRenderTarget; ItemNo, ScaledLeftMargin: Integer; var X, Baseline, PrevDesc, PrevAbove: Integer);
    procedure AdjustJumpsCoords;
    procedure FormatTable(Target: TRVRenderTarget; Table: TRVTableItem);
    procedure RenderTable(Target: TRVRenderTarget; X, Y: Integer; Table: TRVTableItem; Selected: Boolean = False);
  public
    constructor Create(const aOwnsItems: Boolean = True);
    destructor Destroy; override;

    procedure ShareItemsFrom(Source: TRVLayoutEngine);
    procedure ClearTemporal;
    procedure Clear;

    procedure Format(aTarget: TRVRenderTarget; aAreaWidth, aStartItem: Integer; var aBaseline: Integer);
    procedure Render(aTarget: TRVRenderTarget; const aClipRect: TRect; aOffsetX, aOffsetY: Integer; const aState: TRVRenderState);

    procedure Paginate(const aPageHeight: Integer; const aPages: TObjectList);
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

  // Базовый контрол с прокруткой

  TRVScroller = class(TCustomControl)
  private
    fTracking: Boolean;
    fFullRedraw: Boolean;
    fVScrollVisible: Boolean;
    fOnVScrolled: TNotifyEvent;

    function GetVScrollPos: Integer;
    procedure SetVScrollPos(Pos: Integer);
    function GetVScrollMax: Integer;
    procedure SetVScrollVisible(Vis: Boolean);

    procedure WMHScroll(var aMessage: TWMHScroll); message WM_HSCROLL;
    procedure WMVScroll(var aMessage: TWMVScroll); message WM_VSCROLL;
    procedure WMKeyDown(var aMessage: TWMKeyDown); message WM_KEYDOWN;
    procedure WMGetDlgCode(var aMessage: TWMGetDlgCode); message WM_GETDLGCODE;
  protected
    fSmallStep, fHPos, fVPos, fXSize, fYSize: Integer;

    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure UpdateScrollBars(XS, YS: Integer);

   function DoMouseWheel(aShift: TShiftState; aWheelDelta: Integer; aMousePos: TPoint): Boolean; override;

    procedure SetVPos(const p: Integer);
    procedure SetHPos(const p: Integer);
    procedure ScrollChildren(const dx, dy: Integer);

    property FullRedraw: Boolean read fFullRedraw write fFullRedraw;
  public
    constructor Create(AOwner: TComponent); override;

    procedure ScrollTo(const aY: Integer);

    property VScrollPos: Integer read GetVScrollPos write SetVScrollPos;
    property VScrollMax: Integer read GetVScrollMax;
  published
    property Visible;
    property TabStop default True;
    property TabOrder;
    property Align;
    property Anchors;
    property HelpContext;
    property Tracking: Boolean read fTracking write fTracking default True;
    property VScrollVisible: Boolean read fVScrollVisible write SetVScrollVisible default True;
    property OnVScrolled: TNotifyEvent read fOnVScrolled write fOnVScrolled;
  end;

  // Основной визуальный компонент TRichView

  TRichView = class;

  TRVJumpEvent = procedure(const aSender: TRichView; const aId: Integer) of object;
  TRVMouseMoveEvent = procedure(const aSender: TRichView; const aId: Integer) of object;
  TRVSaveComponentToFileEvent = procedure(const aSender: TRichView; const aPath: string; const aSaveMe: TPersistent; const aSaveFormat: TRVSaveFormat; var aOutStr: string) of object;
  TRVURLNeededEvent = procedure(const aSender: TRichView; const aId: Integer; var aUrl: string) of object;
  TRVDblClickEvent = procedure(const aSender: TRichView; const aClickedWord: string; const aStyle: Integer) of object;
  TRVRightClickEvent = procedure(const aSender: TRichView; const aClickedWord: string; const aStyle, aX, aY: Integer) of object;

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

    fScrollDelta: Integer;
    fScrollTimer: TTimer;
    fDrawHover: Boolean;
    fSelecting: Boolean;
    fOldWidth, fOldHeight: Integer;
    fSelStartNo, fSelEndNo, fSelStartOffs, fSelEndOffs: Integer;
    fLastJumpMovedAbove, fLastItemFormatted: Integer;
    fLastJumpDowned, fXClicked, fYClicked, fXMouse, fYMouse: Integer;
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
    procedure DrawBack(const aTarget: TRVVCLRenderTarget; const aRect: TRect; const aWidth, aHeight: Integer);
    procedure SetBackgroundStyle(const aValue: TRVBackgroundStyle);
    procedure SetVSmallStep(const aValue: Integer);
    function FindClickedWord(var aClickedWord: string; var aStyleNo: Integer): Boolean;
    procedure OnScrollTimer(aSender: TObject);

    procedure CMMouseLeave(var aMessage: TMessage); message CM_MOUSELEAVE;
    procedure WMSize(var aMessage: TWMSize); message WM_SIZE;
    procedure WMEraseBkgnd(var aMessage: TWMEraseBkgnd); message WM_ERASEBKGND;
  protected
    procedure Notification(aComponent: TComponent; aOperation: TOperation); override;
    procedure Click; override;
    procedure MouseMove(aShift: TShiftState; aX, aY: Integer); override;
    procedure MouseUp(aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer); override;
    procedure MouseDown(aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer); override;
    procedure DblClick; override;
    procedure KeyDown(var aKey: Word; aShift: TShiftState); override;
    procedure Loaded; override;

    function GetNextFileName(const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions): string; virtual;

     function GetDesignCaption: string; virtual;
  public
    constructor Create(aOwner: TComponent); override;
    destructor Destroy; override;

    procedure Paint; override;

    // Наполнение документа
    procedure AddFromNewLine(const s: string; StyleNo: Integer);
    procedure Add(const s: string; StyleNo: Integer);
    procedure AddCenterLine(const s: string; StyleNo: Integer);
    procedure AddText(const s: string; StyleNo: Integer);
    procedure AddTextFromNewLine(const s: string; StyleNo: Integer);
    procedure AddBreak;
    function AddCheckPoint: Integer;
    function AddNamedCheckPoint(const CpName: string): Integer;
    function GetCheckPointY(const aNo: Integer): Integer;
    function GetJumpPointY(const aNo: Integer): Integer;
    procedure AddPicture(const aGraphic: TGraphic; const aOwnsGraphic: Boolean = True);
    procedure AddHotSpot(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
    procedure AddBullet(const aImageNo: Integer; const aImageList: TCustomImageList; const aFromNewLine: Boolean);
    procedure AddControl(const aControl: TControl; const aCenter: Boolean; const aOwnsControl: Boolean = True);
    function AddTable: TRVTableItem;

    function GetMaxPictureWidth: Integer;
    procedure Clear;
    procedure Format;
    procedure FormatTail;
    procedure AppendFrom(Source: TRichView);
    function GetLastCP: Integer;
    procedure DeleteSection(const CpName: string);
    procedure DeleteLines(FirstLine, Count: Integer);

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
    property VSmallStep: Integer read fSmallStep write SetVSmallStep;
    property LineCount: Integer read GetLineCount;
    property FirstLineVisible: Integer read GetFirstLineVisible;
    property LastLineVisible: Integer read GetLastLineVisible;
  published
    property PopupMenu;
    property OnClick;
    property OnKeyDown;
    property OnKeyUp;
    property OnKeyPress;
    property FirstJumpNo: Integer read fFirstJumpNo write fFirstJumpNo default 0;
    property OnJump: TRVJumpEvent read fOnJump write fOnJump;
    property OnRVMouseMove: TRVMouseMoveEvent read fOnRVMouseMove write fOnRVMouseMove;
    property OnSaveComponentToFile: TRVSaveComponentToFileEvent read fOnSaveComponentToFile write fOnSaveComponentToFile;
    property OnURLNeeded: TRVURLNeededEvent read fOnUrlNeeded write fOnUrlNeeded;
    property OnRVDblClick: TRVDblClickEvent read fOnRVDblClick write fOnRVDblClick;
    property OnRVRightClick: TRVRightClickEvent read fOnRVRightClick write fOnRVRightClick;
    property OnSelect: TNotifyEvent read fOnSelect write fOnSelect;
    property OnResized: TNotifyEvent read fOnResized write fOnResized;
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

  TRVPrintingEvent = procedure(aSender: TObject; aPageCompleted: Integer; aStep: TRVPrintingStep) of object;

  EInvalidPageNo = class(Exception);
  EStyleNotAssigned = class(Exception);

  TRVPrint = class(TComponent)
  private
    fEngine: TRVLayoutEngine;
    fPages: TObjectList;
    fLeftMarginMM: Integer;
    fRightMarginMM: Integer;
    fTopMarginMM: Integer;
    fBottomMarginMM: Integer;
    fBackgroundBitmap: TBitmap;
    fBackgroundStyle: TRVBackgroundStyle;
    fOnFormatting: TRVPrintingEvent;
    fOnPrinting: TRVPrintingEvent;

    fPageWidthDev: Integer;
    fPageHeightDev: Integer;
    fMarginLeftDev: Integer;
    fMarginTopDev: Integer;
    fMarginRightDev: Integer;
    fMarginBottomDev: Integer;
    fPpiXScreen, fPpiYScreen: Integer;
    fPpiXPrinter, fPpiYPrinter: Integer;

    function GetPagesCount: Integer;
    function GetStyle: TRVStyle;
    procedure SetStyle(Value: TRVStyle);
    function CreatePrinterDC: HDC;
    procedure DrawPageBackground(Target: TRVVCLRenderTarget; const PageRect: TRect);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure AssignSource(const aSource: TRichView);

    procedure Clear;
    function FormatPages(PrintOptions: TRVDisplayOptions): Integer;
    procedure DrawPage(PageNo: Integer; Canvas: TCanvas);

    procedure PrintPages(FirstPgNo, LastPgNo: Integer; const Title: string; Copies: Integer; Collate: Boolean);
    procedure Print(const Title: string; Copies: Integer; Collate: Boolean);

    procedure MakePreview(const aPageNo: Integer; const aBitmap: TBitmap);

    procedure MakeMetafilePreview(const aPageNo: Integer; const aMetafile: TMetafile);

    property Engine: TRVLayoutEngine read fEngine;
    property Style: TRVStyle read GetStyle write SetStyle;
  published
    property PagesCount: Integer read GetPagesCount;
    property LeftMarginMM: Integer read fLeftMarginMM write fLeftMarginMM default 20;
    property RightMarginMM: Integer read fRightMarginMM write fRightMarginMM default 20;
    property TopMarginMM: Integer read fTopMarginMM write fTopMarginMM default 20;
    property BottomMarginMM: Integer read fBottomMarginMM write fBottomMarginMM default 20;
    property OnFormatting: TRVPrintingEvent read fOnFormatting write fOnFormatting;
    property OnSendingToPrinter: TRVPrintingEvent read fOnPrinting write fOnPrinting;
  end;


implementation

{$IFDEF DELPHI_XE2_UP}
uses
  System.Types, System.UITypes;
{$ENDIF}

const
  RICHVIEW_VERSION = '1.0.0';

{ Вспомогательные функции }

function MakeHTMLStr(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '  ', '&nbsp; ', [rfReplaceAll]);
end;

function ColorCode(const aColor: TColor): string;
var
  s: string;
begin
  s := IntToHex(ColorToRGB(aColor), 6);
  s := Copy(s, 5, 2) + Copy(s, 3, 2) + Copy(s, 1, 2);
  Result := '"#' + s + '"';
end;

function GetHTMLFontSize(const aPoints: Integer): Integer;
begin
  if aPoints <= 8 then
    Result := 1
  else
    case aPoints of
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
  s: string;
begin
  s := '<FONT size=' + IntToStr(GetHTMLFontSize(aFont.Size)) + ' color=' + ColorCode(aFont.Color) +
       ' face="' + aFont.FontName + '">';
  if aRelative then
  begin
    if not (fsBold in aFont.Style) and (fsBold in aNormalStyle) then s := s + '</B>';
    if not (fsItalic in aFont.Style) and (fsItalic in aNormalStyle) then s := s + '</I>';
    if not (fsUnderline in aFont.Style) and (fsUnderline in aNormalStyle) then s := s + '</U>';
    if not (fsStrikeOut in aFont.Style) and (fsStrikeOut in aNormalStyle) then s := s + '</S>';
    if (fsBold in aFont.Style) and not (fsBold in aNormalStyle) then s := s + '<B>';
    if (fsItalic in aFont.Style) and not (fsItalic in aNormalStyle) then s := s + '<I>';
    if (fsUnderline in aFont.Style) and not (fsUnderline in aNormalStyle) then s := s + '<U>';
    if (fsStrikeOut in aFont.Style) and not (fsStrikeOut in aNormalStyle) then s := s + '<S>';
  end
  else
  begin
    if fsBold in aFont.Style then s := s + '<B>';
    if fsItalic in aFont.Style then s := s + '<I>';
    if fsUnderline in aFont.Style then s := s + '<U>';
    if fsStrikeOut in aFont.Style then s := s + '<S>';
  end;
  Result := s;
end;

function CloseFontTag(const aFont: TRVFontInfo; const aNormalStyle: TFontStyles; const aRelative: Boolean): string;
var
  s: string;
begin
  s := '';
  if aRelative then
  begin
    if (fsBold in aFont.Style) and not (fsBold in aNormalStyle) then s := s + '</B>';
    if (fsItalic in aFont.Style) and not (fsItalic in aNormalStyle) then s := s + '</I>';
    if (fsUnderline in aFont.Style) and not (fsUnderline in aNormalStyle) then s := s + '</U>';
    if (fsStrikeOut in aFont.Style) and not (fsStrikeOut in aNormalStyle) then s := s + '</S>';
    if not (fsBold in aFont.Style) and (fsBold in aNormalStyle) then s := s + '<B>';
    if not (fsItalic in aFont.Style) and (fsItalic in aNormalStyle) then s := s + '<I>';
    if not (fsUnderline in aFont.Style) and (fsUnderline in aNormalStyle) then s := s + '<U>';
    if not (fsStrikeOut in aFont.Style) and (fsStrikeOut in aNormalStyle) then s := s + '<S>';
  end
  else
  begin
    if fsBold in aFont.Style then s := s + '</B>';
    if fsItalic in aFont.Style then s := s + '</I>';
    if fsUnderline in aFont.Style then s := s + '</U>';
    if fsStrikeOut in aFont.Style then s := s + '</S>';
  end;
  Result := s + '</FONT>';
end;

{ TRVFontInfo }

constructor TRVFontInfo.Create(aCollection: TCollection);
begin
  inherited Create(aCollection);
  fFontName := 'Arial';
  fSize := 10;
  fColor := clWindowText;
  fStyle := [];
  fCharSet := DEFAULT_CHARSET;
end;

procedure TRVFontInfo.Assign(aSource: TPersistent);
begin
  if aSource is TRVFontInfo then
  begin
    fFontName := TRVFontInfo(aSource).fFontName;
    fSize := TRVFontInfo(aSource).fSize;
    fColor := TRVFontInfo(aSource).fColor;
    fStyle := TRVFontInfo(aSource).fStyle;
    fCharSet := TRVFontInfo(aSource).fCharSet;
  end
  else
    inherited Assign(aSource);
end;

{ TRVFontInfos}

constructor TRVFontInfos.Create;
begin
  inherited Create(TRVFontInfo);
end;

function TRVFontInfos.Add: TRVFontInfo;
begin
  Result := TRVFontInfo(inherited Add);
end;

procedure TRVFontInfos.AddFont(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aStyle: TFontStyles);
var
  lItem: TRVFontInfo;
begin
  lItem := Add;
  lItem.FontName := aName;
  lItem.Size := aSize;
  lItem.Color := aColor;
  lItem.Style := aStyle;
end;

procedure TRVFontInfos.AddFontEx(const aName: TFontName; const aSize: Integer; const aColor: TColor; const aStyle: TFontStyles; const aCharSet: TFontCharSet);
var
  lItem: TRVFontInfo;
begin
  lItem := Add;
  lItem.FontName := aName;
  lItem.Size := aSize;
  lItem.Color := aColor;
  lItem.Style := aStyle;
  lItem.CharSet := aCharSet;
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

constructor TRVStyle.Create(AOwner: TComponent);
var
  fi: TRVFontInfo;
  i: Integer;
begin
  inherited Create(AOwner);
  fFullRedraw := False;
  fCursor := crHandPoint;
  fColor := clWindow;
  fHoverColor := clNone;
  fSelColor := clHighlight;
  fSelTextColor := clHighlightText;
  fTextStyles := TRVFontInfos.Create;

  for i := 0 to LAST_DEFAULT_STYLE_NO do
  begin
    fi := fTextStyles.Add;
    case i of
      rvsHeading:
        begin
          fi.Style := [fsBold];
          fi.Color := clBlue;
        end;
      rvsSubheading:
        begin
          fi.Style := [fsBold];
          fi.Color := clNavy;
        end;
      rvsKeyword:
        begin
          fi.Style := [fsItalic];
          fi.Color := clMaroon;
        end;
      rvsJump1, rvsJump2:
        begin
          fi.Style := [fsUnderline];
          fi.Color := clGreen;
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

procedure TRVStyle.DeleteTextStyle(Index: Integer);
begin
  fTextStyles.Delete(Index);
end;

procedure TRVStyle.SaveINI(const aFileName, aSection: string);
var
  i: Integer;
  ini: TMemIniFile;
begin
  ini := TMemIniFile.Create(aFileName);
  try
    ini.EraseSection(aSection);
    ini.WriteInteger(aSection, 'Color', fColor);
    ini.WriteInteger(aSection, 'HoverColor', fHoverColor);
    ini.WriteInteger(aSection, 'SelColor', fSelColor);
    ini.WriteInteger(aSection, 'SelTextColor', fSelTextColor);
    ini.WriteInteger(aSection, 'JumpCursor', fCursor);
    ini.WriteInteger(aSection, 'FontsCount', fTextStyles.Count);
    for i := 0 to fTextStyles.Count - 1 do
    begin
      ini.WriteString(aSection, 'FontName' + IntToStr(i), fTextStyles[i].FontName);
      ini.WriteInteger(aSection, 'FontSize' + IntToStr(i), fTextStyles[i].Size);
      ini.WriteInteger(aSection, 'FontColor' + IntToStr(i), fTextStyles[i].Color);
      ini.WriteInteger(aSection, 'FontCharSet' + IntToStr(i), fTextStyles[i].CharSet);
      ini.WriteBool(aSection, 'FontBold' + IntToStr(i), fsBold in fTextStyles[i].Style);
      ini.WriteBool(aSection, 'FontUnderline' + IntToStr(i), fsUnderline in fTextStyles[i].Style);
      ini.WriteBool(aSection, 'FontStrikeOut' + IntToStr(i), fsStrikeOut in fTextStyles[i].Style);
      ini.WriteBool(aSection, 'FontItalic' + IntToStr(i), fsItalic in fTextStyles[i].Style);
    end;
    ini.UpdateFile;
  finally
    ini.Free;
  end;
end;

procedure TRVStyle.LoadINI(const aFileName, aSection: string);
var
  i, FontCounts: Integer;
  ini: TMemIniFile;
  St: TFontStyles;
begin
  ini := TMemIniFile.Create(aFileName);
  try
    fColor := ini.ReadInteger(aSection, 'Color', clWindow);
    fHoverColor := ini.ReadInteger(aSection, 'HoverColor', clNone);
    fSelColor := ini.ReadInteger(aSection, 'SelColor', clHighlight);
    fSelTextColor := ini.ReadInteger(aSection, 'SelTextColor', clHighlightText);
    fCursor := ini.ReadInteger(aSection, 'JumpCursor', crHandPoint);
    FontCounts := ini.ReadInteger(aSection, 'FontsCount', LAST_DEFAULT_STYLE_NO + 1);
    if FontCounts < LAST_DEFAULT_STYLE_NO + 1 then
      FontCounts := LAST_DEFAULT_STYLE_NO + 1;

    while fTextStyles.Count > FontCounts do
      DeleteTextStyle(fTextStyles.Count - 1);
    while fTextStyles.Count < FontCounts do
      AddTextStyle;

    for i := 0 to FontCounts - 1 do
    begin
      fTextStyles[i].FontName := ini.ReadString(aSection, 'FontName' + IntToStr(i), 'Arial');
      fTextStyles[i].Size := ini.ReadInteger(aSection, 'FontSize' + IntToStr(i), 10);
      fTextStyles[i].Color := ini.ReadInteger(aSection, 'FontColor' + IntToStr(i), clWindowText);
      fTextStyles[i].CharSet := ini.ReadInteger(aSection, 'FontCharSet' + IntToStr(i), DEFAULT_CHARSET);
      St := [];
      if ini.ReadBool(aSection, 'FontBold' + IntToStr(i), False) or
         (ini.ReadString(aSection, 'FontBold' + IntToStr(i), 'No') = 'Yes') then
        Include(St, fsBold);
      if ini.ReadBool(aSection, 'FontUnderline' + IntToStr(i), False) or
         (ini.ReadString(aSection, 'FontUnderline' + IntToStr(i), 'No') = 'Yes') then
        Include(St, fsUnderline);
      if ini.ReadBool(aSection, 'FontStrikeOut' + IntToStr(i), False) or
         (ini.ReadString(aSection, 'FontStrikeOut' + IntToStr(i), 'No') = 'Yes') then
        Include(St, fsStrikeOut);
      if ini.ReadBool(aSection, 'FontItalic' + IntToStr(i), False) or
         (ini.ReadString(aSection, 'FontItalic' + IntToStr(i), 'No') = 'Yes') then
        Include(St, fsItalic);
      fTextStyles[i].Style := St;
    end;
  finally
    ini.Free;
  end;
end;

{ TRVItem }

destructor TRVItem.Destroy;
begin
  if OwnsObj and Assigned(Obj) then
    Obj.Free;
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

constructor TRVTableCell.Create(AAlignment: TAlignment; AIsHeader: Boolean);
begin
  inherited Create;
  fSpans := TObjectList.Create(True);
  fAlignment := AAlignment;
  fIsHeader := AIsHeader;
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
  fBorderColor := $00D8D0C8;    // мягкая серая рамка (#C8D0D8)
  fHeaderBgColor := $00F3EFEA;  // светло-серый фон заголовка
  fEvenRowBgColor := clNone;
  fOddRowBgColor := $00FAF8F6;  // лёгкая зебра для чётных строк данных
  fCellPaddingH := 8;
  fCellPaddingV := 5;
end;

procedure TRVTableItem.ReduceColumnWidth(const aIndex, aValue: Integer);
begin
  Dec({var}fColWidths[aIndex], aValue);
end;

destructor TRVTableItem.Destroy;
begin
  fRows.Free;
  inherited Destroy;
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
  SetLength({var}fColWidths, aValue);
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

{ TRVVCLRenderTarget }

constructor TRVVCLRenderTarget.Create(const aCanvas: TCanvas);
var
  ScreenDC: HDC;
begin
  inherited Create;
  fCanvas := aCanvas;
  fPpiXDevice := GetDeviceCaps(fCanvas.Handle, LOGPIXELSX);
  fPpiYDevice := GetDeviceCaps(fCanvas.Handle, LOGPIXELSY);
  ScreenDC := GetDC(0);
  try
    fPpiXScreen := GetDeviceCaps(ScreenDC, LOGPIXELSX);
    fPpiYScreen := GetDeviceCaps(ScreenDC, LOGPIXELSY);
  finally
    ReleaseDC(0, ScreenDC);
  end;
  if fPpiXScreen = 0 then fPpiXScreen := 96;
  if fPpiYScreen = 0 then fPpiYScreen := 96;
  if fPpiXDevice = 0 then fPpiXDevice := fPpiXScreen;
  if fPpiYDevice = 0 then fPpiYDevice := fPpiYScreen;
end;

function TRVVCLRenderTarget.ScaleX(const aScreenPixels: Integer): Integer;
begin
  if fPpiXDevice = fPpiXScreen then
    Result := aScreenPixels
  else
    Result := MulDiv(aScreenPixels, fPpiXDevice, fPpiXScreen);
end;

function TRVVCLRenderTarget.ScaleY(const aScreenPixels: Integer): Integer;
begin
  if fPpiYDevice = fPpiYScreen then
    Result := aScreenPixels
  else
    Result := MulDiv(aScreenPixels, fPpiYDevice, fPpiYScreen);
end;

procedure TRVVCLRenderTarget.SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TColor);
begin
  fCanvas.Font.Name := aFontInfo.FontName;
  fCanvas.Font.Size := aFontInfo.Size;
  fCanvas.Font.Style := aFontInfo.Style;
  fCanvas.Font.CharSet := aFontInfo.CharSet;
  if aColorOverride <> clNone then
    fCanvas.Font.Color := aColorOverride
  else
    fCanvas.Font.Color := aFontInfo.Color;
end;

procedure TRVVCLRenderTarget.GetFontMetrics(var Ascent, Descent, ExternalLeading: Integer);
var
  tm: TTextMetric;
begin
  GetTextMetrics(fCanvas.Handle, tm);
  Ascent := tm.tmAscent;
  Descent := tm.tmDescent;
  ExternalLeading := tm.tmExternalLeading;
end;

procedure TRVVCLRenderTarget.MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer);
var
  sz: TSize;
begin
  aFitCount := 0;
  sz.cx := 0;
  sz.cy := 0;
  if aText <> '' then
    GetTextExtentExPoint(fCanvas.Handle, PChar(aText), Length(aText),
      aMaxWidth, @aFitCount, nil, sz);
  aTextWidth := sz.cx;
  aTextHeight := sz.cy;
end;

function TRVVCLRenderTarget.GetTextWidth(const aText: string): Integer;
begin
  if aText = '' then
    Result := 0
  else
    Result := fCanvas.TextWidth(aText);
end;

procedure TRVVCLRenderTarget.DrawText(const aX, aY: Integer; const Text: string; const aBgColor: TColor; const aTransparent: Boolean);
begin
  if Text = '' then
    Exit;

  if aTransparent then
    fCanvas.Brush.Style := bsClear
  else
  begin
    fCanvas.Brush.Style := bsSolid;
    fCanvas.Brush.Color := aBgColor;
  end;

  fCanvas.TextOut(aX, aY, Text);

  if not aTransparent then
    fCanvas.Brush.Style := bsClear;
end;

procedure TRVVCLRenderTarget.DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aGraphic: TGraphic);
begin
  if Assigned(aGraphic) then
    fCanvas.StretchDraw(Rect(aX, aY, aX + aWidth, aY + aHeight), aGraphic);
end;

procedure TRVVCLRenderTarget.DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TCustomImageList; const aImageIndex: Integer; const aSelected: Boolean; aSelColor: TColor);
var
  Bmp: TBitmap;
begin
  if not Assigned(aImageList) then
    Exit;

  if (aWidth = aImageList.Width) and (aHeight = aImageList.Height) then
  begin
    if aSelected then
    begin
      aImageList.BlendColor := aSelColor;
      aImageList.DrawingStyle := dsSelected;
    end;

    try
      aImageList.Draw(fCanvas, aX, aY, aImageIndex);
    finally
      if aSelected then
        aImageList.DrawingStyle := dsNormal;
    end;
  end
  else
  begin
    // Масштабирование для устройств с высоким DPI (например, принтера)
    Bmp := TBitmap.Create;
    try
      Bmp.Width := aImageList.Width;
      Bmp.Height := aImageList.Height;
      Bmp.Canvas.Brush.Color := fCanvas.Brush.Color;
      Bmp.Canvas.FillRect(Rect(0, 0, Bmp.Width, Bmp.Height));
      aImageList.Draw(Bmp.Canvas, 0, 0, aImageIndex);
      fCanvas.StretchDraw(Rect(aX, aY, aX + aWidth, aY + aHeight), Bmp);
    finally
      Bmp.Free;
    end;
  end;
end;

procedure TRVVCLRenderTarget.DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TColor);
begin
  fCanvas.Pen.Color := aColor;
  fCanvas.MoveTo(aX1, aY1);
  fCanvas.LineTo(aX2, aY2);
end;

procedure TRVVCLRenderTarget.FillRect(const aRect: TRect; const aColor: TColor);
begin
  fCanvas.Brush.Style := bsSolid;
  fCanvas.Brush.Color := aColor;
  fCanvas.FillRect(aRect);
  fCanvas.Brush.Style := bsClear;
end;

{ TRVLayoutEngine }

constructor TRVLayoutEngine.Create(const aOwnsItems: Boolean);
begin
  inherited Create;

  fItems := TObjectList.Create(aOwnsItems);
  fDrawItems := TObjectList.Create(True{aOwnsObjects});
  fCheckPoints := TObjectList.Create(True{aOwnsObjects});
  fJumps := TObjectList.Create(True{aOwnsObjects});
  fDisplayOptions := [rvdoImages, rvdoComponents, rvdoBullets];
  fLeftMargin := 5;
  fRightMargin := 5;
  fClonedItems := TObjectList.Create(True{aOwnsObjects});
end;

destructor TRVLayoutEngine.Destroy;
begin
  fJumps.Free;
  fCheckPoints.Free;
  fDrawItems.Free;
  fItems.Free;
  fClonedItems.Free;
  inherited Destroy;
end;

function TRVLayoutEngine.AddCheckPoint(const aCheckPoint: TRVCheckPointInfo): Integer;
begin
  Result := fCheckPoints.Add(aCheckPoint);
end;

procedure TRVLayoutEngine.ShareItemsFrom(Source: TRVLayoutEngine);
var
  i: Integer;
  SrcItem, CopyItem: TRVItem;
  CopyTable: TRVTableItem;
begin
  ClearTemporal;
  fClonedItems.Clear;
  if fItems.OwnsObjects then
  begin
    fItems.Free;
    fItems := TObjectList.Create(False);
  end
  else
    fItems.Clear;

  if Assigned(Source) then
  begin
    for i := 0 to Source.fItems.Count - 1 do
    begin
      SrcItem := Source.Items[i];
      if SrcItem.StyleNo = rvsTable then
      begin
        CopyTable := TRVTableItem.Create;
        CopyTable.Assign(SrcItem.Obj);
        CopyItem := TRVItem.Create;
        CopyItem.StyleNo := rvsTable;
        CopyItem.Obj := CopyTable;
        CopyItem.OwnsObj := True;
        fItems.Add(CopyItem);
        fClonedItems.Add(CopyItem);
      end
      else
        fItems.Add(SrcItem);
    end;
    fStyle := Source.fStyle;
    fLeftMargin := Source.fLeftMargin;
    fRightMargin := Source.fRightMargin;
    fDisplayOptions := Source.fDisplayOptions;
  end;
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
  fClonedItems.Clear;
  ClearTemporal;
  fTextHeight := 0;
end;

procedure TRVLayoutEngine.AdjustJumpsCoords;
var
  i: Integer;
  Jmp: TRVJumpInfo;
  Dli: TRVDrawItem;
begin
  for i := 0 to fJumps.Count - 1 do
  begin
    Jmp := Jumps[i];
    Dli := DrawItems[Jmp.DrawItemNo];
    Jmp.Bounds := Rect(Dli.Left, Dli.Top, Dli.Left + Dli.Width, Dli.Top + Dli.Height);
  end;
end;

procedure TRVLayoutEngine.FormatItem(Target: TRVRenderTarget;
  ItemNo, ScaledLeftMargin: Integer; var X, Baseline, PrevDesc, PrevAbove: Integer);
var
  lItem: TRVItem;
  lDrawItem: TRVDrawItem;
  lCheckPoint: TRVCheckPointInfo;
  lJump: TRVJumpInfo;
  CtrlW, CtrlH, Y, Y5, j: Integer;
  Remaining, Chunk: string;
  CurOffs, FitCount, ChunkW, ChunkH, SpacePos: Integer;
  Ascent, Descent, ExtLeading: Integer;
  NewLine, IsJump: Boolean;
begin
  lItem := Items[ItemNo];
  case lItem.StyleNo of
    rvsComponent:
      begin
        CtrlW := Target.ScaleX(TControl(lItem.Obj).Width);
        CtrlH := Target.ScaleY(TControl(lItem.Obj).Height);
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.ItemNo := ItemNo;
        lDrawItem.Top := Baseline + PrevDesc + 1;
        lDrawItem.Width := CtrlW;
        lDrawItem.Height := CtrlH + 1;
        lDrawItem.FromNewLine := True;
        if lItem.Center then
        begin
          lDrawItem.Left := (fTextWidth - CtrlW) div 2;
          if lDrawItem.Left < 0 then lDrawItem.Left := 0;
          lDrawItem.Left := lDrawItem.Left + ScaledLeftMargin;
        end
        else
          lDrawItem.Left := ScaledLeftMargin;
        fDrawItems.Add(lDrawItem);
        Inc(Baseline, PrevDesc + CtrlH + 1);
        PrevDesc := 1;
        PrevAbove := CtrlH + 1;
      end;

    rvsHotSpot, rvsBullet:
      begin
        CtrlW := Target.ScaleX(TCustomImageList(lItem.Obj).Width);
        CtrlH := Target.ScaleY(TCustomImageList(lItem.Obj).Height);
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.Width := CtrlW + 1;
        lDrawItem.Height := CtrlH + 1;
        if (not lItem.SameAsPrev) or (X + CtrlW + 2 > fTextWidth) then
        begin
          X := 0;
          Y := Baseline + PrevDesc;
          Inc(Baseline, PrevDesc + CtrlH + 1);
          PrevDesc := 1;
          PrevAbove := CtrlH + 1;
        end
        else
        begin
          if PrevAbove < CtrlH + 1 then
          begin
            j := fDrawItems.Count - 1;
            if j >= 0 then
              repeat
                DrawItems[j].Top := DrawItems[j].Top + (CtrlH + 1 - PrevAbove);
                Dec(j);
              until (j < 0) or DrawItems[j + 1].FromNewLine;
            Inc(Baseline, CtrlH + 1 - PrevAbove);
            PrevAbove := CtrlH + 1;
          end;
          Y := Baseline - (CtrlH + 1);
        end;

        if lItem.StyleNo = rvsHotSpot then
        begin
          lJump := TRVJumpInfo.Create;
          lJump.Bounds := Bounds(X + 1 + ScaledLeftMargin, Y + 1, CtrlW, CtrlH);
          lJump.Id := fJumpCount;
          lJump.DrawItemNo := fDrawItems.Count;
          fJumps.Add(lJump);
          Inc(fJumpCount);
        end;

        lDrawItem.Left := X + 1 + ScaledLeftMargin;
        Inc(X, CtrlW + 2);
        lDrawItem.Top := Y + 1;
        lDrawItem.ItemNo := ItemNo;
        lDrawItem.FromNewLine := not lItem.SameAsPrev;
        fDrawItems.Add(lDrawItem);
      end;

    rvsPicture:
      begin
        CtrlW := Target.ScaleX(TGraphic(lItem.Obj).Width);
        CtrlH := Target.ScaleY(TGraphic(lItem.Obj).Height);
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.Width := CtrlW;
        lDrawItem.Height := CtrlH + 1;
        lDrawItem.FromNewLine := True;
        if lItem.Center then
        begin
          lDrawItem.Left := (fTextWidth - CtrlW) div 2;
          if lDrawItem.Left < 0 then lDrawItem.Left := 0;
          lDrawItem.Left := lDrawItem.Left + ScaledLeftMargin;;
        end
        else
          lDrawItem.Left := ScaledLeftMargin;
        lDrawItem.Top := Baseline + PrevDesc + 1;
        lDrawItem.ItemNo := ItemNo;
        fDrawItems.Add(lDrawItem);
        Inc(Baseline, PrevDesc + CtrlH + 1);
        PrevDesc := 1;
        PrevAbove := CtrlH + 1;
      end;

    rvsCheckPoint:
      begin
        lCheckPoint := TRVCheckPointInfo.Create;
        lCheckPoint.Y := Baseline + PrevDesc;
        lCheckPoint.ItemNo := ItemNo;
        lCheckPoint.Name := lItem.Text;
        fCheckPoints.Add(lCheckPoint);
      end;

    rvsBreak:
      begin
        Y5 := Target.ScaleY(5);
        lDrawItem := TRVDrawItem.Create;
        lDrawItem.Left := ScaledLeftMargin;
        lDrawItem.Top := Baseline + PrevDesc;
        lDrawItem.ItemNo := ItemNo;
        lDrawItem.Width := fTextWidth;
        lDrawItem.Height := Y5 + Y5 + 1;
        lDrawItem.FromNewLine := True;
        fDrawItems.Add(lDrawItem);
        Inc(Baseline, PrevDesc + Y5 + Y5 + 1);
        PrevDesc := Y5;
        PrevAbove := Y5;
      end;

  rvsTable:
    begin
      FormatTable(Target, TRVTableItem(lItem.Obj));
      Y5 := Target.ScaleY(4);
      lDrawItem := TRVDrawItem.Create;
      lDrawItem.Left := ScaledLeftMargin;
      lDrawItem.Top := Baseline + PrevDesc + Y5;
      lDrawItem.ItemNo := ItemNo;
      lDrawItem.Width := TRVTableItem(lItem.Obj).TotalWidth;
      lDrawItem.Height := TRVTableItem(lItem.Obj).TotalHeight + Y5 * 2;
      lDrawItem.FromNewLine := True;
      fDrawItems.Add(lDrawItem);
      Inc(Baseline, PrevDesc + lDrawItem.Height);
      PrevDesc := Y5;
      PrevAbove := lDrawItem.Height;
    end;

  else
    begin
      if (lItem.StyleNo < 0) or (lItem.StyleNo >= fStyle.TextStyles.Count) then
        Exit;

      Target.SetFont(fStyle.TextStyles[lItem.StyleNo]);
      Target.GetFontMetrics(Ascent, Descent, ExtLeading);

      Remaining := lItem.Text;
      CurOffs := 1;
      NewLine := not lItem.SameAsPrev;
      IsJump := (lItem.StyleNo = rvsJump1) or (lItem.StyleNo = rvsJump2);

      while Remaining <> '' do
      begin
        if NewLine then
          X := 0;

        Target.MeasureText(Remaining, fTextWidth - X, FitCount, ChunkW, ChunkH);
        if FitCount = 0 then
          FitCount := 1;

        Chunk := Copy(Remaining, 1, FitCount);
        if FitCount < Length(Remaining) then
        begin
          // Ищем последний пробел для переноса по словам
          SpacePos := FitCount;
          while (SpacePos > 0) and (Chunk[SpacePos] <> ' ') do
            Dec(SpacePos);

          if SpacePos > 0 then
          begin
            FitCount := SpacePos - 1;
            Chunk := Copy(Remaining, 1, FitCount);
            Target.MeasureText(Chunk, fTextWidth - X, SpacePos, ChunkW, ChunkH);
            Inc(FitCount); // пропускаем сам пробел при сдвиге
          end
          else if not NewLine then
          begin
            X := 0;
            NewLine := True;
            Continue;
          end;
        end;

        lDrawItem := TRVDrawItem.Create;
        lDrawItem.ItemNo := ItemNo;
        lDrawItem.Offs := CurOffs;
        lDrawItem.Len := Length(Chunk);

        if not NewLine then
        begin
          if PrevAbove < ExtLeading + Ascent then
          begin
            j := fDrawItems.Count - 1;
            if j >= 0 then
              repeat
                DrawItems[j].Top := DrawItems[j].Top + (ExtLeading + Ascent - PrevAbove);
                Dec(j);
              until (j < 0) or DrawItems[j + 1].FromNewLine;
            Inc(Baseline, ExtLeading + Ascent - PrevAbove);
            PrevAbove := ExtLeading + Ascent;
          end;
          Y := Baseline - Ascent;
          lDrawItem.FromNewLine := False;
        end
        else
        begin
          lDrawItem.FromNewLine := True;
          if lItem.Center then
            X := (fTextWidth - ChunkW) div 2
          else
            X := 0;
          Y := Baseline + PrevDesc + ExtLeading;
          Inc(Baseline, PrevDesc + ExtLeading + Ascent);
          PrevAbove := ExtLeading + Ascent;
        end;

        lDrawItem.Left := X + ScaledLeftMargin;
        lDrawItem.Top := Y;
        lDrawItem.Width := ChunkW;
        lDrawItem.Height := ChunkH;
        fDrawItems.Add(lDrawItem);

        if IsJump then
        begin
          lJump := TRVJumpInfo.Create;
          lJump.Bounds := Bounds(lDrawItem.Left, lDrawItem.Top, lDrawItem.Width, lDrawItem.Height);
          lJump.Id := fJumpCount;
          lJump.DrawItemNo := fDrawItems.Count - 1;
          lItem.ImgNo := fJumpCount;
          fJumps.Add(lJump);
        end;

        Delete(Remaining, 1, FitCount);
        Inc(CurOffs, FitCount);
        if NewLine or (PrevDesc < Descent) then
          PrevDesc := Descent;
        Inc(X, ChunkW);
        NewLine := True;
      end;

      if IsJump then
        Inc(fJumpCount);
    end;
  end;
end;

procedure TRVLayoutEngine.Format(aTarget: TRVRenderTarget; aAreaWidth, aStartItem: Integer; var aBaseline: Integer);
var
  i, X, PrevDesc, PrevAbove, ScaledLM, StyleNo: Integer;
begin
  if not Assigned(fStyle) then
    Exit;

  fTextWidth := aAreaWidth;
  if aStartItem = 0 then
  begin
    ClearTemporal;
    aBaseline := 0;
  end;

  X := 0;
  PrevDesc := 0;
  PrevAbove := 0;
  ScaledLM := aTarget.ScaleX(fLeftMargin);
  for i := aStartItem to fItems.Count - 1 do
  begin
    StyleNo := Items[i].StyleNo;
    if ((StyleNo = rvsPicture) and not (rvdoImages in fDisplayOptions)) or
      ((StyleNo = rvsComponent) and not (rvdoComponents in fDisplayOptions)) or
      (((StyleNo = rvsBullet) or (StyleNo = rvsHotSpot)) and not (rvdoBullets in fDisplayOptions))
    then
      Continue;

    FormatItem(aTarget, i, ScaledLM, X, aBaseline, PrevDesc, PrevAbove);
  end;

  fTextHeight := aBaseline + PrevDesc + 1;
  AdjustJumpsCoords;
end;

procedure TRVLayoutEngine.FormatTable(Target: TRVRenderTarget; Table: TRVTableItem);
var
  Cols, Rows, r, c, s, PadH, PadV, SumW, MinColW, Excess, Reduce, LineH, LinesCount: Integer;
  Cell: TRVTableCell;
  Span: TRVCellSpan;
  Asc, Desc, ExtL, LineW, MaxLineW: Integer;
  Plain, Rem, Chunk: string;
  FitCnt, CW, CH, SpPos: Integer;
begin
  Cols := Table.ColCount;
  Rows := Table.RowCount;
  Table.SetColumnCount(Cols);
  Table.SetTotalWidth(0);
  Table.SetTotalHeight(0);
  if (Cols = 0) or (Rows = 0) then
    Exit;

  PadH := Target.ScaleX(Table.CellPaddingH);
  PadV := Target.ScaleY(Table.CellPaddingV);
  MinColW := Target.ScaleX(32);

  // 1. Измеряем максимальную ширину контента в каждом столбце
  for c := 0 to Cols - 1 do
    Table.ColumnWidth[c] := MinColW;

  for r := 0 to Rows - 1 do
    for c := 0 to Table[r].CellCount - 1 do
    begin
      Cell := Table[r][c];
      LineW := 0;
      for s := 0 to Cell.SpanCount - 1 do
      begin
        Span := Cell.Spans[s];
        if (Span.StyleNo >= 0) and (Span.StyleNo < fStyle.TextStyles.Count) then
          Target.SetFont(fStyle.TextStyles[Span.StyleNo])
        else
          Target.SetFont(fStyle.TextStyles[rvsNormal]);
        Inc(LineW, Target.GetTextWidth(Span.Text));
      end;
      if LineW + PadH * 2 > Table.ColumnWidth[c] then
        Table.ColumnWidth[c] := LineW + PadH * 2;
    end;

  // 2. Если таблица шире рабочей области — пропорционально ужимаем широкие столбцы
  SumW := 0;
  for c := 0 to Cols - 1 do
    Inc(SumW, Table.ColumnWidth[c]);

  if (fTextWidth > 0) and (SumW > fTextWidth) then
  begin
    Excess := SumW - fTextWidth;
    for c := 0 to Cols - 1 do
      if Table.ColumnWidth[c] > MinColW then
      begin
        Reduce := MulDiv(Excess, Table.ColumnWidth[c], SumW);
        if Table.ColumnWidth[c] - Reduce < MinColW then
          Reduce := Table.ColumnWidth[c] - MinColW;
        Table.ReduceColumnWidth(c, Reduce);
      end;

    // Добираем остаток от целочисленного деления или упёршихся в MinColW столбцов
    SumW := 0;
    for c := 0 to Cols - 1 do
      Inc(SumW, Table.ColumnWidth[c]);

    if SumW > fTextWidth then
    begin
      Excess := SumW - fTextWidth;
      for c := 0 to Cols - 1 do
        if (Excess > 0) and (Table.ColumnWidth[c] > MinColW) then
        begin
          Reduce := Table.ColumnWidth[c] - MinColW;
          if Reduce > Excess then
            Reduce := Excess;
          Table.ReduceColumnWidth(c, Reduce);
          Dec(Excess, Reduce);
        end;
    end;
  end;

  Table.SetTotalWidth(0);
  for c := 0 to Cols - 1 do
    Table.IncTotalWidth(Table.ColumnWidth[c]);

  // 3. Вычисляем высоту каждой строки с учётом переноса текста
  Target.SetFont(fStyle.TextStyles[rvsNormal]);
  Target.GetFontMetrics(Asc, Desc, ExtL);
  LineH := Asc + Desc + ExtL;
  if LineH <= 0 then LineH := 16;

  Table.SetTotalHeight(0);
  for r := 0 to Rows - 1 do
  begin
    LinesCount := 1;
    for c := 0 to Table[r].CellCount - 1 do
    begin
      Cell := Table[r][c];
      MaxLineW := Table.ColumnWidth[c] - PadH * 2;
      if MaxLineW < 10 then MaxLineW := 10;
      Plain := Cell.GetPlainText;
      if Plain <> '' then
      begin
        if Cell.SpanCount > 0 then
          Target.SetFont(fStyle.TextStyles[Cell.Spans[0].StyleNo])
        else
          Target.SetFont(fStyle.TextStyles[rvsNormal]);

        Rem := Plain;
        s := 0;
        while Rem <> '' do
        begin
          Target.MeasureText(Rem, MaxLineW, FitCnt, CW, CH);
          if FitCnt = 0 then FitCnt := 1;
          if FitCnt < Length(Rem) then
          begin
            Chunk := Copy(Rem, 1, FitCnt);
            SpPos := FitCnt;
            while (SpPos > 0) and (Chunk[SpPos] <> ' ') do
              Dec(SpPos);
            if SpPos > 0 then
              FitCnt := SpPos;
          end;
          Delete(Rem, 1, FitCnt);
          Inc(s);
        end;
        if s > LinesCount then
          LinesCount := s;
      end;
    end;
    Table[r].Height := LinesCount * LineH + PadV * 2;
    Table.IncTotalHeight(Table[r].Height);
  end;
end;

procedure TRVLayoutEngine.RenderTable(Target: TRVRenderTarget; X, Y: Integer; Table: TRVTableItem; Selected: Boolean = False);
var
  Cols, Rows, r, c, s, CurX, CurY, CellW, CellH, PadH, PadV: Integer;
  Cell: TRVTableCell;
  Span: TRVCellSpan;
  BgColor: TColor;
  CellRect: TRect;
  TextW, DrawX, DrawY, LineH, Asc, Desc, ExtL, MaxW, FitCnt, CW, CH, SpPos: Integer;
  Rem, Chunk: string;
begin
  Cols := Table.ColCount;
  Rows := Table.RowCount;
  if (Cols = 0) or (Rows = 0) then
    Exit;

  PadH := Target.ScaleX(Table.CellPaddingH);
  PadV := Target.ScaleY(Table.CellPaddingV);

  if Selected then
    Target.SetFont(fStyle.TextStyles[rvsNormal], fStyle.fSelTextColor)
  else
    Target.SetFont(fStyle.TextStyles[rvsNormal]);

  Target.GetFontMetrics(Asc, Desc, ExtL);
  LineH := Asc + Desc + ExtL;

  CurY := Y;
  for r := 0 to Rows - 1 do
  begin
    CellH := Table[r].Height;
    CurX := X;
    for c := 0 to Cols - 1 do
    begin
      CellW := Table.ColumnWidth[c];
      CellRect := Rect(CurX, CurY, CurX + CellW, CurY + CellH);

      if c < Table[r].CellCount then
        Cell := Table[r][c]
      else
        Cell := nil;

      // Фон ячейки
      BgColor := clNone;
      if Selected then
        BgColor := fStyle.fSelColor
      else if Assigned(Cell) and Cell.IsHeader then
        BgColor := Table.HeaderBgColor
      else if (r mod 2 = 0) and (Table.OddRowBgColor <> clNone) then
        BgColor := Table.OddRowBgColor
      else if (r mod 2 = 1) and (Table.EvenRowBgColor <> clNone) then
        BgColor := Table.EvenRowBgColor;

      if BgColor <> clNone then
        Target.FillRect(CellRect, BgColor);

      // Границы ячейки
      Target.DrawLine(CellRect.Left, CellRect.Top, CellRect.Right, CellRect.Top, Table.BorderColor);
      Target.DrawLine(CellRect.Left, CellRect.Top, CellRect.Left, CellRect.Bottom, Table.BorderColor);
      if c = Cols - 1 then
        Target.DrawLine(CellRect.Right, CellRect.Top, CellRect.Right, CellRect.Bottom, Table.BorderColor);
      if r = Rows - 1 then
        Target.DrawLine(CellRect.Left, CellRect.Bottom, CellRect.Right, CellRect.Bottom, Table.BorderColor);

      // Текст ячейки
      if Assigned(Cell) and (Cell.SpanCount > 0) then
      begin
        MaxW := CellW - PadH * 2;
        if MaxW < 10 then MaxW := 10;

        // Считаем общую ширину спанов, если помещается в 1 строку
        TextW := 0;
        for s := 0 to Cell.SpanCount - 1 do
        begin
          Span := Cell.Spans[s];
          if Selected then
            Target.SetFont(fStyle.TextStyles[Span.StyleNo], fStyle.fSelTextColor)
          else
            Target.SetFont(fStyle.TextStyles[Span.StyleNo]);

          Inc(TextW, Target.GetTextWidth(Span.Text));
        end;

        if TextW <= MaxW then
        begin
          case Cell.Alignment of
            taCenter: DrawX := CurX + (CellW - TextW) div 2;
            taRightJustify: DrawX := CurX + CellW - PadH - TextW;
          else
            DrawX := CurX + PadH;
          end;
          DrawY := CurY + PadV;
          for s := 0 to Cell.SpanCount - 1 do
          begin
            Span := Cell.Spans[s];
            if Selected then
              Target.SetFont(fStyle.TextStyles[Span.StyleNo], fStyle.fSelTextColor)
            else
              Target.SetFont(fStyle.TextStyles[Span.StyleNo]);

            Target.DrawText(DrawX, DrawY, Span.Text, clNone, True);
            Inc(DrawX, Target.GetTextWidth(Span.Text));
          end;
        end
        else
        begin
          // Многострочный вывод при узком столбце
          Rem := Cell.GetPlainText;
          if Selected then
            Target.SetFont(fStyle.TextStyles[Cell.Spans[0].StyleNo], fStyle.fSelTextColor)
          else
            Target.SetFont(fStyle.TextStyles[Cell.Spans[0].StyleNo]);

          DrawY := CurY + PadV;
          while Rem <> '' do
          begin
            Target.MeasureText(Rem, MaxW, FitCnt, CW, CH);
            if FitCnt = 0 then FitCnt := 1;
            Chunk := Copy(Rem, 1, FitCnt);
            if FitCnt < Length(Rem) then
            begin
              SpPos := FitCnt;
              while (SpPos > 0) and (Chunk[SpPos] <> ' ') do
                Dec(SpPos);
              if SpPos > 0 then
              begin
                FitCnt := SpPos;
                Chunk := TrimRight(Copy(Rem, 1, FitCnt));
                CW := Target.GetTextWidth(Chunk);
              end;
            end;
            case Cell.Alignment of
              taCenter: DrawX := CurX + (CellW - CW) div 2;
              taRightJustify: DrawX := CurX + CellW - PadH - CW;
            else
              DrawX := CurX + PadH;
            end;
            Target.DrawText(DrawX, DrawY, Chunk, clNone, True);
            Delete(Rem, 1, FitCnt);
            Inc(DrawY, LineH);
          end;
        end;
      end;

      Inc(CurX, CellW);
    end;
    Inc(CurY, CellH);
  end;
end;

procedure TRVLayoutEngine.Paginate(const aPageHeight: Integer; const aPages: TObjectList);
var
  lPage: TRVPageInfo;
  i, j, lNextNewLine, lStartY: Integer;
  aDrawItem1, aDrawItem2, aDrawItem3: TRVDrawItem;
begin
  aPages.Clear;

  if fDrawItems.Count = 0 then
    Exit;

  lPage := TRVPageInfo.Create;
  lPage.StartY := 0;
  lPage.StartDrawItem := 0;
  aPages.Add(lPage);
  lStartY := 0;
  i := 0;
  while i < fDrawItems.Count do
  begin
    aDrawItem1 := DrawItems[i];
    if aDrawItem1.Top + aDrawItem1.Height > lStartY + aPageHeight then
    begin
      lNextNewLine := i;

      for j := i downto 0 do
      begin
        aDrawItem2 := DrawItems[j];
        if (j <> i) and (aDrawItem2.Top + aDrawItem2.Height <= aDrawItem1.Top) then
          Break;

        lNextNewLine := j;
      end;

      if lNextNewLine = TRVPageInfo(aPages[aPages.Count - 1]).StartDrawItem then
        Inc(lNextNewLine);

      if lNextNewLine < fDrawItems.Count then
      begin
        aDrawItem2 := DrawItems[lNextNewLine];
        lStartY := aDrawItem2.Top;

        for j := lNextNewLine + 1 to fDrawItems.Count - 1 do
        begin
          aDrawItem3 := DrawItems[j];

          if aDrawItem3.Top >= aDrawItem2.Top + aDrawItem2.Height then
            Break;

          if aDrawItem3.Top < lStartY then
            lStartY := aDrawItem3.Top;
        end;

        TRVPageInfo(aPages[aPages.Count - 1]).EndDrawItem := lNextNewLine - 1;

        lPage := TRVPageInfo.Create;
        lPage.StartDrawItem := lNextNewLine;
        lPage.StartY := lStartY;
        aPages.Add(lPage);
      end;

      i := lNextNewLine;
    end // if Dli.Top + Dli.Height > StartY + PageHeight then
    else
      Inc({var}i);
  end; // while i < FDrawItems.Count do

  TRVPageInfo(aPages[aPages.Count - 1]).EndDrawItem := fDrawItems.Count - 1;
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
        Dec({var}Result);

      Exit;
    end;

  Result := fDrawItems.Count - 1;
end;

procedure TRVLayoutEngine.Render(aTarget: TRVRenderTarget; const aClipRect: TRect; aOffsetX, aOffsetY: Integer; const aState: TRVRenderState);
var
  lItem: TRVItem;
  lTextColor: TColor;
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
      lHoverNow := (lStyleNo in [rvsJump1, rvsJump2]) and aState.DrawHover and
      (aState.HoverJumpID <> -1) and (lItem.ImgNo = aState.HoverJumpID);

      if lHoverNow then
        lTextColor := fStyle.HoverColor
      else
        lTextColor := fStyle.TextStyles[lStyleNo].Color;

      if (aState.SelStartDrawItem = -1) or (aState.SelStartDrawItem > i) or (aState.SelEndDrawItem < i) then
      begin
        aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor);
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, lFullStr, clNone, True);
      end
      else if ((aState.SelStartDrawItem < i) and (aState.SelEndDrawItem > i)) or
        ((aState.SelStartDrawItem = i) and (aState.SelEndDrawItem <> i) and (aState.SelStartOffs <= 1)) or
        ((aState.SelStartDrawItem <> i) and (aState.SelEndDrawItem = i) and (aState.SelEndOffs > Length(lFullStr)))
      then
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
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, s1, clNone, True);

        if lHoverNow then
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor)
        else
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], fStyle.SelTextColor);

        if (i <> aState.SelEndDrawItem) or (aState.SelEndOffs > Length(lFullStr)) then
        begin
          s2 := Copy(lFullStr, aState.SelStartOffs, Length(lFullStr));
          aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1), lDrawItem.Top - aOffsetY,
          s2, fStyle.SelColor, False);
        end
        else
        begin
          s2 := Copy(lFullStr, aState.SelStartOffs, aState.SelEndOffs - aState.SelStartOffs);
          aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1), lDrawItem.Top - aOffsetY, s2, fStyle.SelColor, False);
          s3 := Copy(lFullStr, aState.SelEndOffs, Length(lFullStr));
          aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor);
          aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1 + s2), lDrawItem.Top - aOffsetY, s3, clNone, True);
        end;
      end // else if State.SelStartDrawItem = i then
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
        aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1), lDrawItem.Top - aOffsetY, s2, clNone, True);
      end;
    end // if StyleNo >= 0 then
    else
      case lStyleNo of
        rvsPicture:
          aTarget.DrawGraphic(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, lDrawItem.Width, lDrawItem.Height - 1, TGraphic(lItem.Obj));
        rvsHotSpot, rvsBullet:
          begin
            lIsSelected := (aState.SelStartDrawItem <> -1) and
             (aState.SelStartDrawItem <= i) and (aState.SelEndDrawItem >= i) and
              not ((aState.SelEndDrawItem = i) and (aState.SelEndOffs = 0)) and
              not ((aState.SelStartDrawItem = i) and (aState.SelStartOffs = 2));

            aTarget.DrawImageList(
              lDrawItem.Left - aOffsetX,
              lDrawItem.Top - aOffsetY,
              lDrawItem.Width - 1, lDrawItem.Height - 1,
              TCustomImageList(lItem.Obj),
              lItem.ImgNo,
              lIsSelected,
              fStyle.SelColor);
          end;
        rvsBreak:
          begin
            lLineEndX := lDrawItem.Left + lDrawItem.Width - aTarget.ScaleX(5) - aOffsetX;
            aTarget.DrawLine(
              lDrawItem.Left + aTarget.ScaleX(5) - aOffsetX,
              lDrawItem.Top + aTarget.ScaleY(5) - aOffsetY,
              lLineEndX,
              lDrawItem.Top + aTarget.ScaleY(5) - aOffsetY,
              fStyle.TextStyles[0].Color);
          end;
      rvsTable:
        begin
           lIsSelected := (aState.SelStartDrawItem <> -1) and
             (aState.SelStartDrawItem <= i) and (aState.SelEndDrawItem >= i) and
             not ((aState.SelEndDrawItem = i) and (aState.SelEndOffs = 0)) and
             not ((aState.SelStartDrawItem = i) and (aState.SelStartOffs = 2));

           RenderTable(aTarget, lDrawItem.Left - aOffsetX, lDrawItem.Top + aTarget.ScaleY(4) - aOffsetY,
             TRVTableItem(lItem.Obj), lIsSelected);
        end;

      end; // case StyleNo of
  end; // for i := GetFirstVisibleDrawItem(ClipRect.Top + OffsetY) to FDrawItems.Count - 1 do
end;

{ TRVScroller }

constructor TRVScroller.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TabStop := True;
  fTracking := True;
  fFullRedraw := False;
  fVScrollVisible := True;
  fSmallStep := 10;
end;

procedure TRVScroller.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := Params.Style or WS_CLIPCHILDREN or WS_HSCROLL or WS_VSCROLL;
end;

procedure TRVScroller.CreateWnd;
begin
  inherited CreateWnd;
  fSmallStep := 10;
  fVPos := 0;
  fHPos := 0;
  UpdateScrollBars(ClientWidth, ClientHeight div fSmallStep);
end;

procedure TRVScroller.UpdateScrollBars(XS, YS: Integer);
var
  ScrollInfo: TScrollInfo;
begin
  fXSize := XS;
  fYSize := YS;
  if not HandleAllocated then
    Exit;

  FillChar(ScrollInfo, SizeOf(ScrollInfo), 0);
  ScrollInfo.cbSize := SizeOf(ScrollInfo);
  ScrollInfo.fMask := SIF_ALL;
  ScrollInfo.nMin := 0;
  ScrollInfo.nPage := ClientHeight div fSmallStep;
  ScrollInfo.nMax := fYSize;
  ScrollInfo.nPos := fVPos;
  SetScrollInfo(Handle, SB_VERT, ScrollInfo, True);
  if not fVScrollVisible then
    ShowScrollBar(Handle, SB_VERT, False);

  FillChar(ScrollInfo, SizeOf(ScrollInfo), 0);
  ScrollInfo.cbSize := SizeOf(ScrollInfo);
  ScrollInfo.fMask := SIF_ALL;
  ScrollInfo.nMin := 0;
  ScrollInfo.nMax := fXSize - 1;
  ScrollInfo.nPage := ClientWidth;
  ScrollInfo.nPos := fHPos;
  SetScrollInfo(Handle, SB_HORZ, ScrollInfo, True);
end;

procedure TRVScroller.ScrollChildren(const dx, dy: Integer);
var
  i: Integer;
begin
  if (dx = 0) and (dy = 0) then
    Exit;

  for i := 0 to ControlCount - 1 do
  begin
    if dy <> 0 then
      Controls[i].Top := Controls[i].Top + dy;
    if dx <> 0 then
      Controls[i].Left := Controls[i].Left + dx;
  end;
end;

procedure TRVScroller.WMHScroll(var aMessage: TWMHScroll);
var
  ScrollInfo: TScrollInfo;
begin
  case aMessage.ScrollCode of
    SB_LINEUP: SetHPos(fHPos - fSmallStep);
    SB_LINEDOWN: SetHPos(fHPos + fSmallStep);
    SB_PAGEUP: SetHPos(fHPos - 10 * fSmallStep);
    SB_PAGEDOWN: SetHPos(fHPos + 10 * fSmallStep);
    SB_THUMBPOSITION, SB_THUMBTRACK:
      if (aMessage.ScrollCode = SB_THUMBPOSITION) or fTracking then
      begin
        FillChar(ScrollInfo, SizeOf(ScrollInfo), 0);
        ScrollInfo.cbSize := SizeOf(ScrollInfo);
        ScrollInfo.fMask := SIF_TRACKPOS;
        GetScrollInfo(Handle, SB_HORZ, ScrollInfo);
        SetHPos(ScrollInfo.nTrackPos);
      end;
    SB_TOP: SetHPos(0);
    SB_BOTTOM: SetHPos(fXSize);
  end;
end;

procedure TRVScroller.WMVScroll(var aMessage: TWMVScroll);
var
  ScrollInfo: TScrollInfo;
begin
  case aMessage.ScrollCode of
    SB_LINEUP: SetVPos(fVPos - 1);
    SB_LINEDOWN: SetVPos(fVPos + 1);
    SB_PAGEUP: SetVPos(fVPos - 10);
    SB_PAGEDOWN: SetVPos(fVPos + 10);
    SB_THUMBPOSITION, SB_THUMBTRACK:
      if (aMessage.ScrollCode = SB_THUMBPOSITION) or fTracking then
      begin
        FillChar(ScrollInfo, SizeOf(ScrollInfo), 0);
        ScrollInfo.cbSize := SizeOf(ScrollInfo);
        ScrollInfo.fMask := SIF_TRACKPOS;
        GetScrollInfo(Handle, SB_VERT, ScrollInfo);
        SetVPos(ScrollInfo.nTrackPos);
      end;
    SB_TOP: SetVPos(0);
    SB_BOTTOM: SetVPos(fYSize);
  end;
end;

function TRVScroller.DoMouseWheel(aShift: TShiftState; aWheelDelta: Integer;
  aMousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheel(aShift, aWheelDelta, aMousePos);
  if not Result then
  begin
    SetVPos(fVPos - (aWheelDelta div 40));
    Result := True;
  end;
end;

procedure TRVScroller.WMKeyDown(var aMessage: TWMKeyDown);
var
  VScrollNotify, HScrollNotify: Integer;
begin
  VScrollNotify := -1;
  HScrollNotify := -1;
  case aMessage.CharCode of
    VK_UP: VScrollNotify := SB_LINEUP;
    VK_PRIOR: VScrollNotify := SB_PAGEUP;
    VK_NEXT: VScrollNotify := SB_PAGEDOWN;
    VK_DOWN: VScrollNotify := SB_LINEDOWN;
    VK_HOME: VScrollNotify := SB_TOP;
    VK_END: VScrollNotify := SB_BOTTOM;
    VK_LEFT: HScrollNotify := SB_LINELEFT;
    VK_RIGHT: HScrollNotify := SB_LINERIGHT;
  end;
  if VScrollNotify <> -1 then
    Perform(WM_VSCROLL, VScrollNotify, 0);
  if HScrollNotify <> -1 then
    Perform(WM_HSCROLL, HScrollNotify, 0);
  inherited;
end;

procedure TRVScroller.SetVPos(const p: Integer);
var
  lOldPos: Integer;
  lClientRect: TRect;
  lScrollInfo: TScrollInfo;
begin
  if not HandleAllocated then
    Exit;

  lOldPos := fVPos;
  fVPos := p;
  FillChar({var}lScrollInfo, SizeOf(lScrollInfo), 0{Value});
  lScrollInfo.cbSize := SizeOf(lScrollInfo);
  lScrollInfo.nPos := fVPos;
  lScrollInfo.fMask := SIF_POS;
  SetScrollInfo(Handle, SB_VERT, lScrollInfo, True{Redraw});
  GetScrollInfo(Handle, SB_VERT, {var}lScrollInfo);
  fVPos := lScrollInfo.nPos;
  lClientRect := ClientRect;
  if lOldPos - fVPos <> 0 then
  begin
    if fFullRedraw then
    begin
      ScrollChildren(0, (lOldPos - fVPos) * fSmallStep);
      Refresh;
    end
    else
    begin
      ScrollWindowEx(Handle, 0, (lOldPos - fVPos) * fSmallStep, nil, @lClientRect, 0, nil, SW_INVALIDATE);
      ScrollChildren(0, (lOldPos - fVPos) * fSmallStep);
    end;
    if Assigned(fOnVScrolled) then
      fOnVScrolled(Self);
  end;
end;

procedure TRVScroller.SetHPos(const p: Integer);
var
  lOldPos: Integer;
  lClientRect: TRect;
  lScrollInfo: TScrollInfo;
begin
  if not HandleAllocated then
    Exit;

  lOldPos := fHPos;
  fHPos := p;
  FillChar({var}lScrollInfo, SizeOf(lScrollInfo), 0{Value});
  lScrollInfo.cbSize := SizeOf(lScrollInfo);
  lScrollInfo.nPos := fHPos;
  lScrollInfo.fMask := SIF_POS;
  SetScrollInfo(Handle, SB_HORZ, lScrollInfo, True{Redraw});
  GetScrollInfo(Handle, SB_HORZ, {var}lScrollInfo);
  fHPos := lScrollInfo.nPos;
  lClientRect := ClientRect;
  if lOldPos - fHPos <> 0 then
  begin
    if fFullRedraw then
    begin
      ScrollChildren(lOldPos - fHPos, 0);
      Refresh;
    end
    else
    begin
      ScrollWindowEx(Handle, lOldPos - fHPos, 0, nil, @lClientRect, 0, nil, SW_INVALIDATE);
      ScrollChildren(lOldPos - fHPos, 0);
    end;
  end;
end;

procedure TRVScroller.ScrollTo(const aY: Integer);
begin
  if fSmallStep > 0 then
    SetVPos(aY div fSmallStep);
end;

function TRVScroller.GetVScrollPos: Integer;
begin
  Result := fVPos;
end;

procedure TRVScroller.SetVScrollPos(Pos: Integer);
begin
  SetVPos(Pos);
end;

function TRVScroller.GetVScrollMax: Integer;
var
  ScrollInfo: TScrollInfo;
begin
  if not HandleAllocated then
  begin
    Result := 0;
    Exit;
  end;
  FillChar(ScrollInfo, SizeOf(ScrollInfo), 0);
  ScrollInfo.cbSize := SizeOf(ScrollInfo);
  ScrollInfo.fMask := SIF_RANGE or SIF_PAGE;
  GetScrollInfo(Handle, SB_VERT, ScrollInfo);
  Result := ScrollInfo.nMax - Integer(ScrollInfo.nPage - 1);
end;

procedure TRVScroller.SetVScrollVisible(Vis: Boolean);
begin
  fVScrollVisible := Vis;
  if HandleAllocated then
    ShowScrollBar(Handle, SB_VERT, Vis);
end;

procedure TRVScroller.WMGetDlgCode(var aMessage: TWMGetDlgCode);
begin
  aMessage.Result := DLGC_WANTARROWS;
end;

{ TRichView }

constructor TRichView.Create(aOwner: TComponent);
begin
  inherited Create(aOwner);

  fEngine := TRVLayoutEngine.Create(True{aOwnsItems});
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
  fOldWidth := 0;
  fOldHeight := 0;
  fDrawHover := False;
  fSelecting := False;
  fSelStartNo := -1;
  fSelEndNo := -1;
  fSelStartOffs := 0;
  fSelEndOffs := 0;
  fScrollTimer := nil;

  Width := 100;
  Height := 40;
end;

destructor TRichView.Destroy;
begin
  if Assigned(fScrollTimer) then
  begin
    fScrollTimer.Free;
    fScrollTimer := nil;
  end;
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

procedure TRichView.Loaded;
begin
  inherited Loaded;
  Format;
end;

procedure TRichView.Clear;
var
  i: Integer;
  Item: TRVItem;
begin
  if Assigned(fScrollTimer) then
  begin
    fScrollTimer.Free;
    fScrollTimer := nil;
  end;
  Deselect;
  for i := 0 to fEngine.ItemCount - 1 do
  begin
    Item := fEngine.Items[i];
    if (Item.StyleNo = rvsComponent) and Assigned(Item.Obj) then
      RemoveControl(TControl(Item.Obj));
  end;
  fEngine.Clear;
  fLastItemFormatted := -1;
  fLastBaseline := 0;
end;

procedure TRichView.AddFromNewLine(const s: string; StyleNo: Integer);
var
  Item: TRVItem;
begin
  Item := TRVItem.Create;
  Item.Text := s;
  Item.StyleNo := StyleNo;
  Item.SameAsPrev := False;
  Item.Center := False;
  fEngine.ItemList.Add(Item);
end;

procedure TRichView.Add(const s: string; StyleNo: Integer);
var
  Item: TRVItem;
begin
  Item := TRVItem.Create;
  Item.Text := s;
  Item.StyleNo := StyleNo;
  Item.SameAsPrev := (fEngine.ItemCount <> 0);
  Item.Center := False;
  fEngine.ItemList.Add(Item);
end;

procedure TRichView.AddCenterLine(const s: string; StyleNo: Integer);
var
  Item: TRVItem;
begin
  Item := TRVItem.Create;
  Item.Text := s;
  Item.StyleNo := StyleNo;
  Item.SameAsPrev := False;
  Item.Center := True;
  fEngine.ItemList.Add(Item);
end;

procedure TRichView.AddText(const s: string; StyleNo: Integer);
var
  Temp: string;
  p: Integer;
begin
  Temp := AdjustLineBreaks(s);
  p := Pos(#13#10, Temp);
  if p = 0 then
  begin
    if Temp <> '' then
      Add(Temp, StyleNo);
    Exit;
  end;
  Add(Copy(Temp, 1, p - 1), StyleNo);
  Delete(Temp, 1, p + 1);
  while Temp <> '' do
  begin
    p := Pos(#13#10, Temp);
    if p = 0 then
    begin
      AddFromNewLine(Temp, StyleNo);
      Break;
    end;
    AddFromNewLine(Copy(Temp, 1, p - 1), StyleNo);
    Delete(Temp, 1, p + 1);
  end;
end;

procedure TRichView.AddTextFromNewLine(const s: string; StyleNo: Integer);
var
  Temp: string;
  p: Integer;
begin
  Temp := AdjustLineBreaks(s);
  p := Pos(#13#10, Temp);
  if p = 0 then
  begin
    AddFromNewLine(Temp, StyleNo);
    Exit;
  end;
  while Temp <> '' do
  begin
    p := Pos(#13#10, Temp);
    if p = 0 then
    begin
      AddFromNewLine(Temp, StyleNo);
      Break;
    end;
    AddFromNewLine(Copy(Temp, 1, p - 1), StyleNo);
    Delete(Temp, 1, p + 1);
  end;
end;

procedure TRichView.AddBreak;
var
  Item: TRVItem;
begin
  Item := TRVItem.Create;
  Item.StyleNo := rvsBreak;
  fEngine.ItemList.Add(Item);
end;

function TRichView.AddNamedCheckPoint(const CpName: string): Integer;
var
  Item: TRVItem;
  Cp: TRVCheckPointInfo;
begin
  Item := TRVItem.Create;
  Item.Text := CpName;
  Item.StyleNo := rvsCheckPoint;
  fEngine.ItemList.Add(Item);

  Cp := TRVCheckPointInfo.Create;
  Cp.Y := 0;
  Cp.ItemNo := fEngine.ItemCount - 1;
  Cp.Name := CpName;
  Result := fEngine.AddCheckPoint(Cp);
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

procedure TRichView.AppendFrom(Source: TRichView);
var
  i: Integer;
  gr: TGraphic;
  grClass: TGraphicClass;
  Item: TRVItem;
begin
  fEngine.ClearTemporal;
  for i := 0 to Source.Engine.ItemCount - 1 do
  begin
    Item := Source.Engine.Items[i];
    case Item.StyleNo of
      rvsBreak: AddBreak;
      rvsCheckPoint: AddNamedCheckPoint(Item.Text);
      rvsPicture:
        begin
          grClass := TGraphicClass(Item.Obj.ClassType);
          gr := grClass.Create;
          gr.Assign(Item.Obj);
          AddPicture(gr, True);
        end;
      rvsHotSpot: AddHotSpot(Item.ImgNo, TCustomImageList(Item.Obj), not Item.SameAsPrev);
      rvsBullet: AddBullet(Item.ImgNo, TCustomImageList(Item.Obj), not Item.SameAsPrev);
      rvsComponent: ; // контролы не клонируются
      rvsTable:
        AddTable.Assign(Item.Obj);
    else
      if Item.Center then
        AddCenterLine(Item.Text, Item.StyleNo)
      else if Item.SameAsPrev then
        Add(Item.Text, Item.StyleNo)
      else
        AddFromNewLine(Item.Text, Item.StyleNo);
    end;
  end;
end;

procedure TRichView.DeleteLines(FirstLine, Count: Integer);
var
  i: Integer;
  Item: TRVItem;
begin
  if (FirstLine < 0) or (FirstLine >= fEngine.ItemCount) or (Count <= 0) then
    Exit;
  Deselect;
  if FirstLine + Count > fEngine.ItemCount then
    Count := fEngine.ItemCount - FirstLine;

  for i := FirstLine to FirstLine + Count - 1 do
  begin
    Item := fEngine.Items[i];
    if (Item.StyleNo = rvsComponent) and Assigned(Item.Obj) then
      RemoveControl(TControl(Item.Obj));
  end;

  for i := 1 to Count do
    fEngine.ItemList.Delete(FirstLine);

  fLastItemFormatted := -1;
  fLastBaseline := 0;
end;

procedure TRichView.DeleteSection(const CpName: string);
var
  i, j, StartNo, EndNo: Integer;
begin
  for i := 0 to fEngine.CheckPointCount - 1 do
    if fEngine.CheckPoints[i].Name = CpName then
    begin
      StartNo := fEngine.CheckPoints[i].ItemNo;
      EndNo := fEngine.ItemCount - 1;
      for j := i + 1 to fEngine.CheckPointCount - 1 do
        if fEngine.CheckPoints[j].Name <> '' then
        begin
          EndNo := fEngine.CheckPoints[j].ItemNo - 1;
          Break;
        end;
      DeleteLines(StartNo, EndNo - StartNo + 1);
      Exit;
    end;
end;

procedure TRichView.WMSize(var aMessage: TWMSize);
begin
  inherited;

  FormatInternal(True{aOnlyResized}, 0{aDepth}, False{aOnlyTail});

  if Assigned(fOnResized) then
    fOnResized(Self);
end;

procedure TRichView.Format;
begin
  FormatInternal(False{aOnlyResized}, 0{aDepth}, False{aOnlyTail});
end;

procedure TRichView.FormatTail;
begin
  FormatInternal(False{aOnlyResized}, 0{aDepth}, True{aOnlyTail});
end;

procedure TRichView.FormatInternal(const aOnlyResized: Boolean; const aDepth: Integer; const aOnlyTail: Boolean);
var
  lTarget: TRVVCLRenderTarget;
  mx, lOldY, lOldTextWidth, cw, ch, lStartItem: Integer;
  lStartNo, lEndNo, lStartOffs, lEndOffs: Integer;
begin
  if (fSmallStep = 0) or (csDesigning in ComponentState) or
     (not Assigned(fStyle)) or fSkipFormatting or (aDepth > 1) then
    Exit;

  fSkipFormatting := True;
  try
    if aDepth = 0 then
      StoreSelBounds(lStartNo, lEndNo, lStartOffs, lEndOffs);

    lOldY := fVPos * fSmallStep;
    lOldTextWidth := fEngine.TextWidth;

    mx := ClientWidth - (fLeftMargin + fRightMargin);
    if GetMaxPictureWidth > mx then
      mx := GetMaxPictureWidth;
    if mx < fMinTextWidth then
      mx := fMinTextWidth;

    if fClientTextWidth then
    begin
      fEngine.TextWidth := ClientWidth - (fLeftMargin + fRightMargin);
      if fEngine.TextWidth < fMinTextWidth then
        fEngine.TextWidth := fMinTextWidth;
    end
    else
    begin
      if (mx > fMaxTextWidth) and (fMaxTextWidth > 0) then
        fEngine.TextWidth := fMaxTextWidth
      else
        fEngine.TextWidth := mx;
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

      if fEngine.TextHeight div fSmallStep > 30000 then
        fSmallStep := fEngine.TextHeight div 30000;
    end;

    AdjustChildrenCoords;

    fHPos := 0;
    fVPos := 0;
    cw := ClientWidth;
    ch := ClientHeight;
    UpdateScrollBars(mx + fLeftMargin + fRightMargin, fEngine.TextHeight div fSmallStep);

    if (cw <> ClientWidth) or (ch <> ClientHeight) then
    begin
      fSkipFormatting := False;
      ScrollTo(lOldY);
      FormatInternal(aOnlyResized, aDepth + 1, False);
      Exit;
    end;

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
  Dli: TRVDrawItem;
  Item: TRVItem;
begin
  for i := 0 to fEngine.DrawItemCount - 1 do
  begin
    Dli := fEngine.DrawItems[i];
    Item := fEngine.Items[Dli.ItemNo];
    if (Item.StyleNo = rvsComponent) and Assigned(Item.Obj) then
    begin
      TControl(Item.Obj).Left := Dli.Left - fHPos;
      TControl(Item.Obj).Top := Dli.Top - fVPos * fSmallStep;
    end;
  end;
end;

function TRichView.GetDrawLineNo(const aBoundLine: Integer; const aIsFirst: Boolean): Integer;
var
  a, b, mid: Integer;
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
  mid := a;
  while (b - a) > 1 do
  begin
    mid := (a + b) div 2;
    if fEngine.DrawItems[mid].Top >= aBoundLine then
    begin
      if fEngine.DrawItems[mid - 1].Top < aBoundLine then
        Break;
      b := mid;
    end
    else
      a := mid;
  end;

  if mid >= fEngine.DrawItemCount then
    mid := fEngine.DrawItemCount - 1;

  if aIsFirst then
  begin
    while (mid > 0) and not fEngine.DrawItems[mid].FromNewLine do
      Dec(mid);
    if mid > 0 then
      Dec(mid);
    while (mid > 0) and not fEngine.DrawItems[mid].FromNewLine do
      Dec(mid);
    if mid > 0 then
      Dec(mid);
  end
  else
  begin
    while (mid < fEngine.DrawItemCount - 1) and (fEngine.DrawItems[mid].Top < aBoundLine) do
      Inc(mid);
  end;
  Result := mid;
end;

function TRichView.GetFirstLineVisible: Integer;
var
  lVisibleIndex: Integer;
begin
  lVisibleIndex := GetDrawLineNo(fVPos * fSmallStep{aBoundLine}, True{aIsFirst});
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
  lVisibleIndex := GetDrawLineNo(fVPos * fSmallStep + ClientHeight{aBoundLine}, False{aIsFirst});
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
  if (aValue = nil) or aValue.Empty then
    FullRedraw := False
  else
    case fBackgroundStyle of
      bsNoBitmap, bsTiledAndScrolled:
        FullRedraw := False;
      bsStretched, bsTiled:
        FullRedraw := True;
    end;
end;

procedure TRichView.SetBackgroundStyle(const aValue: TRVBackgroundStyle);
begin
  fBackgroundStyle := aValue;
  if fBackBitmap.Empty then
    FullRedraw := False
  else
    case fBackgroundStyle of
      bsNoBitmap, bsTiledAndScrolled:
        FullRedraw := False;
      bsStretched, bsTiled:
        FullRedraw := True;
    end;
end;

procedure TRichView.SetVSmallStep(const aValue: Integer);
begin
  if (aValue <= 0) or (fEngine.TextHeight div aValue > 30000) then
    Exit;

  fSmallStep := aValue;
end;

procedure TRichView.DrawBack(const aTarget: TRVVCLRenderTarget; const aRect: TRect; const aWidth, aHeight: Integer);
var
  DC: HDC;
  lRect: TRect;
  i, j: Integer;
begin
  if not Assigned(fStyle) then
    Exit;

  DC := aTarget.Canvas.Handle;
  if fBackBitmap.Empty or (fBackgroundStyle = bsNoBitmap) then
  begin
    lRect := Classes.Rect(0, 0, aRect.Right - aRect.Left, aRect.Bottom - aRect.Top);
    aTarget.FillRect(lRect, fStyle.Color);
  end
  else
    case fBackgroundStyle of
      bsTiled:
        for i := aRect.Top div fBackBitmap.Height to aRect.Bottom div fBackBitmap.Height do
          for j := aRect.Left div fBackBitmap.Width to aRect.Right div fBackBitmap.Width do
            BitBlt(DC, j * fBackBitmap.Width - aRect.Left, i * fBackBitmap.Height - aRect.Top,
              fBackBitmap.Width, fBackBitmap.Height, fBackBitmap.Canvas.Handle, 0, 0, SRCCOPY);

      bsStretched:
        StretchBlt(DC, -aRect.Left, -aRect.Top, aWidth, aHeight,
          fBackBitmap.Canvas.Handle, 0, 0, fBackBitmap.Width, fBackBitmap.Height, SRCCOPY);

      bsTiledAndScrolled:
        for i := (aRect.Top + fVPos * fSmallStep) div fBackBitmap.Height to
                 (aRect.Bottom + fVPos * fSmallStep) div fBackBitmap.Height do
          for j := (aRect.Left + fHPos) div fBackBitmap.Width to
                   (aRect.Right + fHPos) div fBackBitmap.Width do
            BitBlt(DC, j * fBackBitmap.Width - fHPos - aRect.Left,
              i * fBackBitmap.Height - fVPos * fSmallStep - aRect.Top,
              fBackBitmap.Width, fBackBitmap.Height, fBackBitmap.Canvas.Handle, 0, 0, SRCCOPY);
    end;
end;

procedure TRichView.WMEraseBkgnd(var aMessage: TWMEraseBkgnd);
var
  lClipRect: TRect;
  lTempCanvas: TCanvas;
  lTarget: TRVVCLRenderTarget;
begin
  if csDesigning in ComponentState then
    Exit;

  aMessage.Result := 1;

  if (fOldWidth < ClientWidth) or (fOldHeight < ClientHeight) then
  begin
    GetClipBox(aMessage.DC, {var}lClipRect);

    lTempCanvas := TCanvas.Create;
    try
      lTempCanvas.Handle := aMessage.DC;

      lTarget := TRVVCLRenderTarget.Create(lTempCanvas);
      try
        DrawBack(lTarget, lClipRect, ClientWidth, ClientHeight);
      finally
        lTarget.Free;
      end;

      lTempCanvas.Handle := 0;
    finally
      lTempCanvas.Free;
    end;
  end;

  fOldWidth := ClientWidth;
  fOldHeight := ClientHeight;
end;

procedure TRichView.Paint;
var
  lClipRect: TRect;
  lBuffer: TBitmap;
  lBrushColor: TColor;
  lState: TRVRenderState;
  lTarget: TRVVCLRenderTarget;
begin
  if (csDesigning in ComponentState) or (not Assigned(fStyle)) then
  begin
    lBrushColor := Canvas.Brush.Color;
    if Assigned(fStyle) then
      Canvas.Brush.Color := fStyle.Color
    else
      Canvas.Brush.Color := clWindow;
    Canvas.Brush.Style := bsSolid;
    Canvas.Pen.Color := clWindowText;
    Canvas.Font.Color := clWindowText;
    Canvas.Font.Name := 'Tahoma';
    Canvas.Font.Size := 8;
    Canvas.Font.Style := [];
    Canvas.FillRect(Canvas.ClipRect);
    if csDesigning in ComponentState then
      Canvas.TextOut(ClientRect.Left + 2, ClientRect.Top + 2, GetDesignCaption)
    else
      Canvas.TextOut(ClientRect.Left + 2, ClientRect.Top + 2, 'Error: Style is not assigned');
    Canvas.Brush.Color := clWindowText;
    Canvas.FrameRect(ClientRect);
    Canvas.Brush.Color := lBrushColor;

    Exit;
  end;

  lClipRect := Canvas.ClipRect;
  lBuffer := TBitmap.Create;
  try
    lBuffer.Width := lClipRect.Right - lClipRect.Left + 1;
    lBuffer.Height := lClipRect.Bottom - lClipRect.Top + 1;

    lTarget := TRVVCLRenderTarget.Create(lBuffer.Canvas);
    try
      DrawBack(lTarget, lClipRect, ClientWidth, ClientHeight);

      GetSelBounds({var}lState.SelStartDrawItem, {var}lState.SelEndDrawItem, {var}lState.SelStartOffs, {var}lState.SelEndOffs);
      lState.HoverJumpID := fLastJumpMovedAbove;
      lState.DrawHover := fDrawHover;

      fEngine.Render(
        lTarget,
        Rect(0, 0, lBuffer.Width, lBuffer.Height),
        fHPos + lClipRect.Left,
        fVPos * fSmallStep + lClipRect.Top,
        lState);
    finally
      lTarget.Free;
    end;

    Canvas.Draw(lClipRect.Left, lClipRect.Top, lBuffer);
  finally
    lBuffer.Free;
  end;
end;

procedure TRichView.InvalidateJumpRect(const aId: Integer);
var
  i: Integer;
  lRect: TRect;
  Jmp: TRVJumpInfo;
begin
  if not Assigned(fStyle) then
    Exit;

  if fStyle.FullRedraw then
    Invalidate
  else
  begin
    for i := 0 to fEngine.JumpCount - 1 do
    begin
      Jmp := fEngine.Jumps[i];
      if aId = Jmp.Id then
      begin
        lRect.Left := Jmp.Bounds.Left - fHPos - 5;
        lRect.Top := Jmp.Bounds.Top - fVPos * fSmallStep - 5;
        lRect.Right := Jmp.Bounds.Right - fHPos + 5;
        lRect.Bottom := Jmp.Bounds.Bottom - fVPos * fSmallStep + 5;
        InvalidateRect(Handle, @lRect, False{bErase});
      end;
    end;
  end;

  Update;
end;

procedure TRichView.CMMouseLeave(var aMessage: TMessage);
begin
  inherited;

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
  i, no, offs, ys: Integer;
  Jmp: TRVJumpInfo;
begin
  fScrollDelta := 0;
  if aY < 0 then fScrollDelta := -1;
  if aY < -20 then fScrollDelta := -10;
  if aY > ClientHeight then fScrollDelta := 1;
  if aY > ClientHeight + 20 then fScrollDelta := 10;

  inherited MouseMove(aShift, aX, aY);

  if fSelecting then
  begin
    fXMouse := aX;
    fYMouse := aY;
    ys := aY;
    if ys < 0 then ys := 0;
    if ys > ClientHeight then ys := ClientHeight;
    FindItemForSel(aX + fHPos, ys + fVPos * fSmallStep, no, offs);
    fSelEndNo := no;
    fSelEndOffs := offs;
    Invalidate;
  end;

  for i := 0 to fEngine.JumpCount - 1 do
  begin
    Jmp := fEngine.Jumps[i];
    if (aX >= Jmp.Bounds.Left - fHPos) and (aX <= Jmp.Bounds.Right - fHPos) and
       (aY >= Jmp.Bounds.Top - fVPos * fSmallStep) and (aY <= Jmp.Bounds.Bottom - fVPos * fSmallStep) then
    begin
      if Assigned(fStyle) then
        Cursor := fStyle.JumpCursor;
      if Assigned(fOnRVMouseMove) and (fLastJumpMovedAbove <> Jmp.Id) then
        fOnRVMouseMove(Self, Jmp.Id + fFirstJumpNo);

      if fDrawHover and (fLastJumpMovedAbove <> -1) and (fLastJumpMovedAbove <> Jmp.Id) then
      begin
        fDrawHover := False;
        InvalidateJumpRect(fLastJumpMovedAbove);
      end;

      fLastJumpMovedAbove := Jmp.Id;
      if Assigned(fStyle) and (fStyle.HoverColor <> clNone) and (not fDrawHover) then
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
  i, no, StyleNo: Integer;
  lClickedWord: string;
  Jmp: TRVJumpInfo;
begin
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
    Jmp := fEngine.Jumps[i];
    if (aX >= Jmp.Bounds.Left - fHPos) and (aX <= Jmp.Bounds.Right - fHPos) and
       (aY >= Jmp.Bounds.Top - fVPos * fSmallStep) and (aY <= Jmp.Bounds.Bottom - fVPos * fSmallStep) then
    begin
      fLastJumpDowned := Jmp.Id;
      Break;
    end;
  end;

  if fAllowSelection then
  begin
    FindItemForSel(fXClicked + fHPos, fYClicked + fVPos * fSmallStep, no, fSelStartOffs);
    fSelStartNo := no;
    fSelEndNo := no;
    fSelecting := (no <> -1);
    fSelEndOffs := fSelStartOffs;
    Invalidate;
    if fScrollTimer = nil then
    begin
      fScrollTimer := TTimer.Create(nil);
      fScrollTimer.OnTimer := OnScrollTimer;
      fScrollTimer.Interval := 100;
    end;
  end;

  if fSingleClick and Assigned(fOnRVDblClick) and FindClickedWord(lClickedWord, StyleNo) then
    fOnRVDblClick(Self, lClickedWord, StyleNo);

  inherited MouseDown(aButton, aShift, aX, aY);
end;

procedure TRichView.MouseUp(aButton: TMouseButton; aShift: TShiftState; aX, aY: Integer);
var
  i, StyleNo, no, offs, ys: Integer;
  lClickedWord: string;
  p: TPoint;
  Jmp: TRVJumpInfo;
begin
  if fScrollTimer <> nil then
  begin
    fScrollTimer.Free;
    fScrollTimer := nil;
  end;

  fXClicked := aX;
  fYClicked := aY;

  if fSelecting and (aButton = mbLeft) then
  begin
    ys := aY;
    if ys < 0 then ys := 0;
    if ys > ClientHeight then ys := ClientHeight;
    FindItemForSel(fXClicked + fHPos, ys + fVPos * fSmallStep, no, offs);
    fSelEndNo := no;
    fSelEndOffs := offs;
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

    p := ClientToScreen(Point(aX, aY));
    if FindClickedWord({var}lClickedWord, {var}StyleNo) then
      fOnRVRightClick(Self, lClickedWord, StyleNo, p.X, p.Y);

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
      Jmp := fEngine.Jumps[i];
      if (fLastJumpDowned = Jmp.Id) and
         (aX >= Jmp.Bounds.Left - fHPos) and (aX <= Jmp.Bounds.Right - fHPos) and
         (aY >= Jmp.Bounds.Top - fVPos * fSmallStep) and (aY <= Jmp.Bounds.Bottom - fVPos * fSmallStep) then
      begin
        fOnJump(Self, Jmp.Id + fFirstJumpNo);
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

  if FindClickedWord({var}lClickedWord, {var}lStyleNo) then
    fOnRVDblClick(Self, lClickedWord, lStyleNo);
end;

procedure TRichView.Click;
begin
  if CanFocus then
    SetFocus;
  inherited Click;
end;

procedure TRichView.OnScrollTimer(aSender: TObject);
begin
  if fScrollDelta <> 0 then
  begin
    VScrollPos := VScrollPos + fScrollDelta;
    MouseMove([], fXMouse, fYMouse);
  end;
end;

function TRichView.FindDrawItemAtPos(const aX, aY: Integer): Integer;
var
  i, a, b, mid, MidTop: Integer;
  Dli: TRVDrawItem;
begin
  Result := -1;
  if fEngine.DrawItemCount = 0 then
    Exit;

  Dli := fEngine.DrawItems[0];
  if (Dli.Top <= aY) and (Dli.Top + Dli.Height > aY) and
     (Dli.Left <= aX) and (Dli.Left + Dli.Width > aX) then
  begin
    Result := 0;
    Exit;
  end;

  a := 1;
  b := fEngine.DrawItemCount - 1;
  while (b - a) > 1 do
  begin
    mid := (a + b) div 2;
    if fEngine.DrawItems[mid].Top <= aY then
      a := mid
    else
      b := mid;
  end;

  mid := a;
  MidTop := fEngine.DrawItems[mid].Top;
  while (mid >= 1) and (fEngine.DrawItems[mid - 1].Top + fEngine.DrawItems[mid - 1].Height > MidTop) do
    Dec(mid);

  for i := 1 to 2 do
  begin
    if mid >= fEngine.DrawItemCount then
      Break;
    MidTop := fEngine.DrawItems[mid].Top + fEngine.DrawItems[mid].Height - 1;
    while mid < fEngine.DrawItemCount do
    begin
      Dli := fEngine.DrawItems[mid];
      if Dli.Top > MidTop then
        Break;
      if (Dli.Top <= aY) and (Dli.Top + Dli.Height > aY) and
         (Dli.Left <= aX) and (Dli.Left + Dli.Width > aX) then
      begin
        Result := mid;
        Exit;
      end;
      Inc(mid);
    end;
  end;
end;

procedure TRichView.FindItemForSel(const aX, aY: Integer; var aNo, aOffset: Integer);
var
  StyleNo, i, a, b, mid, MidTop, MidBottom, MidLeft, MidRight, BeginLine, EndLine: Integer;
  FitCount, TextW, TextH: Integer;
  Dli: TRVDrawItem;
  Item: TRVItem;
  SubStr: string;
  Target: TRVVCLRenderTarget;
begin
  if fEngine.DrawItemCount = 0 then
  begin
    aNo := -1;
    aOffset := 0;

    Exit;
  end;

  Dli := fEngine.DrawItems[0];
  if Dli.Top + Dli.Height > aY then
    mid := 0
  else
  begin
    a := 1;
    b := fEngine.DrawItemCount - 1;
    while (b - a) > 1 do
    begin
      mid := (a + b) div 2;
      if fEngine.DrawItems[mid].Top <= aY then
        a := mid
      else
        b := mid;
    end;
    mid := a;
    if fEngine.DrawItems[b].Top <= aY then
      mid := b;
  end;

  MidTop := fEngine.DrawItems[mid].Top;
  MidBottom := MidTop + fEngine.DrawItems[mid].Height;

  BeginLine := mid;
  while (BeginLine >= 1) and
        (fEngine.DrawItems[BeginLine - 1].Top + fEngine.DrawItems[BeginLine - 1].Height > MidTop) do
    Dec(BeginLine);

  EndLine := mid;
  while (EndLine < fEngine.DrawItemCount - 1) and
        (fEngine.DrawItems[EndLine + 1].Top < MidBottom) do
    Inc(EndLine);

  MidLeft := fEngine.DrawItems[mid].Left;
  MidRight := MidLeft + fEngine.DrawItems[mid].Width;
  for i := BeginLine to EndLine do
  begin
    Dli := fEngine.DrawItems[i];
    if Dli.Top < MidTop then MidTop := Dli.Top;
    if Dli.Top + Dli.Height > MidBottom then MidBottom := Dli.Top + Dli.Height;
    if Dli.Left < MidLeft then MidLeft := Dli.Left;
    if Dli.Left + Dli.Width > MidRight then MidRight := Dli.Left + Dli.Width;
  end;

  if (aY < MidTop) or (aX < MidLeft) then
  begin
    aNo := BeginLine;

    if fEngine.Items[fEngine.DrawItems[aNo].ItemNo].StyleNo < 0 then
      aOffset := 0
    else
      aOffset := 1;

    Exit;
  end;

  if (aY > MidBottom) or (aX > MidRight) then
  begin
    aNo := EndLine + 1;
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

  for i := BeginLine to EndLine do
  begin
    Dli := fEngine.DrawItems[i];
    if (Dli.Left <= aX) and (Dli.Left + Dli.Width >= aX) then
    begin
      Item := fEngine.Items[Dli.ItemNo];
      StyleNo := Item.StyleNo;
      aNo := i;
      if (StyleNo >= 0) and Assigned(fStyle) then
      begin
        SubStr := Copy(Item.Text, Dli.Offs, Dli.Len);
        Target := TRVVCLRenderTarget.Create(Canvas);
        try
          Target.SetFont(fStyle.TextStyles[StyleNo]);
          Target.MeasureText(SubStr, aX - Dli.Left, FitCount, TextW, TextH);
        finally
          Target.Free;
        end;

        aOffset := FitCount + 1;
        if aOffset > Length(SubStr) then
          aOffset := Length(SubStr);
        if (aOffset < 1) and (Length(SubStr) > 0) then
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
  lNo := FindDrawItemAtPos(fXClicked + fHPos, fYClicked + fVPos * fSmallStep);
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
      lTarget.MeasureText(aClickedWord, fXClicked + fHPos - lDrawItem.Left, {var}lFitCount, {var}lTextWidth, {var}lTextHeight);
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
      Inc({var}lLength);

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
  GetSelBounds({var}aStartNo, {var}aEndNo, {var}aStartOffset, {var}aEndOffset);
  if aStartNo <> -1 then
  begin
    lDrawItem := fEngine.DrawItems[aStartNo];
    if fEngine.Items[lDrawItem.ItemNo].StyleNo >= 0 then
      Inc({var}aStartOffset, lDrawItem.Offs - 1);
    aStartNo := lDrawItem.ItemNo;

    lDrawItem := fEngine.DrawItems[aEndNo];
    if fEngine.Items[lDrawItem.ItemNo].StyleNo >= 0 then
      Inc({var}aEndOffset, lDrawItem.Offs - 1);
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
        if i <> fEngine.DrawItemCount - 1 then lDrawItem2 := fEngine.DrawItems[i + 1] else lDrawItem2 := nil;
        if i <> 0 then lDrawItem3 := fEngine.DrawItems[i - 1] else lDrawItem3 := nil;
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
        if i <> fEngine.DrawItemCount - 1 then lDrawItem2 := fEngine.DrawItems[i + 1] else lDrawItem2 := nil;
        if i <> 0 then lDrawItem3 := fEngine.DrawItems[i - 1] else lDrawItem3 := nil;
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
  StartNo, EndNo, StartOffs, EndOffs: Integer;
begin
  GetSelBounds(StartNo, EndNo, StartOffs, EndOffs);
  Result := not ((StartNo = -1) or (EndNo = -1) or ((StartNo = EndNo) and (StartOffs = EndOffs)));
end;

function TRichView.GetSelText: string;

  function _TableToPlainText(ATable: TRVTableItem): string;
  var
    r, c: Integer;
  begin
    Result := '';
    for r := 0 to ATable.RowCount - 1 do
    begin
      if r > 0 then
        Result := Result + #13;
      for c := 0 to ATable[r].CellCount - 1 do
      begin
        if c > 0 then
          Result := Result + #9;
        Result := Result + ATable[r][c].GetPlainText;
      end;
    end;
  end;

var
  StartNo, EndNo, StartOffs, EndOffs, i: Integer;
  s: string;
  Item: TRVItem;
begin
  Result := '';
  if not SelectionExists then
    Exit;

  StoreSelBounds(StartNo, EndNo, StartOffs, EndOffs);
  if StartNo = EndNo then
  begin
    Item := fEngine.Items[StartNo];
    if Item.StyleNo = rvsTable then
      Result := AdjustLineBreaks(_TableToPlainText(TRVTableItem(Item.Obj)))
    else if Item.StyleNo >= 0 then
      Result := Copy(Item.Text, StartOffs, EndOffs - StartOffs);
    Exit;
  end;

  Item := fEngine.Items[StartNo];
  if Item.StyleNo = rvsTable then
    s := _TableToPlainText(TRVTableItem(Item.Obj))
  else if Item.StyleNo < 0 then
    s := ''
  else
    s := Copy(Item.Text, StartOffs, Length(Item.Text));

  for i := StartNo + 1 to EndNo do
  begin
    Item := fEngine.Items[i];
    if (Item.StyleNo <> rvsCheckPoint) and (not Item.SameAsPrev) then
      s := s + #13;
    if Item.StyleNo >= 0 then
    begin
      if i <> EndNo then
        s := s + Item.Text
      else
        s := s + Copy(Item.Text, 1, EndOffs - 1);
    end
    else if Item.StyleNo = rvsTable then
      s := s + _TableToPlainText(TRVTableItem(Item.Obj));
  end;
  Result := AdjustLineBreaks(s);
end;

procedure TRichView.CopyText;
begin
  if SelectionExists then
    Clipboard.AsText := GetSelText;
end;

procedure TRichView.KeyDown(var aKey: Word; aShift: TShiftState);
begin
  if SelectionExists and (ssCtrl in aShift) and ((aKey = Ord('C')) or (aKey = VK_INSERT)) then
    CopyText
  else
    inherited KeyDown(aKey, aShift);
end;

function TRichView.GetNextFileName(const aPath, aPrefix: string; var aImageNo: Integer; const aOptions: TRVSaveOptions): string;
var
  lFileName: string;
begin
  while True do
  begin
    Inc({var}aImageNo);

    lFileName := IncludeTrailingPathDelimiter(aPath) + aPrefix + IntToStr(aImageNo) + '.bmp';
    Result := lFileName;

    if not FileExists(lFileName) then
      Exit;

    if (rvsoOverrideImages in aOptions) and FileIsReadOnly(lFileName) then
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
  begin
    aGraphic.SaveToFile(lFileName);
    Exit;
  end;

  lBitmap := TBitmap.Create;
  try
    lBitmap.Width := aGraphic.Width;
    lBitmap.Height := aGraphic.Height;
    if Assigned(fStyle) then
    begin
      lBitmap.Canvas.Brush.Color := fStyle.Color;
      lBitmap.Canvas.Pen.Color := fStyle.Color;
    end;
    lBitmap.Canvas.FillRect(Rect(0, 0, lBitmap.Width, lBitmap.Height));
    lBitmap.Canvas.Draw(0, 0, aGraphic);
    lBitmap.SaveToFile(lFileName);
  finally
    lBitmap.Free;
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
  lLineBuf, s, lFileName, lBasePath: string;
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

  lOutStrings := nil;
  lBullets := nil;
  try
    lOutStrings := TStringList.Create;
    lBullets := TStringList.Create;
    try
      lOutStrings.Add('<HTML><HEAD><META charset="utf-8"><TITLE>' + MakeHTMLStr(aTitle) + '</TITLE></HEAD>');
      lOutStrings.Add('<BODY bgcolor=' + ColorCode(fStyle.Color));
      if (fBackgroundStyle <> bsNoBitmap) and (not fBackBitmap.Empty) then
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
              if lLineBuf <> '' then begin lOutStrings.Add(lLineBuf); lLineBuf := ''; end;
              lOutStrings.Add('<HR noshade size=1>');
              lNeedBR := False;
            end;

          rvsComponent:
            if Assigned(fOnSaveComponentToFile) then
            begin
              s := '';
              fOnSaveComponentToFile(Self, lBasePath, lItem.Obj, rvsfHTML, s);
              if s <> '' then
              begin
                if lLineBuf <> '' then begin lOutStrings.Add(lLineBuf); lLineBuf := ''; end;
                lOutStrings.Add(s);
                lNeedBR := True;
              end;
            end;

          rvsCheckPoint:
            begin
              if lLineBuf <> '' then begin lOutStrings.Add(lLineBuf); lLineBuf := ''; end;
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
                  lBitmap.Width := TCustomImageList(lItem.Obj).Width;
                  lBitmap.Height := TCustomImageList(lItem.Obj).Height;
                  lBitmap.Canvas.Brush.Color := fStyle.Color;
                  lBitmap.Canvas.Pen.Color := fStyle.Color;
                  lBitmap.Canvas.FillRect(Rect(0, 0, lBitmap.Width, lBitmap.Height));
                  TCustomImageList(lItem.Obj).Draw(lBitmap.Canvas, 0, 0, lItem.ImgNo);
                  lFileName := SavePicture(rvsfHTML, lBasePath, aImagesPrefix, lImageNo, aOptions, lBitmap);
                finally
                  lBitmap.Free;
                end;
                lBullets.AddObject(lFileName, lItem);
              end;

              s := '';
              if lItem.StyleNo = rvsHotSpot then
              begin
                if Assigned(fOnUrlNeeded) then
                  fOnUrlNeeded(Self, lJumpNo, s);
                Inc(lJumpNo);
                if s <> '' then
                  lLineBuf := lLineBuf + '<A href="' + s + '">';
              end;
              lLineBuf := lLineBuf + '<IMG src="' + lFileName + '">';
              if s <> '' then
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

              s := '';
              if Assigned(fOnUrlNeeded) then
                fOnUrlNeeded(Self, lJumpNo, s);
              Inc(lJumpNo);
              if s <> '' then
                lLineBuf := lLineBuf + '<A href="' + s + '">';

              lLineBuf := lLineBuf +
                OpenFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal].Style, True) +
                MakeHTMLStr(lItem.Text) +
                CloseFontTag(fStyle.TextStyles[lItem.StyleNo], fStyle.TextStyles[rvsNormal].Style, True);

              if s <> '' then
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
              if lLineBuf <> '' then begin lOutStrings.Add(lLineBuf); lLineBuf := ''; end;
              lOutStrings.Add('<TABLE border="1" cellspacing="0" cellpadding="6" style="border-collapse:collapse;">');
              for lRow := 0 to TRVTableItem(lItem.Obj).RowCount - 1 do
              begin
                lOutStrings.Add('  <TR>');
                for lColumn := 0 to TRVTableItem(lItem.Obj)[lRow].CellCount - 1 do
                begin
                  case TRVTableItem(lItem.Obj)[lRow][lColumn].Alignment of
                    taCenter: s := ' align="center"';
                    taRightJustify: s := ' align="right"';
                  else
                    s := ' align="left"';
                  end;
                  if TRVTableItem(lItem.Obj)[lRow][lColumn].IsHeader then
                    lOutStrings.Add('    <TH' + s + '>' + MakeHTMLStr(TRVTableItem(lItem.Obj)[lRow][lColumn].GetPlainText) + '</TH>')
                  else
                    lOutStrings.Add('    <TD' + s + '>' + MakeHTMLStr(TRVTableItem(lItem.Obj)[lRow][lColumn].GetPlainText) + '</TD>');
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

      {$IFDEF UNICODE}
      lOutStrings.SaveToFile(aFileName, TEncoding.UTF8);
      {$ELSE}
      lOutStrings.SaveToFile(aFileName);
      {$ENDIF}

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
  lBreakStr, lLineBuf, s2: string;
begin
//  Result := False;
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
                s2 := '';
                fOnSaveComponentToFile(Self, ExtractFilePath(aFileName), lItem.Obj, rvsfText, s2);
                if s2 <> '' then
                  lLineBuf := lLineBuf + s2;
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
                s2 := StringOfChar(' ', (lFixedLineWidth - Length(lItem.Text)) div 2)
              else
                s2 := '';
              lLineBuf := lLineBuf + s2 + lItem.Text;
            end
            else
              lLineBuf := lLineBuf + lItem.Text;
          end;
        end;
      end;

      if lLineBuf <> '' then
        lOutStrings.Add(lLineBuf);

      {$IFDEF UNICODE}
      lOutStrings.SaveToFile(aFileName, TEncoding.UTF8);
      {$ELSE}
      lOutStrings.SaveToFile(aFileName);
      {$ENDIF}

      Result := True;
    except
      Result := False;
    end;
  finally
    lOutStrings.Free;
  end;
end;

{ TRVPrint }

constructor TRVPrint.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  fEngine := TRVLayoutEngine.Create(False);
  fPages := TObjectList.Create(True);
  fBackgroundBitmap := TBitmap.Create;
  fBackgroundStyle := bsNoBitmap;
  fLeftMarginMM := 20;
  fRightMarginMM := 20;
  fTopMarginMM := 20;
  fBottomMarginMM := 20;
end;

destructor TRVPrint.Destroy;
begin
  fBackgroundBitmap.Free;
  fPages.Free;
  fEngine.Free;
  inherited Destroy;
end;

function TRVPrint.GetPagesCount: Integer;
begin
  Result := fPages.Count;
end;

function TRVPrint.GetStyle: TRVStyle;
begin
  Result := fEngine.Style;
end;

procedure TRVPrint.SetStyle(Value: TRVStyle);
begin
  fEngine.Style := Value;
end;

procedure TRVPrint.AssignSource(const aSource: TRichView);
begin
  fEngine.ShareItemsFrom(aSource.Engine);
  fEngine.Style := aSource.Style;
  fBackgroundBitmap.Assign(aSource.BackgroundBitmap);
  fBackgroundStyle := aSource.BackgroundStyle;
end;

procedure TRVPrint.Clear;
begin
  fPages.Clear;
  fEngine.Clear;
end;

function TRVPrint.CreatePrinterDC: HDC;
var
  {$IFDEF UNICODE}
  lDevice, lDriver, lPort: string;
  {$ELSE}
  lDevice, lDriver, lPort: array[0..255] of Char;
  {$ENDIF}
  lDevMode: PDeviceMode;
  lDeviceHandle: THandle;
begin
  Printer.GetPrinter({var}lDevice, {var}lDriver, {var}lPort, {var}lDeviceHandle);
  if lDeviceHandle <> 0 then
    lDevMode := PDeviceMode(GlobalLock(lDeviceHandle))
  else
    lDevMode := nil;
  try
    {$IFDEF UNICODE}
    Result := CreateDC(PChar(lDriver), PChar(lDevice), PChar(lPort), lDevMode);
    {$ELSE}
    Result := CreateDC(lDriver, lDevice, lPort, lDevMode);
    {$ENDIF}
  finally
    if lDeviceHandle <> 0 then
      GlobalUnlock(lDeviceHandle);
  end;
end;

function TRVPrint.FormatPages(PrintOptions: TRVDisplayOptions): Integer;
var
  lPrinterDC: HDC;
  lPrinterCanvas: TCanvas;
  lTarget: TRVVCLRenderTarget;
  lHorzMM, lVertMM, lPrintableWidth, lPrintableHeight, lBaseline: Integer;
begin
  if Assigned(fOnFormatting) then
    fOnFormatting(Self, 0, rvpsStarting);

  fEngine.DisplayOptions := PrintOptions;
  fPages.Clear;
  Result := 0;

  lPrinterDC := CreatePrinterDC;
  if lPrinterDC = 0 then
    Exit;

  lPrinterCanvas := TCanvas.Create;
  try
    lPrinterCanvas.Handle := lPrinterDC;
    fPpiXPrinter := GetDeviceCaps(lPrinterDC, LOGPIXELSX);
    fPpiYPrinter := GetDeviceCaps(lPrinterDC, LOGPIXELSY);
    lPrinterCanvas.Font.PixelsPerInch := fPpiYPrinter;

    lHorzMM := GetDeviceCaps(lPrinterDC, HORZSIZE);
    lVertMM := GetDeviceCaps(lPrinterDC, VERTSIZE);
    fPageWidthDev := Printer.PageWidth;
    fPageHeightDev := Printer.PageHeight;

    if lHorzMM > 0 then
    begin
      fMarginLeftDev := MulDiv(fLeftMarginMM, fPageWidthDev, lHorzMM);
      fMarginRightDev := MulDiv(fRightMarginMM, fPageWidthDev, lHorzMM);
    end
    else
    begin
      fMarginLeftDev := MulDiv(fLeftMarginMM, fPpiXPrinter * 5, 127);
      fMarginRightDev := MulDiv(fRightMarginMM, fPpiXPrinter * 5, 127);
    end;

    if lVertMM > 0 then
    begin
      fMarginTopDev := MulDiv(fTopMarginMM, fPageHeightDev, lVertMM);
      fMarginBottomDev := MulDiv(fBottomMarginMM, fPageHeightDev, lVertMM);
    end
    else
    begin
      fMarginTopDev := MulDiv(fTopMarginMM, fPpiYPrinter * 5, 127);
      fMarginBottomDev := MulDiv(fBottomMarginMM, fPpiYPrinter * 5, 127);
    end;

    lPrintableWidth := fPageWidthDev - (fMarginLeftDev + fMarginRightDev);
    lPrintableHeight := fPageHeightDev - (fMarginTopDev + fMarginBottomDev);

    lTarget := TRVVCLRenderTarget.Create(lPrinterCanvas);
    try
      fPpiXScreen := lTarget.PpiXScreen;
      fPpiYScreen := lTarget.PpiYScreen;
      lBaseline := 0;
      fEngine.Format(lTarget, lPrintableWidth, 0{aStartItem}, lBaseline);
    finally
      lTarget.Free;
    end;

    if Assigned(fOnFormatting) then
      fOnFormatting(Self, 0{aPageCompleted}, rvpsProceeding);

    fEngine.Paginate(lPrintableHeight, fPages);
    Result := fPages.Count;

    if Assigned(fOnFormatting) then
      fOnFormatting(Self, Result, rvpsFinished);
  finally
    lPrinterCanvas.Handle := 0;
    lPrinterCanvas.Free;
    DeleteDC(lPrinterDC);
  end;
end;

procedure TRVPrint.DrawPageBackground(Target: TRVVCLRenderTarget; const PageRect: TRect);
var
  i, j, TileW, TileH: Integer;
begin
  if not Assigned(Style) then
    Exit;

  if fBackgroundBitmap.Empty or (fBackgroundStyle = bsNoBitmap) then
    Target.FillRect(PageRect, Style.Color)
  else
    case fBackgroundStyle of
      bsStretched:
        Target.Canvas.StretchDraw(PageRect, fBackgroundBitmap);

      bsTiled, bsTiledAndScrolled:
        begin
          TileW := Target.ScaleX(fBackgroundBitmap.Width);
          TileH := Target.ScaleY(fBackgroundBitmap.Height);
          if (TileW > 0) and (TileH > 0) then
          begin
            for i := 0 to (PageRect.Bottom - PageRect.Top) div TileH do
              for j := 0 to (PageRect.Right - PageRect.Left) div TileW do
                Target.Canvas.StretchDraw(
                  Bounds(PageRect.Left + j * TileW, PageRect.Top + i * TileH, TileW, TileH),
                  fBackgroundBitmap);
          end;
        end;
    end;
end;

procedure TRVPrint.DrawPage(PageNo: Integer; Canvas: TCanvas);
var
  lState: TRVRenderState;
  lTarget: TRVVCLRenderTarget;
  lPageRect, lClipRect: TRect;
  lPage, lNextPage: TRVPageInfo;
  LM, TM, lPageWidth, lPageHeight, lPrinterLeftMargin, lClipBottomDev, lOldFontPPI: Integer;
begin
  if not Assigned(Style) then
    raise EStyleNotAssigned.Create('Style of TRVPrint component is not assigned');
  if (PageNo < 1) or (PageNo > fPages.Count) then
    raise EInvalidPageNo.Create('Invalid page number specified for printing');

  lPage := TRVPageInfo(fPages[PageNo - 1]);
  if PageNo < fPages.Count then
    lNextPage := TRVPageInfo(fPages[PageNo])
  else
    lNextPage := nil;

  lTarget := TRVVCLRenderTarget.Create(Canvas);
  try
    LM := MulDiv(fMarginLeftDev, lTarget.PpiXDevice, fPpiXPrinter);
    TM := MulDiv(fMarginTopDev, lTarget.PpiYDevice, fPpiYPrinter);
    lPageWidth := MulDiv(fPageWidthDev, lTarget.PpiXDevice, fPpiXPrinter);
    lPageHeight := MulDiv(fPageHeightDev, lTarget.PpiYDevice, fPpiYPrinter);

    // Белый фон всего листа (с полями) и серый контур для превью
    if lTarget.PpiXDevice <> fPpiXPrinter then
    begin
      lTarget.Canvas.Brush.Style := bsSolid;
      lTarget.Canvas.Brush.Color := clWhite;
      lTarget.Canvas.Pen.Style := psSolid;
      lTarget.Canvas.Pen.Color := clSilver;
      lTarget.Canvas.Rectangle(0, 0, lPageWidth, lPageHeight);
    end;

    lPageRect := Bounds(LM, TM,
      MulDiv(fEngine.TextWidth, lTarget.PpiXDevice, fPpiXPrinter),
      MulDiv(fPageHeightDev - fMarginTopDev - fMarginBottomDev, lTarget.PpiYDevice, fPpiYPrinter));
    DrawPageBackground(lTarget, lPageRect);

    FillChar(lState, SizeOf(lState), 0);
    lState.SelStartDrawItem := -1;
    lState.SelEndDrawItem := -1;
    lState.HoverJumpID := -1;

    lPrinterLeftMargin := MulDiv(fEngine.LeftMargin, fPpiXPrinter, fPpiXScreen);
    lClipBottomDev := fPageHeightDev - fMarginBottomDev;
    if Assigned(lNextPage) then
      lClipBottomDev := fMarginTopDev + (lNextPage.StartY - lPage.StartY);

    lClipRect := Rect(0, 0, fEngine.TextWidth + lPrinterLeftMargin * 2, lClipBottomDev);

    SaveDC(Canvas.Handle);
    lOldFontPPI := Canvas.Font.PixelsPerInch;
    try
      if lTarget.PpiXDevice <> fPpiXPrinter then
      begin
        Canvas.Font.PixelsPerInch := fPpiYPrinter;
        SetMapMode(Canvas.Handle, MM_ANISOTROPIC);
        SetWindowExtEx(Canvas.Handle, fPpiXPrinter, fPpiYPrinter, nil);
        SetViewportExtEx(Canvas.Handle, lTarget.PpiXDevice, lTarget.PpiYDevice, nil);
      end;

      IntersectClipRect(Canvas.Handle, fMarginLeftDev, fMarginTopDev - 2,  fPageWidthDev - fMarginRightDev, lClipBottomDev);
      fEngine.Render(lTarget, lClipRect, -fMarginLeftDev + lPrinterLeftMargin, lPage.StartY - fMarginTopDev, lState);
    finally
      Canvas.Font.PixelsPerInch := lOldFontPPI;
      RestoreDC(Canvas.Handle, -1);
    end;
  finally
    lTarget.Free;
  end;
end;

procedure TRVPrint.MakePreview(const aPageNo: Integer; const aBitmap: TBitmap);
var
  lWidth, lHeight: Integer;
begin
  if fPpiXPrinter = 0 then
    Exit;

  lWidth := MulDiv(fPageWidthDev, fPpiXScreen, fPpiXPrinter);
  lHeight := MulDiv(fPageHeightDev, fPpiYScreen, fPpiYPrinter);

  if aBitmap.Width <> lWidth then
    aBitmap.Width := lWidth;
  if aBitmap.Height <> lHeight then
    aBitmap.Height := lHeight;

  aBitmap.Canvas.Brush.Color := clWhite;
  aBitmap.Canvas.FillRect(Rect(0, 0, aBitmap.Width, aBitmap.Height));

  DrawPage(aPageNo, aBitmap.Canvas);
end;

procedure TRVPrint.PrintPages(FirstPgNo, LastPgNo: Integer; const Title: string;
  Copies: Integer; Collate: Boolean);
var
  i, CopyNo, PrinterCopies: Integer;
begin
  if Assigned(fOnPrinting) then
    fOnPrinting(Self, 0, rvpsStarting);

  Printer.Title := Title;
  PrinterCopies := Printer.Copies;
  if pcCopies in Printer.Capabilities then
  begin
    Printer.Copies := Copies;
    Copies := 1;
  end
  else
    Printer.Copies := 1;

  Printer.BeginDoc;
  try
    if Collate then
      for CopyNo := 1 to Copies do
        for i := FirstPgNo to LastPgNo do
        begin
          DrawPage(i, Printer.Canvas);
          if Assigned(fOnPrinting) then
            fOnPrinting(Self, i, rvpsProceeding);
          if not ((i = LastPgNo) and (CopyNo = Copies)) then
            Printer.NewPage;
        end
    else
      for i := FirstPgNo to LastPgNo do
        for CopyNo := 1 to Copies do
        begin
          DrawPage(i, Printer.Canvas);
          if Assigned(fOnPrinting) then
            fOnPrinting(Self, i, rvpsProceeding);
          if not ((i = LastPgNo) and (CopyNo = Copies)) then
            Printer.NewPage;
        end;
  finally
    Printer.EndDoc;
    Printer.Copies := PrinterCopies;
  end;

  if Assigned(fOnPrinting) then
    fOnPrinting(Self, 0, rvpsFinished);
end;

procedure TRVPrint.Print(const Title: string; Copies: Integer; Collate: Boolean);
begin
  PrintPages(1, fPages.Count, Title, Copies, Collate);
end;

procedure TRVPrint.MakeMetafilePreview(const aPageNo: Integer; const aMetafile: TMetafile);
var
  lWidth, lHeight: Integer;
  lCanvas: TMetafileCanvas;
begin
  if fPpiXPrinter = 0 then
    Exit;

  lWidth := MulDiv(fPageWidthDev, fPpiXScreen, fPpiXPrinter);
  lHeight := MulDiv(fPageHeightDev, fPpiYScreen, fPpiYPrinter);

  aMetafile.Clear;

  aMetafile.Width := lWidth;
  aMetafile.Height := lHeight;

  lCanvas := TMetafileCanvas.Create(aMetafile, 0);
  try
    DrawPage(aPageNo, lCanvas);
  finally
    lCanvas.Free;
  end;

  // Фиксируем логические размеры листа А4 (в 0.01 мм), чтобы TImage сохранял поля
  aMetafile.MMWidth := MulDiv(lWidth, 2540, fPpiXScreen);
  aMetafile.MMHeight := MulDiv(lHeight, 2540, fPpiYScreen);
end;

end.

