program GenerateRichViewIcons;

{$APPTYPE CONSOLE}

uses
  Windows,
  Classes,
  Graphics,
  SysUtils;

type
  TRVIconKind = (ikRichView, ikRVStyle, ikRVPrint);

procedure GenerateRichViewIconsRes(const aOutputResFileName, aSuffix: string);
const
  ICON_SIZE = 24;
  BMP_FILE_HEADER_SIZE = SizeOf(TBitmapFileHeader);
type
  TZeroBuffer = array[0..3] of Byte;

  procedure _WriteEmptyResHeader(const aStream: TStream);
  var
    lZeroPad: TZeroBuffer;
    lDWordVal: Cardinal;
  begin
    FillChar(lZeroPad, SizeOf(lZeroPad), 0);
    aStream.WriteBuffer(lZeroPad, 4);    // DataSize = 0
    lDWordVal := 32;
    aStream.WriteBuffer(lDWordVal, 4);   // HeaderSize = 32
    lDWordVal := $FFFF;
    aStream.WriteBuffer(lDWordVal, 4);   // Type = 0xFFFF0000
    aStream.WriteBuffer(lDWordVal, 4);   // Name = 0xFFFF0000
    aStream.WriteBuffer(lZeroPad, 4);    // DataVersion
    aStream.WriteBuffer(lZeroPad, 4);    // MemoryFlags + LanguageId
    aStream.WriteBuffer(lZeroPad, 4);    // Version
    aStream.WriteBuffer(lZeroPad, 4);    // Characteristics
  end;

  procedure _WriteResHeader(const aStream: TStream; const aDataSize: Cardinal; const aResName: string);
  var
    lWName: WideString;
    lHeaderSize, lNameBytes, lPadBytes: Cardinal;
    lZeroPad: TZeroBuffer;
    lWType, lWId: Word;
    lDWordVal: Cardinal;
    lWordVal: Word;
  begin
    FillChar(lZeroPad, SizeOf(lZeroPad), 0);
    lWName := UpperCase(aResName);
    lNameBytes := (Length(lWName) + 1) * SizeOf(WideChar);
    // Тип ресурса = RT_BITMAP (2), Имя = Unicode-строка
    lHeaderSize := 4 + 4 + 2 + 2 + lNameBytes;
    lPadBytes := (4 - (lHeaderSize mod 4)) mod 4;
    lHeaderSize := lHeaderSize + lPadBytes + 4 + 2 + 2 + 4 + 4;

    aStream.WriteBuffer(aDataSize, 4);
    aStream.WriteBuffer(lHeaderSize, 4);
    lWType := $FFFF;
    lWId := 2; // RT_BITMAP
    aStream.WriteBuffer(lWType, 2);
    aStream.WriteBuffer(lWId, 2);
    aStream.WriteBuffer(PWideChar(lWName)^, lNameBytes);
    if lPadBytes > 0 then
      aStream.WriteBuffer(lZeroPad, lPadBytes);

    lDWordVal := 0;
    aStream.WriteBuffer(lDWordVal, 4); // DataVersion
    lWordVal := $1030;                 // MemoryFlags (MOVEABLE | PURE | DISCARDABLE)
    aStream.WriteBuffer(lWordVal, 2);
    lWordVal := 0;                     // LanguageId
    aStream.WriteBuffer(lWordVal, 2);
    aStream.WriteBuffer(lDWordVal, 4); // Version
    aStream.WriteBuffer(lDWordVal, 4); // Characteristics
  end;

  // TRICHVIEW - белый лист документа с синим заголовком и строками текста
  procedure _DrawRichViewIcon(const aCanvas: TCanvas);
  begin
    aCanvas.Pen.Color := clNavy;
    aCanvas.Brush.Color := clWhite;
    aCanvas.Rectangle(3, 2, 21, 22);
    aCanvas.Pen.Color := clBlue;
    aCanvas.MoveTo(6, 6); aCanvas.LineTo(18, 6);
    aCanvas.MoveTo(6, 7); aCanvas.LineTo(15, 7);
    aCanvas.Pen.Color := clWindowText;
    aCanvas.MoveTo(6, 11); aCanvas.LineTo(18, 11);
    aCanvas.MoveTo(6, 14); aCanvas.LineTo(17, 14);
    aCanvas.Pen.Color := clGreen; // ссылка
    aCanvas.MoveTo(6, 17); aCanvas.LineTo(14, 17);
  end;

  // TRVSTYLE - палитра/карточка стилей с буквой "A"
  procedure _DrawRVStyleIcon(const aCanvas: TCanvas);
  begin
    aCanvas.Pen.Color := clTeal;
    aCanvas.Brush.Color := $00FFF8F0;
    aCanvas.RoundRect(2, 3, 22, 21, 4, 4);
    aCanvas.Brush.Style := bsClear;
    aCanvas.Font.Name := 'Arial';
    aCanvas.Font.Size := 10;
    aCanvas.Font.Style := [fsBold];
    aCanvas.Font.Color := clNavy;
    aCanvas.TextOut(5, 4, 'A');
    aCanvas.Font.Style := [fsItalic];
    aCanvas.Font.Color := clMaroon;
    aCanvas.TextOut(13, 6, 'a');
  end;

  // TRVPRINT - принтер с выходящим листом
  procedure _DrawRVPrintIcon(const aCanvas: TCanvas);
  begin
    aCanvas.Pen.Color := clWindowText;
    aCanvas.Brush.Color := clWhite;
    aCanvas.Rectangle(6, 2, 18, 9);   // верхний лист
    aCanvas.Brush.Color := clSilver;
    aCanvas.Rectangle(2, 8, 22, 17);  // корпус принтера
    aCanvas.Brush.Color := clWhite;
    aCanvas.Rectangle(6, 14, 18, 22); // нижний лист
    aCanvas.Pen.Color := clGray;
    aCanvas.MoveTo(8, 17); aCanvas.LineTo(16, 17);
    aCanvas.MoveTo(8, 19); aCanvas.LineTo(14, 19);
  end;

  procedure _SaveIconToRes(const aStream: TStream; const aClassNameUpper: string; const aKind: TRVIconKind);
  var
    lBitmap: TBitmap;
    lMemStream: TMemoryStream;
    lBitmapDataSize, lPad: Cardinal;
    lZeroPad: TZeroBuffer;
  begin
    FillChar(lZeroPad, SizeOf(lZeroPad), 0);
    lBitmap := TBitmap.Create;
    try
      lBitmap.Width := ICON_SIZE;
      lBitmap.Height := ICON_SIZE;
      lBitmap.PixelFormat := pf24bit;
      // Прозрачный фон (нижний левый пиксель (0, 23) задаёт цвет маски в IDE)
      lBitmap.Canvas.Brush.Style := bsSolid;
      lBitmap.Canvas.Brush.Color := clFuchsia;
      lBitmap.Canvas.FillRect(Rect(0, 0, ICON_SIZE, ICON_SIZE));

      case aKind of
        ikRichView: _DrawRichViewIcon(lBitmap.Canvas);
        ikRVStyle:  _DrawRVStyleIcon(lBitmap.Canvas);
        ikRVPrint:  _DrawRVPrintIcon(lBitmap.Canvas);
      end;

      lMemStream := TMemoryStream.Create;
      try
        lBitmap.SaveToStream(lMemStream);
        // В формате .res после заголовка идёт BITMAPINFOHEADER + пиксели (без BITMAPFILEHEADER)
        lBitmapDataSize := lMemStream.Size - BMP_FILE_HEADER_SIZE;
        _WriteResHeader(aStream, lBitmapDataSize, aClassNameUpper);
        aStream.WriteBuffer((PAnsiChar(lMemStream.Memory) + BMP_FILE_HEADER_SIZE)^, lBitmapDataSize);
        lPad := (4 - (lBitmapDataSize mod 4)) mod 4;
        if lPad > 0 then
          aStream.WriteBuffer(lZeroPad, lPad);
      finally
        lMemStream.Free;
      end;
    finally
      lBitmap.Free;
    end;
  end;

