unit zcontext_runner.main;

{ Main window of the generic context engine runner.

  The full visual layout lives in zcontext_runner.main.lfm; this unit only owns
  events, state binding and the reusable session. Choice buttons are fixed
  controls declared in the .lfm and shown/hidden by option count. }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls,
  Z.ContextRunner.Session;

type
  TMainForm = class(TForm)
    TopPanel: TPanel;
    LblBrand: TLabel;
    LblSource: TLabel;
    ToolPanel: TPanel;
    BtnOpenProject: TButton;
    BtnOpenPackage: TButton;
    BtnSave: TButton;
    BtnLoad: TButton;
    ChkDark: TCheckBox;
    LblPath: TLabel;
    StatusBar: TStatusBar;
    WorkPanel: TPanel;
    LeftPanel: TPanel;
    LblSceneTitle: TLabel;
    MemoScene: TMemo;
    PanelChoices: TPanel;
    ChoiceBtn1: TButton;
    ChoiceBtn2: TButton;
    ChoiceBtn3: TButton;
    ChoiceBtn4: TButton;
    ChoiceBtn5: TButton;
    ChoiceBtn6: TButton;
    ChoiceBtn7: TButton;
    ChoiceBtn8: TButton;
    RightPanel: TPanel;
    LblNumbers: TLabel;
    ListNumbers: TListBox;
    BtnNumberClick: TButton;
    LblTasks: TLabel;
    ListTasks: TListBox;
    LblLog: TLabel;
    MemoLog: TMemo;
    DlgOpenProject: TSelectDirectoryDialog;
    DlgOpenPackage: TOpenDialog;
    DlgSaveState: TSaveDialog;
    DlgOpenState: TOpenDialog;
    TimerPulse: TTimer;
    TimerSmoke: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnOpenProjectClick(Sender: TObject);
    procedure BtnOpenPackageClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnLoadClick(Sender: TObject);
    procedure ChkDarkChange(Sender: TObject);
    procedure ChoiceBtnClick(Sender: TObject);
    procedure BtnNumberClickClick(Sender: TObject);
    procedure ListNumbersDblClick(Sender: TObject);
    procedure TimerPulseTimer(Sender: TObject);
    procedure TimerSmokeTimer(Sender: TObject);
  private
    FSession: TContextRunnerSession;
    FShownOnce: Boolean;
    FSmokeMode: Boolean;
    FSmokePath: string;
    FSmokeSaveFile: string;
    FSmokeResultFile: string;
    FSmokeSteps: Integer;
    FSmokeFailed: Boolean;
    FSmokeOutput: TStringList;
    function ChoiceButton(AIndex: Integer): TButton;
    procedure ApplyTheme;
    procedure RefreshUI;
    procedure LoadPathAndRefresh(const APath: string);
    procedure RunSmoke;
    procedure SmokeLog(const s: string);
  public
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

function ChoiceButtonInstance(AForm: TMainForm; AIndex: Integer): TButton;
begin
  case AIndex of
    0: Result := AForm.ChoiceBtn1;
    1: Result := AForm.ChoiceBtn2;
    2: Result := AForm.ChoiceBtn3;
    3: Result := AForm.ChoiceBtn4;
    4: Result := AForm.ChoiceBtn5;
    5: Result := AForm.ChoiceBtn6;
    6: Result := AForm.ChoiceBtn7;
    7: Result := AForm.ChoiceBtn8;
  else
    Result := nil;
  end;
end;

function TMainForm.ChoiceButton(AIndex: Integer): TButton;
begin
  Result := ChoiceButtonInstance(Self, AIndex);
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FSession := TContextRunnerSession.Create;
  FShownOnce := False;
  FSmokeOutput := TStringList.Create;
  ApplyTheme;
  RefreshUI;
end;

procedure TMainForm.SmokeLog(const s: string);
begin
  if FSmokeOutput <> nil then
    FSmokeOutput.Add(s);
end;

procedure TMainForm.FormShow(Sender: TObject);
var
  i: Integer;
  p, argPath: string;
