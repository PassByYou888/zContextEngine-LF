unit zcontext_editor.quickjump;

{ IDE 工作台式快速跳转（Ctrl+P）对话框。
  不改变任何工程数据结构：主窗体把上下文节点、任务、数值模块、
  脚本库单元和资源文件包装成只读条目，本对话框负责模糊筛选与选择。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, ComCtrls, ExtCtrls,
  LCLType, LResources;

type
  TQuickJumpKind = (qjContext, qjTask, qjNumber, qjCode, qjResource);

  TQuickJumpItem = class
  public
    Kind: TQuickJumpKind;
    Ref: TObject;      // 上下文/任务/数值对象；脚本与资源可为 nil
    Aux: Integer;      // 脚本库索引
    Key: string;       // 资源名等以字符串定位的目标
    KindLabel: string;
    Title: string;
    Detail: string;
    Extra: string;     // 额外参与搜索的内容（正文/脚本摘要等）
    function SearchBlob: string;
  end;

  TQuickJumpDialog = class(TForm)
    PanelSearch: TPanel;
    LblPrefix: TLabel;
    EditQuery: TEdit;
    LblSearchTip: TLabel;
    ListViewResults: TListView;
    PanelBottom: TPanel;
    LblCount: TLabel;
    BtnGo: TButton;
    BtnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditQueryChange(Sender: TObject);
    procedure EditQueryKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure ListViewResultsDblClick(Sender: TObject);
    procedure ListViewResultsKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure BtnGoClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
  private
    FItems: TList;
    FFiltered: TList;
    FSelected: TQuickJumpItem;
    procedure RebuildResults(const Query: string);
    procedure UpdateCount;
    procedure MoveSelection(Delta: Integer);
    procedure AcceptSelection;
  public
    class function Choose(AOwner: TComponent; AItems: TList;
      const AInitialQuery: string = ''): TQuickJumpItem;
  end;

function QuickJumpItemMatches(AItem: TQuickJumpItem;
  const Query: string): Boolean;

implementation

{$R *.lfm}

function TQuickJumpItem.SearchBlob: string;
begin
  Result := KindLabel + ' ' + Title + ' ' + Detail;
  if Extra <> '' then
    Result := Result + ' ' + Extra;
end;

function QuickJumpItemMatches(AItem: TQuickJumpItem;
  const Query: string): Boolean;
var
  q, blob, tok: string;
  i, j: Integer;
begin
  Result := True;
  if AItem = nil then
    Exit(False);
  q := LowerCase(Trim(Query));
  if q = '' then
    Exit;
  blob := LowerCase(AItem.SearchBlob);
  i := 1;
  while i <= Length(q) do
  begin
    while (i <= Length(q)) and (q[i] <= ' ') do
      Inc(i);
    if i > Length(q) then
      Break;
    j := i;
    while (j <= Length(q)) and (q[j] > ' ') do
      Inc(j);
    tok := Copy(q, i, j - i);
    if Pos(tok, blob) = 0 then
      Exit(False);
    i := j;
  end;
end;

procedure TQuickJumpDialog.FormCreate(Sender: TObject);
begin
  FItems := TList.Create;
  FFiltered := TList.Create;
  FSelected := nil;
end;

procedure TQuickJumpDialog.FormDestroy(Sender: TObject);
begin
  FFiltered.Free;
  FFiltered := nil;
  FItems.Free;
  FItems := nil;
end;

procedure TQuickJumpDialog.FormShow(Sender: TObject);
begin
  if Assigned(EditQuery) then
    EditQuery.SetFocus;
end;

procedure TQuickJumpDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_RETURN then
  begin
    { 焦点在编辑框或结果列表时统一由窗体会话处理 Enter，
      避免原生 ListView 吞掉 VK_RETURN 导致单击选中后回车无反应。 }
    AcceptSelection;
    Key := 0;
  end;
end;

procedure TQuickJumpDialog.RebuildResults(const Query: string);
var
  i: Integer;
  item: TQuickJumpItem;
  li: TListItem;
begin
  if not Assigned(ListViewResults) or not Assigned(FFiltered) then
    Exit;
  FSelected := nil;
  ListViewResults.Items.BeginUpdate;
  try
    ListViewResults.Items.Clear;
    FFiltered.Clear;
    for i := 0 to FItems.Count - 1 do
    begin
      item := TQuickJumpItem(FItems[i]);
      if not QuickJumpItemMatches(item, Query) then
        Continue;
      FFiltered.Add(item);
      li := ListViewResults.Items.Add;
      li.Caption := item.KindLabel;
      li.SubItems.Add(item.Title);
      li.SubItems.Add(item.Detail);
      li.Data := item;
    end;
    if ListViewResults.Items.Count > 0 then
    begin
      ListViewResults.ItemIndex := 0;
      ListViewResults.Selected := ListViewResults.Items[0];
    end;
  finally
    ListViewResults.Items.EndUpdate;
  end;
  UpdateCount;
end;

procedure TQuickJumpDialog.UpdateCount;
var
  q: string;
begin
  if not Assigned(LblCount) then
    Exit;
  q := Trim(EditQuery.Text);
  if q = '' then
    LblCount.Caption := Format('共 %d 个可跳转对象 · ↑↓ 选择，Enter 跳转，Esc 取消', [FItems.Count])
  else if FFiltered.Count = 0 then
    LblCount.Caption := Format('没有匹配“%s”的对象（共 %d 个对象）', [q, FItems.Count])
  else
    LblCount.Caption := Format('匹配 %d / %d 个对象 · ↑↓ 选择，Enter 跳转，Esc 取消',
      [FFiltered.Count, FItems.Count]);
end;

procedure TQuickJumpDialog.MoveSelection(Delta: Integer);
var
  idx: Integer;
begin
  if (not Assigned(ListViewResults)) or (ListViewResults.Items.Count = 0) then
    Exit;
  idx := ListViewResults.ItemIndex;
  if idx < 0 then
    idx := 0
  else
  begin
    Inc(idx, Delta);
    if idx < 0 then
      idx := 0;
    if idx >= ListViewResults.Items.Count then
      idx := ListViewResults.Items.Count - 1;
  end;
  ListViewResults.ItemIndex := idx;
  ListViewResults.Selected := ListViewResults.Items[idx];
  ListViewResults.Selected.MakeVisible(False);
end;

procedure TQuickJumpDialog.AcceptSelection;
begin
  if (Assigned(ListViewResults)) and (ListViewResults.ItemIndex >= 0) then
    FSelected := TQuickJumpItem(ListViewResults.Items[ListViewResults.ItemIndex].Data);
  if FSelected <> nil then
    ModalResult := mrOk;
end;

procedure TQuickJumpDialog.EditQueryChange(Sender: TObject);
begin
  RebuildResults(EditQuery.Text);
end;

procedure TQuickJumpDialog.EditQueryKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  case Key of
    VK_DOWN:
      begin
        MoveSelection(1);
        Key := 0;
      end;
    VK_UP:
      begin
        MoveSelection(-1);
        Key := 0;
      end;
    VK_RETURN:
      begin
        AcceptSelection;
        Key := 0;
      end;
  end;
end;

procedure TQuickJumpDialog.ListViewResultsDblClick(Sender: TObject);
begin
  AcceptSelection;
end;

procedure TQuickJumpDialog.ListViewResultsKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    AcceptSelection;
    Key := 0;
  end;
end;

procedure TQuickJumpDialog.BtnGoClick(Sender: TObject);
begin
  AcceptSelection;
end;

procedure TQuickJumpDialog.BtnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

class function TQuickJumpDialog.Choose(AOwner: TComponent; AItems: TList;
  const AInitialQuery: string): TQuickJumpItem;
var
  F: TQuickJumpDialog;
begin
  Result := nil;
  if AItems = nil then
    Exit;
  F := TQuickJumpDialog.Create(AOwner);
  try
    F.FItems.Clear;
    F.FItems.AddList(AItems);
    F.EditQuery.Text := AInitialQuery;
    F.RebuildResults(AInitialQuery);
    if F.ShowModal = mrOK then
      Result := F.FSelected;
  finally
    F.Free;
  end;
end;

end.