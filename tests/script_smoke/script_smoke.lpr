program script_smoke;

{ Loads a migrated v2 project, compiles all its legacy scripts on
  Z.PascalScript through TContextScriptRuntime, and optionally runs a short
  headless session.

  usage:
    script_smoke <v2_project_dir> [--run] [--play=N] [--clicknm] [--errors]
}

{$mode delphi}{$H+}

uses
  SysUtils, Classes, Variants, Math,
  Z.Core, Z.MemoryStream,
  Z.ContextEngine.V2,
  Z.ContextEngine.Interface_LIB,
  Z.ContextEngine.Node,
  Z.ContextEngine.InteractiveNode,
  Z.ContextEngine.ScriptRewriter,
  Z.ContextEngine.ScriptHost;

type
  TSmokeSink = class
    procedure PostText(Sender: TContextInterfaceDataEngine; Textinfo: string);
    procedure PostObjectText(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; Textinfo: string);
    procedure PostHighlight(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: string;
      DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostObjectHighlight(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
      LeftTextinfo, ClickText, RightTextInfo: string; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
  end;

procedure TSmokeSink.PostText(Sender: TContextInterfaceDataEngine; Textinfo: string);
begin
  WriteLn('  [text] ', Textinfo);
end;

procedure TSmokeSink.PostObjectText(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; Textinfo: string);
begin
  WriteLn('  [objtext] ', Textinfo);
end;

procedure TSmokeSink.PostHighlight(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: string;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  WriteLn('  [highlight] ', LeftTextinfo, ClickText, RightTextInfo);
end;

procedure TSmokeSink.PostObjectHighlight(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
  LeftTextinfo, ClickText, RightTextInfo: string; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  WriteLn('  [objhighlight] ', LeftTextinfo, ClickText, RightTextInfo);
end;
function U(const s: string): UTF8String;
begin
  Result := UTF8String(s);
end;

var
  dir: string;
  doRun, showNotes, clickNM: Boolean;
  i: Integer;
  dumpLib, dumpScript: Boolean;
  dumpMatch: string;
  playSteps, step: Integer;
  sink: TSmokeSink;
  n: TContextEngineNodeBase;
  note, rewritten: string;
  HaltCode: Integer;
  p: TV2Project;
  ms: TMS64;
  eng: TContextInterfaceDataEngine;
  rt: TContextScriptRuntime;
  cs: TCompiledScript;
begin
  if ParamCount < 1 then
  begin
    WriteLn('usage: script_smoke <v2_project_dir> [--run] [--errors]');
    Halt(1);
  end;
  dir := ParamStr(1);
  doRun := False;
  showNotes := False;
  dumpLib := False;
  dumpScript := False;
  dumpMatch := '';
  playSteps := 0;
  clickNM := False;
  for i := 2 to ParamCount do
  begin
    if ParamStr(i) = '--run' then doRun := True;
    if ParamStr(i) = '--errors' then showNotes := True;
    if ParamStr(i) = '--dumplib' then dumpLib := True;
    if ParamStr(i) = '--dumpscript' then dumpScript := True;
    if Copy(ParamStr(i), 1, 11) = '--dumpname=' then
      dumpMatch := Copy(ParamStr(i), 12, MaxInt);
    if ParamStr(i) = '--clicknm' then clickNM := True;
    if Copy(ParamStr(i), 1, 7) = '--play=' then
      playSteps := StrToIntDef(Copy(ParamStr(i), 8, MaxInt), 0);
  end;

  WriteLn('=== script_smoke: ', dir);
  p := TV2Project.Create;
  ms := TMS64.Create;
  eng := nil;
  rt := nil;
  try
    p.LoadJsonFile(U(dir + '\project.json'));
    WriteLn('project title=', p.Title, ' scriptUnits=', p.ScriptUnits.Count);
    if dumpLib then
    begin
      if p.ScriptUnits.Count > 0 then
      begin
        rewritten := RewriteLegacyLibraryUnit(
          string(TV2ScriptUnit(p.ScriptUnits[0]).Source.Text), nil, note);
        WriteLn('--- rewritten library ---');
        WriteLn(rewritten);
        WriteLn('--- notes: ', note);
      end;
      HaltCode := 0;
      Exit;
    end;
    p.Pack(U(dir + '\resources'), ms);
    ms.Position := 0;
    eng := TContextInterfaceDataEngine.Create(ms);
    rt := TContextScriptRuntime.Create(eng, p);
    rt.Build;
    WriteLn('build: ', rt.Summary);
    if dumpMatch <> '' then
    begin
      for i := 0 to rt.Scripts.Count - 1 do
      begin
        cs := TCompiledScript(rt.Scripts[i]);
        if Pos(dumpMatch, cs.Name) > 0 then
        begin
          WriteLn('=== SCRIPT ', cs.Name, ' ok=', cs.LoadOk, ' err=', cs.LoadError);
          WriteLn('--- ORIGINAL ---');
          WriteLn(cs.OriginalSource);
          WriteLn('--- REWRITTEN ---');
          WriteLn(cs.RewrittenSource);
        end;
      end;
    end;

    if showNotes then
    begin
      for i := 0 to rt.Notes.Count - 1 do
        WriteLn('  note: ', rt.Notes[i]);
    end;
    if rt.Errors.Count > 0 then
    begin
      WriteLn('--- ERRORS (', rt.Errors.Count, ') ---');
      for i := 0 to Min(rt.Errors.Count, 60) - 1 do
        WriteLn('  ', rt.Errors[i]);
    end;

    if doRun then
    begin
      sink := TSmokeSink.Create;
      eng.OnPostTextInfo := sink.PostText;
      eng.OnPostObjectTextInfo := sink.PostObjectText;
      eng.OnPostHighlightText := sink.PostHighlight;
      eng.OnPostObjectHighlightText := sink.PostObjectHighlight;
      eng.Install;
      eng.Loaded;
      eng.Update;
      WriteLn('run: loaded. interactive=', eng.Interactive <> nil);
      if eng.Interactive <> nil then
        WriteLn('  interactive path=', eng.Interactive.Path,
          ' textLen=', Length(eng.InteractiveText));
      if eng.InteractiveText <> '' then
        WriteLn('  [screen] ', eng.InteractiveText);
      WriteLn('  after loaded/update: ', rt.Summary);
      if clickNM then
      begin
        WriteLn('clicknm: numbers=', rt.NumberCount);
        for step := 0 to Min(rt.NumberCount, 30) - 1 do
          if rt.NumberByIndex(step) <> nil then
          begin
            try
              rt.NumberByIndex(step).DoClick;
            except
              on E: Exception do
                WriteLn('clicknm exception ', step, ': ', E.Message);
            end;
          end;
        WriteLn('  after clicknm: ', rt.Summary);
      end;
      for step := 1 to playSteps do
      begin
        if eng.InteractiveSubList.Count = 0 then
        begin
          WriteLn('play: no choices at step ', step);
          Break;
        end;
        n := TContextEngineNodeBase(eng.InteractiveSubList[0]);
        WriteLn('play step ', step, ' path=', eng.Interactive.Path,
          ' choices=', eng.InteractiveSubList.Count,
          ' click=', n.Text);
        eng.Click(n);
        eng.Progress(0.05);
        eng.Update;
        if eng.InteractiveText <> '' then
          WriteLn('  [screen] ', eng.InteractiveText);
      end;
      if playSteps > 0 then
        WriteLn('  after play: ', rt.Summary);
      for i := 0 to Min(rt.Errors.Count, 20) - 1 do
        WriteLn('  err: ', rt.Errors[rt.Errors.Count - 1 - i]);
    end;

    if rt.Errors.Count > 0 then
      HaltCode := 2
    else
      HaltCode := 0;
  finally
    rt.Free;
    eng.Free;
    ms.Free;
    p.Free;
  end;
  if HaltCode <> 0 then
    Halt(HaltCode);
end.
