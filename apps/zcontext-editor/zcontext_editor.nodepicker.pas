unit zcontext_editor.nodepicker;

{ 旧 TextGame 风格的选择节点对话框（Select node...）。
  树中列出当前工程的全部上下文节点，返回选中节点的路径。
  节点类型图标与主界面共用 TypeClassIcon；顶部支持即时筛选，
  底部显示筛选计数与当前选中路径。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Forms, Controls, Graphics, StdCtrls, ExtCtrls, ComCtrls,
  LCLType, Dialogs,
  Z.ContextEngine.V2, Z.ContextEditor.Core, zcontext_editor.visuals;

type
  TNodePickerDialog = class(TForm)
    PanelTop: TPanel;
    LblTitle: TLabel;
    LblPrompt: TLabel;
    EditFilter: TEdit;
    PanelTopLine: TPanel;
    PanelBottom: TPanel;
    PanelBottomLine: TPanel;
    LblCount: TLabel;
    BtnOK: TButton;
    BtnCancel: TButton;
    TreeNodes: TTreeView;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure TreeNodesDblClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TreeSelectionChanged(Sender: TObject);
    procedure EditFilterChange(Sender: TObject);
  private
    FProject: TV2Project;
    FPaths: TStringList;
    FSelectedPath: string;
    FTotalNodes: Integer;
    FImages: TImageList;
    procedure BuildNode(ANode: TV2Node; AItem: TTreeNode;
      const AParentPath, AFilter: string; AFiltering: Boolean);
    function CountNodes(ANode: TV2Node): Integer;
    function SubtreeMatches(ANode: TV2Node; const AParentPath,
      AFilter: string): Boolean;
    procedure RebuildTree(const AFilter, AKeepPath: string);
    procedure UpdateSelectedFromTree;
    procedure UpdateCount;
    function FindNodeByPath(const APath: string): TTreeNode;
  public
    destructor Destroy; override;
    class function PickNode(AProject: TV2Project;
      const ACurrentPath, APrompt: string): string;
  end;

implementation

{$R *.lfm}

function SingleLineText(const S: string): string;
var
  p: Integer;
begin
  Result := S;
  p := Pos(#13, Result);
  if p > 0 then Result := Copy(Result, 1, p - 1);
  p := Pos(#10, Result);
  if p > 0 then Result := Copy(Result, 1, p - 1);
  Result := Trim(Result);
  if Result = '' then Result := '（无文本）';
end;

function QueryMatches(const AText, AQuery: string): Boolean;
var
  q, blob, tok: string;
  i, j: Integer;
begin
  Result := True;
  q := LowerCase(Trim(AQuery));
  if q = '' then Exit;
  blob := LowerCase(AText);
  i := 1;
  while i <= Length(q) do
  begin
    while (i <= Length(q)) and (q[i] <= ' ') do
      Inc(i);
    if i > Length(q) then Break;
    j := i;
    while (j <= Length(q)) and (q[j] > ' ') do
      Inc(j);
    tok := Copy(q, i, j - i);
    if Pos(tok, blob) = 0 then
      Exit(False);
    i := j;
  end;
end;

function NodeSearchText(ANode: TV2Node; const APath: string): string;
begin
  Result := SingleLineText(LclText(ANode.Text)) + ' ' +
    string(ANode.Cls) + ' ' + APath;
end;

procedure TNodePickerDialog.FormCreate(Sender: TObject);
var
  P: TEditorPalette;
begin
  FPaths := TStringList.Create;
  FPaths.CaseSensitive := True;
  FImages := TImageList.Create(Self);
  FImages.Width := 16;
  FImages.Height := 16;
  LoadEditorIcons(FImages);
  TreeNodes.Images := FImages;
  BtnOK.ModalResult := mrOK;
  BtnCancel.ModalResult := mrCancel;

  P := MakeEditorPalette(False);
  Color := P.Bg;
  PanelTop.Color := P.Surface;
  PanelBottom.Color := P.Surface;
  PanelTopLine.Color := P.BorderSoft;
  PanelBottomLine.Color := P.BorderSoft;
  LblTitle.Font.Color := P.Text;
  LblPrompt.Font.Color := P.TextMuted;
  EditFilter.Color := P.Surface;
  EditFilter.Font.Color := P.Text;
  LblCount.Font.Color := P.TextMuted;
  TreeNodes.Color := P.Surface;
  TreeNodes.Font.Color := P.Text;
  BtnOK.Font.Style := [fsBold];

  if Assigned(LblPrompt) then
    LblPrompt.Caption := '选择跳转目标节点：';
end;

destructor TNodePickerDialog.Destroy;
begin
  FPaths.Free;
  inherited Destroy;
end;

procedure TNodePickerDialog.FormShow(Sender: TObject);
begin
  if Assigned(EditFilter) then
  begin
    EditFilter.SetFocus;
    EditFilter.SelectAll;
  end;
end;

procedure TNodePickerDialog.TreeSelectionChanged(Sender: TObject);
begin
  UpdateSelectedFromTree;
  UpdateCount;
end;

procedure TNodePickerDialog.EditFilterChange(Sender: TObject);
begin
  if not Assigned(FPaths) then Exit;
  RebuildTree(EditFilter.Text, FSelectedPath);
end;

function TNodePickerDialog.FindNodeByPath(const APath: string): TTreeNode;
var
  i, idx: Integer;
begin
  Result := nil;
  if APath = '' then Exit;
  idx := FPaths.IndexOf(APath);
  if idx < 0 then Exit;
  for i := 0 to TreeNodes.Items.Count - 1 do
    if TreeNodes.Items[i].Data = Pointer(PtrInt(idx)) then
      Exit(TreeNodes.Items[i]);
end;

procedure TNodePickerDialog.UpdateSelectedFromTree;
var
  idx: Integer;
begin
  if TreeNodes.Selected = nil then
    FSelectedPath := ''
  else
  begin
    idx := PtrInt(TreeNodes.Selected.Data);
    if (idx >= 0) and (idx < FPaths.Count) then
      FSelectedPath := FPaths[idx]
    else
      FSelectedPath := '';
  end;
end;

procedure TNodePickerDialog.UpdateCount;
var
  msg: string;
begin
  if not Assigned(LblCount) then Exit;
  if Trim(EditFilter.Text) <> '' then
    msg := Format('显示 %d / %d 个节点', [FPaths.Count, FTotalNodes])
  else
    msg := Format('共 %d 个节点', [FPaths.Count]);
  if FSelectedPath <> '' then
    msg := msg + ' · 已选：' + FSelectedPath;
  LblCount.Caption := msg;
end;

function TNodePickerDialog.CountNodes(ANode: TV2Node): Integer;
var
  i: Integer;
begin
  Result := 0;
  if ANode = nil then Exit;
  Result := 1;
  for i := 0 to ANode.Children.Count - 1 do
    Inc(Result, CountNodes(TV2Node(ANode.Children[i])));
end;

function TNodePickerDialog.SubtreeMatches(ANode: TV2Node;
  const AParentPath, AFilter: string): Boolean;
var
  path: string;
  i: Integer;
begin
  Result := False;
  if ANode = nil then Exit;
  path := string(NodePathOf(U8Text(AParentPath), ANode.ID));
  if QueryMatches(NodeSearchText(ANode, path), AFilter) then
    Exit(True);
  for i := 0 to ANode.Children.Count - 1 do
    if SubtreeMatches(TV2Node(ANode.Children[i]), path, AFilter) then
      Exit(True);
end;

procedure TNodePickerDialog.BuildNode(ANode: TV2Node; AItem: TTreeNode;
  const AParentPath, AFilter: string; AFiltering: Boolean);
var
  path, cap: string;
  tn: TTreeNode;
  idx, i: Integer;
begin
  if ANode = nil then Exit;
  path := string(NodePathOf(U8Text(AParentPath), ANode.ID));
  if AFiltering and not SubtreeMatches(ANode, AParentPath, AFilter) then
    Exit;
  idx := FPaths.Add(path);
  cap := SingleLineText(LclText(ANode.Text)) + '  [' + string(ANode.Cls) + ' · ' + path + ']';
  tn := TreeNodes.Items.AddChildObject(AItem, cap, Pointer(PtrInt(idx)));
  tn.ImageIndex := TypeClassIcon(string(ANode.Cls));
  tn.SelectedIndex := tn.ImageIndex;
  for i := 0 to ANode.Children.Count - 1 do
    BuildNode(TV2Node(ANode.Children[i]), tn, path, AFilter, AFiltering);
  tn.Expanded := True;
end;

procedure TNodePickerDialog.RebuildTree(const AFilter, AKeepPath: string);
var
  filterTrimmed, keep: string;
  filtering: Boolean;
  n: TTreeNode;
begin
  filterTrimmed := Trim(AFilter);
  filtering := filterTrimmed <> '';
  keep := AKeepPath;
  TreeNodes.Items.BeginUpdate;
  try
    TreeNodes.Items.Clear;
    FPaths.Clear;
    if FProject <> nil then
      BuildNode(FProject.Root, nil, '', filterTrimmed, filtering);
  finally
    TreeNodes.Items.EndUpdate;
  end;
  n := FindNodeByPath(keep);
  if n = nil then
    n := TreeNodes.Items.GetFirstNode;
  if n <> nil then
  begin
    TreeNodes.Selected := n;
    n.MakeVisible;
  end;
  UpdateSelectedFromTree;
  UpdateCount;
end;

procedure TNodePickerDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_RETURN then
  begin
    BtnOKClick(nil);
    Key := 0;
  end;
end;

procedure TNodePickerDialog.BtnOKClick(Sender: TObject);
begin
  UpdateSelectedFromTree;
  if FSelectedPath = '' then
  begin
    ShowMessage('请先选择一个节点。');
    Exit;
  end;
  ModalResult := mrOK;
end;

procedure TNodePickerDialog.TreeNodesDblClick(Sender: TObject);
begin
  if TreeNodes.Selected <> nil then
    BtnOKClick(nil);
end;

class function TNodePickerDialog.PickNode(AProject: TV2Project;
  const ACurrentPath, APrompt: string): string;
var
  F: TNodePickerDialog;
  idx: Integer;
  n: TTreeNode;
begin
  Result := '';
  if (AProject = nil) or (AProject.Root = nil) then Exit;
  F := TNodePickerDialog.Create(nil);
  try
    F.FProject := AProject;
    F.FTotalNodes := F.CountNodes(AProject.Root);
    if APrompt <> '' then
      F.LblPrompt.Caption := APrompt;
    F.FSelectedPath := ACurrentPath;
    F.RebuildTree('', ACurrentPath);
    if F.ShowModal = mrOK then
      Result := F.FSelectedPath;
  finally
    F.Free;
  end;
end;

end.