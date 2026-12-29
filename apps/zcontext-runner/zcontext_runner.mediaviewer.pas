unit zcontext_runner.mediaviewer;

{ Full-screen media viewer for the desktop runner.
  - Images: fit-to-screen, mouse wheel / buttons / double click zoom, drag pan.
  - Video : in-app playback through Z-MediaKit TContainerPlayer, same zoom/pan.
  The switch that enables this viewer is authored when the feed bubble is posted. }

{$mode delphi}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, ExtCtrls, StdCtrls, LCLType,
  Z.Core, Z.MemoryRaster, MediaKit.Container.Types, MediaKit.Player;

type
  TMediaViewerForm = class(TForm)
    BgPanel: TPanel;
    Img: TImage;
    HintLabel: TLabel;
    BtnOut: TButton;
    BtnIn: TButton;
    BtnReset: TButton;
    BtnPlay: TButton;
    BtnClose: TButton;
    TimerTick: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure BtnOutClick(Sender: TObject);
    procedure BtnInClick(Sender: TObject);
    procedure BtnResetClick(Sender: TObject);
    procedure BtnPlayClick(Sender: TObject);
    procedure BtnCloseClick(Sender: TObject);
    procedure TimerTickTimer(Sender: TObject);
    procedure BgPanelMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure BgPanelMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure BgPanelMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure BgPanelDblClick(Sender: TObject);
    procedure FormMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  private
    FIsVideo: Boolean;
    FFilePath: string;
    FPlayer: TContainerPlayer;
    FFrameBmp: Graphics.TBitmap;
    FFrameValid: Boolean;
    FLastFrameIndex: Integer;
    FNativeW, FNativeH: Integer;
    FZoom: Double;
    FPanX, FPanY: Double;
    FDragging: Boolean;
    FLastMouse: TPoint;
    FReady: Boolean;
    procedure ApplyLayout;
    procedure FitZoom;
    procedure SetZoomAt(ANewZoom: Double; AX, AY: Integer);
    procedure TogglePlay;
    procedure ShowErrorText(const AText: string);
    procedure SyncFrame(Src: TMRaster);
  public
    function OpenMedia(const AFile, ATitle: string; AIsVideo: Boolean): Boolean;
  end;

function ShowMediaViewer(AOwnerWindow: TWinControl; const AFilePath, ATitle: string;
  AIsVideo: Boolean): Boolean;

implementation

{$R *.lfm}

function ShowMediaViewer(AOwnerWindow: TWinControl; const AFilePath, ATitle: string;
  AIsVideo: Boolean): Boolean;
var
  V: TMediaViewerForm;
begin
  Result := False;
  if (Trim(AFilePath) = '') or (not FileExists(AFilePath)) then Exit;
  V := TMediaViewerForm.Create(nil);
  try
    if AOwnerWindow <> nil then
      V.BoundsRect := Screen.MonitorFromWindow(AOwnerWindow.Handle).BoundsRect
    else
      V.BoundsRect := Screen.PrimaryMonitor.BoundsRect;
    if V.OpenMedia(AFilePath, ATitle, AIsVideo) then
    begin
      V.ShowModal;
      Result := True;
    end;
  finally
    V.Free;
  end;
end;

procedure TMediaViewerForm.FormCreate(Sender: TObject);
begin
  KeyPreview := True;
  DoubleBuffered := True;
  Color := clBlack;
  BgPanel.Color := clBlack;
  Img.Stretch := True;
  Img.Proportional := True;
  Img.AutoSize := False;
  Img.Center := False;
  FZoom := 1.0;
  FPanX := 0;
  FPanY := 0;
  FLastFrameIndex := -1;
  FFrameValid := False;
  TimerTick.Interval := 33;
  TimerTick.Enabled := False;
end;

procedure TMediaViewerForm.FormDestroy(Sender: TObject);
begin
  TimerTick.Enabled := False;
  if FPlayer <> nil then
  begin
    try
      FPlayer.Stop;
      FPlayer.Close;
    except
    end;
    FreeAndNil(FPlayer);
  end;
  FreeAndNil(FFrameBmp);
end;

procedure TMediaViewerForm.FormShow(Sender: TObject);
begin
  BoundsRect := Screen.MonitorFromWindow(Handle).BoundsRect;
  BgPanel.SendToBack;
  Img.BringToFront;
  HintLabel.BringToFront;
  BtnClose.BringToFront;
  BtnIn.BringToFront;
  BtnOut.BringToFront;
  BtnReset.BringToFront;
  BtnPlay.BringToFront;
  ApplyLayout;
  SetFocus;
end;

function TMediaViewerForm.OpenMedia(const AFile, ATitle: string; AIsVideo: Boolean): Boolean;
var
  aErr: string;
