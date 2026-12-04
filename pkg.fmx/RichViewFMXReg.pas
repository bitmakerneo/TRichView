unit RichViewFMXReg;

interface

uses
  System.Classes, RichViewCoreFMX;

procedure Register;

implementation

{$R RichViewIconsFMX.res}

procedure Register;
begin
  RegisterComponents('RichView FMX', [TRichViewFMX, TRVStyleFMX, TRVPrintFMX]);
end;

end.