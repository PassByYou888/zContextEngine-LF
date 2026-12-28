unit zcontext_editor.extdialog;

{ 工程扩展配置对话框：编辑富媒体/交互扩展数据（音频、界面皮肤、子菜单、战斗、点击历史）。
  所有布局均在 zcontext_editor.extdialog.lfm 中声明。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls, Buttons,
  Graphics, Dialogs, fpjson, Z.ContextEngine.V2, Z.ContextEditor.Core;

type
  TProjectExtDialog = class(TForm)
    Pages: TPageControl;
    TabAudio: TTabSheet;
    LblAudioHint: TLabel;
    LblAudioBgm: TLabel;
    EdAudioBgm: TEdit;
    LblAudioClick: TLabel;
    EdAudioClick: TEdit;
    LblAudioSounds: TLabel;
    MemoAudioSounds: TMemo;
    TabSkin: TTabSheet;
    LblSkinHint: TLabel;
    LblSkinPreset: TLabel;
    ComboSkin: TComboBox;
    LblSkinBgImage: TLabel;
    EdSkinBgImage: TEdit;
    BtnSkinBgBrowse: TBitBtn;
    LblSkinBgDim: TLabel;
    EdSkinBgDim: TEdit;
    LblSkinBtnScale: TLabel;
    EdSkinBtnScale: TEdit;
    LblSkinMinHeight: TLabel;
    EdSkinMinHeight: TEdit;
    LblSkinChoiceCols: TLabel;
    ComboSkinChoiceCols: TComboBox;
    ComboSkinTaskSide: TComboBox;
    LblSkinBg: TLabel;
    EdSkinBg: TEdit;
    LblSkinSurface: TLabel;
    EdSkinSurface: TEdit;
    LblSkinCard: TLabel;
    EdSkinCard: TEdit;
    LblSkinAccent: TLabel;
    EdSkinAccent: TEdit;
    LblSkinAccentText: TLabel;
    EdSkinAccentText: TEdit;
    LblSkinText: TLabel;
    EdSkinText: TEdit;
    LblSkinMuted: TLabel;
    EdSkinMuted: TEdit;
    LblSkinBorder: TLabel;
    EdSkinBorder: TEdit;
    LblSkinButton: TLabel;
    EdSkinButton: TEdit;
    LblSkinButtonText: TLabel;
    EdSkinButtonText: TEdit;
    LblSkinPreview: TLabel;
    TabMenus: TTabSheet;
    LblMenusHint: TLabel;
    MemoMenus: TMemo;
    TabBattles: TTabSheet;
    LblBattlesHint: TLabel;
    MemoBattles: TMemo;
    TabHistory: TTabSheet;
    LblHistoryHint: TLabel;
    ChkClickHistory: TCheckBox;
    DlgSkinColor: TColorDialog;
    DlgSkinBg: TOpenDialog;
    PanelFooter: TPanel;
    LblStatus: TLabel;
    BtnValidate: TBitBtn;
    BtnCancel: TBitBtn;
    BtnApply: TBitBtn;
    procedure BtnValidateClick(Sender: TObject);
    procedure BtnApplyClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
    procedure ComboSkinChange(Sender: TObject);
    procedure SkinColorDblClick(Sender: TObject);
    procedure BtnSkinBgBrowseClick(Sender: TObject);
  private
    FProject: TV2Project;
    FProjectDir: UTF8String;
    FOnApplied: TNotifyEvent;
    FBindingSkin: Boolean;
    function BuildAudioJson(out ErrMsg: string): string;
    function BuildAppearanceJson(out ErrMsg: string): string;
    function ValidateAll(out Section, ErrMsg: string): Boolean;
    procedure FocusSection(const Section: string);
    function ColorEditByName(const AName: string): TEdit;
    procedure LoadAppearanceControls(AApp: TV2Appearance);
    procedure ApplyPresetToColorEdits(const AID: UTF8String);
  public
    procedure BindProject(AProject: TV2Project; const AProjectDir: UTF8String);
    property OnApplied: TNotifyEvent read FOnApplied write FOnApplied;
  end;

implementation

{$R *.lfm}

function HexToColorSafe(const S: string; ADefault: TColor): TColor;
var
  t: string;
  v, r, g, b: Integer;
  code: Integer;
begin
  Result := ADefault;
  t := Trim(S);
  if (Length(t) > 0) and (t[1] = '#') then Delete(t, 1, 1);
  if Length(t) = 3 then
    t := t[1] + t[1] + t[2] + t[2] + t[3] + t[3];
  if Length(t) <> 6 then Exit;
  Val('$' + t, v, code);
  if code <> 0 then Exit;
  r := (v shr 16) and $FF;
  g := (v shr 8) and $FF;
  b := v and $FF;
  Result := RGBToColor(r, g, b);
end;

function ColorToHexSafe(AColor: TColor): string;
var
  c: TColor;
begin
  c := ColorToRGB(AColor);
  Result := Format('#%.2x%.2x%.2x', [Red(c), Green(c), Blue(c)]);
end;

procedure TProjectExtDialog.LoadAppearanceControls(AApp: TV2Appearance);
var
  i, idx: Integer;
  info: TV2AppearancePresetInfo;
  k: string;
begin
  FBindingSkin := True;
  try
    ComboSkin.Items.BeginUpdate;
    try
      ComboSkin.Items.Clear;
      for i := 0 to AppearancePresetCount - 1 do
      begin
        info := AppearancePresetInfo(i);
        ComboSkin.Items.Add(string(info.Caption) + ' (' + string(info.ID) + ')');
      end;
      ComboSkin.Items.Add('自定义（手动调色）');
    finally
      ComboSkin.Items.EndUpdate;
    end;
    idx := ComboSkin.Items.Count - 1;
    k := LowerCase(Trim(string(AApp.Skin)));
    for i := 0 to AppearancePresetCount - 1 do
      if k = string(AppearancePresetInfo(i).ID) then
      begin
        idx := i;
        Break;
      end;
    ComboSkin.ItemIndex := idx;
    EdSkinBg.Text := LclText(AApp.Bg);
    EdSkinSurface.Text := LclText(AApp.Surface);
    EdSkinCard.Text := LclText(AApp.Card);
    EdSkinAccent.Text := LclText(AApp.Accent);
    EdSkinAccentText.Text := LclText(AApp.AccentText);
    EdSkinText.Text := LclText(AApp.TextColor);
    EdSkinMuted.Text := LclText(AApp.Muted);
    EdSkinBorder.Text := LclText(AApp.Border);
    EdSkinButton.Text := LclText(AApp.ButtonBg);
    EdSkinButtonText.Text := LclText(AApp.ButtonText);
    EdSkinBgImage.Text := LclText(AApp.BackgroundImage);
    EdSkinBgDim.Text := IntToStr(AApp.BackgroundDim);
    EdSkinBtnScale.Text := IntToStr(AApp.ButtonScale);
    EdSkinMinHeight.Text := IntToStr(AApp.MinButtonHeight);
    idx := AApp.ChoiceColumns;
    if idx < 1 then idx := 1;
    if idx > 3 then idx := 3;
    ComboSkinChoiceCols.ItemIndex := idx - 1;
    if SameText(Trim(string(AApp.TaskPanelSide)), 'left') then
      ComboSkinTaskSide.ItemIndex := 0
    else
      ComboSkinTaskSide.ItemIndex := 1;
  finally
    FBindingSkin := False;
  end;
end;

procedure TProjectExtDialog.ApplyPresetToColorEdits(const AID: UTF8String);
var
  tmp: TV2Appearance;
begin
  tmp := TV2Appearance.Create;
  try
    tmp.ResetPreset(AID);
    EdSkinBg.Text := LclText(tmp.Bg);
    EdSkinSurface.Text := LclText(tmp.Surface);
    EdSkinCard.Text := LclText(tmp.Card);
    EdSkinAccent.Text := LclText(tmp.Accent);
    EdSkinAccentText.Text := LclText(tmp.AccentText);
    EdSkinText.Text := LclText(tmp.TextColor);
    EdSkinMuted.Text := LclText(tmp.Muted);
    EdSkinBorder.Text := LclText(tmp.Border);
    EdSkinButton.Text := LclText(tmp.ButtonBg);
    EdSkinButtonText.Text := LclText(tmp.ButtonText);
  finally
    tmp.Free;
  end;
end;

function TProjectExtDialog.ColorEditByName(const AName: string): TEdit;
begin
  if AName = 'bg' then Result := EdSkinBg
  else if AName = 'surface' then Result := EdSkinSurface
  else if AName = 'card' then Result := EdSkinCard
  else if AName = 'accent' then Result := EdSkinAccent
  else if AName = 'accentText' then Result := EdSkinAccentText
  else if AName = 'text' then Result := EdSkinText
  else if AName = 'muted' then Result := EdSkinMuted
  else if AName = 'border' then Result := EdSkinBorder
  else if AName = 'button' then Result := EdSkinButton
  else if AName = 'buttonText' then Result := EdSkinButtonText
  else Result := nil;
end;

procedure TProjectExtDialog.ComboSkinChange(Sender: TObject);
begin
  if FBindingSkin then Exit;
  if ComboSkin.ItemIndex < 0 then Exit;
  if ComboSkin.ItemIndex < AppearancePresetCount then
    ApplyPresetToColorEdits(AppearancePresetInfo(ComboSkin.ItemIndex).ID);
  LblStatus.Caption := '已切换皮肤预设，可继续微调色值；点击“校验并应用”生效。';
end;

procedure TProjectExtDialog.SkinColorDblClick(Sender: TObject);
var
  ed: TEdit;
  c: TColor;
begin
  if not (Sender is TEdit) then Exit;
  ed := TEdit(Sender);
  DlgSkinColor.Color := HexToColorSafe(ed.Text, clBlack);
  if not DlgSkinColor.Execute then Exit;
  c := ColorToRGB(DlgSkinColor.Color);
  ed.Text := Format('#%.2x%.2x%.2x', [Red(c), Green(c), Blue(c)]);
  if ComboSkin.ItemIndex >= 0 then
  begin
    FBindingSkin := True;
    try
      ComboSkin.ItemIndex := ComboSkin.Items.Count - 1;
    finally
      FBindingSkin := False;
    end;
  end;
end;

procedure TProjectExtDialog.BtnSkinBgBrowseClick(Sender: TObject);
var
  dir: string;
  i: Integer;
begin
  dir := IncludeTrailingPathDelimiter(string(FProjectDir)) + 'resources';
  if DirectoryExists(dir) then
    DlgSkinBg.InitialDir := dir;
  DlgSkinBg.Filter := '图片文件 (*.png;*.jpg;*.jpeg;*.bmp;*.gif)|*.png;*.jpg;*.jpeg;*.bmp;*.gif|所有文件 (*.*)|*.*';
  if not DlgSkinBg.Execute then Exit;
  if DirectoryExists(dir) and (Pos(LowerCase(dir), LowerCase(DlgSkinBg.FileName)) = 1) then
  begin
    i := Length(dir) + 1;
    EdSkinBgImage.Text := Copy(DlgSkinBg.FileName, i, MaxInt);
  end
  else
    EdSkinBgImage.Text := DlgSkinBg.FileName;
end;

procedure TProjectExtDialog.BindProject(AProject: TV2Project;
  const AProjectDir: UTF8String);
var
  i: Integer;
  p: Integer;
  line: string;
begin
  FProject := AProject;
  FProjectDir := AProjectDir;
  if (AProject = nil) or (AProject.Audio = nil) then Exit;
  EdAudioBgm.Text := LclText(AProject.Audio.Bgm);
  EdAudioClick.Text := LclText(AProject.Audio.Click);
  MemoAudioSounds.Lines.Clear;
  for i := 0 to AProject.Audio.Sounds.Count - 1 do
  begin
    line := string(UTF8String(AProject.Audio.Sounds[i]));
    MemoAudioSounds.Lines.Add(line);
  end;
  if AProject.Appearance <> nil then
    LoadAppearanceControls(AProject.Appearance);
  MemoMenus.Text := LclText(UTF8String(ProjectExtrasToJsonText(AProject, 'menus')));
  MemoBattles.Text := LclText(UTF8String(ProjectExtrasToJsonText(AProject, 'battles')));
  ChkClickHistory.Checked := AProject.ClickHistoryEnabled;
  LblHistoryHint.Caption :=
    '点击历史用于专家系统 / AI 上下文：开启后，运行端（桌面版与 Web 版）会自动记录每一次按钮点击、默认选项、当前场景、任务和点击后的界面变化，并可导出 JSON（zcontext.clickhistory.v1）。' +
    LineEnding +
    '运行端内也可随时单独打开 / 关闭、查看、清空与导出；这里设置的是作品默认是否开启。自动备份写入运行端存档目录的 click_history.json。';
  Pages.ActivePage := TabAudio;
  LblAudioHint.Caption := '音频：默认背景音乐 bgm、按钮点击音效 click、音效库 sounds（每行 key=resources 内文件名）。';
  LblMenusHint.Caption :=
    '子菜单 / 模板 JSON 编辑规则：' + LineEnding +
    '1) items 最多 6 个选项（建议 ≤5 个，顶天 6 个）；选项过多玩家难以适从。' + LineEnding +
    '2) displayMode 只有两种："half"（默认，半屏底部面板，上方卷动正文保持可见可滚）或 "full"（全屏占满，禁止主屏滚动消息；点任意按钮立即关闭，脚本不可重新打开同一全屏模板）。' + LineEnding +
    '3) 每个模板必须有明确题干：title（标题）+ subtitle（说明/问题）；可用 "questionImage" / "questionVideo" / "questionSound" 展示题目素材（resources 内文件名）。' + LineEnding +
    '4) 限时默认：设置 "timeoutSeconds": 15 与 "defaultId": "默认项ID"；超时自动选择默认项并提示玩家（所有选择模板都必须有默认值）。' + LineEnding +
    '5) 可选 "accent": "#4fd1a5" 指定本模板局部强调色，运行端会把它叠加到当前皮肤上，与全局皮肤交相辉映。' + LineEnding +
    '6) 半屏模板可设 "compact": true 使用紧凑按钮；全屏模板按钮固定为“点击即关闭+脚本处理”，脚本只写后续剧情/跳转/音效。';
  LblBattlesHint.Caption :=
    '战斗配置 JSON 编辑规则：' + LineEnding +
    '1) mode 为 duel（对决）/ tactical（见招拆招）/ quick（快速推演）。' + LineEnding +
    '2) 实时战斗必须设置 "defaultAction"（超时默认动作 ID，如 attack / block / steady）、"turnSeconds": 8（单回合秒数）、"totalSeconds": 42（整场时限）。' + LineEnding +
    '3) 玩家未在回合倒计时内操作时，系统自动执行 defaultAction 并写入战斗日志；整场超时后自动收场。' + LineEnding +
    '4) Win/Lose/Flee 回调分别对应 victory / defeat / flee 结局。' + LineEnding +
    '5) 可选 "accent": "#ff6b5e" 指定本战斗模板局部强调色，与界面皮肤分层叠加。';
  LblStatus.Caption := '配置音频、皮肤、列数与模板/战斗；点“校验并应用”写入工程。';
end;

function TProjectExtDialog.BuildAudioJson(out ErrMsg: string): string;
var
  obj, sounds: TJSONObject;
  i, p: Integer;
  line, key, val: string;
begin
  ErrMsg := '';
  Result := '';
  obj := TJSONObject.Create;
  sounds := TJSONObject.Create;
  try
    if Trim(EdAudioBgm.Text) <> '' then
      obj.Add('bgm', TJSONString.Create(UTF8String(Trim(EdAudioBgm.Text))));
    if Trim(EdAudioClick.Text) <> '' then
      obj.Add('click', TJSONString.Create(UTF8String(Trim(EdAudioClick.Text))));
    for i := 0 to MemoAudioSounds.Lines.Count - 1 do
    begin
      line := Trim(MemoAudioSounds.Lines[i]);
      if line = '' then Continue;
      p := Pos('=', line);
      if p <= 0 then
      begin
        ErrMsg := '音效条目第 ' + IntToStr(i + 1) + ' 行缺少 "="，应为 key=资源路径';
        Exit;
      end;
      key := Trim(Copy(line, 1, p - 1));
      val := Trim(Copy(line, p + 1, MaxInt));
      if (key = '') or (val = '') then
      begin
        ErrMsg := '音效条目第 ' + IntToStr(i + 1) + ' 行的 key 或资源路径为空';
        Exit;
      end;
      sounds.Add(string(UTF8String(key)), TJSONString.Create(UTF8String(val)));
    end;
    obj.Add('sounds', sounds);
    sounds := nil;
    Result := obj.FormatJSON(DefaultFormat, 2);
  finally
    sounds.Free;
    obj.Free;
  end;
end;

function TProjectExtDialog.BuildAppearanceJson(out ErrMsg: string): string;
var
  obj, palette: TJSONObject;
  i, v: Integer;
  ed: TEdit;
  names: array[0..9] of string;
  skinID: UTF8String;
begin
  ErrMsg := '';
  Result := '';
  names[0] := 'bg';
  names[1] := 'surface';
  names[2] := 'card';
  names[3] := 'accent';
  names[4] := 'accentText';
  names[5] := 'text';
  names[6] := 'muted';
  names[7] := 'border';
  names[8] := 'button';
  names[9] := 'buttonText';
  for i := 0 to 9 do
  begin
    ed := ColorEditByName(names[i]);
    if ed = nil then Continue;
    if not IsHexColor(UTF8String(Trim(ed.Text))) then
    begin
      ErrMsg := '皮肤调色板 ' + names[i] + ' 不是合法十六进制色值（示例 #f59e0b）';
      Exit;
    end;
  end;
  if not TryStrToInt(Trim(EdSkinBgDim.Text), v) or (v < 0) or (v > 90) then
  begin
    ErrMsg := '背景压暗必须是 0-90 的整数';
    Exit;
  end;
  if not TryStrToInt(Trim(EdSkinBtnScale.Text), v) or (v < 70) or (v > 100) then
  begin
    ErrMsg := '按钮缩放必须是 70-100 的整数';
    Exit;
  end;
  if not TryStrToInt(Trim(EdSkinMinHeight.Text), v) or (v < 44) or (v > 72) then
  begin
    ErrMsg := '最小触控高度必须是 44-72 的整数';
    Exit;
  end;
  if (ComboSkinChoiceCols.ItemIndex < 0) or (ComboSkinChoiceCols.ItemIndex > 2) then
  begin
    ErrMsg := '主界面按钮每行个数必须是 1、2 或 3';
    Exit;
  end;
  if ComboSkin.ItemIndex < 0 then
    skinID := 'custom'
  else if ComboSkin.ItemIndex < AppearancePresetCount then
    skinID := AppearancePresetInfo(ComboSkin.ItemIndex).ID
  else
    skinID := 'custom';

  obj := TJSONObject.Create;
  try
    obj.Add('skin', TJSONString.Create(skinID));
    palette := TJSONObject.Create;
    for i := 0 to 9 do
    begin
      ed := ColorEditByName(names[i]);
      if ed <> nil then
        palette.Add(names[i], TJSONString.Create(UTF8String(Trim(ed.Text))));
    end;
    obj.Add('palette', palette);
    if Trim(EdSkinBgImage.Text) <> '' then
      obj.Add('backgroundImage', TJSONString.Create(UTF8String(Trim(EdSkinBgImage.Text))));
    obj.Add('backgroundDim', StrToIntDef(Trim(EdSkinBgDim.Text), 0));
    obj.Add('buttonScale', StrToIntDef(Trim(EdSkinBtnScale.Text), 100));
    obj.Add('minButtonHeight', StrToIntDef(Trim(EdSkinMinHeight.Text), 48));
    obj.Add('choiceColumns', ComboSkinChoiceCols.ItemIndex + 1);
    if (ComboSkinTaskSide <> nil) and (ComboSkinTaskSide.ItemIndex = 0) then
      obj.Add('taskPanelSide', TJSONString.Create('left'))
    else
      obj.Add('taskPanelSide', TJSONString.Create('right'));
    Result := obj.FormatJSON(DefaultFormat, 2);
  finally
    obj.Free;
  end;
end;

procedure TProjectExtDialog.FocusSection(const Section: string);
begin
  if Section = 'skin' then
    Pages.ActivePage := TabSkin
  else if Section = 'menus' then
    Pages.ActivePage := TabMenus
  else if Section = 'battles' then
    Pages.ActivePage := TabBattles
  else if Section = 'history' then
    Pages.ActivePage := TabHistory
  else
    Pages.ActivePage := TabAudio;
end;

function TProjectExtDialog.ValidateAll(out Section, ErrMsg: string): Boolean;
var
  audioText, appText, err: string;
begin
  Result := False;
  Section := 'audio';
  ErrMsg := '';
  audioText := BuildAudioJson(err);
  if err <> '' then
  begin
    ErrMsg := err;
    Exit;
  end;
  if not ValidateProjectExtrasJsonText('audio', UTF8String(audioText), err) then
  begin
    ErrMsg := '音频配置：' + err;
    Exit;
  end;
  Section := 'skin';
  appText := BuildAppearanceJson(err);
  if err <> '' then
  begin
    ErrMsg := err;
    Exit;
  end;
  if not ValidateProjectExtrasJsonText('appearance', UTF8String(appText), err) then
  begin
    ErrMsg := '界面皮肤配置：' + err;
    Exit;
  end;
  Section := 'menus';
  if not ValidateProjectExtrasJsonText('menus', U8Text(MemoMenus.Text), err) then
  begin
    ErrMsg := '子菜单配置：' + err;
    Exit;
  end;
  Section := 'battles';
  if not ValidateProjectExtrasJsonText('battles', U8Text(MemoBattles.Text), err) then
  begin
    ErrMsg := '战斗配置：' + err;
    Exit;
  end;
  Section := '';
  Result := True;
end;

procedure TProjectExtDialog.BtnValidateClick(Sender: TObject);
var
  section, err: string;
begin
  if FProject = nil then Exit;
  if ValidateAll(section, err) then
  begin
    LblStatus.Caption := '校验通过：音频、界面皮肤、子菜单与战斗配置均合法。';
    ShowMessage('校验通过：音频、界面皮肤、子菜单与战斗配置均合法。');
  end
  else
  begin
    FocusSection(section);
    LblStatus.Caption := '校验失败：' + err;
    ShowMessage('校验失败：' + err);
  end;
end;

procedure TProjectExtDialog.BtnApplyClick(Sender: TObject);
var
  section, err, audioText, appText: string;
  applied: Boolean;
begin
  if FProject = nil then
  begin
    ModalResult := mrCancel;
    Exit;
  end;
  if not ValidateAll(section, err) then
  begin
    FocusSection(section);
    LblStatus.Caption := '应用失败：' + err;
    ShowMessage('应用失败：' + err);
    Exit;
  end;
  audioText := BuildAudioJson(err);
  if err <> '' then Exit;
  appText := BuildAppearanceJson(err);
  if err <> '' then Exit;
  applied := True;
  ApplyProjectExtrasFromJsonText(FProject, 'audio', UTF8String(audioText), err);
  if err <> '' then begin applied := False; FocusSection('audio'); end;
  if applied then
  begin
    ApplyProjectExtrasFromJsonText(FProject, 'appearance', UTF8String(appText), err);
    if err <> '' then begin applied := False; FocusSection('skin'); end;
  end;
  if applied then
  begin
    ApplyProjectExtrasFromJsonText(FProject, 'menus', U8Text(MemoMenus.Text), err);
    if err <> '' then begin applied := False; FocusSection('menus'); end;
  end;
  if applied then
  begin
    ApplyProjectExtrasFromJsonText(FProject, 'battles', U8Text(MemoBattles.Text), err);
    if err <> '' then begin applied := False; FocusSection('battles'); end;
  end;
  if applied then
    FProject.ClickHistoryEnabled := ChkClickHistory.Checked;
  if not applied then
  begin
    LblStatus.Caption := '应用失败：' + err;
    ShowMessage('应用失败：' + err);
    Exit;
  end;
  LblStatus.Caption := '已应用到内存工程；保存工程后写入 project.json。';
  if Assigned(FOnApplied) then
    FOnApplied(Self);
  ModalResult := mrOk;
end;

procedure TProjectExtDialog.BtnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

end.