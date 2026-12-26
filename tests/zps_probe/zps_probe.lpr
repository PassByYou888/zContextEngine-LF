program zps_probe;

{$mode delphi}{$H+}

uses SysUtils, Classes, Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.Parsing,
  Z.PascalScript.Native, Z.PascalScript.Engine,
  Z.ContextEngine.ScriptHost;

procedure TryLoad(const tag, src: string);
var
  e: TZPascalScriptEngine;
  ok: Boolean;
begin
  e := TZPascalScriptEngine.Create;
  try
    e.RegisterHostModule(@ZPSRegisterContextScriptHost);
    ok := e.Load(src);
    WriteLn('[', tag, '] len=', Length(src), ' ok=', ok, ' err=', e.LastError);
  finally
    e.Free;
  end;
end;

procedure RunCase(const tag, body: string);
var
  src: string;
begin
  src := 'unit t1; interface implementation procedure Run; var g: TContextGameHost; ' +
    'begin ' + body + ' end; end.';
  TryLoad(tag, src);
end;

var
  sl: TStringList;
begin
  if ParamCount >= 1 then
  begin
    sl := TStringList.Create;
    try
      sl.LoadFromFile(ParamStr(1));
      sl.LineBreak := #10;
      TryLoad('file:' + ParamStr(1), sl.Text);
    finally
      sl.Free;
    end;
    Halt(0);
  end;
  RunCase('var-method', 'g := HostGame; g.NM(''x'');');
  RunCase('chain-fn-arg', 'HostGame().NM(''x'');');
  RunCase('chain-fn-prop', 'g := HostGame; g.NM(''x'').AsDouble := 1.0;');
  RunCase('prop-chain-fn', 'HostGame().Engine.NumberIsOpen(nil);');
  RunCase('host-fn-uv', 'UVSet(g, ''k'', 1);');
  TryLoad('cn-inline', 'unit t; interface implementation procedure Run; var s:string; begin s:=''已完成''; end; end.');
  RunCase('datedouble', 'g := HostGame; TRUNC(DateYearOf(g.NM(''x'').AsDouble));');
  RunCase('func-result', 'end; function F: Integer; begin Result := (1-2)+1; end; procedure Run2; begin');
end.