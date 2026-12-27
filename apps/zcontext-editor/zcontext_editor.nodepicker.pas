unit zcontext_editor.nodepicker;

{ 旧 TextGame 风格的选择节点对话框（Select node...）。
  树中列出当前工程的全部上下文节点，返回选中节点的路径。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, LCLType, Dialogs,
  Z.ContextEngine.V2, Z.ContextEditor.Core, zcontext_editor.visuals;

type
  TNodePickerDialog = class(TForm)
    PanelTop: TPanel;
    LblPrompt: TLabel;
    TreeNodes: TTreeView;
    PanelBottom: TPanel;
    BtnOK: TButton;
    BtnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure TreeNodesDblClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TreeSelectionChanged(Sender: TObject);
  private
    FProject: TV2Project;
    FPaths: TStringList;
    FSelectedPath: string;
    FImages: TImageList;
    procedure BuildNode(ANode: TV2Node; AItem: TTreeNode;
      const AParentPath: string);
    procedure UpdateSelectedFromTree;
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

procedure TNodePickerDialog.FormCreate(Sender: TObject);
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
  if Assigned(LblPrompt) then
    LblPrompt.Caption := '选择上下文节点：';
end;

destructor TNodePickerDialog.Destroy;
begin
  FPaths.Free;
  inherited Destroy;
end;

procedure TNodePickerDialog.TreeSelectionChanged(Sender: TObject);
begin
  UpdateSelectedFromTree;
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

procedure TNodePickerDialog.BuildNode(ANode: TV2Node; AItem: TTreeNode;
  const AParentPath: string);
var
  path, cap: string;
  tn: TTreeNode;
  idx, i: Integer;
begin
  if ANode = nil then Exit;
  path := string(NodePathOf(U8Text(AParentPath), ANode.ID));
  idx := FPaths.Add(path);
  cap := SingleLineText(LclText(ANode.Text)) + '  [' + string(ANode.Cls) + ' · ' + path + ']';
  tn := TreeNodes.Items.AddChildObject(AItem, cap, Pointer(PtrInt(idx)));
  tn.ImageIndex := TypeClassIcon(string(ANode.Cls));
  tn.SelectedIndex := tn.ImageIndex;
  for i := 0 to ANode.Children.Count - 1 do
    BuildNode(TV2Node(ANode.Children[i]), tn, path);
  tn.Expanded := True;
end;

procedure TNodePickerDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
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
  i, idx: Integer;
  n: TTreeNode;
begin
  Result := '';
  if (AProject = nil) or (AProject.Root = nil) then Exit;
  F := TNodePickerDialog.Create(nil);
  try
    F.FProject := AProject;
    if APrompt <> '' then
      F.LblPrompt.Caption := APrompt;
    F.TreeNodes.Items.BeginUpdate;
    try
      F.TreeNodes.Items.Clear;
      F.FPaths.Clear;
      F.BuildNode(AProject.Root, nil, '');
    finally
      F.TreeNodes.Items.EndUpdate;
    end;
    n := nil;
    if ACurrentPath <> '' then
    begin
      idx := F.FPaths.IndexOf(ACurrentPath);
      if idx >= 0 then
      begin
        for i := 0 to F.TreeNodes.Items.Count - 1 do
          if F.TreeNodes.Items[i].Data = Pointer(PtrInt(idx)) then
          begin
            n := F.TreeNodes.Items[i];
            Break;
          end;
      end;
    end;
    if n = nil then
      n := F.TreeNodes.Items.GetFirstNode;
    if n <> nil then
      F.TreeNodes.Selected := n;
    F.UpdateSelectedFromTree;
    if F.ShowModal = mrOK then
      Result := F.FSelectedPath;
  finally
    F.Free;
  end;
end;

end.