var
  lFileStream: TFileStream;
begin
  lFileStream := TFileStream.Create(aOutputResFileName, fmCreate);
  try
    _WriteEmptyResHeader(lFileStream);
    _SaveIconToRes(lFileStream, 'TRICHVIEW' + aSuffix, ikRichView);
    _SaveIconToRes(lFileStream, 'TRVSTYLE' + aSuffix,  ikRVStyle);
    _SaveIconToRes(lFileStream, 'TRVPRINT' + aSuffix,  ikRVPrint);
  finally
    lFileStream.Free;
  end;
end;

var
  lResFileName: string;
begin
  try
    if ParamCount >= 1 then
      lResFileName := ParamStr(1)
    else
      lResFileName := ExtractFilePath(ParamStr(0)) + 'RichViewIcons.res';

    GenerateRichViewIconsRes(lResFileName, ''{aSuffix});
    WriteLn('Generated: ', lResFileName);

    lResFileName := ChangeFileExt(lResFileName, ''{Extension});
    lResFileName := lResFileName + 'FMX.res';
    GenerateRichViewIconsRes(lResFileName, 'FMX'{aSuffix});
    WriteLn('Generated: ', lResFileName);
  except
    on E: Exception do
    begin
      WriteLn(ErrOutput, 'Error: ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
