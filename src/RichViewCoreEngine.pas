unit RichViewCoreEngine;

{$I sgmVersions.inc}

interface

uses
  Windows, SysUtils, Classes, Contnrs, IniFiles
  {$IFDEF DELPHI_XE2_UP}
  , System.Types
  {$ENDIF};

const
  RICHVIEW_VERSION = '1.1.0';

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

  // Платформенно-независимый цвет (в VCL совместим с TColor, в FMX конвертируется в TAlphaColor)
  TRVColor = Cardinal;

  // Стили текста и общая таблица стилей

  TRVFontInfo = class(TCollectionItem)
  private
    fFontName: string;
    fSize: Integer;
    fColor: TRVColor;
    fBold: Boolean;
    fItalic: Boolean;
    fUnderline: Boolean;
    fStrikeOut: Boolean;
    fCharSet: Byte;
  public
    constructor Create(aCollection: TCollection); override;
    procedure Assign(aSource: TPersistent); override;
  published
    property CharSet: Byte read fCharSet write fCharSet default 1;
    property FontName: string read fFontName write fFontName;
    property Size: Integer read fSize write fSize default 10;
    property Color: TRVColor read fColor write fColor;
    property Bold: Boolean read fBold write fBold default False;
    property Italic: Boolean read fItalic write fItalic default False;
    property Underline: Boolean read fUnderline write fUnderline default False;
    property StrikeOut: Boolean read fStrikeOut write fStrikeOut default False;
  end;

  TRVFontInfos = class(TCollection)
  private
    function GetItem(const aIndex: Integer): TRVFontInfo;
    procedure SetItem(const aIndex: Integer; const aValue: TRVFontInfo);
  public
    constructor Create;

    function Add: TRVFontInfo;
    procedure Delete(const aIndex: Integer);
    procedure AddFont(const aName: string; const aSize: Integer; const aColor: TRVColor;
      const aBold: Boolean = False; const aItalic: Boolean = False;
      const aUnderline: Boolean = False; const aStrikeOut: Boolean = False);
    procedure AddFontEx(const aName: string; const aSize: Integer; const aColor: TRVColor;
      const aCharSet: Byte; const aBold: Boolean = False; const aItalic: Boolean = False;
      const aUnderline: Boolean = False; const aStrikeOut: Boolean = False);

    property Items[const aIndex: Integer]: TRVFontInfo read GetItem write SetItem; default;
  end;

  TRVStyle = class(TComponent)
  private
    fColor: TRVColor;
    fHoverColor: TRVColor;
    fSelColor: TRVColor;
    fSelTextColor: TRVColor;
    fCursor: Integer;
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
    property JumpCursor: Integer read fCursor write fCursor default -21;
    property Color: TRVColor read fColor write fColor;
    property HoverColor: TRVColor read fHoverColor write fHoverColor;
    property FullRedraw: Boolean read fFullRedraw write fFullRedraw default False;
    property SelColor: TRVColor read fSelColor write fSelColor;
    property SelTextColor: TRVColor read fSelTextColor write fSelTextColor;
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
    fBorderColor: TRVColor;
    fHeaderBgColor: TRVColor;
    fEvenRowBgColor: TRVColor;
    fOddRowBgColor: TRVColor;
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
    property BorderColor: TRVColor read fBorderColor write fBorderColor;
    property HeaderBgColor: TRVColor read fHeaderBgColor write fHeaderBgColor;
    property EvenRowBgColor: TRVColor read fEvenRowBgColor write fEvenRowBgColor;
    property OddRowBgColor: TRVColor read fOddRowBgColor write fOddRowBgColor;
    property CellPaddingH: Integer read fCellPaddingH write fCellPaddingH;
    property CellPaddingV: Integer read fCellPaddingV write fCellPaddingV;

    property TotalHeight: Integer read fTotalHeight;
    property TotalWidth: Integer read fTotalWidth;
    property ColumnWidth[const aIndex: Integer]: Integer read GetColumnWidth write SetColumnWidth;
  end;

