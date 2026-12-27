unit zcontext_editor.templatelib;

{ 模板库对话框：浏览并插入内置战斗模板与小游戏模板。
  布局全部在 zcontext_editor.templatelib.lfm 中声明。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, ComCtrls, Buttons,
  Dialogs, zcontext_editor.gametemplates, Z.ContextEditor.Core;

type
  TTemplateInsertEvent = procedure(Sender: TObject; AKind, AIndex: Integer;
    out AMessage: string) of object;

  TGameTemplateDialog = class(TForm)
    LblHint: TLabel;
    Pages: TPageControl;
    TabBattle: TTabSheet;
    TabMiniGame: TTabSheet;
    LblBattleList: TLabel;
    LstBattle: TListBox;
    LblBattlePreview: TLabel;
    MemoBattle: TMemo;
    LblMiniGameList: TLabel;
    LstMiniGame: TListBox;
    LblMiniGamePreview: TLabel;
    MemoMiniGame: TMemo;
    PanelFooter: TPanel;
    LblStatus: TLabel;
    BtnInsert: TBitBtn;
    BtnClose: TBitBtn;
    procedure FormCreate(Sender: TObject);
    procedure LstBattleClick(Sender: TObject);
    procedure LstMiniGameClick(Sender: TObject);
    procedure LstBattleEnter(Sender: TObject);
    procedure LstMiniGameEnter(Sender: TObject);
    procedure BtnInsertClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
  private
    FOnInsertTemplate: TTemplateInsertEvent;
    procedure FillLists;
    procedure UpdateBattlePreview;
    procedure UpdateMiniGamePreview;
    function SelectedKind: Integer;
    function SelectedIndex: Integer;
    procedure UpdateInsertEnabled;
  public
    procedure SelectKind(AKind: Integer);
    property OnInsertTemplate: TTemplateInsertEvent read FOnInsertTemplate
      write FOnInsertTemplate;
  end;

implementation

{$R *.lfm}

procedure TGameTemplateDialog.FormCreate(Sender: TObject);
begin
  FillLists;
  Pages.ActivePage := TabBattle;
  LstBattle.ItemIndex := 0;
  LstMiniGame.ItemIndex := 0;
  UpdateBattlePreview;
  UpdateMiniGamePreview;
  LblStatus.Caption := '选择一个模板，点“插入到工程”。';
end;

procedure TGameTemplateDialog.FillLists;
var
  i: Integer;
  s: TBattleTemplateSpec;
  g: TMiniGameTemplateSpec;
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

procedure TGameTemplateDialog.UpdateInsertEnabled;
begin
  if Pages.ActivePage = TabBattle then
    BtnInsert.Enabled := (LstBattle.ItemIndex >= 0) and (LstBattle.ItemIndex < BattleTemplateCount)
  else
    BtnInsert.Enabled := (LstMiniGame.ItemIndex >= 0) and (LstMiniGame.ItemIndex < MiniGameTemplateCount);
end;

function TGameTemplateDialog.SelectedKind: Integer;
begin
  if Pages.ActivePage = TabMiniGame then
    Result := TemplateKindMiniGame
  else
    Result := TemplateKindBattle;
end;

function TGameTemplateDialog.SelectedIndex: Integer;
begin
  if Pages.ActivePage = TabMiniGame then
    Result := LstMiniGame.ItemIndex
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

procedure TGameTemplateDialog.BtnInsertClick(Sender: TObject);
var
  msg: string;
  kind, idx: Integer;
begin
  kind := SelectedKind;
  idx := SelectedIndex;
  msg := '';
  if Assigned(FOnInsertTemplate) then
    FOnInsertTemplate(Self, kind, idx, msg);
  if msg <> '' then
    LblStatus.Caption := msg;
  if msg <> '' then
    ShowMessage(msg);
end;

procedure TGameTemplateDialog.SelectKind(AKind: Integer);
begin
  if AKind = TemplateKindMiniGame then
    Pages.ActivePage := TabMiniGame
  else
    Pages.ActivePage := TabBattle;
  UpdateInsertEnabled;
  if Visible then
  begin
    if Pages.ActivePage = TabBattle then
      LstBattle.SetFocus
    else
      LstMiniGame.SetFocus;
  end;
end;

procedure TGameTemplateDialog.BtnCloseClick(Sender: TObject);
begin
  Close;
end;

end.