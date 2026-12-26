unit zcontext_editor.visuals;

{ 编辑器视觉规范：主题色板、工程识别色、节点/任务/数值/脚本/资源类型图标与图例。
  纯 LCL 基础绘制，供主窗体和属性弹窗共用。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Graphics, ComCtrls, LResources;

const
  EditorIconRoot = 0;
  EditorIconChapter = 1;
  EditorIconChoice = 2;
  EditorIconPopupBack = 3;
  EditorIconIntroduce = 4;
  EditorIconContainer = 5;
  EditorIconTask = 6;
  EditorIconClock = 7;
  EditorIconNumber = 8;
  EditorIconScript = 9;
  EditorIconResource = 10;
  EditorIconWarning = 11;
  EditorIconOk = 12;
  EditorIconPlay = 13;

  { 工具条图标（24×24 RGBA）。素材由 本地 CUDA GPU 上的 zSDCPP（stable-diffusion.cpp）
    生成后去底、裁剪与合成；资源名见 zcontext_editor.uiicons.lrs。 }
  ToolIconNewProject = 0;
  ToolIconOpenProject = 1;
  ToolIconSaveProject = 2;
  ToolIconValidate = 3;
  ToolIconRun = 4;
  ToolIconPack = 5;
  ToolIconNewNode = 6;
  ToolIconEdit = 7;
  ToolIconUp = 8;
  ToolIconDown = 9;
  ToolIconDelete = 10;
  ToolIconExpand = 11;
  ToolIconCollapse = 12;
  ToolIconScript = 13;
  ToolIconNewTask = 14;
  ToolIconNewNumber = 15;
  ToolIconNewScript = 16;
  ToolIconAddResource = 17;
  ToolIconRemoveResource = 18;
  ToolIconRefresh = 19;

type
  TEditorPalette = record
    Dark: Boolean;
    Bg: TColor;
    Surface: TColor;
    SurfaceAlt: TColor;
    SurfaceHover: TColor;
    Border: TColor;
    BorderSoft: TColor;
    Text: TColor;
    TextMuted: TColor;
    Accent: TColor;
    AccentHover: TColor;
    AccentPressed: TColor;
    AccentSoft: TColor;
    OnAccent: TColor;
    BtnFace: TColor;
    BtnHover: TColor;
    Success: TColor;
    SuccessSoft: TColor;
    Warning: TColor;
    WarningSoft: TColor;
    Danger: TColor;
    DangerSoft: TColor;
    Info: TColor;
    InfoSoft: TColor;
    Purple: TColor;
    PurpleSoft: TColor;
    Teal: TColor;
    TealSoft: TColor;
    LogBg: TColor;
    LogText: TColor;
    EditorBg: TColor;
    EditorGutterBg: TColor;
    EditorLine: TColor;
    SynKeyword: TColor;
    SynType: TColor;
    SynString: TColor;
    SynComment: TColor;
    SynNumber: TColor;
    SynHost: TColor;
    SynDirective: TColor;
    SynError: TColor;
  end;

function MakeEditorPalette(ADark: Boolean): TEditorPalette;
function RGBColor(R, G, B: Byte): TColor;
function ProjectAccentColor(const ATitle, ADir: string; out AColorName: string): TColor;
function TypeClassLabel(const AClass: string): string;
function TypeClassBadge(const AClass: string): string;
function TypeClassColor(const AClass: string): TColor;
function TypeClassColorEx(const AClass: string; ADark: Boolean): TColor;
function NumberAccentColor(ADark: Boolean): TColor;
function ScriptAccentColor(ADark: Boolean): TColor;
function ResourceAccentColor(ADark: Boolean): TColor;
function TaskAccentColor(AIsClock, ADark: Boolean): TColor;
function SourceAccentColor(ADark: Boolean): TColor;
function TypeClassIcon(const AClass: string): Integer;
function TaskIcon(AIsClock: Boolean): Integer;
function IsPopupBackClass(const AClass: string): Boolean;
function LoadEditorIcons(AImages: TImageList): Boolean;
function LoadToolIcons(AImages: TImageList): Boolean;
procedure DrawLegend(ACanvas: TCanvas; const ARect: TRect; AKind: Integer; const P: TEditorPalette);
procedure DrawRoundedBox(ACanvas: TCanvas; const ARect: TRect; ARadius: Integer; AFill, ABorder: TColor);

implementation

function RGBColor(R, G, B: Byte): TColor;
begin
  Result := TColor(R or (G shl 8) or (B shl 16));
end;

function MakeEditorPalette(ADark: Boolean): TEditorPalette;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Dark := ADark;
  if not ADark then
  begin
    Result.Bg := RGBColor(244, 246, 250);
    Result.Surface := RGBColor(255, 255, 255);
    Result.SurfaceAlt := RGBColor(238, 242, 247);
    Result.SurfaceHover := RGBColor(230, 236, 245);
    Result.Border := RGBColor(206, 215, 228);
    Result.BorderSoft := RGBColor(226, 232, 240);
    Result.Text := RGBColor(15, 23, 42);
    Result.TextMuted := RGBColor(100, 116, 139);
    Result.Accent := RGBColor(37, 99, 235);
    Result.AccentHover := RGBColor(29, 78, 216);
    Result.AccentPressed := RGBColor(30, 64, 175);
    Result.AccentSoft := RGBColor(232, 240, 254);
    Result.OnAccent := RGBColor(255, 255, 255);
    Result.BtnFace := RGBColor(255, 255, 255);
    Result.BtnHover := RGBColor(241, 245, 249);
    Result.Success := RGBColor(21, 128, 61);
    Result.SuccessSoft := RGBColor(220, 252, 231);
    Result.Warning := RGBColor(180, 83, 9);
    Result.WarningSoft := RGBColor(254, 243, 199);
    Result.Danger := RGBColor(185, 28, 28);
    Result.DangerSoft := RGBColor(254, 226, 226);
    Result.Info := RGBColor(2, 132, 199);
    Result.InfoSoft := RGBColor(224, 242, 254);
    Result.Purple := RGBColor(109, 40, 217);
    Result.PurpleSoft := RGBColor(237, 233, 254);
    Result.Teal := RGBColor(13, 148, 136);
    Result.TealSoft := RGBColor(204, 251, 241);
    Result.LogBg := RGBColor(15, 23, 35);
    Result.LogText := RGBColor(134, 239, 172);
    Result.EditorBg := RGBColor(255, 255, 255);
    Result.EditorGutterBg := RGBColor(246, 248, 252);
    Result.EditorLine := RGBColor(241, 246, 255);
    Result.SynKeyword := RGBColor(37, 99, 235);
    Result.SynType := RGBColor(13, 148, 136);
    Result.SynString := RGBColor(180, 83, 9);
    Result.SynComment := RGBColor(22, 163, 74);
    Result.SynNumber := RGBColor(124, 58, 237);
    Result.SynHost := RGBColor(194, 65, 12);
    Result.SynDirective := RGBColor(100, 116, 139);
    Result.SynError := RGBColor(220, 38, 38);
  end
  else
  begin
    Result.Bg := RGBColor(11, 17, 32);
    Result.Surface := RGBColor(17, 26, 43);
    Result.SurfaceAlt := RGBColor(23, 34, 53);
    Result.SurfaceHover := RGBColor(31, 45, 69);
    Result.Border := RGBColor(45, 61, 88);
    Result.BorderSoft := RGBColor(31, 44, 66);
    Result.Text := RGBColor(230, 237, 247);
    Result.TextMuted := RGBColor(148, 163, 184);
    Result.Accent := RGBColor(47, 111, 235);
    Result.AccentHover := RGBColor(76, 134, 245);
    Result.AccentPressed := RGBColor(37, 91, 199);
    Result.AccentSoft := RGBColor(27, 51, 85);
    Result.OnAccent := RGBColor(255, 255, 255);
    Result.BtnFace := RGBColor(27, 38, 58);
    Result.BtnHover := RGBColor(38, 53, 78);
    Result.Success := RGBColor(74, 222, 128);
    Result.SuccessSoft := RGBColor(20, 56, 42);
    Result.Warning := RGBColor(251, 191, 36);
    Result.WarningSoft := RGBColor(70, 47, 16);
    Result.Danger := RGBColor(248, 113, 113);
    Result.DangerSoft := RGBColor(70, 28, 32);
    Result.Info := RGBColor(56, 189, 248);
    Result.InfoSoft := RGBColor(18, 53, 74);
    Result.Purple := RGBColor(167, 139, 250);
    Result.PurpleSoft := RGBColor(48, 37, 86);
    Result.Teal := RGBColor(45, 212, 191);
    Result.TealSoft := RGBColor(15, 58, 56);
    Result.LogBg := RGBColor(8, 12, 20);
    Result.LogText := RGBColor(134, 239, 172);
    Result.EditorBg := RGBColor(18, 24, 36);
    Result.EditorGutterBg := RGBColor(14, 19, 30);
    Result.EditorLine := RGBColor(28, 41, 62);
    Result.SynKeyword := RGBColor(125, 180, 255);
    Result.SynType := RGBColor(94, 234, 212);
    Result.SynString := RGBColor(251, 191, 36);
    Result.SynComment := RGBColor(110, 231, 183);
    Result.SynNumber := RGBColor(196, 181, 253);
    Result.SynHost := RGBColor(253, 186, 116);
    Result.SynDirective := RGBColor(148, 163, 184);
    Result.SynError := RGBColor(248, 113, 113);
  end;
end;

function ProjectAccentColor(const ATitle, ADir: string; out AColorName: string): TColor;
const
  Names: array[0..7] of string = ('靛蓝', '翡翠', '紫罗兰', '琥珀', '玫瑰', '青碧', '赤橙', '石墨');
  Colors: array[0..7] of TColor = (
    TColor($00EB6325), TColor($00699905), TColor($00ED3A7C), TColor($00069BD9),
    TColor($00481DE1), TColor($00B29108), TColor($000C58EA), TColor($00695547)
  );
var
  s: UTF8String;
  h, i: Integer;
begin
  s := UTF8String(ATitle + '|' + ADir);
  h := 2166136261;
  for i := 1 to Length(s) do
  begin
    h := h xor Ord(s[i]);
    h := (h * 16777619) and $7FFFFFFF;
  end;
  h := h mod Length(Colors);
  AColorName := Names[h];
  Result := Colors[h];
end;

function U8Upper(const s: string): string;
var
  i: Integer;
begin
  Result := s;
  for i := 1 to Length(Result) do
    if (Result[i] >= 'a') and (Result[i] <= 'z') then
      Result[i] := Chr(Ord(Result[i]) - 32);
end;

function IsPopupBackClass(const AClass: string): Boolean;
var
  c: string;
begin
  c := U8Upper(Trim(AClass));
  Result := (Pos('POPUPBACK', c) > 0) or (Pos('POPUP_BACK', c) > 0);
end;

function TypeClassLabel(const AClass: string): string;
var
  c: string;
begin
  c := U8Upper(Trim(AClass));
  if c = 'ROOT' then
    Result := '根节点'
  else if c = 'INTERACTIVE' then
    Result := '章节节点'
  else if c = 'INTERACTIVESUB' then
    Result := '选项节点'
  else if IsPopupBackClass(AClass) then
    Result := '弹窗返回节点'
  else if c = 'INTRODUCE' then
    Result := '引导节点'
  else if c = 'CONTAINER' then
    Result := '容器节点';
  if Result = '' then
    Result := '上下文节点';
end;

function TypeClassBadge(const AClass: string): string;
var
  c: string;
begin
  c := U8Upper(Trim(AClass));
  if c = 'ROOT' then
    Result := '根'
  else if c = 'INTERACTIVE' then
    Result := '章'
  else if c = 'INTERACTIVESUB' then
    Result := '选'
  else if IsPopupBackClass(AClass) then
    Result := '返'
  else if c = 'INTRODUCE' then
    Result := '引'
  else if c = 'CONTAINER' then
    Result := '容'
  else
    Result := '文';
end;

function TypeClassColor(const AClass: string): TColor;
var
  c: string;
begin
  c := U8Upper(Trim(AClass));
  if c = 'ROOT' then
    Result := RGBColor(225, 29, 72)
  else if c = 'INTERACTIVE' then
    Result := RGBColor(5, 150, 105)
  else if c = 'INTERACTIVESUB' then
    Result := RGBColor(217, 119, 6)
  else if IsPopupBackClass(AClass) then
    Result := RGBColor(124, 58, 237)
  else if c = 'INTRODUCE' then
    Result := RGBColor(8, 145, 178)
  else if c = 'CONTAINER' then
    Result := RGBColor(100, 116, 139)
  else
    Result := RGBColor(71, 85, 105);
end;

function TypeClassColorEx(const AClass: string; ADark: Boolean): TColor;
var
  c: string;
begin
  if not ADark then
    Exit(TypeClassColor(AClass));
  c := U8Upper(Trim(AClass));
  if c = 'ROOT' then
    Result := RGBColor(251, 113, 133)
  else if c = 'INTERACTIVE' then
    Result := RGBColor(52, 211, 153)
  else if c = 'INTERACTIVESUB' then
    Result := RGBColor(251, 191, 36)
  else if IsPopupBackClass(AClass) then
    Result := RGBColor(196, 181, 253)
  else if c = 'INTRODUCE' then
    Result := RGBColor(34, 211, 238)
  else if c = 'CONTAINER' then
    Result := RGBColor(148, 163, 184)
  else
    Result := RGBColor(203, 213, 225);
end;

function NumberAccentColor(ADark: Boolean): TColor;
begin
  if ADark then
    Result := RGBColor(251, 146, 60)
  else
    Result := RGBColor(234, 88, 12);
end;

function ScriptAccentColor(ADark: Boolean): TColor;
begin
  if ADark then
    Result := RGBColor(129, 140, 248)
  else
    Result := RGBColor(79, 70, 229);
end;

function ResourceAccentColor(ADark: Boolean): TColor;
begin
  if ADark then
    Result := RGBColor(34, 211, 238)
  else
    Result := RGBColor(14, 116, 144);
end;

function TaskAccentColor(AIsClock, ADark: Boolean): TColor;
begin
  if AIsClock then
  begin
    if ADark then
      Result := RGBColor(96, 165, 250)
    else
      Result := RGBColor(37, 99, 235);
  end
  else
  begin
    if ADark then
      Result := RGBColor(45, 212, 191)
    else
      Result := RGBColor(13, 148, 136);
  end;
end;

function SourceAccentColor(ADark: Boolean): TColor;
begin
  if ADark then
    Result := RGBColor(74, 222, 128)
  else
    Result := RGBColor(16, 163, 74);
end;

function TypeClassIcon(const AClass: string): Integer;
var
  c: string;
begin
  c := U8Upper(Trim(AClass));
  if c = 'ROOT' then
    Result := EditorIconRoot
  else if c = 'INTERACTIVE' then
    Result := EditorIconChapter
  else if c = 'INTERACTIVESUB' then
    Result := EditorIconChoice
  else if IsPopupBackClass(AClass) then
    Result := EditorIconPopupBack
  else if c = 'INTRODUCE' then
    Result := EditorIconIntroduce
  else
    Result := EditorIconContainer;
end;

function TaskIcon(AIsClock: Boolean): Integer;
begin
  if AIsClock then
    Result := EditorIconClock
  else
    Result := EditorIconTask;
end;

function LoadEditorIcons(AImages: TImageList): Boolean;
const
  Names: array[0..13] of string = (
    'root', 'chapter', 'choice', 'popupback', 'introduce', 'container',
    'task', 'clock', 'number', 'script', 'resource', 'warning', 'ok', 'play'
  );
var
  i: Integer;
begin
  Result := False;
  if AImages = nil then Exit;
  AImages.BeginUpdate;
  try
    AImages.Clear;
    for i := 0 to High(Names) do
      AImages.AddLazarusResource(Names[i]);
    Result := AImages.Count >= Length(Names);
  finally
    AImages.EndUpdate;
  end;
end;

function LoadToolIcons(AImages: TImageList): Boolean;
const
  Names: array[0..19] of string = (
    'ui_new_project', 'ui_open_project', 'ui_save_project', 'ui_validate',
    'ui_run', 'ui_pack', 'ui_new_node', 'ui_edit', 'ui_up', 'ui_down',
    'ui_delete', 'ui_expand', 'ui_collapse', 'ui_script', 'ui_new_task',
    'ui_new_number', 'ui_new_script', 'ui_add_resource', 'ui_remove_resource',
    'ui_refresh'
  );
var
  i: Integer;
begin
  Result := False;
  if AImages = nil then Exit;
  AImages.BeginUpdate;
  try
    AImages.Clear;
    for i := 0 to High(Names) do
      AImages.AddLazarusResource(Names[i]);
    Result := AImages.Count >= Length(Names);
  finally
    AImages.EndUpdate;
  end;
end;

procedure DrawRoundedBox(ACanvas: TCanvas; const ARect: TRect; ARadius: Integer;
  AFill, ABorder: TColor);
begin
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := AFill;
  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := 1;
  ACanvas.Pen.Color := ABorder;
  ACanvas.RoundRect(ARect.Left, ARect.Top, ARect.Right, ARect.Bottom,
    ARadius * 2, ARadius * 2);
end;

procedure DrawLegend(ACanvas: TCanvas; const ARect: TRect; AKind: Integer;
  const P: TEditorPalette);
type
  TLegendItem = record
    Color: TColor;
    LabelText: string;
  end;
var
  items: array of TLegendItem;
  x, y, i, tw: Integer;
  oldFont: TFont;
  r: TRect;
  procedure Add(const AColor: TColor; const ACaption: string);
  begin
    SetLength(items, Length(items) + 1);
    items[High(items)].Color := AColor;
    items[High(items)].LabelText := ACaption;
  end;
  procedure AddDivider;
  begin
    SetLength(items, Length(items) + 1);
    items[High(items)].Color := clNone;
    items[High(items)].LabelText := '';
  end;
begin
  if ACanvas = nil then Exit;
  SetLength(items, 0);
  case AKind of
    0: begin
      Add(TypeClassColorEx('Root', P.Dark), '根节点');
      Add(TypeClassColorEx('Interactive', P.Dark), '章节');
      Add(TypeClassColorEx('InteractiveSub', P.Dark), '选项');
      Add(TypeClassColorEx('InteractivePopupBack', P.Dark), '弹窗');
      Add(P.Accent, '计划跳');
      Add(TypeClassColorEx('Introduce', P.Dark), '引导');
      Add(TypeClassColorEx('Container', P.Dark), '容器');
    end;
    1: begin
      Add(TaskAccentColor(False, P.Dark), '普通任务');
      Add(TaskAccentColor(True, P.Dark), '计时任务');
      Add(P.TextMuted, '未启用脚本');
    end;
    2: begin
      Add(NumberAccentColor(P.Dark), '数值模块');
      Add(ScriptAccentColor(P.Dark), '已启用脚本');
      Add(P.TextMuted, '未启用脚本');
    end;
    3: begin
      Add(ScriptAccentColor(P.Dark), '脚本库单元');
      Add(SourceAccentColor(P.Dark), 'PascalScript 源码');
    end;
    4: begin
      Add(ResourceAccentColor(P.Dark), '资源正常');
      Add(P.Danger, '资源缺失');
    end;
  end;

  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := P.SurfaceAlt;
  ACanvas.FillRect(ARect);
  oldFont := TFont.Create;
  try
    oldFont.Assign(ACanvas.Font);
    ACanvas.Font.Name := 'Microsoft YaHei UI';
    ACanvas.Font.Height := -13;
    ACanvas.Font.Style := [];
    x := ARect.Left + 14;
    y := ARect.Top + (ARect.Height - 14) div 2;
    for i := 0 to High(items) do
    begin
      if items[i].Color = clNone then
      begin
        Inc(x, 7);
        ACanvas.Brush.Style := bsSolid;
        ACanvas.Brush.Color := P.Border;
        ACanvas.FillRect(x, ARect.Top + 7, x + 1, ARect.Bottom - 7);
        Inc(x, 8);
        Continue;
      end;
      tw := ACanvas.TextWidth(items[i].LabelText);
      if x + 12 + 6 + tw + 10 > ARect.Right then Break;
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := items[i].Color;
      ACanvas.Pen.Color := items[i].Color;
      ACanvas.RoundRect(x, y, x + 12, y + 12, 4, 4);
      ACanvas.Brush.Style := bsClear;
      ACanvas.Font.Color := P.TextMuted;
      ACanvas.TextOut(x + 18, y - 4, items[i].LabelText);
      Inc(x, 12 + 6 + tw + 13);
    end;
  finally
    ACanvas.Font.Assign(oldFont);
    oldFont.Free;
  end;
end;

end.