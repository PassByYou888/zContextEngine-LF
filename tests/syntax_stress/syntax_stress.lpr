program syntax_stress;

{ Parser mutation stress probe for the embedded ZScript engine.
  usage:
    syntax_stress --check <file.zps>
    syntax_stress --stress <file.zps> [workers]
}

{$mode delphi}{$H+}

uses
  SysUtils, Classes, Windows, Z.PascalScript.Engine;

type
  TCase = record
    Tag: string;
    Src: string;
  end;

var
  Cases: array of TCase;
  CaseCount: Integer = 0;
  NextIndex: Integer = 0;
  Lock: TRTLCriticalSection;
  FinishedCount: Integer = 0;
  SlowCount: Integer = 0;
  MaxMs: Int64 = 0;
  MaxTag: string = '';
  EngineErrors: Integer = 0;

function CheckOne(const ASrc: string; out AOk: Boolean; out AReport: string): Int64;
var
  e: TZPascalScriptEngine;
  t0: Int64;
begin
  t0 := GetTickCount64;
  AOk := False;
  AReport := '';
  e := TZPascalScriptEngine.Create;
  try
    try
      AOk := e.CheckSyntax(ASrc, AReport);
    except
      on Ex: Exception do
        AReport := 'EXCEPTION: ' + Ex.Message;
    end;
  finally
    e.Free;
  end;
  Result := GetTickCount64 - t0;
end;

procedure RunCheck(const FileName: string);
var
  sl: TStringList;
  ok: Boolean;
  rep: string;
  ms: Int64;
begin
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FileName);
    ms := CheckOne(sl.Text, ok, rep);
    WriteLn('check ms=', ms, ' ok=', ok,
      ' report=', StringReplace(Trim(rep), #10, ' | ', [rfReplaceAll]));
  finally
    sl.Free;
  end;
end;

function NormalizeLF(const S: string): string;
begin
  Result := StringReplace(S, #13#10, #10, [rfReplaceAll]);
  Result := StringReplace(Result, #13, #10, [rfReplaceAll]);
end;

procedure AddCase(const Tag, AText: string);
begin
  if CaseCount >= Length(Cases) then
    SetLength(Cases, CaseCount * 2 + 32);
  Cases[CaseCount].Tag := Tag;
  Cases[CaseCount].Src := AText;
  Inc(CaseCount);
end;

type
  TWorker = class(TThread)
  protected
    procedure Execute; override;
  end;

procedure TWorker.Execute;
var
  idx: Integer;
  ok: Boolean;
  rep: string;
  ms: Int64;
  tag: string;
begin
  while True do
  begin
    EnterCriticalSection(Lock);
    try
      if NextIndex >= CaseCount then
        idx := -1
      else
      begin
        idx := NextIndex;
        Inc(NextIndex);
      end;
    finally
      LeaveCriticalSection(Lock);
    end;
    if idx < 0 then Break;
    tag := Cases[idx].Tag;
    ms := CheckOne(Cases[idx].Src, ok, rep);
    EnterCriticalSection(Lock);
    try
      Inc(FinishedCount);
      if ms > 1500 then
      begin
        Inc(SlowCount);
        WriteLn('SLOW ', tag, ' ms=', ms);
      end;
      if ms > MaxMs then
      begin
        MaxMs := ms;
        MaxTag := tag;
      end;
      if Pos('EXCEPTION:', rep) > 0 then
      begin
        Inc(EngineErrors);
        WriteLn('EXCEPTION ', tag, ': ', rep);
      end;
    finally
      LeaveCriticalSection(Lock);
    end;
  end;
end;

function SourceWithLine(ALines: TStrings; ALineIndex: Integer;
  const ANewLine: string): string;
var
  k: Integer;
begin
  Result := '';
  for k := 0 to ALines.Count - 1 do
  begin
    if k > 0 then
      Result := Result + #10;
    if k = ALineIndex then
      Result := Result + ANewLine
    else
      Result := Result + ALines[k];
  end;
end;

procedure RunStress(const FileName: string; Workers: Integer);
var
  sl: TStringList;
  i, lines, j: Integer;
  line, trimmed, mut: string;
  threads: array of TWorker;
begin
  sl := TStringList.Create;
  try
    sl.LoadFromFile(FileName);
    sl.Text := NormalizeLF(sl.Text);
    lines := sl.Count;
    for i := 0 to lines - 1 do
    begin
      line := sl[i];
      trimmed := TrimRight(line);
      if Trim(trimmed) = '' then Continue;
      if Copy(TrimLeft(trimmed), 1, 2) = '//' then Continue;
      if Copy(TrimLeft(trimmed), 1, 1) = '{' then Continue;
      mut := Copy(trimmed, 1, Length(trimmed) - 1);
      AddCase('line' + IntToStr(i + 1) + ':drop',
        SourceWithLine(sl, i, mut));
      AddCase('line' + IntToStr(i + 1) + ':dot',
        SourceWithLine(sl, i, trimmed + '.'));
      AddCase('line' + IntToStr(i + 1) + ':paren',
        SourceWithLine(sl, i, trimmed + '('));
      if (Length(trimmed) > 0) and (trimmed[Length(trimmed)] = ';') then
        AddCase('line' + IntToStr(i + 1) + ':nosemi',
          SourceWithLine(sl, i, Copy(trimmed, 1, Length(trimmed) - 1)));
    end;
    if Workers < 1 then Workers := 4;
    InitializeCriticalSection(Lock);
    try
      SetLength(threads, Workers);
      for j := 0 to Workers - 1 do
      begin
        threads[j] := TWorker.Create(True);
        threads[j].FreeOnTerminate := False;
        threads[j].Start;
      end;
      for j := 0 to Workers - 1 do
      begin
        threads[j].WaitFor;
        threads[j].Free;
      end;
    finally
      DeleteCriticalSection(Lock);
    end;
    WriteLn(Format('RESULT total=%d finished=%d slow=%d exceptions=%d max_ms=%d max_case=%s',
      [CaseCount, FinishedCount, SlowCount, EngineErrors, MaxMs, MaxTag]));
  finally
    sl.Free;
  end;
end;

var
  workers: Integer;
begin
  if ParamCount < 2 then
  begin
    WriteLn('usage: syntax_stress --check <file> | --stress <file> [workers]');
    Halt(2);
  end;
  if ParamStr(1) = '--check' then
    RunCheck(ParamStr(2))
  else if ParamStr(1) = '--stress' then
  begin
    workers := 4;
    if ParamCount >= 3 then workers := StrToIntDef(ParamStr(3), 4);
    RunStress(ParamStr(2), workers);
  end
  else
  begin
    WriteLn('unknown mode');
    Halt(2);
  end;
end.