begin
  Result := False;
  FFilePath := AFile;
  FIsVideo := AIsVideo;
  FReady := False;
  FFrameValid := False;
  FLastFrameIndex := -1;
  if ATitle <> '' then Caption := ATitle else Caption := '媒体查看';
  if AIsVideo then
  begin
    BtnPlay.Visible := True;
    HintLabel.Caption := '点击播放/暂停 · 滚轮缩放 · 拖动平移 · 双击还原 · Esc 关闭';
    try
      FPlayer := TContainerPlayer.Create;
      FPlayer.Volume := 0.9;
      if FPlayer.OpenFile(AFile) then
      begin
        FNativeW := Max(1, FPlayer.VideoWidth);
        FNativeH := Max(1, FPlayer.VideoHeight);
        FFrameBmp := Graphics.TBitmap.Create;
        FReady := True;
        if FPlayer.Play then
        begin
          TimerTick.Enabled := True;
          BtnPlay.Caption := '暂停';
        end
        else
        begin
          BtnPlay.Caption := '播放';
        end;
        Result := True;
      end
      else
      begin
        aErr := FPlayer.LastError;
        FreeAndNil(FPlayer);
        ShowErrorText('视频无法打开：' + aErr);
        Exit;
      end;
    except
      on E: Exception do
      begin
        FreeAndNil(FPlayer);
        ShowErrorText('视频打开失败：' + E.Message);
        Exit;
      end;
    end;
  end
  else
  begin
    BtnPlay.Visible := False;
    Img.Visible := True;
    HintLabel.Caption := '滚轮缩放 · 拖动平移 · 双击还原 · Esc 关闭';
    try
      Img.Picture.LoadFromFile(AFile);
      if (Img.Picture.Width <= 0) or (Img.Picture.Height <= 0) then
      begin
        ShowErrorText('图片尺寸无效');
        Exit;
      end;
      FNativeW := Img.Picture.Width;
      FNativeH := Img.Picture.Height;
      FReady := True;
      Result := True;
    except
      on E: Exception do
      begin
        ShowErrorText('图片打开失败：' + E.Message);
        Exit;
      end;
    end;
  end;
end;

procedure TMediaViewerForm.ShowErrorText(const AText: string);
begin
  HintLabel.Caption := AText;
  HintLabel.Visible := True;
  Img.Visible := False;
end;

procedure TMediaViewerForm.SyncFrame(Src: TMRaster);
var
  y, w, h: Integer;
  s, d: PByte;
begin
  if (Src = nil) or (Src.Width <= 0) or (Src.Height <= 0) then Exit;
  if FFrameBmp = nil then FFrameBmp := Graphics.TBitmap.Create;
  w := Src.Width;
  h := Src.Height;
  Src.ReadyBits;
  FFrameBmp.PixelFormat := pf32bit;
  if (FFrameBmp.Width <> w) or (FFrameBmp.Height <> h) then
  begin
    FFrameBmp.SetSize(w, h);
    FFrameBmp.PixelFormat := pf32bit;
  end;
  for y := 0 to h - 1 do
  begin
    s := PByte(Src.ScanLine[y]);
    d := PByte(FFrameBmp.ScanLine[y]);
    Move(s^, d^, w * SizeOf(TRColor));
  end;
  FFrameValid := True;
  if (w > 0) and (h > 0) and ((FNativeW <> w) or (FNativeH <> h)) then
  begin
    FNativeW := w;
    FNativeH := h;
    FitZoom;
  end;
end;

procedure TMediaViewerForm.FitZoom;
begin
  FZoom := 1.0;
  FPanX := 0;
  FPanY := 0;
  ApplyLayout;
end;

procedure TMediaViewerForm.ApplyLayout;
var
  availW, availH, fitW, fitH, W, H, cx, cy: Integer;
  sw, sh: Double;
begin
  if not FReady or (Img = nil) or (BgPanel = nil) then Exit;
  availW := Max(80, BgPanel.ClientWidth - 36);
  availH := Max(80, BgPanel.ClientHeight - 96);
  if (FNativeW <= 0) or (FNativeH <= 0) then Exit;
  sw := availW / FNativeW;
  sh := availH / FNativeH;
  if sw < sh then W := availW else W := Round(FNativeW * sh);
  if sh < sw then H := availH else H := Round(FNativeH * sw);
  if W < 1 then W := 1;
  if H < 1 then H := 1;
  W := Max(1, Round(W * FZoom));
  H := Max(1, Round(H * FZoom));
  cx := BgPanel.ClientWidth div 2 + Round(FPanX);
  cy := BgPanel.ClientHeight div 2 + Round(FPanY);
  Img.SetBounds(cx - W div 2, cy - H div 2, W, H);
  Img.Visible := True;
end;

procedure TMediaViewerForm.SetZoomAt(ANewZoom: Double; AX, AY: Integer);
var
  z, dx, dy: Double;
  cx, cy: Integer;