const
  // Специальное значение "цвет не задан" (совместимо с VCL clNone = $1FFFFFFF)
  rvclNone = TRVColor($1FFFFFFF);

type
  // Абстракция поверхности отрисовки (VCL / FMX / Принтер / Тесты)

  TRVRenderTarget = class
  public
    function ScaleX(const aScreenPixels: Integer): Integer; virtual; abstract;
    function ScaleY(const aScreenPixels: Integer): Integer; virtual; abstract;
    procedure SetFont(const aFontInfo: TRVFontInfo; const aColorOverride: TRVColor = rvclNone); virtual; abstract;
    procedure GetFontMetrics(var aAscent, aDescent, aExternalLeading: Integer); virtual; abstract;
    procedure MeasureText(const aText: string; const aMaxWidth: Integer; var aFitCount, aTextWidth, aTextHeight: Integer); virtual; abstract;
    function GetTextWidth(const aText: string): Integer; virtual; abstract;
    procedure DrawText(const aX, aY: Integer; const aText: string; const aBgColor: TRVColor; const aTransparent: Boolean); virtual; abstract;
    procedure GetObjectSize(const aStyleNo: Integer; const aObj: TPersistent; const aImgNo: Integer; var aWidth, aHeight: Integer); virtual; abstract;
    procedure DrawGraphic(const aX, aY, aWidth, aHeight: Integer; const aGraphic: TPersistent); virtual; abstract;
    procedure DrawImageList(const aX, aY, aWidth, aHeight: Integer; const aImageList: TPersistent; const aImageIndex: Integer; const aSelected: Boolean; const aSelColor: TRVColor); virtual; abstract;
    procedure DrawLine(const aX1, aY1, aX2, aY2: Integer; const aColor: TRVColor); virtual; abstract;
    procedure FillRect(const aRect: TRect; const aColor: TRVColor); virtual; abstract;
  end;

  // Единый движок вёрстки, пагинации и отрисовки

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
    fClonedItems: TObjectList;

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

    procedure ShareItemsFrom(const aSource: TRVLayoutEngine);
    procedure ClearTemporal;
    procedure Clear;

    procedure Format(const aTarget: TRVRenderTarget; const aAreaWidth, aStartItem: Integer; var aBaseline: Integer);
    procedure Render(const aTarget: TRVRenderTarget; const aClipRect: TRect; const aOffsetX, aOffsetY: Integer; const aState: TRVRenderState);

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

// Вспомогательные HTML-функции для экспорта
function RVMakeHTMLStr(const aText: string): string;
function RVColorToHTML(const aRGBColor: TRVColor): string;
function RVGetHTMLFontSize(const aPoints: Integer): Integer;
function RVOpenFontTag(const aFont, aNormalFont: TRVFontInfo; const aRGBColor: TRVColor; const aRelative: Boolean): string;
function RVCloseFontTag(const aFont, aNormalFont: TRVFontInfo; const aRelative: Boolean): string;

implementation

{ Вспомогательные HTML-функции }

function RVMakeHTMLStr(const aText: string): string;
begin
  Result := StringReplace(aText, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '  ', '&nbsp; ', [rfReplaceAll]);
end;

function RVColorToHTML(const aRGBColor: TRVColor): string;
var
  lHex: string;
begin
  lHex := IntToHex(aRGBColor and $00FFFFFF, 6);
  lHex := Copy(lHex, 5, 2) + Copy(lHex, 3, 2) + Copy(lHex, 1, 2);
  Result := '"#' + lHex + '"';
end;

function RVGetHTMLFontSize(const aPoints: Integer): Integer;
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

function RVOpenFontTag(const aFont, aNormalFont: TRVFontInfo; const aRGBColor: TRVColor; const aRelative: Boolean): string;
var
  lTag: string;
