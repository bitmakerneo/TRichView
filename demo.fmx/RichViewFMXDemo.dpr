program RichViewFMXDemo;

uses
  System.StartUpCopy,
  FMX.Forms,
  uMainFMX in 'uMainFMX.pas' {frmFMXForm};

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TfrmFMXForm, frmFMXForm);
  Application.Run;
end.