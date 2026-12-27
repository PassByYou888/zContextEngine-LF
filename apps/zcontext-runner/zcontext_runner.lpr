program zcontext_runner;

{ Generic context engine runner: Lazarus/FPC LCL desktop front-end.

  Usage:
    zcontext_runner [v2_project_or_ctxpkg]
    zcontext_runner --smoke <path> [--steps=N] [--save=file] [--result=file] }

{$mode delphi}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, SysUtils, zcontext_runner.main;
{$R *.res}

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
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.