begin
  lTag := '<FONT size=' + IntToStr(RVGetHTMLFontSize(aFont.Size)) +
          ' color=' + RVColorToHTML(aRGBColor) + ' face="' + aFont.FontName + '">';
  if aRelative and Assigned(aNormalFont) then
  begin
    if not aFont.Bold and aNormalFont.Bold then lTag := lTag + '</B>';
    if not aFont.Italic and aNormalFont.Italic then lTag := lTag + '</I>';
    if not aFont.Underline and aNormalFont.Underline then lTag := lTag + '</U>';
    if not aFont.StrikeOut and aNormalFont.StrikeOut then lTag := lTag + '</S>';
    if aFont.Bold and not aNormalFont.Bold then lTag := lTag + '<B>';
    if aFont.Italic and not aNormalFont.Italic then lTag := lTag + '<I>';
    if aFont.Underline and not aNormalFont.Underline then lTag := lTag + '<U>';
    if aFont.StrikeOut and not aNormalFont.StrikeOut then lTag := lTag + '<S>';
  end
  else
  begin
    if aFont.Bold then lTag := lTag + '<B>';
    if aFont.Italic then lTag := lTag + '<I>';
    if aFont.Underline then lTag := lTag + '<U>';
    if aFont.StrikeOut then lTag := lTag + '<S>';
  end;
  Result := lTag;
end;

function RVCloseFontTag(const aFont, aNormalFont: TRVFontInfo; const aRelative: Boolean): string;
var
  lTag: string;
begin
  lTag := '';
  if aRelative and Assigned(aNormalFont) then
  begin
    if aFont.Bold and not aNormalFont.Bold then lTag := lTag + '</B>';
    if aFont.Italic and not aNormalFont.Italic then lTag := lTag + '</I>';
    if aFont.Underline and not aNormalFont.Underline then lTag := lTag + '</U>';
    if aFont.StrikeOut and not aNormalFont.StrikeOut then lTag := lTag + '</S>';
    if not aFont.Bold and aNormalFont.Bold then lTag := lTag + '<B>';
    if not aFont.Italic and aNormalFont.Italic then lTag := lTag + '<I>';
    if not aFont.Underline and aNormalFont.Underline then lTag := lTag + '<U>';
    if not aFont.StrikeOut and aNormalFont.StrikeOut then lTag := lTag + '<S>';
  end
  else
  begin
    if aFont.Bold then lTag := lTag + '</B>';
    if aFont.Italic then lTag := lTag + '</I>';
    if aFont.Underline then lTag := lTag + '</U>';
    if aFont.StrikeOut then lTag := lTag + '</S>';
  end;
  Result := lTag + '</FONT>';
end;

{ TRVFontInfo }

constructor TRVFontInfo.Create(aCollection: TCollection);
begin
  inherited Create(aCollection);
  fFontName := 'Arial';
  fSize := 10;
  fColor := $00000000;
  fBold := False;
  fItalic := False;
  fUnderline := False;
  fStrikeOut := False;
  fCharSet := 1; // DEFAULT_CHARSET
end;

procedure TRVFontInfo.Assign(aSource: TPersistent);
begin
  if aSource is TRVFontInfo then
  begin
    fFontName := TRVFontInfo(aSource).fFontName;
    fSize := TRVFontInfo(aSource).fSize;
    fColor := TRVFontInfo(aSource).fColor;
    fBold := TRVFontInfo(aSource).fBold;
    fItalic := TRVFontInfo(aSource).fItalic;
    fUnderline := TRVFontInfo(aSource).fUnderline;
    fStrikeOut := TRVFontInfo(aSource).fStrikeOut;
    fCharSet := TRVFontInfo(aSource).fCharSet;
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

procedure TRVFontInfos.AddFont(const aName: string; const aSize: Integer; const aColor: TRVColor;
  const aBold, aItalic, aUnderline, aStrikeOut: Boolean);
var
  lItem: TRVFontInfo;
