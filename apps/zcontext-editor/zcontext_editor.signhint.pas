unit zcontext_editor.signhint;

{ 脚本调用签名提示浮窗。
  数据来自 Z.PascalScript.IntelliSense 的 GetSignatureHelp：
  白底深色文字，仅高亮当前参数，多个重载显示 1/N，不抢编辑区焦点。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Math, Controls, Forms, ExtCtrls, Graphics, LCLType,
  zcontext_editor.intellisense;

type
  TSignHintForm = class(TForm)
    PanelBorder: TPanel;
    PaintSignature: TPaintBox;
    procedure PaintSignaturePaint(Sender: TObject);
  private
    FShown: Boolean;
    FTitle: string;
    FParams: array of string;
    FReturnType: string;
    FActiveParam: Integer;
    FActiveIndex: Integer;
    FOverloadCount: Integer;
    FFallbackText: string;
    procedure PaintSegment(ACanvas: TCanvas; var X, Y: Integer; const AText: string;
      AColor: TColor; ABold: Boolean; AHighlight: Boolean = False);
  public
    procedure ShowSignature(const ASig: TEditorSignature; AX, ABelowY,
      AAboveY: Integer; const ABounds: TRect);
    procedure HideSignature;
    property IsShown: Boolean read FShown;
  end;

implementation

{$R *.lfm}

const
  ClrText = TColor($00262626);       // RGB(38,38,38)
  ClrMuted = TColor($006B6B6B);      // RGB(107,107,107)
  ClrActiveText = TColor($00B84112); // RGB(18,65,184) 当前参数深蓝
  ClrActiveBg = TColor($00F7E9D8);   // RGB(216,233,247) 淡蓝
  ClrBorder = TColor($00B9B9B9);     // RGB(185,185,185)

procedure TSignHintForm.PaintSegment(ACanvas: TCanvas; var X, Y: Integer;
  const AText: string; AColor: TColor; ABold: Boolean; AHighlight: Boolean);
var
  w: Integer;
  r: TRect;
begin
  if AText = '' then Exit;
  if ABold then
    ACanvas.Font.Style := [fsBold]
  else
    ACanvas.Font.Style := [];
  ACanvas.Font.Color := AColor;
  w := ACanvas.TextWidth(AText);
  if AHighlight then
  begin
    r := Rect(X - 2, Y - 1, X + w + 2, Y + ACanvas.TextHeight('Ag') + 1);
    ACanvas.Brush.Style := bsSolid;
    ACanvas.Brush.Color := ClrActiveBg;
    ACanvas.Pen.Style := psClear;
    ACanvas.RoundRect(r.Left, r.Top, r.Right, r.Bottom, 4, 4);
    ACanvas.Pen.Style := psSolid;
    ACanvas.Brush.Style := bsClear;
  end;
  ACanvas.TextOut(X, Y, AText);
  Inc(X, w);
end;

procedure TSignHintForm.PaintSignaturePaint(Sender: TObject);
var
  c: TCanvas;
  i, x, y, textW, pad: Integer;
  r: TRect;
  active: Boolean;
begin
  c := PaintSignature.Canvas;
  c.Brush.Style := bsSolid;
  c.Brush.Color := clWhite;
  c.FillRect(PaintSignature.ClientRect);
  r := PaintSignature.ClientRect;
  c.Pen.Style := psSolid;
  c.Pen.Width := 1;
  c.Pen.Color := ClrBorder;
  c.Brush.Style := bsClear;
  c.Rectangle(r.Left, r.Top, r.Right, r.Bottom);
  c.Brush.Style := bsClear;

  c.Font.Name := 'Microsoft YaHei UI';
  c.Font.Height := -15;
  c.Font.Style := [];

  pad := 10;
  x := pad;
  y := 6;
  if FFallbackText <> '' then
  begin
    PaintSegment(c, x, y, FFallbackText, ClrText, False);
    Exit;
  end;
  PaintSegment(c, x, y, FTitle, ClrText, True);
  PaintSegment(c, x, y, '(', ClrText, False);
  for i := 0 to High(FParams) do
  begin
    if i > 0 then
      PaintSegment(c, x, y, '; ', ClrMuted, False);
    active := (FActiveParam = i);
    PaintSegment(c, x, y, FParams[i],
      IfThen(active, ClrActiveText, ClrText), active, active);
  end;
  PaintSegment(c, x, y, ')', ClrText, False);
  if Trim(FReturnType) <> '' then
    PaintSegment(c, x, y, ': ' + FReturnType, ClrMuted, False);

  if FOverloadCount > 1 then
  begin
    c.Font.Style := [];
    c.Font.Color := ClrMuted;
    c.Brush.Style := bsClear;
    textW := c.TextWidth(IntToStr(FActiveIndex) + '/' + IntToStr(FOverloadCount));
    c.TextOut(PaintSignature.ClientWidth - pad - textW, 6,
      IntToStr(FActiveIndex) + '/' + IntToStr(FOverloadCount));
  end;
end;

procedure TSignHintForm.ShowSignature(const ASig: TEditorSignature; AX, ABelowY,
  AAboveY: Integer; const ABounds: TRect);
var
  w, h, x, y, maxW, i: Integer;
  bmp: TBitmap;
begin
  if (not ASig.Available) and (Trim(ASig.SignatureText) = '') then
  begin
    HideSignature;
    Exit;
  end;
  FTitle := ASig.Title;
  FReturnType := ASig.ReturnType;
  FActiveParam := ASig.ActiveParam;
  FActiveIndex := ASig.ActiveIndex;
  FOverloadCount := ASig.OverloadCount;
  FFallbackText := '';
  SetLength(FParams, Length(ASig.Params));
  for i := 0 to High(ASig.Params) do
    FParams[i] := ASig.Params[i];
  if Trim(FTitle) = '' then
  begin
    FFallbackText := ASig.SignatureText;
    SetLength(FParams, 0);
  end;

  { 用离屏 Canvas 精确算目标宽度，避免浮窗越界或文字被截断。 }
  bmp := TBitmap.Create;
  try
    bmp.SetSize(8, 8);
    bmp.Canvas.Font.Name := 'Microsoft YaHei UI';
    bmp.Canvas.Font.Height := -15;
    bmp.Canvas.Font.Style := [];
    if FFallbackText <> '' then
      w := bmp.Canvas.TextWidth(FFallbackText)
    else
    begin
      bmp.Canvas.Font.Style := [fsBold];
      w := bmp.Canvas.TextWidth(FTitle);
      bmp.Canvas.Font.Style := [];
      w := w + bmp.Canvas.TextWidth('()');
      for i := 0 to High(FParams) do
      begin
        if i > 0 then w := w + bmp.Canvas.TextWidth('; ');
        if FActiveParam = i then
          bmp.Canvas.Font.Style := [fsBold]
        else
          bmp.Canvas.Font.Style := [];
        w := w + bmp.Canvas.TextWidth(FParams[i]);
      end;
      bmp.Canvas.Font.Style := [];
      if Trim(FReturnType) <> '' then
        w := w + bmp.Canvas.TextWidth(': ' + FReturnType);
      if FOverloadCount > 1 then
        w := w + bmp.Canvas.TextWidth('  ' + IntToStr(FActiveIndex) + '/' + IntToStr(FOverloadCount));
    end;
  finally
    bmp.Free;
  end;

  maxW := 860;
  if maxW > ABounds.Right - ABounds.Left then
    maxW := ABounds.Right - ABounds.Left;
  w := w + 22;
  if w < 220 then w := 220;
  if w > maxW then w := maxW;
  h := 34;

  x := AX;
  y := ABelowY;
  if x + w > ABounds.Right then x := ABounds.Right - w;
  if x < ABounds.Left then x := ABounds.Left;
  if y + h > ABounds.Bottom then
    y := AAboveY - h - 2;
  if y < ABounds.Top then y := ABounds.Top;
  if y + h > ABounds.Bottom then y := ABounds.Bottom - h;

  SetBounds(x, y, w, h);
  PaintSignature.Repaint;
  if not FShown then
  begin
    FShown := True;
    Show;
    BringToFront;
  end;
end;

procedure TSignHintForm.HideSignature;
begin
  if not FShown then Exit;
  FShown := False;
  Hide;
end;

end.