begin
  if FShownOnce then Exit;
  FShownOnce := True;
  FSmokeMode := False;
  FSmokePath := '';
  FSmokeSaveFile := '';
  FSmokeResultFile := '';
  FSmokeSteps := 5;
  argPath := '';
  for i := 1 to ParamCount do
  begin
    p := ParamStr(i);
    if p = '--smoke' then
      FSmokeMode := True
    else if Copy(p, 1, 8) = '--steps=' then
      FSmokeSteps := StrToIntDef(Copy(p, 9, MaxInt), 5)
    else if Copy(p, 1, 7) = '--save=' then
      FSmokeSaveFile := Copy(p, 8, MaxInt)
    else if Copy(p, 1, 9) = '--result=' then
      FSmokeResultFile := Copy(p, 10, MaxInt)
    else if Copy(p, 1, 2) <> '--' then
      argPath := p;
  end;
  if FSmokeMode then
  begin
    FSmokePath := argPath;
    TimerPulse.Enabled := False;
    RunSmoke;
    TimerSmoke.Enabled := True;
  end
  else if argPath <> '' then
    LoadPathAndRefresh(argPath);
end;

procedure TMainForm.ApplyTheme;
var
  bg, card, fg: TColor;
  i: Integer;
  b: TButton;
begin
  if ChkDark.Checked then
  begin
    bg := $00202020;
    card := $002B2B2B;
    fg := $00E8E8E8;
  end
  else
  begin
    bg := $00F5F5F5;
    card := clWhite;
    fg := $00202020;
  end;
  Color := bg;
  TopPanel.Color := bg;
  ToolPanel.Color := bg;
  WorkPanel.Color := bg;
  PanelChoices.Color := bg;
  LeftPanel.Color := card;
  RightPanel.Color := card;
  MemoScene.Color := card;
  MemoScene.Font.Color := fg;
  MemoLog.Color := card;
  MemoLog.Font.Color := fg;
  ListNumbers.Color := card;
  ListNumbers.Font.Color := fg;
  ListTasks.Color := card;
  ListTasks.Font.Color := fg;
  LblBrand.Font.Color := fg;
  LblSource.Font.Color := fg;
  LblPath.Font.Color := fg;
  LblSceneTitle.Font.Color := fg;
  LblNumbers.Font.Color := fg;
  LblTasks.Font.Color := fg;
  LblLog.Font.Color := fg;
  ChkDark.Font.Color := fg;
  for i := 0 to 7 do
  begin
    b := ChoiceButton(i);
    if b <> nil then
      b.Font.Color := clBlack;
  end;
end;

procedure TMainForm.RefreshUI;
var
  i, first: Integer;
  b: TButton;
  sl: TStringList;
  hint: string;
begin
  MemoScene.Lines.BeginUpdate;
  ListNumbers.Items.BeginUpdate;
  ListTasks.Items.BeginUpdate;
  MemoLog.Lines.BeginUpdate;
  try
    if FSession = nil then
    begin
      MemoScene.Lines.Clear;
      ListNumbers.Items.Clear;
      ListTasks.Items.Clear;
      MemoLog.Lines.Clear;
      for i := 0 to 7 do
      begin
        b := ChoiceButton(i);
        if b <> nil then b.Visible := False;
      end;
      StatusBar.SimpleText := '就绪：请点击“打开工程”或“打开游戏包”';
      Exit;
    end;

    MemoScene.Lines.Text := FSession.SceneText;

    hint := '';
    for i := 0 to 7 do
    begin
      b := ChoiceButton(i);
      if b = nil then Continue;
      if i < FSession.ChoiceCount then
      begin
        b.Caption := FSession.ChoiceText(i);
        if Trim(b.Caption) = '' then
          b.Caption := '（空白选项）';
        b.Visible := True;
        b.Enabled := True;
      end
      else
        b.Visible := False;
    end;
    if FSession.ChoiceCount > 8 then
      hint := Format('（共 %d 个选项，当前仅显示前 8 个）', [FSession.ChoiceCount]);

    ListNumbers.Items.Clear;
    for i := 0 to FSession.NumberCount - 1 do
      ListNumbers.Items.Add(FSession.NumberText(i));

    ListTasks.Items.Clear;
    for i := 0 to FSession.TaskCount - 1 do
      ListTasks.Items.Add(FSession.TaskText(i));

    MemoLog.Lines.Clear;
    first := FSession.Log.Count - 120;
    if first < 0 then first := 0;
    for i := first to FSession.Log.Count - 1 do
      MemoLog.Lines.Add(FSession.Log[i]);
    if MemoLog.Lines.Count > 1 then
      MemoLog.SelStart := Length(MemoLog.Lines.Text);

    LblPath.Caption := ExtractFileName(ExcludeTrailingPathDelimiter(FSession.SourceName));
    if FSession.Title <> '' then
      Caption := 'Z Context 运行器 - ' + FSession.Title
    else
      Caption := 'Z Context 运行器';
    StatusBar.SimpleText := Format(
      '已载入: %s | 选项 %d%s | 数值 %d | 任务 %d | 脚本调用 %d',
      [FSession.Title, FSession.ChoiceCount, hint, FSession.NumberCount,
       FSession.TaskCount, FSession.ExecutedCalls]);
  finally
    MemoScene.Lines.EndUpdate;
    ListNumbers.Items.EndUpdate;
    ListTasks.Items.EndUpdate;
    MemoLog.Lines.EndUpdate;
  end;