begin
  lItem := Add;
  lItem.FontName := aName;
  lItem.Size := aSize;
  lItem.Color := aColor;
  lItem.Bold := aBold;
  lItem.Italic := aItalic;
  lItem.Underline := aUnderline;
  lItem.StrikeOut := aStrikeOut;
end;

procedure TRVFontInfos.AddFontEx(const aName: string; const aSize: Integer; const aColor: TRVColor;
  const aCharSet: Byte; const aBold, aItalic, aUnderline, aStrikeOut: Boolean);
var
  lItem: TRVFontInfo;
begin
  lItem := Add;
  lItem.FontName := aName;
  lItem.Size := aSize;
  lItem.Color := aColor;
  lItem.CharSet := aCharSet;
  lItem.Bold := aBold;
  lItem.Italic := aItalic;
  lItem.Underline := aUnderline;
  lItem.StrikeOut := aStrikeOut;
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
  fCursor := -21; // crHandPoint
  fColor := $00FFFFFF;
  fHoverColor := rvclNone;
  fSelColor := $00D77800;
  fSelTextColor := $00FFFFFF;
  fTextStyles := TRVFontInfos.Create;

  for i := 0 to LAST_DEFAULT_STYLE_NO do
  begin
    lFontInfo := fTextStyles.Add;
    case i of
      rvsHeading:
        begin
          lFontInfo.Bold := True;
          lFontInfo.Color := $00FF0000;
        end;
      rvsSubheading:
        begin
          lFontInfo.Bold := True;
          lFontInfo.Color := $00800000;
        end;
      rvsKeyword:
        begin
          lFontInfo.Italic := True;
          lFontInfo.Color := $00000080;
        end;
      rvsJump1, rvsJump2:
        begin
          lFontInfo.Underline := True;
          lFontInfo.Color := $00008000;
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
      lIni.WriteInteger(aSection, 'FontSize' + IntToStr(i), fTextStyles[i].Size);
      lIni.WriteInteger(aSection, 'FontColor' + IntToStr(i), Integer(fTextStyles[i].Color));
      lIni.WriteInteger(aSection, 'FontCharSet' + IntToStr(i), fTextStyles[i].CharSet);
      lIni.WriteBool(aSection, 'FontBold' + IntToStr(i), fTextStyles[i].Bold);
      lIni.WriteBool(aSection, 'FontUnderline' + IntToStr(i), fTextStyles[i].Underline);
      lIni.WriteBool(aSection, 'FontStrikeOut' + IntToStr(i), fTextStyles[i].StrikeOut);
      lIni.WriteBool(aSection, 'FontItalic' + IntToStr(i), fTextStyles[i].Italic);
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
begin
  lIni := TMemIniFile.Create(aFileName);
  try
    fColor := TRVColor(lIni.ReadInteger(aSection, 'Color', Integer($00FFFFFF)));
    fHoverColor := TRVColor(lIni.ReadInteger(aSection, 'HoverColor', Integer(rvclNone)));
    fSelColor := TRVColor(lIni.ReadInteger(aSection, 'SelColor', Integer($00D77800)));
    fSelTextColor := TRVColor(lIni.ReadInteger(aSection, 'SelTextColor', Integer($00FFFFFF)));
    fCursor := lIni.ReadInteger(aSection, 'JumpCursor', -21);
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
      fTextStyles[i].Size := lIni.ReadInteger(aSection, 'FontSize' + IntToStr(i), 10);
      fTextStyles[i].Color := TRVColor(lIni.ReadInteger(aSection, 'FontColor' + IntToStr(i), 0));
      fTextStyles[i].CharSet := lIni.ReadInteger(aSection, 'FontCharSet' + IntToStr(i), 1);
      fTextStyles[i].Bold := lIni.ReadBool(aSection, 'FontBold' + IntToStr(i), False) or
        (lIni.ReadString(aSection, 'FontBold' + IntToStr(i), 'No') = 'Yes');
      fTextStyles[i].Underline := lIni.ReadBool(aSection, 'FontUnderline' + IntToStr(i), False) or
        (lIni.ReadString(aSection, 'FontUnderline' + IntToStr(i), 'No') = 'Yes');
      fTextStyles[i].StrikeOut := lIni.ReadBool(aSection, 'FontStrikeOut' + IntToStr(i), False) or
        (lIni.ReadString(aSection, 'FontStrikeOut' + IntToStr(i), 'No') = 'Yes');
      fTextStyles[i].Italic := lIni.ReadBool(aSection, 'FontItalic' + IntToStr(i), False) or
        (lIni.ReadString(aSection, 'FontItalic' + IntToStr(i), 'No') = 'Yes');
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
  fBorderColor := $00D8D0C8;
  fHeaderBgColor := $00F3EFEA;
  fEvenRowBgColor := rvclNone;
  fOddRowBgColor := $00FAF8F6;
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
  fClonedItems := TObjectList.Create(True);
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

