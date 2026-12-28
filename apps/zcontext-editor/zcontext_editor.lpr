program zcontext_editor;

{ zContextEngine v2 editor: Lazarus/FPC LCL desktop front-end.

  Usage:
    zcontext_editor [v2_project_dir]
    zcontext_editor --smoke <v2_project_dir> [--result=file] }

{$mode delphi}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils, Classes, zcontext_editor.main;
{$R *.res}

procedure DumpStartupError(E: Exception);
var
  sl: TStringList;
  fn: string;
  ft: TextFile;
begin
  fn := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'zcontext_editor_error.log';
  sl := TStringList.Create;
  try
    sl.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
    sl.Add(E.ClassName + ': ' + E.Message);
    sl.SaveToFile(fn);
  finally
    sl.Free;
  end;
  try
    AssignFile(ft, fn + '.bt');
    Rewrite(ft);
    DumpExceptionBackTrace(ft);
    CloseFile(ft);
  except
  end;
end;

type
  TAppErrorHandler = class
    procedure Handle(Sender: TObject; E: Exception);
  end;

procedure TAppErrorHandler.Handle(Sender: TObject; E: Exception);
begin
  DumpStartupError(E);
  Application.Terminate;
end;

var
  ErrHandler: TAppErrorHandler;

var
  i: Integer;
  s: string;
begin
  { FPC/LazUtils on Windows: the very first WideCompareText call can raise a
    stale-OS-error exception before the NLS state is primed. Swallow it once. }
  try
    WideCompareText('a', 'b');
  except
  end;
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  ErrHandler := TAppErrorHandler.Create;
  Application.OnException := ErrHandler.Handle;
  try
    Application.CreateForm(TMainForm, MainForm);
  except
    on E: Exception do
    begin
      DumpStartupError(E);
      Halt(2);
    end;
  end;
  i := 1;
  while i <= ParamCount do
  begin
    s := ParamStr(i);
    if (s = '--smoke') and (i + 1 <= ParamCount) then
    begin
      MainForm.SmokeDir := ParamStr(i + 1);
      Inc(i);
    end
    else if Copy(s, 1, 9) = '--result=' then
      MainForm.SmokeResultFile := Copy(s, 10, MaxInt)
    else if s = '--smoke-save' then
      MainForm.SmokeSaveTest := True
    else if s = '--open-templates-battle' then
      MainForm.AutoOpenTemplateKind := 1
    else if s = '--open-templates-mini' then
      MainForm.AutoOpenTemplateKind := 2
    else if s = '--open-templates-interact' then
      MainForm.AutoOpenTemplateKind := 3;
    Inc(i);
  end;
  Application.Run;
end.