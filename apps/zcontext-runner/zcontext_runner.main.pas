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
    BtnRestart: TButton;
    BtnAbout: TButton;
    ChkDark: TCheckBox;
    LblPath: TLabel;
    StatusBar: TStatusBar;
    WorkPanel: TPanel;
    RightPanel: TPanel;
    LblNumbers: TLabel;
    ListNumbers: TListBox;
    BtnNumberClick: TButton;
    LblTasks: TLabel;
    ListTasks: TListBox;
    LblLog: TLabel;
    MemoLog: TMemo;
    SplitterRunner: TSplitter;
    LeftPanel: TPanel;
    LblSceneTitle: TLabel;
    MemoScene: TMemo;
    PanelChoices: TPanel;
    ScrollChoices: TScrollBox;
    ChoiceBtn1: TButton;
    ChoiceBtn2: TButton;
    ChoiceBtn3: TButton;
    ChoiceBtn4: TButton;
    ChoiceBtn5: TButton;
    ChoiceBtn6: TButton;
    ChoiceBtn7: TButton;
    ChoiceBtn8: TButton;
    DlgOpenProject: TSelectDirectoryDialog;
    DlgOpenPackage: TOpenDialog;
    DlgSaveState: TSaveDialog;
    DlgOpenState: TOpenDialog;
    TimerPulse: TTimer;
    TimerSmoke: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnOpenProjectClick(Sender: TObject);
    procedure BtnOpenPackageClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnLoadClick(Sender: TObject);
    procedure BtnRestartClick(Sender: TObject);
    procedure BtnAboutClick(Sender: TObject);
    procedure ChkDarkChange(Sender: TObject);
    procedure ChoiceBtnClick(Sender: TObject);
    procedure ScrollChoicesResize(Sender: TObject);
    procedure RightPanelResize(Sender: TObject);
    procedure BtnNumberClickClick(Sender: TObject);
    procedure ListNumbersDblClick(Sender: TObject);
    procedure ListTasksClick(Sender: TObject);
    procedure LblTasksClick(Sender: TObject);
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
    FExtraChoiceBtns: TList;
    FChoiceCount: Integer;
    FLayoutChoiceLock: Boolean;
    function ChoiceButton(AIndex: Integer): TButton;
    procedure ClearExtraChoiceButtons;
    procedure SyncChoiceButtons;
    procedure LayoutChoiceButtons;
    procedure LayoutRightPanel;
    procedure ShowTaskDetail(AIndex: Integer);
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
  if (AIndex >= 0) and (AIndex < 8) then
    Result := ChoiceButtonInstance(Self, AIndex)
  else if (AIndex >= 8) and (FExtraChoiceBtns <> nil) and
    (AIndex - 8 < FExtraChoiceBtns.Count) then
    Result := TButton(FExtraChoiceBtns[AIndex - 8])
  else
    Result := nil;
end;

procedure TMainForm.FormCreate(Sender: TObject);
var
  i: Integer;
  b: TButton;
begin
  FChoiceCount := 0;
  FExtraChoiceBtns := TList.Create;
  FSession := TContextRunnerSession.Create;
  FShownOnce := False;
  FSmokeOutput := TStringList.Create;
  for i := 0 to 7 do
  begin
    b := ChoiceButton(i);
    if b <> nil then
    begin
      b.Font.Name := 'Microsoft YaHei UI';
      b.Font.Height := -16;
    end;
  end;
  ApplyTheme;
  LayoutRightPanel;
  RefreshUI;
  LayoutChoiceButtons;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  ClearExtraChoiceButtons;
  FreeAndNil(FExtraChoiceBtns);
  FreeAndNil(FSession);
  FreeAndNil(FSmokeOutput);
end;

procedure TMainForm.ClearExtraChoiceButtons;
begin
  if FExtraChoiceBtns = nil then Exit;
  while FExtraChoiceBtns.Count > 0 do
  begin
    TObject(FExtraChoiceBtns[FExtraChoiceBtns.Count - 1]).Free;
    FExtraChoiceBtns.Delete(FExtraChoiceBtns.Count - 1);
  end;
end;

procedure TMainForm.SyncChoiceButtons;
var
  i, count: Integer;
  b: TButton;
  cap: string;