procedure TRVLayoutEngine.ShareItemsFrom(const aSource: TRVLayoutEngine);
var
  i: Integer;
  lSrcItem, lCopyItem: TRVItem;
  lCopyTable: TRVTableItem;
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

  if Assigned(aSource) then
  begin
    for i := 0 to aSource.fItems.Count - 1 do
    begin
      lSrcItem := aSource.Items[i];
      if lSrcItem.StyleNo = rvsTable then
      begin
        lCopyTable := TRVTableItem.Create;
        lCopyTable.Assign(lSrcItem.Obj);
        lCopyItem := TRVItem.Create;
        lCopyItem.StyleNo := rvsTable;
        lCopyItem.Obj := lCopyTable;
        lCopyItem.OwnsObj := True;
        fItems.Add(lCopyItem);
        fClonedItems.Add(lCopyItem);
      end
      else
        fItems.Add(lSrcItem);
    end;
    fStyle := aSource.fStyle;
    fLeftMargin := aSource.fLeftMargin;
    fRightMargin := aSource.fRightMargin;
    fDisplayOptions := aSource.fDisplayOptions;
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
  lJump: TRVJumpInfo;
  lDrawItem: TRVDrawItem;
begin
  for i := 0 to fJumps.Count - 1 do
  begin
    lJump := Jumps[i];
    lDrawItem := DrawItems[lJump.DrawItemNo];
    lJump.Bounds := Bounds(lDrawItem.Left, lDrawItem.Top, lDrawItem.Width, lDrawItem.Height);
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
begin
  lItem := Items[aItemNo];
  case lItem.StyleNo of
    rvsComponent:
      begin
        aTarget.GetObjectSize(rvsComponent, lItem.Obj, 0, lCtrlW, lCtrlH);
        lCtrlW := aTarget.ScaleX(lCtrlW);
        lCtrlH := aTarget.ScaleY(lCtrlH);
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
        aTarget.GetObjectSize(lItem.StyleNo, lItem.Obj, lItem.ImgNo, lCtrlW, lCtrlH);
        lCtrlW := aTarget.ScaleX(lCtrlW);
        lCtrlH := aTarget.ScaleY(lCtrlH);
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
        aTarget.GetObjectSize(rvsPicture, lItem.Obj, 0, lCtrlW, lCtrlH);
        lCtrlW := aTarget.ScaleX(lCtrlW);
        lCtrlH := aTarget.ScaleY(lCtrlH);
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
        lReduce := (Int64(lExcess) * aTable.ColumnWidth[c]) div lSumW;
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
  lBgColor: TRVColor;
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

      lBgColor := rvclNone;
      if aSelected then
        lBgColor := fStyle.SelColor
      else if Assigned(lCell) and lCell.IsHeader then
        lBgColor := aTable.HeaderBgColor
      else if (r mod 2 = 0) and (aTable.OddRowBgColor <> rvclNone) then
        lBgColor := aTable.OddRowBgColor
      else if (r mod 2 = 1) and (aTable.EvenRowBgColor <> rvclNone) then
        lBgColor := aTable.EvenRowBgColor;

      if lBgColor <> rvclNone then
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

            aTarget.DrawText(lDrawX, lDrawY, lSpan.Text, rvclNone, True);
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
            aTarget.DrawText(lDrawX, lDrawY, lChunk, rvclNone, True);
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

