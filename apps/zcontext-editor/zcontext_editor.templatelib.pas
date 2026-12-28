unit zcontext_editor.templatelib;

{ 模板库对话框：用“选模板 → 选入口场景 / 返回场景 → 一键插入”的方式浏览并插入
  内置战斗模板、小游戏模板与即时响应交互模板。
  布局全部在 zcontext_editor.templatelib.lfm 中声明。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls, Buttons,
  Dialogs, Graphics, zcontext_editor.gametemplates, Z.ContextEngine.V2,
  Z.ContextEditor.Core;

type
  TTemplateInsertEvent = procedure(Sender: TObject; AKind, AIndex: Integer;
    const AEntryScenePath, AReturnPath: string; AAddEntry: Boolean;
    out AMessage: string) of object;

  TGameTemplateDialog = class(TForm)
    LblHint: TLabel;
    PanelTarget: TPanel;
    LblEntry: TLabel;
    CbEntryScene: TComboBox;
    LblReturn: TLabel;
    CbReturnScene: TComboBox;
    ChkAutoEntry: TCheckBox;
    LblTargetTip: TLabel;
    Pages: TPageControl;
    TabBattle: TTabSheet;
    TabMiniGame: TTabSheet;
    TabInteraction: TTabSheet;
    LblBattleList: TLabel;
    LstBattle: TListBox;
    LblBattlePreview: TLabel;
    MemoBattle: TMemo;
    LblMiniGameList: TLabel;
    LstMiniGame: TListBox;
    LblMiniGamePreview: TLabel;
    MemoMiniGame: TMemo;
    LblInteractionList: TLabel;
    LstInteraction: TListBox;
    LblInteractionPreview: TLabel;
    MemoInteraction: TMemo;
    PanelFooter: TPanel;
    LblStatus: TLabel;
    BtnInsert: TBitBtn;
    BtnClose: TBitBtn;
    procedure FormCreate(Sender: TObject);
    procedure LstBattleClick(Sender: TObject);
    procedure LstMiniGameClick(Sender: TObject);
    procedure LstInteractionClick(Sender: TObject);
    procedure LstBattleEnter(Sender: TObject);
    procedure LstMiniGameEnter(Sender: TObject);
    procedure LstInteractionEnter(Sender: TObject);
    procedure CbSceneChange(Sender: TObject);
    procedure ChkAutoEntryClick(Sender: TObject);
    procedure BtnInsertClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
  private
    FOnInsertTemplate: TTemplateInsertEvent;
    FProject: TV2Project;
    FCurrentPath: string;
    FScenePaths: TStringList;
    FLoadingScenes: Boolean;
    procedure FillLists;
    procedure FillScenes;
    procedure UpdateBattlePreview;
    procedure UpdateMiniGamePreview;
    procedure UpdateInteractionPreview;
    procedure UpdateInsertEnabled;
    function SelectedKind: Integer;
    function SelectedIndex: Integer;
    function EntryPath: string;
    function ReturnPath: string;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BindProject(AProject: TV2Project; const ACurrentPath: string);
    procedure SelectKind(AKind: Integer);
    property OnInsertTemplate: TTemplateInsertEvent read FOnInsertTemplate
      write FOnInsertTemplate;
  end;

implementation

{$R *.lfm}

constructor TGameTemplateDialog.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FScenePaths := TStringList.Create;
end;

destructor TGameTemplateDialog.Destroy;
begin
  FScenePaths.Free;
  inherited Destroy;
end;

procedure TGameTemplateDialog.FormCreate(Sender: TObject);
begin
  FillLists;
  Pages.ActivePage := TabBattle;
  LstBattle.ItemIndex := 0;
  LstMiniGame.ItemIndex := 0;
  LstInteraction.ItemIndex := 0;
  UpdateBattlePreview;
  UpdateMiniGamePreview;
  UpdateInteractionPreview;
  LblStatus.Font.Color := clDefault;
  LblStatus.Caption := '三步完成：① 选模板；② 选入口场景和返回场景；③ 点“一键插入并绑定闭环”。';
  UpdateInsertEnabled;
end;

procedure TGameTemplateDialog.FillLists;
var
  i: Integer;
  s: TBattleTemplateSpec;
  g: TMiniGameTemplateSpec;
  t: TInteractionTemplateSpec;
begin
  LstBattle.Items.Clear;
  for i := 0 to BattleTemplateCount - 1 do
  begin
    s := BattleTemplateSpecAt(i);
    LstBattle.Items.Add(s.Title + '  [' + s.Mode + ']');
  end;
  LstMiniGame.Items.Clear;
  for i := 0 to MiniGameTemplateCount - 1 do
  begin
    g := MiniGameTemplateSpecAt(i);
    LstMiniGame.Items.Add(g.Title);
  end;
  LstInteraction.Items.Clear;
  for i := 0 to InteractionTemplateCount - 1 do
  begin
    t := InteractionTemplateSpecAt(i);
    LstInteraction.Items.Add(t.Title);
  end;
end;

procedure TGameTemplateDialog.FillScenes;
var
  keepEntry, keepReturn: string;
  prevEntry, prevReturn: Integer;

  procedure Walk(N: TV2Node; const Path: string);
  var
    i: Integer;
    child: TV2Node;
    childPath: string;
  begin
    if N.Cls = 'Interactive' then
    begin
      FScenePaths.Add(Path);
      CbEntryScene.Items.Add(Path + ' · ' + string(N.Text));
      CbReturnScene.Items.Add(Path + ' · ' + string(N.Text));
    end;
    for i := 0 to N.Children.Count - 1 do
    begin
      child := TV2Node(N.Children[i]);
      childPath := Path + ':' + IntToStr(child.ID);
      Walk(child, childPath);
    end;
  end;

  function IndexOfPath(const APath: string): Integer;
  var
    k: Integer;
  begin
    for k := 0 to FScenePaths.Count - 1 do
      if FScenePaths[k] = APath then Exit(k);
    Result := -1;
  end;

begin
  FLoadingScenes := True;
  try
    keepEntry := EntryPath;
    keepReturn := ReturnPath;
    FScenePaths.Clear;
    CbEntryScene.Items.Clear;
    CbReturnScene.Items.Clear;
    CbEntryScene.ItemIndex := -1;
    CbReturnScene.ItemIndex := -1;
    if (FProject <> nil) and (FProject.Root <> nil) then
      Walk(FProject.Root, IntToStr(FProject.Root.ID));
    prevEntry := IndexOfPath(keepEntry);
    prevReturn := IndexOfPath(keepReturn);
    if (prevEntry < 0) and (CbEntryScene.Items.Count > 0) then prevEntry := 0;
    if (prevReturn < 0) then prevReturn := prevEntry;
    CbEntryScene.ItemIndex := prevEntry;
    CbReturnScene.ItemIndex := prevReturn;
  finally
    FLoadingScenes := False;
  end;
  ChkAutoEntry.Enabled := CbEntryScene.Items.Count > 0;
  if not ChkAutoEntry.Enabled then
  begin
    ChkAutoEntry.Checked := False;
    ChkAutoEntry.Caption := '当前工程还没有可插入的场景，请先新建一个场景';
  end
  else
    ChkAutoEntry.Caption := '在入口场景自动添加选项按钮（打开模板；完成后可返回出发场景）';
end;

procedure TGameTemplateDialog.BindProject(AProject: TV2Project; const ACurrentPath: string);
var
  idx: Integer;
begin
  FProject := AProject;
  FScenePaths.Clear;
  CbEntryScene.Items.Clear;
  CbReturnScene.Items.Clear;
  CbEntryScene.ItemIndex := -1;
  CbReturnScene.ItemIndex := -1;
  if (AProject <> nil) and (AProject.Root <> nil) then
  begin
    FillScenes;
    idx := -1;
    if ACurrentPath <> '' then
      idx := FScenePaths.IndexOf(ACurrentPath);
    if idx < 0 then idx := 0;
    FLoadingScenes := True;
    try
      if FScenePaths.Count > 0 then
      begin
        CbEntryScene.ItemIndex := idx;
        CbReturnScene.ItemIndex := idx;
      end;
    finally
      FLoadingScenes := False;
    end;
    ChkAutoEntry.Checked := CbEntryScene.Items.Count > 0;
    ChkAutoEntry.Enabled := CbEntryScene.Items.Count > 0;
    CbEntryScene.Enabled := ChkAutoEntry.Checked;
  end;
end;

procedure TGameTemplateDialog.UpdateBattlePreview;
begin
  if (LstBattle.ItemIndex < 0) or (LstBattle.ItemIndex >= BattleTemplateCount) then
  begin
    MemoBattle.Text := '请选择左侧的战斗模板。';
    Exit;
  end;
  MemoBattle.Text := LclText(BattleTemplatePreview(LstBattle.ItemIndex));
end;

procedure TGameTemplateDialog.UpdateMiniGamePreview;
begin
  if (LstMiniGame.ItemIndex < 0) or (LstMiniGame.ItemIndex >= MiniGameTemplateCount) then
  begin
    MemoMiniGame.Text := '请选择左侧的小游戏模板。';
    Exit;
  end;
  MemoMiniGame.Text := LclText(MiniGameTemplatePreview(LstMiniGame.ItemIndex));
end;

procedure TGameTemplateDialog.UpdateInteractionPreview;
begin
  if (LstInteraction.ItemIndex < 0) or (LstInteraction.ItemIndex >= InteractionTemplateCount) then
  begin
    MemoInteraction.Text := '请选择左侧的即时响应交互模板。';
    Exit;
  end;
  MemoInteraction.Text := LclText(InteractionTemplatePreview(LstInteraction.ItemIndex));
end;

function TGameTemplateDialog.EntryPath: string;
begin
  Result := '';
  if (CbEntryScene.ItemIndex >= 0) and (CbEntryScene.ItemIndex < FScenePaths.Count) then
    Result := FScenePaths[CbEntryScene.ItemIndex];
end;

function TGameTemplateDialog.ReturnPath: string;
begin
  Result := '';
  if (CbReturnScene.ItemIndex >= 0) and (CbReturnScene.ItemIndex < FScenePaths.Count) then
    Result := FScenePaths[CbReturnScene.ItemIndex];
end;

procedure TGameTemplateDialog.UpdateInsertEnabled;
begin
  if Pages.ActivePage = TabBattle then
    BtnInsert.Enabled := (LstBattle.ItemIndex >= 0) and (LstBattle.ItemIndex < BattleTemplateCount)
  else if Pages.ActivePage = TabMiniGame then
    BtnInsert.Enabled := (LstMiniGame.ItemIndex >= 0) and (LstMiniGame.ItemIndex < MiniGameTemplateCount)
  else
    BtnInsert.Enabled := (LstInteraction.ItemIndex >= 0) and (LstInteraction.ItemIndex < InteractionTemplateCount);
end;

function TGameTemplateDialog.SelectedKind: Integer;
begin
  if Pages.ActivePage = TabMiniGame then
    Result := TemplateKindMiniGame
  else if Pages.ActivePage = TabInteraction then
    Result := TemplateKindInteraction
  else
    Result := TemplateKindBattle;
end;

function TGameTemplateDialog.SelectedIndex: Integer;
begin
  if Pages.ActivePage = TabMiniGame then
    Result := LstMiniGame.ItemIndex
  else if Pages.ActivePage = TabInteraction then
    Result := LstInteraction.ItemIndex
  else
    Result := LstBattle.ItemIndex;
end;

procedure TGameTemplateDialog.LstBattleClick(Sender: TObject);
begin
  UpdateBattlePreview;
  UpdateInsertEnabled;
end;

procedure TGameTemplateDialog.LstMiniGameClick(Sender: TObject);
begin
  UpdateMiniGamePreview;
  UpdateInsertEnabled;
end;

procedure TGameTemplateDialog.LstInteractionClick(Sender: TObject);
begin
  UpdateInteractionPreview;
  UpdateInsertEnabled;
end;

procedure TGameTemplateDialog.LstBattleEnter(Sender: TObject);
begin
  UpdateBattlePreview;
  UpdateInsertEnabled;
end;

procedure TGameTemplateDialog.LstMiniGameEnter(Sender: TObject);
begin
  UpdateMiniGamePreview;
  UpdateInsertEnabled;
end;

procedure TGameTemplateDialog.LstInteractionEnter(Sender: TObject);
begin
  UpdateInteractionPreview;
  UpdateInsertEnabled;
end;

procedure TGameTemplateDialog.CbSceneChange(Sender: TObject);
begin
  if FLoadingScenes then Exit;
end;

procedure TGameTemplateDialog.ChkAutoEntryClick(Sender: TObject);
begin
  CbEntryScene.Enabled := ChkAutoEntry.Checked;
end;

procedure TGameTemplateDialog.BtnInsertClick(Sender: TObject);
var
  msg, ep, rp: string;
  kind, idx: Integer;
  addEntry: Boolean;
begin
  kind := SelectedKind;
  idx := SelectedIndex;
  ep := EntryPath;
  rp := ReturnPath;
  addEntry := ChkAutoEntry.Checked;
  if addEntry and (ep = '') then
  begin
    LblStatus.Font.Color := clRed;
    LblStatus.Caption := '请先选择入口场景，或取消“在入口场景自动添加选项按钮”。';
    Exit;
  end;
  if rp = '' then rp := ep;
  msg := '';
  if Assigned(FOnInsertTemplate) then
    FOnInsertTemplate(Self, kind, idx, ep, rp, addEntry, msg);
  if msg <> '' then
  begin
    if Pos('已插入', msg) = 1 then
    begin
      LblStatus.Font.Color := clGreen;
      LblStatus.Caption := msg + ' 可继续插入，或点“关闭”回到主界面查看。';
    end
    else
    begin
      LblStatus.Font.Color := clRed;
      LblStatus.Caption := msg;
    end;
  end;
end;

procedure TGameTemplateDialog.SelectKind(AKind: Integer);
begin
  if AKind = TemplateKindMiniGame then
    Pages.ActivePage := TabMiniGame
  else if AKind = TemplateKindInteraction then
    Pages.ActivePage := TabInteraction
  else
    Pages.ActivePage := TabBattle;
  UpdateInsertEnabled;
  if Visible then
  begin
    if Pages.ActivePage = TabBattle then
      LstBattle.SetFocus
    else if Pages.ActivePage = TabMiniGame then
      LstMiniGame.SetFocus
    else
      LstInteraction.SetFocus;
  end;
end;

procedure TGameTemplateDialog.BtnCloseClick(Sender: TObject);
begin
  Close;
end;

end.