end;

procedure TMainForm.LoadPathAndRefresh(const APath: string);
begin
  if FSession.LoadPath(APath) then
  begin
    TimerPulse.Enabled := True;
    RefreshUI;
  end
  else
  begin
    TimerPulse.Enabled := False;
    RefreshUI;
    StatusBar.SimpleText := '载入失败: ' + FSession.LastError;
    MessageDlg('无法载入作品' + LineEnding + FSession.LastError, mtError, [mbOK], 0);
  end;
end;

procedure TMainForm.BtnOpenProjectClick(Sender: TObject);
begin
  if DlgOpenProject.Execute then
    LoadPathAndRefresh(DlgOpenProject.FileName);
end;

procedure TMainForm.BtnOpenPackageClick(Sender: TObject);
begin
  if DlgOpenPackage.Execute then
    LoadPathAndRefresh(DlgOpenPackage.FileName);
end;

procedure TMainForm.BtnSaveClick(Sender: TObject);
var
  fn: string;
begin
  if (FSession = nil) or not FSession.HasScripts then
  begin
    // packages without scripts still have state; only reject when nothing loaded
    if (FSession = nil) or (FSession.Engine = nil) then
    begin
      StatusBar.SimpleText := '尚未载入作品，无法存档';
      Exit;
    end;
  end;
  if FSession.SourceName <> '' then
    DlgSaveState.InitialDir := ExtractFileDir(FSession.SourceName);
  DlgSaveState.FileName := 'save.state';
  if not DlgSaveState.Execute then Exit;
  fn := DlgSaveState.FileName;
  if FSession.SaveState(fn) then
  begin
    TimerPulse.Enabled := True;
    StatusBar.SimpleText := '已存档: ' + ExtractFileName(fn);
  end
  else
  begin
    StatusBar.SimpleText := '存档失败: ' + FSession.LastError;
    MessageDlg('存档失败' + LineEnding + FSession.LastError, mtError, [mbOK], 0);
  end;
end;

procedure TMainForm.BtnLoadClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then
  begin
    StatusBar.SimpleText := '请先载入作品再读档';
    Exit;
  end;
  if FSession.SourceName <> '' then
    DlgOpenState.InitialDir := ExtractFileDir(FSession.SourceName);
  if not DlgOpenState.Execute then Exit;
  if FSession.LoadState(DlgOpenState.FileName) then
  begin
    RefreshUI;
    StatusBar.SimpleText := '已读档: ' + ExtractFileName(DlgOpenState.FileName);
  end
  else
  begin
    StatusBar.SimpleText := '读档失败: ' + FSession.LastError;
    MessageDlg('读档失败' + LineEnding + FSession.LastError, mtError, [mbOK], 0);
  end;
end;

procedure TMainForm.ChkDarkChange(Sender: TObject);
begin
  ApplyTheme;
end;

procedure TMainForm.ChoiceBtnClick(Sender: TObject);
var
  idx: Integer;
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if not (Sender is TButton) then Exit;
  idx := TButton(Sender).Tag;
  if FSession.ClickChoice(idx) then
    RefreshUI
  else
    StatusBar.SimpleText := '选项处理失败: ' + FSession.LastError;
end;

procedure TMainForm.BtnNumberClickClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if ListNumbers.ItemIndex < 0 then
  begin
    StatusBar.SimpleText := '请先在数值列表中选择一项';
    Exit;
  end;
  if FSession.NumberClick(ListNumbers.ItemIndex) then
    RefreshUI
  else
    StatusBar.SimpleText := '数值动作失败: ' + FSession.LastError;
