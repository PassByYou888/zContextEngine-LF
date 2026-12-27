unit zcontext_editor.signhint;

{ 脚本调用签名提示浮窗：非激活的小型原生提示窗，贴在当前光标下方显示
  函数/方法签名，不抢编辑区焦点；输入结束或离开调用时隐藏。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, Graphics, LCLType
  {$IFDEF MSWINDOWS}, Windows{$ENDIF};

type
  TSignHintForm = class(TForm)
    PanelBorder: TPanel;
    LblSignature: TLabel;
  private
    FShown: Boolean;
  public
    procedure ShowSignature(const AText: string; AX, ABelowY, AAboveY: Integer;
      const ABounds: TRect);
    procedure HideSignature;
    property IsShown: Boolean read FShown;
  end;

implementation

{$R *.lfm}

procedure TSignHintForm.ShowSignature(const AText: string; AX, ABelowY,
  AAboveY: Integer; const ABounds: TRect);
var
  w, h, x, y: Integer;
begin
  if Trim(AText) = '' then
  begin
    HideSignature;
    Exit;
  end;
  LblSignature.Caption := AText;
  LblSignature.AutoSize := True;
  LblSignature.Left := 10;
  LblSignature.Top := 6;
  w := LblSignature.Width + 24;
  if w < 260 then w := 260;
  if w > 820 then w := 820;
  h := LblSignature.Height + 14;
  if h < 34 then h := 34;
  x := AX;
  y := ABelowY;
  if x + w > ABounds.Right then x := ABounds.Right - w;
  if x < ABounds.Left then x := ABounds.Left;
  if y + h > ABounds.Bottom then
    y := AAboveY - h - 2;
  if y < ABounds.Top then y := ABounds.Top;
  if y + h > ABounds.Bottom then y := ABounds.Bottom - h;
  SetBounds(x, y, w, h);
  if not FShown then
  begin
    FShown := True;
    { 通过 LCL Show 让子控件完整创建并绘制；调用方随后立即把焦点还给
      编辑器，用户输入不会中断。 }
    Show;
    BringToFront;
  end
  else
    SetBounds(x, y, w, h);
end;

procedure TSignHintForm.HideSignature;
begin
  if not FShown then Exit;
  FShown := False;
  Hide;
end;

end.