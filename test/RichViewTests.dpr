program RichViewTests;

uses
  Forms,
  TestFramework,
  GUITestRunner,
  TextTestRunner,
  RichViewCore in '..\src\RichViewCore.pas',
  uTestRichViewCore in 'uTestRichViewCore.pas';

{$R *.res}

begin
  Application.Initialize;
  if IsConsole then
    TextTestRunner.RunRegisteredTests
  else
    GUITestRunner.RunRegisteredTests;
end.