begin
  if not FReady then Exit;
  z := Max(0.25, Min(8.0, ANewZoom));
  if Abs(z - FZoom) < 0.0001 then Exit;
  cx := BgPanel.ClientWidth div 2;
  cy := BgPanel.ClientHeight div 2;
  dx := (AX - cx) - FPanX;
  dy := (AY - cy) - FPanY;
  FPanX := FPanX + dx * (1 - z / FZoom);
  FPanY := FPanY + dy * (1 - z / FZoom);
  FZoom := z;
  ApplyLayout;
end;

procedure TMediaViewerForm.TogglePlay;
begin
  if (not FIsVideo) or (FPlayer = nil) then Exit;
  try
    if FPlayer.State = cpsPlaying then
    begin
      FPlayer.Pause;
      BtnPlay.Caption := '播放';
      TimerTick.Enabled := False;
    end
    else
    begin
      if FPlayer.Play then
      begin
        TimerTick.Enabled := True;
        BtnPlay.Caption := '暂停';
      end;
    end;
  except
  end;
end;

procedure TMediaViewerForm.TimerTickTimer(Sender: TObject);
begin
  if (FPlayer = nil) or (not FReady) then Exit;
  try
    if FPlayer.State = cpsPlaying then
    begin
      FPlayer.Update;
      if (FPlayer.CurrentFrame <> nil) and (FPlayer.ShownFrameIndex <> FLastFrameIndex) then
      begin
        SyncFrame(FPlayer.CurrentFrame);
        FLastFrameIndex := FPlayer.ShownFrameIndex;
        Img.Picture.Bitmap.Assign(FFrameBmp);
        ApplyLayout;
      end;
    end
    else
    begin
      if FPlayer.State = cpsEnded then
      begin
        BtnPlay.Caption := '播放';
        TimerTick.Enabled := False;
      end;
    end;
  except
    TimerTick.Enabled := False;
  end;
end;

procedure TMediaViewerForm.FormResize(Sender: TObject);
begin
  ApplyLayout;
end;

procedure TMediaViewerForm.BtnOutClick(Sender: TObject);
begin
  SetZoomAt(FZoom / 1.25, BgPanel.ClientWidth div 2, BgPanel.ClientHeight div 2);
end;

procedure TMediaViewerForm.BtnInClick(Sender: TObject);
begin
  SetZoomAt(FZoom * 1.25, BgPanel.ClientWidth div 2, BgPanel.ClientHeight div 2);
end;

procedure TMediaViewerForm.BtnResetClick(Sender: TObject);
begin
  FitZoom;
end;

procedure TMediaViewerForm.BtnPlayClick(Sender: TObject);
begin
  TogglePlay;
end;

procedure TMediaViewerForm.BtnCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TMediaViewerForm.BgPanelMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then Exit;
  FDragging := True;
  FLastMouse.X := X;
  FLastMouse.Y := Y;
  if Sender = BgPanel then
    BgPanel.SetFocus;
end;

procedure TMediaViewerForm.BgPanelMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Integer);
begin
  if not FDragging then Exit;
  FPanX := FPanX + (X - FLastMouse.X);
  FPanY := FPanY + (Y - FLastMouse.Y);
  FLastMouse.X := X;
  FLastMouse.Y := Y;
  ApplyLayout;
end;

procedure TMediaViewerForm.BgPanelMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then FDragging := False;
end;

procedure TMediaViewerForm.BgPanelDblClick(Sender: TObject);
begin
  if Abs(FZoom - 1.0) < 0.05 then
    SetZoomAt(2.5, BgPanel.ClientWidth div 2, BgPanel.ClientHeight div 2)
  else
    FitZoom;
end;

procedure TMediaViewerForm.FormMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
var
  p: TPoint;
begin
  if not FReady then Exit;
  p := BgPanel.ScreenToClient(MousePos);
  if WheelDelta > 0 then
    SetZoomAt(FZoom * 1.18, p.X, p.Y)
  else
    SetZoomAt(FZoom / 1.18, p.X, p.Y);
  Handled := True;
end;

procedure TMediaViewerForm.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    Close;
    Key := 0;
  end
  else if (Key = Ord('+')) or (Key = Ord('=')) or (Key = VK_ADD) then
  begin
    SetZoomAt(FZoom * 1.25, BgPanel.ClientWidth div 2, BgPanel.ClientHeight div 2);
    Key := 0;
  end
  else if (Key = Ord('-')) or (Key = VK_SUBTRACT) then
  begin
    SetZoomAt(FZoom / 1.25, BgPanel.ClientWidth div 2, BgPanel.ClientHeight div 2);
    Key := 0;
  end
  else if Key = Ord('0') then
  begin
    FitZoom;
    Key := 0;
  end
  else if Key = VK_SPACE then
  begin
    TogglePlay;
    Key := 0;
  end;
end;

end.
