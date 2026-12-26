program package_probe;

{$mode delphi}{$H+}

uses
  SysUtils, Classes, Variants,
  Z.Core, Z.MemoryStream, Z.ListEngine, Z.PascalStrings, Z.UPascalStrings,
  Z.ContextEngine.GameModule,
  Z.ContextEngine.Node,
  Z.ContextEngine.InteractiveNode,
  Z.ContextEngine.Task,
  Z.ContextEngine.NM_LIB,
  Z.ContextEngine.Interface_LIB;

type
  TProbe = class
    procedure PostText(Sender: TContextInterfaceDataEngine; Textinfo: SystemString);
    procedure PostHi(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: SystemString;
      DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostImg(Sender: TContextInterfaceDataEngine; TopText, ImageFileName, BottomText: SystemString;
      DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
  end;

procedure TProbe.PostText(Sender: TContextInterfaceDataEngine; Textinfo: SystemString);
begin
  WriteLn('[TEXT] ', Textinfo);
end;

procedure TProbe.PostHi(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: SystemString;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  WriteLn('[CHOICE] ', LeftTextinfo, '{', ClickText, '}', RightTextInfo);
end;

procedure TProbe.PostImg(Sender: TContextInterfaceDataEngine; TopText, ImageFileName, BottomText: SystemString;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  WriteLn('[IMAGE] ', ImageFileName, ' top=', TopText, ' bottom=', BottomText);
end;

var
  ms: TMS64;
  eng: TContextInterfaceDataEngine;
  probe: TProbe;
  i: Integer;
  sub: TContextEngineInteractiveSubNode;
  picked: Boolean;
  outp: TFileStream;

procedure RawLog(const s: AnsiString);
var
  b: RawByteString;
begin
  b := s + #13#10;
  outp.WriteBuffer(PAnsiChar(b)^, Length(b));
end;
begin
  if ParamStr(1) = '' then
  begin
    WriteLn('usage: package_probe <pkgfile>');
    Halt(1);
  end;

  ms := TMS64.Create;
  ms.LoadFromFile(ParamStr(1));
  WriteLn('pkg size=', ms.Size);
  ms.Position := 0;

  eng := TContextInterfaceDataEngine.Create(ms);
  probe := TProbe.Create;
  outp := TFileStream.Create(ExtractFilePath(ParamStr(0)) + 'probe_out.txt', fmCreate);
  try
    eng.OnPostTextInfo := probe.PostText;
    eng.OnPostHighlightText := probe.PostHi;
    eng.OnPostImage := probe.PostImg;

    WriteLn('title=', UTF8Encode(eng.Title));
    WriteLn('author=', UTF8Encode(eng.Author), ' web=', UTF8Encode(eng.Web));
    WriteLn('root children=', eng.RootNode.Count);

    eng.Install;
    eng.Loaded;
    eng.Update;

    WriteLn('--- after Loaded ---');
    if eng.Interactive <> nil then
      WriteLn('interactive=', UTF8Encode(eng.Interactive.Path),
        ' textlines=', eng.Interactive.OriginText.Count)
    else
      WriteLn('interactive=nil');
    WriteLn('interactiveText=', UTF8Encode(eng.InteractiveText));
    RawLog('=== interactiveText ===');
    RawLog(eng.InteractiveText);
    RawLog('=== originText ===');
    if eng.Interactive <> nil then
      RawLog(eng.Interactive.OriginText.Text);
    RawLog('=== originText line count: ' + IntToStr(eng.Interactive.OriginText.Count) + ' ===');
    WriteLn('subs=', eng.InteractiveSubList.Count);

    picked := False;
    for i := 0 to eng.InteractiveSubList.Count - 1 do
    begin
      sub := TContextEngineInteractiveSubNode(eng.InteractiveSubList[i]);
      WriteLn('sub[', i, '] detail_len=', Length(sub.detail), ' visible=', sub.Visible,
        ' path=', UTF8Encode(sub.Path));
      RawLog('sub[' + IntToStr(i) + '] detail=' + sub.detail + ' path=' + sub.Path);
      if (not picked) and sub.Visible and (Trim(sub.detail) <> '') then
      begin
        picked := True;
        WriteLn('--- click sub[', i, '] ---');
        eng.Click(sub);
      end;
    end;

    WriteLn('--- after click ---');
    eng.Update;
    if eng.Interactive <> nil then
      WriteLn('interactive=', UTF8Encode(eng.Interactive.Path))
    else
      WriteLn('interactive=nil');
    WriteLn('interactiveText=', UTF8Encode(eng.InteractiveText));
    RawLog('=== after click interactiveText ===');
    RawLog(eng.InteractiveText);
    WriteLn('subs=', eng.InteractiveSubList.Count);
    for i := 0 to eng.InteractiveSubList.Count - 1 do
    begin
      sub := TContextEngineInteractiveSubNode(eng.InteractiveSubList[i]);
      WriteLn('  sub[', i, '] detail_len=', Length(sub.detail), ' visible=', sub.Visible);
      RawLog('after-click sub[' + IntToStr(i) + '] detail=' + sub.detail);
    end;
    WriteLn('done');
  finally
    outp.Free;
    probe.Free;
    eng.Free;
    ms.Free;
  end;
end.