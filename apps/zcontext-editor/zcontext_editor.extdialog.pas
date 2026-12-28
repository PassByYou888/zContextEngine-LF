unit zcontext_editor.extdialog;

{ 工程扩展配置对话框：编辑富媒体/交互扩展数据（音频、子菜单、战斗）。
  所有布局均在 zcontext_editor.extdialog.lfm 中声明。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls, Buttons,
  Dialogs, fpjson, Z.ContextEngine.V2, Z.ContextEditor.Core;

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
    TabMenus: TTabSheet;
    LblMenusHint: TLabel;
    MemoMenus: TMemo;
    TabBattles: TTabSheet;
    LblBattlesHint: TLabel;
    MemoBattles: TMemo;
    TabHistory: TTabSheet;
    LblHistoryHint: TLabel;
    ChkClickHistory: TCheckBox;
    PanelFooter: TPanel;
    LblStatus: TLabel;
    BtnValidate: TBitBtn;
    BtnCancel: TBitBtn;
    BtnApply: TBitBtn;
    procedure BtnValidateClick(Sender: TObject);
    procedure BtnApplyClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
  private
    FProject: TV2Project;
    FProjectDir: UTF8String;
    FOnApplied: TNotifyEvent;
    function BuildAudioJson(out ErrMsg: string): string;
    function ValidateAll(out Section, ErrMsg: string): Boolean;
    procedure FocusSection(const Section: string);
  public
    procedure BindProject(AProject: TV2Project; const AProjectDir: UTF8String);
    property OnApplied: TNotifyEvent read FOnApplied write FOnApplied;
  end;

implementation

{$R *.lfm}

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
    '子菜单 / 题目菜单 JSON 编辑规则：' + LineEnding +
    '1) items 是最多 6 个选项（建议 ≤5 个）；小游戏答案按钮设置 "compact": true。' + LineEnding +
    '2) 每道题必须有明确题干：title（题目标题）+ subtitle（题目说明/选项含义）。' + LineEnding +
    '3) 限时默认：设置 "timeoutSeconds": 15 与 "defaultId": "默认项ID"；超时会自动选择默认项并提示玩家。' + LineEnding +
    '4) 题目素材可选："questionImage" 图片、"questionVideo" 视频、"questionSound" 声音，值填写 resources 内文件名。' + LineEnding +
    '5) 每题建议一个独立菜单（如 menu_mg_clicknum_q1..q5），由脚本切换；菜单名不能与其它菜单重复。';
  LblBattlesHint.Caption :=
    '战斗配置 JSON 编辑规则：' + LineEnding +
    '1) mode 为 duel（对决）/ tactical（见招拆招）/ quick（快速推演）。' + LineEnding +
    '2) 实时战斗必须设置 "defaultAction"（超时默认动作 ID，如 attack / block / steady）、"turnSeconds": 8（单回合秒数）、"totalSeconds": 42（整场时限）。' + LineEnding +
    '3) 玩家未在回合倒计时内操作时，系统自动执行 defaultAction 并写入战斗日志；整场超时后自动收场。' + LineEnding +
    '4) Win/Lose/Flee 回调分别对应 victory / defeat / flee 结局。';
  LblStatus.Caption := '分别编辑音频、子菜单与战斗；点击“校验并应用”写入工程。';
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

procedure TProjectExtDialog.FocusSection(const Section: string);
begin
  if Section = 'menus' then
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
  audioText, err: string;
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
    LblStatus.Caption := '校验通过：音频、子菜单与战斗 JSON 结构均合法。';
    ShowMessage('校验通过：音频、子菜单与战斗配置均合法。');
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
  section, err, audioText: string;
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
  applied := True;
  ApplyProjectExtrasFromJsonText(FProject, 'audio', UTF8String(audioText), err);
  if err <> '' then begin applied := False; FocusSection('audio'); end;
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