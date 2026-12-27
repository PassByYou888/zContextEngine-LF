unit zcontext_editor.respicker;

{ 资源选择对话框：从当前工程资源体系中按类型（图片 / 视频 / 音频 / 音效）选择资源。
  节点属性里的附加图片、视频消息、背景音乐、触发音效都通过本对话框选择，
  不再要求手填资源路径。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Forms, Controls, Graphics, StdCtrls, ComCtrls, ExtCtrls,
  Dialogs, LCLType,
  Z.ContextEngine.V2, zcontext_editor.visuals;

type
  TResourcePickKind = (rpkImage, rpkVideo, rpkAudio, rpkSound);

  TResourcePickerDialog = class(TForm)
    PanelTop: TPanel;
    LblTitle: TLabel;
    LblPrompt: TLabel;
    EditFilter: TEdit;
    PanelTopLine: TPanel;
    ListViewRes: TListView;
    PanelBottom: TPanel;
    PanelBottomLine: TPanel;
    LblCount: TLabel;
    BtnOK: TButton;
    BtnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditFilterChange(Sender: TObject);
    procedure ListViewResDblClick(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
  private
    FProject: TV2Project;
    FProjectDir: string;
    FKind: TResourcePickKind;
    FMulti: Boolean;
    FAllValues: TStringList;
    FAllC1: TStringList;
    FAllC2: TStringList;
    FAllC3: TStringList;
    FAllBlob: TStringList;
    FInitial: TStringList;
    FResult: TStringList;
    procedure BuildEntries;
    procedure AddEntry(const AValue, AC1, AC2, AC3: string);
    procedure RebuildList;
    procedure UpdateCount;
  public
    destructor Destroy; override;
    class function PickResources(AProject: TV2Project; const AProjectDir,
      ATitle, APrompt: string; AKind: TResourcePickKind; AMulti: Boolean;
      ASelected: TStrings): Boolean;
  end;

implementation

{$R *.lfm}

function LowerExt(const AValue: string): string;
begin
  Result := LowerCase(ExtractFileExt(AValue));
end;

function LooksLikeImage(const AValue: string): Boolean;
begin
  Result := (LowerExt(AValue) = '.png') or (LowerExt(AValue) = '.jpg') or
    (LowerExt(AValue) = '.jpeg') or (LowerExt(AValue) = '.bmp') or
    (LowerExt(AValue) = '.gif') or (LowerExt(AValue) = '.webp');
end;

function LooksLikeVideo(const AValue: string): Boolean;
begin
  Result := (LowerExt(AValue) = '.mp4') or (LowerExt(AValue) = '.webm') or
    (LowerExt(AValue) = '.mov') or (LowerExt(AValue) = '.m4v');
end;

function LooksLikeAudio(const AValue: string): Boolean;
begin
  Result := (LowerExt(AValue) = '.wav') or (LowerExt(AValue) = '.mp3') or
    (LowerExt(AValue) = '.ogg') or (LowerExt(AValue) = '.flac') or
    (LowerExt(AValue) = '.m4a');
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

destructor TResourcePickerDialog.Destroy;
begin
  FAllValues.Free;
  FAllC1.Free;
  FAllC2.Free;
  FAllC3.Free;
  FAllBlob.Free;
  FInitial.Free;
  FResult.Free;
  inherited Destroy;
end;

procedure TResourcePickerDialog.FormCreate(Sender: TObject);
var
  P: TEditorPalette;
begin
  FAllValues := TStringList.Create;
  FAllC1 := TStringList.Create;
  FAllC2 := TStringList.Create;
  FAllC3 := TStringList.Create;
  FAllBlob := TStringList.Create;
  FInitial := TStringList.Create;
  FResult := TStringList.Create;
  FMulti := False;
  FKind := rpkImage;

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
  ListViewRes.Color := P.Surface;
  ListViewRes.Font.Color := P.Text;
  BtnOK.Font.Style := [fsBold];
end;

procedure TResourcePickerDialog.FormShow(Sender: TObject);
begin
  if Assigned(EditFilter) then
  begin
    EditFilter.SetFocus;
    EditFilter.SelectAll;
  end;
end;

procedure TResourcePickerDialog.AddEntry(const AValue, AC1, AC2,
  AC3: string);
begin
  FAllValues.Add(AValue);
  FAllC1.Add(AC1);
  FAllC2.Add(AC2);
  FAllC3.Add(AC3);
  FAllBlob.Add(AC1 + ' ' + AC2 + ' ' + AC3 + ' ' + AValue);
end;

procedure TResourcePickerDialog.BuildEntries;
var
  i, p: Integer;
  name, val, labelKind, status, path: string;
  hasFile, kindOk: Boolean;

  procedure AddResource(const AName: string);
  begin
    if AName = '' then Exit;
    path := IncludeTrailingPathDelimiter(FProjectDir) + 'resources' + PathDelim + AName;
    hasFile := FileExists(path);
    if hasFile then status := '存在'
    else status := '缺失（文件不存在）';
    AddEntry(AName, AName, labelKind, status);
  end;

begin
  FAllValues.Clear;
  FAllC1.Clear;
  FAllC2.Clear;
  FAllC3.Clear;
  FAllBlob.Clear;
  if FProject = nil then Exit;

  case FKind of
    rpkImage: labelKind := '图片';
    rpkVideo: labelKind := '视频';
    rpkAudio: labelKind := '音频';
  else
    labelKind := '音频';
  end;

  { 触发音效可选用项目“音频配置”中的音效别名（如 sword / coin）。 }
  if (FKind = rpkSound) and (FProject.Audio <> nil) then
    for i := 0 to FProject.Audio.Sounds.Count - 1 do
    begin
      name := FProject.Audio.Sounds[i];
      p := Pos('=', name);
      if p <= 0 then Continue;
      val := Trim(Copy(name, p + 1, MaxInt));
      name := Trim(Copy(name, 1, p - 1));
      if name = '' then Continue;
      path := IncludeTrailingPathDelimiter(FProjectDir) + 'resources' + PathDelim + val;
      hasFile := (val <> '') and FileExists(path);
      if hasFile then status := '→ ' + val
      else status := '→ ' + val + '（目标缺失）';
      AddEntry(name, '音效别名：' + name, '音效别名', status);
    end;

  for i := 0 to FProject.ResourceNames.Count - 1 do
  begin
    name := FProject.ResourceNames[i];
    case FKind of
      rpkImage: kindOk := LooksLikeImage(name);
      rpkVideo: kindOk := LooksLikeVideo(name);
      rpkAudio, rpkSound: kindOk := LooksLikeAudio(name);
    else
      kindOk := False;
    end;
    if kindOk then AddResource(name);
  end;
end;

procedure TResourcePickerDialog.RebuildList;
var
  keep: TStringList;
  i, idx: Integer;
  li: TListItem;
  firstSel: TListItem;
begin
  keep := TStringList.Create;
  try
    if ListViewRes.Items.Count > 0 then
    begin
      for i := 0 to ListViewRes.Items.Count - 1 do
        if ListViewRes.Items[i].Selected then
          keep.Add(FAllValues[PtrInt(ListViewRes.Items[i].Data)]);
    end
    else
      keep.Assign(FInitial);
    ListViewRes.Items.BeginUpdate;
    try
      ListViewRes.Items.Clear;
      firstSel := nil;
      for i := 0 to FAllValues.Count - 1 do
      begin
        if not QueryMatches(FAllBlob[i], EditFilter.Text) then Continue;
        li := ListViewRes.Items.Add;
        li.Caption := FAllC1[i];
        li.SubItems.Add(FAllC2[i]);
        li.SubItems.Add(FAllC3[i]);
        li.Data := Pointer(PtrInt(i));
        idx := keep.IndexOf(FAllValues[i]);
        if idx >= 0 then
        begin
          if FMulti or (firstSel = nil) then
            li.Selected := True;
          if firstSel = nil then firstSel := li;
        end;
      end;
    finally
      ListViewRes.Items.EndUpdate;
    end;
    if firstSel <> nil then
      ListViewRes.ItemFocused := firstSel;
  finally
    keep.Free;
  end;
  UpdateCount;
end;

procedure TResourcePickerDialog.UpdateCount;
var
  sel: Integer;
  i: Integer;
begin
  if not Assigned(LblCount) then Exit;
  sel := 0;
  for i := 0 to ListViewRes.Items.Count - 1 do
    if ListViewRes.Items[i].Selected then Inc(sel);
  if FMulti then
    LblCount.Caption := Format('显示 %d / %d 项 · 已选 %d 项（Ctrl / Shift 多选）',
      [ListViewRes.Items.Count, FAllValues.Count, sel])
  else
    LblCount.Caption := Format('显示 %d / %d 项 · 已选 %d 项',
      [ListViewRes.Items.Count, FAllValues.Count, sel]);
end;

procedure TResourcePickerDialog.EditFilterChange(Sender: TObject);
begin
  RebuildList;
end;

procedure TResourcePickerDialog.BtnOKClick(Sender: TObject);
var
  i: Integer;
begin
  FResult.Clear;
  for i := 0 to ListViewRes.Items.Count - 1 do
    if ListViewRes.Items[i].Selected then
      FResult.Add(FAllValues[PtrInt(ListViewRes.Items[i].Data)]);
  if FResult.Count = 0 then
  begin
    ShowMessage('请先在列表中选择资源。');
    Exit;
  end;
  ModalResult := mrOK;
end;

procedure TResourcePickerDialog.ListViewResDblClick(Sender: TObject);
begin
  if ListViewRes.Selected <> nil then
    BtnOKClick(nil);
end;

procedure TResourcePickerDialog.BtnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TResourcePickerDialog.FormKeyDown(Sender: TObject; var Key: Word;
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

class function TResourcePickerDialog.PickResources(AProject: TV2Project;
  const AProjectDir, ATitle, APrompt: string; AKind: TResourcePickKind;
  AMulti: Boolean; ASelected: TStrings): Boolean;
var
  F: TResourcePickerDialog;
begin
  Result := False;
  if (AProject = nil) or (ASelected = nil) then Exit;
  F := TResourcePickerDialog.Create(nil);
  try
    F.FProject := AProject;
    F.FProjectDir := AProjectDir;
    F.FKind := AKind;
    F.FMulti := AMulti;
    F.ListViewRes.MultiSelect := AMulti;
    F.ListViewRes.RowSelect := True;
    F.Caption := ATitle;
    F.LblTitle.Caption := ATitle;
    F.LblPrompt.Caption := APrompt;
    if AMulti then
      F.LblPrompt.Caption := F.LblPrompt.Caption + '（按住 Ctrl 或 Shift 可多选）';
    F.FInitial.Assign(ASelected);
    F.BuildEntries;
    F.RebuildList;
    if F.ShowModal = mrOK then
    begin
      ASelected.Assign(F.FResult);
      Result := True;
    end;
  finally
    F.Free;
  end;
end;

end.