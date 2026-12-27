unit zcontext_editor.textdialog;

{ 旧 TextGame 风格的多行文本编辑对话框：
  用于 Interactive 节点的 OriginTextTable 条目新增/编辑。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, ExtCtrls, LCLType;

type
  TTextEditDialog = class(TForm)
    PanelTop: TPanel;
    LblPrompt: TLabel;
    PanelBottom: TPanel;
    Memo: TMemo;
    BtnOK: TButton;
    BtnCancel: TButton;
    procedure FormCreate(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    class function EditText(const ACaption, APrompt: string;
      ALines: TStrings): Boolean;
  end;

implementation

{$R *.lfm}

procedure TTextEditDialog.FormCreate(Sender: TObject);
begin
  BtnOK.ModalResult := mrOK;
  BtnCancel.ModalResult := mrCancel;
end;

procedure TTextEditDialog.BtnOKClick(Sender: TObject);
begin
  ModalResult := mrOK;
end;

procedure TTextEditDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end;
end;

class function TTextEditDialog.EditText(const ACaption, APrompt: string;
  ALines: TStrings): Boolean;
var
  F: TTextEditDialog;
begin
  Result := False;
  F := TTextEditDialog.Create(nil);
  try
    F.Caption := ACaption;
    if APrompt <> '' then
      F.LblPrompt.Caption := APrompt;
    if ALines <> nil then
      F.Memo.Lines.Assign(ALines);
    if F.ShowModal = mrOK then
    begin
      if ALines <> nil then
        ALines.Assign(F.Memo.Lines);
      Result := True;
    end;
  finally
    F.Free;
  end;
end;

end.