program zcontext_editor;

{ zContextEngine v2 editor: Lazarus/FPC LCL desktop front-end.

  Usage:
    zcontext_editor [v2_project_dir]
    zcontext_editor --smoke <v2_project_dir> [--result=file] }

{$mode delphi}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils, zcontext_editor.main;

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
  Application.Scaled := False;
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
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
      MainForm.SmokeSaveTest := True;
    Inc(i);
  end;
  Application.Run;
end.