end;

procedure TMainForm.ListNumbersDblClick(Sender: TObject);
begin
  BtnNumberClickClick(Sender);
end;

procedure TMainForm.TimerPulseTimer(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  FSession.Progress(0.1);
  RefreshUI;
end;

procedure TMainForm.TimerSmokeTimer(Sender: TObject);
begin
  TimerSmoke.Enabled := False;
  Close;
end;

procedure TMainForm.RunSmoke;
var
  i, fails, stepsRun: Integer;
  beforeScene, beforeNum, resultText: string;
  fs: TFileStream;
  u8: UTF8String;
begin
  fails := 0;
  stepsRun := 0;
  SmokeLog('smoke: path=' + FSmokePath);
  if not FSession.LoadPath(FSmokePath) then
  begin
    Inc(fails);
    SmokeLog('load=FAIL ' + FSession.LastError);
  end
  else
  begin
    SmokeLog('load=OK title=' + FSession.Title);
    SmokeLog(Format('sceneLen=%d choices=%d numbers=%d tasks=%d scripts=%s calls=%d',
      [Length(FSession.SceneText), FSession.ChoiceCount, FSession.NumberCount,
       FSession.TaskCount, BoolToStr(FSession.HasScripts, True), FSession.ExecutedCalls]));
    if FSession.SceneText = '' then
    begin
      Inc(fails);
      SmokeLog('scene=FAIL empty');
    end;
    for i := 1 to FSmokeSteps do
    begin
      if FSession.ChoiceCount = 0 then
      begin
        SmokeLog('step ' + IntToStr(i) + '=STOP no choices');
        Break;
      end;
      if not FSession.ClickChoice(0) then
      begin
        Inc(fails);
        SmokeLog('click=' + IntToStr(i) + ' FAIL ' + FSession.LastError);
        Break;
      end;
      Inc(stepsRun);
    end;
    SmokeLog(Format('stepsRun=%d calls=%d', [stepsRun, FSession.ExecutedCalls]));
    if (FSession.NumberCount > 0) and not FSession.NumberClick(0) then
    begin
      Inc(fails);
      SmokeLog('numberClick=FAIL ' + FSession.LastError);
    end;

    if FSmokeSaveFile <> '' then
    begin
      beforeScene := FSession.SceneText;
      beforeNum := '';
      SmokeLog(Format('afterAction sceneLen=%d choices=%d numbers=%d tasks=%d',
        [Length(beforeScene), FSession.ChoiceCount, FSession.NumberCount, FSession.TaskCount]));
      if not FSession.SaveState(FSmokeSaveFile) then
      begin
        Inc(fails);
        SmokeLog('save=FAIL ' + FSession.LastError);
      end
      else
      begin
        SmokeLog('save=OK ' + FSmokeSaveFile);
        if not FSession.LoadState(FSmokeSaveFile) then
        begin
          Inc(fails);
          SmokeLog('loadstate=FAIL ' + FSession.LastError);
        end
        else
        begin
          if FSession.SceneText <> beforeScene then
          begin
            Inc(fails);
            SmokeLog('loadstate=FAIL scene changed');
          end
          else
            SmokeLog('loadstate=OK sceneSame=TRUE choices=' + IntToStr(FSession.ChoiceCount));
        end;
      end;
    end;
    if FSession.HasScripts and (FSession.ExecutedCalls = 0) then
    begin
      Inc(fails);
      SmokeLog('scripts=FAIL never executed');
    end;
  end;
  FSmokeFailed := fails <> 0;
  SmokeLog('RESULT: ' + BoolToStr(not FSmokeFailed, 'PASS', 'FAIL') + ' fails=' + IntToStr(fails));
  resultText := FSmokeOutput.Text;
  if FSmokeResultFile <> '' then
  begin
    fs := TFileStream.Create(FSmokeResultFile, fmCreate);
    try
      u8 := UTF8String(resultText);
      if Length(u8) > 0 then
        fs.WriteBuffer(u8[1], Length(u8));
    finally
      fs.Free;
    end;
  end;
  StatusBar.SimpleText := Trim(StringReplace(resultText, LineEnding, ' | ', [rfReplaceAll]));
  RefreshUI;
end;

end.