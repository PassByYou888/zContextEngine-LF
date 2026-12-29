program script_engine_usage;

{ Permanent usage test for the embedded ZScript engine.

  Covers the upstream 2026-12-29 library syntax-check fix and proves the
  engine is actually used in this repository:
    1. standalone pure-unit library syntax check with a uses dependency,
       external/forward declarations and multi-name class fields;
    2. main program missing its main begin block is rejected with diagnostics;
    3. a script is loaded, its Run method executed, and its global is read back. }

{$mode delphi}{$H+}

uses
  SysUtils, Classes, Variants, Z.PascalScript.Engine;

var
  Failures: Integer = 0;

procedure Check(const AOk: Boolean; const AName: string);
begin
  if AOk then
    WriteLn('PASS ', AName)
  else
  begin
    Inc(Failures);
    WriteLn('FAIL ', AName);
  end;
end;

function OneLine(const S: string): string;
begin
  Result := StringReplace(Trim(S), #13#10, ' | ', [rfReplaceAll]);
  Result := StringReplace(Result, #10, ' | ', [rfReplaceAll]);
end;

function CheckLibraryUsage(const AWorkDir: string): Boolean;
var
  depFile: string;
  e: TZPascalScriptEngine;
  src, report: string;
begin
  depFile := IncludeTrailingPathDelimiter(AWorkDir) + 'UDep.pas';
  with TStringList.Create do
  try
    Text :=
      'unit UDep;' + #10 +
      'interface' + #10 +
      'type' + #10 +
      '  TPoint = class' + #10 +
      '  public' + #10 +
      '    X, Y: Integer;' + #10 +
      '  end;' + #10 +
      'implementation' + #10 +
      'end.' + #10;
    SaveToFile(depFile);
  finally
    Free;
  end;

  src :=
    'unit DemoLib;' + #10 +
    'uses UDep;' + #10 +
    'interface' + #10 +
    'type' + #10 +
    '  TPair = class' + #10 +
    '  public' + #10 +
    '    X, Y: Integer;' + #10 +
    '    procedure Reset;' + #10 +
    '  end;' + #10 +
    'function Add(A, B: Integer): Integer; stdcall;' + #10 +
    'procedure ResetPoint(P: TPoint); forward;' + #10 +
    'implementation' + #10 +
    'procedure TPair.Reset;' + #10 +
    'begin' + #10 +
    '  X := 0;' + #10 +
    '  Y := 0;' + #10 +
    'end;' + #10 +
    'function Add(A, B: Integer): Integer; stdcall; external ''demo.dll'' name ''Add'';' + #10 +
    'procedure ResetPoint(P: TPoint);' + #10 +
    'begin' + #10 +
    '  P.X := 0;' + #10 +
    '  P.Y := 0;' + #10 +
    'end;' + #10 +
    'end.' + #10;

  e := TZPascalScriptEngine.Create;
  try
    e.AddUnitSearchPath(AWorkDir);
    Result := e.CheckSyntax(src, report);
    WriteLn('library clean=', Result, ' report=', OneLine(report));
    Check(Result and (report = ''), 'pure library syntax check with uses dependency');
  finally
    e.Free;
  end;
end;

function CheckMissingMainBegin: Boolean;
var
  e: TZPascalScriptEngine;
  src, report: string;
  broken: Boolean;
begin
  src :=
    'program NoMain;' + #10 +
    'procedure Helper;' + #10 +
    'begin' + #10 +
    'end;' + #10 +
    'end.' + #10;
  e := TZPascalScriptEngine.Create;
  try
    broken := not e.CheckSyntax(src, report);
    WriteLn('missing-main clean=', not broken, ' report=', OneLine(report));
    Check(broken and (Pos('program requires main begin block', report) > 0),
      'program without main begin is rejected');
    Result := broken and (Pos('program requires main begin block', report) > 0);
  finally
    e.Free;
  end;
end;

function CheckRuntimeExecution: Boolean;
var
  e: TZPascalScriptEngine;
  src, value: string;
  loaded, ran: Boolean;
begin
  src :=
    'program UsageProgram;' + #10 +
    'var Seed: Integer;' + #10 +
    'procedure Run;' + #10 +
    'begin' + #10 +
    '  Seed := Seed * 2 + 5;' + #10 +
    'end;' + #10 +
    'begin' + #10 +
    'end.' + #10;
  e := TZPascalScriptEngine.Create;
  try
    e.SetGlobal('Seed', 10);
    loaded := e.Load(src);
    if not loaded then
      WriteLn('runtime load error=', OneLine(e.LastError));
    ran := loaded and e.Run('Run');
    value := VarToStr(e.GetGlobal('Seed'));
    WriteLn('runtime loaded=', loaded, ' ran=', ran, ' Seed=', value,
      ' error=', OneLine(e.LastError));
    Check(loaded and ran and (value = '25') and (e.LastError = ''),
      'load, run and read back script global');
    Result := loaded and ran and (value = '25') and (e.LastError = '');
  finally
    e.Free;
  end;
end;

var
  workDir, depFile: string;
begin
  workDir := IncludeTrailingPathDelimiter(GetTempDir) +
    'zcontext_script_engine_usage_' + FormatDateTime('yyyymmddhhnnsszzz', Now);
  ForceDirectories(workDir);
  try
    CheckLibraryUsage(workDir);
    CheckMissingMainBegin;
    CheckRuntimeExecution;
  finally
    depFile := IncludeTrailingPathDelimiter(workDir) + 'UDep.pas';
    if FileExists(depFile) then DeleteFile(depFile);
    RemoveDir(workDir);
  end;
  if Failures = 0 then
  begin
    WriteLn('RESULT OK');
    Halt(0);
  end;
  WriteLn('RESULT FAILURES=', Failures);
  Halt(1);
end.