procedure TRVLayoutEngine.Paginate(const aPageHeight: Integer; const aPages: TObjectList);
var
  lPage: TRVPageInfo;
  i, j, lNextNewLine, lStartY: Integer;
  lDrawItem1, lDrawItem2, lDrawItem3: TRVDrawItem;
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
    lDrawItem1 := DrawItems[i];
    if lDrawItem1.Top + lDrawItem1.Height > lStartY + aPageHeight then
    begin
      lNextNewLine := i;

      for j := i downto 0 do
      begin
        lDrawItem2 := DrawItems[j];
        if (j <> i) and (lDrawItem2.Top + lDrawItem2.Height <= lDrawItem1.Top) then
          Break;

        lNextNewLine := j;
      end;

      if lNextNewLine = TRVPageInfo(aPages[aPages.Count - 1]).StartDrawItem then
        Inc(lNextNewLine);

      if lNextNewLine < fDrawItems.Count then
      begin
        lDrawItem2 := DrawItems[lNextNewLine];
        lStartY := lDrawItem2.Top;

        for j := lNextNewLine + 1 to fDrawItems.Count - 1 do
        begin
          lDrawItem3 := DrawItems[j];

          if lDrawItem3.Top >= lDrawItem2.Top + lDrawItem2.Height then
            Break;

          if lDrawItem3.Top < lStartY then
            lStartY := lDrawItem3.Top;
        end;

        TRVPageInfo(aPages[aPages.Count - 1]).EndDrawItem := lNextNewLine - 1;

        lPage := TRVPageInfo.Create;
        lPage.StartDrawItem := lNextNewLine;
        lPage.StartY := lStartY;
        aPages.Add(lPage);
      end;

      i := lNextNewLine;
    end
    else
      Inc(i);
  end;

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
        Dec(Result);

      Exit;
    end;

  Result := fDrawItems.Count - 1;
end;

procedure TRVLayoutEngine.Render(const aTarget: TRVRenderTarget; const aClipRect: TRect; const aOffsetX, aOffsetY: Integer; const aState: TRVRenderState);
var
  lItem: TRVItem;
  lTextColor: TRVColor;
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

      if lHoverNow and (fStyle.HoverColor <> rvclNone) then
        lTextColor := fStyle.HoverColor
      else
        lTextColor := fStyle.TextStyles[lStyleNo].Color;

      if (aState.SelStartDrawItem = -1) or (aState.SelStartDrawItem > i) or (aState.SelEndDrawItem < i) then
      begin
        aTarget.SetFont(fStyle.TextStyles[lStyleNo], lTextColor);
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, lFullStr, rvclNone, True);
      end
      else if ((aState.SelStartDrawItem < i) and (aState.SelEndDrawItem > i)) or
        ((aState.SelStartDrawItem = i) and (aState.SelEndDrawItem <> i) and (aState.SelStartOffs <= 1)) or
        ((aState.SelStartDrawItem <> i) and (aState.SelEndDrawItem = i) and (aState.SelEndOffs > Length(lFullStr))) then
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
        aTarget.DrawText(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, s1, rvclNone, True);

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
          aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1 + s2), lDrawItem.Top - aOffsetY, s3, rvclNone, True);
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
        aTarget.DrawText(lDrawItem.Left - aOffsetX + aTarget.GetTextWidth(s1), lDrawItem.Top - aOffsetY, s2, rvclNone, True);
      end;
    end
    else
      case lStyleNo of
        rvsPicture:
          aTarget.DrawGraphic(lDrawItem.Left - aOffsetX, lDrawItem.Top - aOffsetY, lDrawItem.Width, lDrawItem.Height - 1, lItem.Obj);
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
              lItem.Obj,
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
      end;
  end;
end;

end.