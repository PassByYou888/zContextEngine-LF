unit zcontext_editor.symbolsearch;

{ 脚本符号搜索（Ctrl+Shift+F）。
  数据来自 Z.PascalScript.IntelliSense 的 SearchSymbols，覆盖当前脚本与
  uses 单元中的过程/函数/变量/常量/类型/类与 record 成员；无源码位置的
  宿主/内置符号也可展示，但不能跳转。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, ComCtrls, ExtCtrls, LCLType,
  zcontext_editor.intellisense;

type
  TEditorSymbolSearchDialog = class(TForm)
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
    procedure EditQueryKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ListViewResultsDblClick(Sender: TObject);
    procedure ListViewResultsKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BtnGoClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
  private
    FIntelliSense: TEditorIntelliSense;
    FSource: string;
    FResult: TEditorSymbolSearchResult;
    FSelected: TEditorSymbolItem;
    procedure RebuildResults(const Query: string);
    procedure UpdateCount;
    procedure MoveSelection(Delta: Integer);
    procedure AcceptSelection;
  public
    class function Choose(AOwner: TComponent; AIntelliSense: TEditorIntelliSense;
      const ASource, AInitialQuery: string; out ASelected: TEditorSymbolItem): Boolean;
  end;

implementation

{$R *.lfm}

procedure TEditorSymbolSearchDialog.FormCreate(Sender: TObject);
begin
  FResult := nil;
  FillChar(FSelected, SizeOf(FSelected), 0);
end;

procedure TEditorSymbolSearchDialog.FormDestroy(Sender: TObject);
begin
  FResult.Free;
  FResult := nil;
end;

procedure TEditorSymbolSearchDialog.FormShow(Sender: TObject);
begin
  if Assigned(EditQuery) then
  begin
    EditQuery.SetFocus;
    EditQuery.SelectAll;
  end;
  RebuildResults(EditQuery.Text);
end;

procedure TEditorSymbolSearchDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_RETURN then
  begin
    AcceptSelection;
    Key := 0;
  end;
end;

procedure TEditorSymbolSearchDialog.RebuildResults(const Query: string);
var
  i: Integer;
  li: TListItem;
  item: TEditorSymbolItem;
  detail, loc: string;
begin
  if not Assigned(ListViewResults) then Exit;
  FResult.Free;
  FResult := nil;
  ListViewResults.Items.BeginUpdate;
  try
    ListViewResults.Items.Clear;
    if (FIntelliSense <> nil) and (Trim(Query) <> '') then
      FResult := FIntelliSense.QuerySymbols(FSource, Query, 200);
    if FResult <> nil then
    begin
      for i := 0 to High(FResult.Items) do
      begin
        item := FResult.Items[i];
        li := ListViewResults.Items.Add;
        li.Caption := item.KindName;
        if item.QualifiedName <> '' then
          li.SubItems.Add(item.QualifiedName)
        else
          li.SubItems.Add(item.Name);
        detail := Trim(item.Signature);
        if detail = '' then detail := item.DeclaringType;
        if detail = '' then detail := item.UnitName;
        li.SubItems.Add(detail);
        if item.Jumpable then
          loc := Format('第 %d 行 第 %d 列', [item.Line, item.Column])
        else if Trim(item.UnitName) <> '' then
          loc := item.UnitName + ' · 无源码位置'
        else
          loc := '宿主 / 内置';
        li.SubItems.Add(loc);
        li.Data := Pointer(PtrInt(i + 1));
      end;
      if ListViewResults.Items.Count > 0 then
      begin
        ListViewResults.ItemIndex := 0;
        ListViewResults.Selected := ListViewResults.Items[0];
      end;
    end;
  finally
    ListViewResults.Items.EndUpdate;
  end;
  UpdateCount;
end;

procedure TEditorSymbolSearchDialog.UpdateCount;
var
  q: string;
  trunc: string;
begin
  if not Assigned(LblCount) then Exit;
  q := Trim(EditQuery.Text);
  if q = '' then
  begin
    LblCount.Caption := '输入符号关键字 · 搜索当前脚本及 uses 单元的声明 · Enter 跳转，Esc 关闭';
    Exit;
  end;
  if (FResult = nil) or (Length(FResult.Items) = 0) then
  begin
    if (FResult <> nil) and (Trim(FResult.Diagnostic) <> '') then
      LblCount.Caption := '没有匹配：' + FResult.Diagnostic
    else
      LblCount.Caption := Format('没有匹配“%s”的声明', [q]);
    Exit;
  end;
  trunc := '';
  if FResult.Truncated then
    trunc := '（仅显示前 ' + IntToStr(Length(FResult.Items)) + ' 条）';
  LblCount.Caption := Format('匹配 %d 条%s · ↑↓ 选择，Enter 跳转，Esc 关闭',
    [FResult.TotalMatches, trunc]);
end;

procedure TEditorSymbolSearchDialog.MoveSelection(Delta: Integer);
var
  idx: Integer;
begin
  if (not Assigned(ListViewResults)) or (ListViewResults.Items.Count = 0) then Exit;
  idx := ListViewResults.ItemIndex;
  if idx < 0 then idx := 0
  else
  begin
    Inc(idx, Delta);
    if idx < 0 then idx := 0;
    if idx >= ListViewResults.Items.Count then
      idx := ListViewResults.Items.Count - 1;
  end;
  ListViewResults.ItemIndex := idx;
  ListViewResults.Selected := ListViewResults.Items[idx];
  ListViewResults.Selected.MakeVisible(False);
end;

procedure TEditorSymbolSearchDialog.AcceptSelection;
var
  idx: Integer;
begin
  if (FResult = nil) or (not Assigned(ListViewResults)) then Exit;
  if ListViewResults.ItemIndex < 0 then Exit;
  idx := PtrInt(ListViewResults.Items[ListViewResults.ItemIndex].Data) - 1;
  if (idx < 0) or (idx > High(FResult.Items)) then Exit;
  FSelected := FResult.Items[idx];
  ModalResult := mrOK;
end;

procedure TEditorSymbolSearchDialog.EditQueryChange(Sender: TObject);
begin
  RebuildResults(EditQuery.Text);
end;

procedure TEditorSymbolSearchDialog.EditQueryKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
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

procedure TEditorSymbolSearchDialog.ListViewResultsDblClick(Sender: TObject);
begin
  AcceptSelection;
end;

procedure TEditorSymbolSearchDialog.ListViewResultsKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    AcceptSelection;
    Key := 0;
  end;
end;

procedure TEditorSymbolSearchDialog.BtnGoClick(Sender: TObject);
begin
  AcceptSelection;
end;

procedure TEditorSymbolSearchDialog.BtnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

class function TEditorSymbolSearchDialog.Choose(AOwner: TComponent;
  AIntelliSense: TEditorIntelliSense; const ASource, AInitialQuery: string;
  out ASelected: TEditorSymbolItem): Boolean;
var
  F: TEditorSymbolSearchDialog;
begin
  FillChar(ASelected, SizeOf(ASelected), 0);
  Result := False;
  F := TEditorSymbolSearchDialog.Create(AOwner);
  try
    F.FIntelliSense := AIntelliSense;
    F.FSource := ASource;
    F.EditQuery.Text := AInitialQuery;
    if F.ShowModal = mrOK then
    begin
      ASelected := F.FSelected;
      Result := True;
    end;
  finally
    F.Free;
  end;
end;

end.