begin
  if FExtraChoiceBtns = nil then Exit;
  if FSession = nil then
    count := 0
  else
    count := FSession.ChoiceCount;

  if count <> FChoiceCount then
  begin
    ClearExtraChoiceButtons;
    for i := 8 to count - 1 do
    begin
      b := TButton.Create(ScrollChoices);
      b.Parent := ScrollChoices;
      b.Tag := i;
      b.Anchors := [akLeft, akTop];
      b.Font.Name := 'Microsoft YaHei UI';
      b.Font.Height := -16;
      b.Font.Color := clBlack;
      b.Visible := True;
      b.TabOrder := i;
      b.OnClick := ChoiceBtnClick;
      FExtraChoiceBtns.Add(b);
    end;
    FChoiceCount := count;
    if ScrollChoices <> nil then
      ScrollChoices.VertScrollBar.Position := 0;
  end;

  for i := 0 to count - 1 do
  begin
    b := ChoiceButton(i);
    if b = nil then Continue;
    if FSession <> nil then
      cap := FSession.ChoiceText(i)
    else
      cap := '';
    if Trim(cap) = '' then
      cap := '（空白选项）';
    b.Caption := cap;
    b.Visible := True;
    b.Enabled := True;
  end;

  for i := count to 7 do
  begin
    b := ChoiceButton(i);
    if b <> nil then b.Visible := False;
  end;
end;

procedure TMainForm.LayoutChoiceButtons;
var
  i, w, rows, need: Integer;
  b: TButton;
begin
  if (ScrollChoices = nil) or FLayoutChoiceLock then Exit;
  FLayoutChoiceLock := True;
  try
    w := (ScrollChoices.ClientWidth - 24) div 2;
    if w < 120 then w := 120;
    for i := 0 to FChoiceCount - 1 do
    begin
      b := ChoiceButton(i);
      if b = nil then Continue;
      b.Anchors := [akLeft, akTop];
      b.SetBounds(6 + (i mod 2) * (w + 12), 6 + (i div 2) * 50, w, 44);
    end;
    rows := (FChoiceCount + 1) div 2;
    if rows < 1 then rows := 1;
    need := 6 + rows * 50 + 4;
    if need < ScrollChoices.ClientHeight then
      need := ScrollChoices.ClientHeight;
    ScrollChoices.VertScrollBar.Range := need;
  finally
    FLayoutChoiceLock := False;
  end;
end;

procedure TMainForm.ScrollChoicesResize(Sender: TObject);
begin
  LayoutChoiceButtons;
end;

procedure TMainForm.LayoutRightPanel;
var
  h, remaining, logH, rem2, numH, taskH, y: Integer;
begin
  if (RightPanel = nil) or (ListNumbers = nil) or (ListTasks = nil) or
    (MemoLog = nil) or (LblNumbers = nil) or (LblTasks = nil) or
    (LblLog = nil) or (BtnNumberClick = nil) then Exit;
  h := RightPanel.ClientHeight;
  if h < 320 then Exit;

  { Reserve 150 px for labels, button and margins; share the rest between
    the numbers list, tasks list and event log with a readable log floor. }
  remaining := h - 150;
  if remaining < 180 then remaining := 180;
  logH := (remaining * 178) div 548;
  if logH < 100 then logH := 100;
  rem2 := remaining - logH;
  if rem2 < 150 then
  begin
    rem2 := 150;
    logH := remaining - rem2;
    if logH < 90 then logH := 90;
  end;
  numH := (rem2 * 230) div 370;
  if numH < 90 then numH := 90;
  taskH := rem2 - numH;
  if taskH < 60 then
  begin
    taskH := 60;
    numH := rem2 - taskH;
  end;

  y := 8;
  LblNumbers.Top := y;
  Inc(y, 26);
  ListNumbers.Top := y;
  ListNumbers.Height := numH;
  Inc(y, numH + 8);
  BtnNumberClick.Top := y;
  Inc(y, 40);
  LblTasks.Top := y;
  Inc(y, 26);
  ListTasks.Top := y;
  ListTasks.Height := taskH;
  Inc(y, taskH + 8);
  LblLog.Top := y;
  Inc(y, 26);
  MemoLog.Top := y;
  MemoLog.Height := h - y - 8;
  if MemoLog.Height < 40 then MemoLog.Height := 40;
