unit RichViewReg;

interface

uses
  Classes, RichViewCore;

procedure Register;

implementation

{$R RichViewIcons.res}

procedure Register;
begin
  RegisterComponents('RichView', [TRichView, TRVStyle, TRVPrint]);
end;

end.