end;

procedure TMainForm.RightPanelResize(Sender: TObject);
begin
  LayoutRightPanel;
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
  ScrollChoices.Color := bg;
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
  for i := 0 to FChoiceCount - 1 do
  begin
    b := ChoiceButton(i);
    if b <> nil then
      b.Font.Color := clBlack;
  end;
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
      SyncChoiceButtons;
      LayoutChoiceButtons;
      StatusBar.SimpleText := '就绪：请点击“打开工程”或“打开游戏包”';
      Exit;
    end;

    MemoScene.Lines.Text := FSession.SceneText;

    SyncChoiceButtons;
    LayoutChoiceButtons;
    hint := '';
    if FSession.ChoiceCount > 8 then
      hint := Format('（共 %d 个选项，可滚动查看）', [FSession.ChoiceCount]);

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

procedure TMainForm.BtnRestartClick(Sender: TObject);
var
  src: string;
begin
  if (FSession = nil) or (FSession.SourceName = '') then
  begin
    StatusBar.SimpleText := '尚未载入作品，无法重新开始';
    Exit;
  end;
  if MessageDlg('确定重新开始当前作品吗？未存档的进度会丢失。',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  src := FSession.SourceName;
  if FSession.LoadPath(src) then
  begin
    TimerPulse.Enabled := True;
    RefreshUI;
    StatusBar.SimpleText := '已重新开始: ' + ExtractFileName(ExcludeTrailingPathDelimiter(src));
  end
  else
  begin
    TimerPulse.Enabled := False;
    RefreshUI;
    StatusBar.SimpleText := '重新开始失败: ' + FSession.LastError;
    MessageDlg('重新开始失败' + LineEnding + FSession.LastError, mtError, [mbOK], 0);
  end;
end;

procedure TMainForm.BtnAboutClick(Sender: TObject);
var
  sl: TStringList;
  s: string;
begin
  if (FSession = nil) or (FSession.SourceName = '') then
  begin
    StatusBar.SimpleText := '尚未载入作品，无法查看作品信息';
    Exit;
  end;
  sl := TStringList.Create;
  try
    s := FSession.Title;
    if s <> '' then sl.Add('标题：' + s);
    s := FSession.ModuleAuthor;
    if s <> '' then sl.Add('作者：' + s);
    s := FSession.ModuleWeb;
    if s <> '' then sl.Add('网站：' + s);
    sl.Add('来源：' + FSession.SourceName);
    s := FSession.ModuleWelcome;
    if s <> '' then
    begin
      sl.Add('');
      sl.Add('欢迎信息：');
      sl.Add(s);
    end;
    sl.Add('');
    if FSession.HasScripts then
      sl.Add('脚本引擎：Z.PascalScript')
    else
      sl.Add('脚本引擎：未载入脚本');
    sl.Add(Format('当前状态：选项 %d | 数值 %d | 任务 %d | 脚本调用 %d',
      [FSession.ChoiceCount, FSession.NumberCount, FSession.TaskCount,
       FSession.ExecutedCalls]));
    MessageDlg(sl.Text, mtInformation, [mbOK], 0);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.ShowTaskDetail(AIndex: Integer);
var
  detail: string;
begin
  if (FSession = nil) or (AIndex < 0) or (AIndex >= FSession.TaskCount) then Exit;
  detail := FSession.TaskDetail(AIndex);
  if detail = '' then Exit;
  MessageDlg(detail, mtInformation, [mbOK], 0);
end;

procedure TMainForm.ListTasksClick(Sender: TObject);
begin
  if (FSession = nil) or (ListTasks.ItemIndex < 0) then Exit;
  ShowTaskDetail(ListTasks.ItemIndex);
end;

procedure TMainForm.LblTasksClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.TaskCount = 0) then
  begin
    StatusBar.SimpleText := '当前作品没有任务';
    Exit;
  end;
  if ListTasks.ItemIndex >= 0 then
    ShowTaskDetail(ListTasks.ItemIndex)
  else
    ShowTaskDetail(0);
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