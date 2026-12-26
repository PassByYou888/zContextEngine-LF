unit zcontext_editor.controls;

{ 自绘主题控件：平面按钮、复选框/开关、计数徽章、状态栏、列表列头。
  统一读取 TEditorPalette，避免 Win32 原生控件在深色主题下出现白底/白滚动条式样。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  Windows, Classes, SysUtils, Controls, Graphics, Forms, StdCtrls, ComCtrls, ExtCtrls, Menus,
  LCLType, LCLIntf, LCLProc, ImgList, LazUTF8, DynLibs, zcontext_editor.visuals;

type
  TZButtonStyle = (zbsNeutral, zbsPrimary, zbsTab, zbsGhost, zbsMenu);

  TZButton = class(TCustomControl)
  private
    FCaption: string;
    FImages: TCustomImageList;
    FImageIndex: Integer;
    FMargin: Integer;
    FSpacing: Integer;
    FButtonStyle: TZButtonStyle;
    FSelected: Boolean;
    FDefault: Boolean;
    FModalResult: TModalResult;
    FDarkTheme: Boolean;
    FHover: Boolean;
    FDown: Boolean;
    procedure SetCaption(const AValue: string);
    procedure SetImages(AValue: TCustomImageList);
    procedure SetImageIndex(AValue: Integer);
    procedure SetButtonStyle(AValue: TZButtonStyle);
    procedure SetSelected(AValue: Boolean);
    procedure SetDefault(AValue: Boolean);
    procedure SetModalResult(AValue: TModalResult);
    procedure SetDarkTheme(AValue: Boolean);
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Click; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  published
    property Caption: string read FCaption write SetCaption;
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndex: Integer read FImageIndex write SetImageIndex default -1;
    property Margin: Integer read FMargin write FMargin default 4;
    property Spacing: Integer read FSpacing write FSpacing default 4;
    property ButtonStyle: TZButtonStyle read FButtonStyle write SetButtonStyle default zbsNeutral;
    property Selected: Boolean read FSelected write SetSelected default False;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property Default: Boolean read FDefault write SetDefault default False;
    property ModalResult: TModalResult read FModalResult write FModalResult default mrNone;
    property Anchors;
    property Color;
    property Enabled;
    property Font;
    property ParentFont;
    property Hint;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnClick;
  end;

  TZCheckBox = class(TCustomControl)
  private
    FCaption: string;
    FChecked: Boolean;
    FSwitchStyle: Boolean;
    FOnChange: TNotifyEvent;
    FDarkTheme: Boolean;
    FHover: Boolean;
    FUpdating: Boolean;
    procedure SetCaption(const AValue: string);
    procedure SetChecked(AValue: Boolean);
    procedure SetSwitchStyle(AValue: Boolean);
    procedure SetDarkTheme(AValue: Boolean);
    procedure DoChange;
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Click; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Caption: string read FCaption write SetCaption;
    property Checked: Boolean read FChecked write SetChecked default False;
    property SwitchStyle: Boolean read FSwitchStyle write SetSwitchStyle default False;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property Anchors;
    property Color;
    property Enabled;
    property Font;
    property ParentFont;
    property Hint;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

  TZBadge = class(TCustomControl)
  private
    FCaption: string;
    FDarkTheme: Boolean;
    procedure SetCaption(const AValue: string);
    procedure SetDarkTheme(AValue: Boolean);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Caption: string read FCaption write SetCaption;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property Anchors;
    property Color;
    property Enabled;
    property Font;
    property ParentFont;
    property Visible;
  end;

  TZStatusBar = class(TCustomControl)
  private
    FSimpleText: string;
    FDarkTheme: Boolean;
    procedure SetSimpleText(const AValue: string);
    procedure SetDarkTheme(AValue: Boolean);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property SimpleText: string read FSimpleText write SetSimpleText;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property Align;
    property Anchors;
    property Color;
    property Font;
  end;

  TZColumnHeader = class(TCustomControl)
  private
    FListView: TListView;
    FDarkTheme: Boolean;
    procedure SetListView(AValue: TListView);
    procedure SetDarkTheme(AValue: Boolean);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  published
    property ListView: TListView read FListView write SetListView;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property Anchors;
    property Color;
    property Font;
    property Visible;
  end;

  TZTextView = class(TCustomControl)
  private
    FLines: TStrings;
    FVisual: TStrings;
    FWordWrap: Boolean;
    FAutoScrollToEnd: Boolean;
    FReadOnly: Boolean;
    FDarkTheme: Boolean;
    FScrollY: Integer;
    FLineH: Integer;
    FPadX: Integer;
    FPadY: Integer;
    FScrollW: Integer;
    FContentH: Integer;
    FMaxScroll: Integer;
    FDragging: Boolean;
    FDragOffset: Integer;
    procedure SetLines(AValue: TStrings);
    procedure LinesChanged(Sender: TObject);
    procedure SetWordWrap(AValue: Boolean);
    procedure SetAutoScrollToEnd(AValue: Boolean);
    procedure SetDarkTheme(AValue: Boolean);
    procedure RebuildVisual;
    procedure UpdateScroll;
    procedure ScrollTextBy(ADelta: Integer);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ScrollToEnd;
    procedure ScrollToHome;
  published
    property Lines: TStrings read FLines write SetLines;
    property WordWrap: Boolean read FWordWrap write SetWordWrap default True;
    property AutoScrollToEnd: Boolean read FAutoScrollToEnd write SetAutoScrollToEnd default False;
    property ReadOnly: Boolean read FReadOnly write FReadOnly default True;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property Align;
    property Anchors;
    property Color;
    property Enabled;
    property Font;
    property ParentFont;
    property TabOrder;
    property TabStop;
    property Visible;
  end;

  { 覆盖在原生 TTreeView / TListView 滚动条位置上的自绘竖向滚动条。
    保留原生控件的滚轮/键盘滚动机制，仅把 Win32 白色滚动条替换为主题色。 }
  TZScrollOverlay = class(TCustomControl)
  private
    FTarget: TWinControl;
    FDarkTheme: Boolean;
    FHoverThumb: Boolean;
    FDragging: Boolean;
    FDragOffset: Integer;
    FTimer: TTimer;
    FThumbRect: TRect;
    FTrackRect: TRect;
    FHasScroll: Boolean;
    FLastPos: Integer;
    FLastPage: Integer;
    FLastMax: Integer;
    FPageSize: Integer;
    procedure SetTarget(AValue: TWinControl);
    procedure SetDarkTheme(AValue: Boolean);
    procedure TimerTick(Sender: TObject);
    procedure UpdateMetrics;
    procedure ApplyScrollPos(APos: Integer; ACmd: Word);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    property Target: TWinControl read FTarget write SetTarget;
  published
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property Anchors;
    property Color;
    property Visible;
  end;

  { 自绘主题下拉菜单：替代 Win32 原生白色 TPopupMenu。支持悬停/键盘/分隔线/快捷键提示。 }
  TZMenuPanel = class(TCustomControl)
  private
    FItems: array of TMenuItem;
    FItemRects: array of TRect;
    FHotIndex: Integer;
    FDarkTheme: Boolean;
    FDismissing: Boolean;
    procedure SetDarkTheme(AValue: Boolean);
    function GetItemAt(X, Y: Integer): Integer;
    function IsSelectable(AIndex: Integer): Boolean;
    procedure MoveHot(ADelta: Integer);
    procedure ExecuteItem(AIndex: Integer);
    procedure CMExit(var Message: TCMExit); message CM_EXIT;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure ShowForMenu(AMenuItem: TMenuItem; ABelow: TControl);
    procedure CloseMenu;
  published
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme default False;
    property Color;
    property Visible;
  end;

procedure ApplyNativeTitleBarDark(AForm: TCustomForm; ADark: Boolean);

implementation

function ParentBg(AControl: TControl): TColor;
begin
  if (AControl <> nil) and (AControl.Parent <> nil) then
    Result := AControl.Parent.Color
  else
    Result := clBtnFace;
end;

procedure ApplyNativeTitleBarDark(AForm: TCustomForm; ADark: Boolean);
type
  TDwmSetWindowAttribute = function(hwnd: HWND; attr: DWORD; pv: Pointer;
    cb: DWORD): HRESULT; stdcall;
var
  lib: TLibHandle;
  proc: TDwmSetWindowAttribute;
  v: LongBool;
  res: HRESULT;
begin
  if (AForm = nil) or not AForm.HandleAllocated then Exit;
  lib := LoadLibrary('dwmapi.dll');
  if lib = NilHandle then Exit;
  proc := TDwmSetWindowAttribute(GetProcedureAddress(lib, 'DwmSetWindowAttribute'));
  if not Assigned(proc) then Exit;
  v := ADark;
  res := proc(AForm.Handle, 20, @v, SizeOf(v));
  if (res <> 0) and ADark then
    proc(AForm.Handle, 19, @v, SizeOf(v));
end;

{ ============================== TZButton ================================= }

constructor TZButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse];
  TabStop := True;
  FMargin := 4;
  FSpacing := 4;
  FImageIndex := -1;
  FButtonStyle := zbsNeutral;
  FModalResult := mrNone;
  ParentFont := True;
  Height := 32;
  Width := 76;
end;

procedure TZButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then
    FImages := nil;
end;

procedure TZButton.SetCaption(const AValue: string);
begin
  if FCaption = AValue then Exit;
  FCaption := AValue;
  Invalidate;
end;

procedure TZButton.SetImages(AValue: TCustomImageList);
begin
  if FImages = AValue then Exit;
  FImages := AValue;
  Invalidate;
end;

procedure TZButton.SetImageIndex(AValue: Integer);
begin
  if FImageIndex = AValue then Exit;
  FImageIndex := AValue;
  Invalidate;
end;

procedure TZButton.SetButtonStyle(AValue: TZButtonStyle);
begin
  if FButtonStyle = AValue then Exit;
  FButtonStyle := AValue;
  Invalidate;
end;

procedure TZButton.SetSelected(AValue: Boolean);
begin
  if FSelected = AValue then Exit;
  FSelected := AValue;
  Invalidate;
end;

procedure TZButton.SetDefault(AValue: Boolean);
begin
  FDefault := AValue;
  Invalidate;
end;

procedure TZButton.SetModalResult(AValue: TModalResult);
begin
  FModalResult := AValue;
end;

procedure TZButton.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

procedure TZButton.MouseEnter;
begin
  inherited MouseEnter;
  FHover := True;
  Invalidate;
end;

procedure TZButton.MouseLeave;
begin
  inherited MouseLeave;
  FHover := False;
  FDown := False;
  Invalidate;
end;

procedure TZButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and Enabled then
  begin
    FDown := True;
    Invalidate;
  end;
end;

procedure TZButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FDown := False;
  Invalidate;
  inherited MouseUp(Button, Shift, X, Y);
end;

procedure TZButton.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if Enabled and ((Key = VK_SPACE) or (Key = VK_RETURN)) then
  begin
    Click;
    Key := 0;
  end;
end;

procedure TZButton.Click;
var
  f: TCustomForm;
begin
  inherited Click;
  if FModalResult <> mrNone then
  begin
    f := GetParentForm(Self);
    if f <> nil then
      f.ModalResult := FModalResult;
  end;
end;

procedure TZButton.Paint;
var
  P: TEditorPalette;
  R, BgRect: TRect;
  fill, border, txt: TColor;
  iw, ih, tw, th, total, x, y, ix, iy, tx, ty: Integer;
  hasImg, hasTxt: Boolean;
  savedFont: TFont;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := ParentBg(Self);
  Canvas.FillRect(ClientRect);
  R := Rect(0, 0, Width, Height);

  hasTxt := FCaption <> '';
  hasImg := Assigned(FImages) and (FImageIndex >= 0) and (FImageIndex < FImages.Count);

  if FButtonStyle = zbsTab then
  begin
    if FSelected then
    begin
      fill := P.AccentSoft;
      border := P.Accent;
      if P.Dark then txt := P.Text else txt := P.Accent;
    end
    else if FHover then
    begin
      fill := P.SurfaceHover;
      border := P.BorderSoft;
      txt := P.Text;
    end
    else
    begin
      fill := ParentBg(Self);
      border := ParentBg(Self);
      txt := P.TextMuted;
    end;
    if not Enabled then txt := P.TextMuted;
    DrawRoundedBox(Canvas, Rect(2, 4, Width - 2, Height - 2), 8, fill, border);
    if FSelected then
    begin
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := P.Accent;
      Canvas.FillRect(Rect(12, Height - 2, Width - 12, Height));
    end;
  end
  else if FButtonStyle = zbsPrimary then
  begin
    fill := P.Accent;
    border := P.Accent;
    if FHover then fill := P.AccentHover;
    if FDown then fill := P.AccentPressed;
    if not Enabled then
    begin
      fill := P.BorderSoft;
      border := P.BorderSoft;
    end;
    DrawRoundedBox(Canvas, R, 7, fill, border);
    txt := P.OnAccent;
    if not Enabled then txt := P.TextMuted;
  end
  else if FButtonStyle = zbsGhost then
  begin
    txt := P.Text;
    if FHover then
    begin
      fill := P.SurfaceHover;
      border := P.BorderSoft;
      DrawRoundedBox(Canvas, R, 6, fill, border);
    end
    else if FDown then
      DrawRoundedBox(Canvas, R, 6, P.AccentSoft, P.Accent);
  end
  else if FButtonStyle = zbsMenu then
  begin
    txt := P.TextMuted;
    if FHover then
    begin
      fill := P.SurfaceHover;
      border := P.BorderSoft;
      txt := P.Text;
      DrawRoundedBox(Canvas, R, 6, fill, border);
    end;
    if FDown then txt := P.Accent;
  end
  else
  begin
    fill := P.BtnFace;
    border := P.BorderSoft;
    txt := P.Text;
    if FHover then
    begin
      fill := P.BtnHover;
      border := P.Border;
    end;
    if FDown then
    begin
      fill := P.AccentSoft;
      border := P.Accent;
    end;
    if not Enabled then
    begin
      fill := P.SurfaceAlt;
      border := P.BorderSoft;
      txt := P.TextMuted;
    end;
    DrawRoundedBox(Canvas, R, 7, fill, border);
  end;

  if Focused and (FButtonStyle <> zbsPrimary) then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Style := psDot;
    Canvas.Pen.Mode := pmCopy;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := P.Accent;
    Canvas.Rectangle(3, 3, Width - 3, Height - 3);
    Canvas.Pen.Style := psSolid;
  end;

  savedFont := TFont.Create;
  try
    savedFont.Assign(Canvas.Font);
    Canvas.Font.Assign(Font);
    if FButtonStyle = zbsTab then
    begin
      if FSelected then Canvas.Font.Style := [fsBold] else Canvas.Font.Style := [];
    end;
    Canvas.Font.Color := txt;
    Canvas.Brush.Style := bsClear;

    iw := 0;
    ih := 0;
    if hasImg then
    begin
      iw := FImages.Width;
      ih := FImages.Height;
    end;
    tw := 0;
    th := 0;
    if hasTxt then
    begin
      tw := Canvas.TextWidth(FCaption);
      th := Canvas.TextHeight(FCaption);
    end;
    if hasImg and hasTxt then
      total := iw + FSpacing + tw
    else if hasImg then
      total := iw
    else
      total := tw;

    x := (Width - total) div 2;
    if FButtonStyle = zbsMenu then x := 10;
    if FButtonStyle = zbsTab then x := (Width - total) div 2;
    if x < 2 then x := 2;

    if hasImg then
    begin
      ix := x;
      iy := (Height - ih) div 2;
      FImages.Draw(Canvas, ix, iy, FImageIndex);
      if hasTxt then x := ix + iw + FSpacing;
    end;
    if hasTxt then
    begin
      tx := x;
      ty := (Height - th) div 2;
      Canvas.TextOut(tx, ty, FCaption);
    end;
    if FDefault and Focused then ;
    Canvas.Font.Assign(savedFont);
  finally
    savedFont.Free;
  end;
end;

{ ============================== TZCheckBox ================================ }

constructor TZCheckBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse];
  TabStop := True;
  ParentFont := True;
  Height := 24;
  Width := 100;
end;

procedure TZCheckBox.SetCaption(const AValue: string);
begin
  if FCaption = AValue then Exit;
  FCaption := AValue;
  Invalidate;
end;

procedure TZCheckBox.DoChange;
begin
  if FUpdating or (csLoading in ComponentState) then Exit;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TZCheckBox.SetChecked(AValue: Boolean);
begin
  if FChecked = AValue then Exit;
  FChecked := AValue;
  Invalidate;
  DoChange;
end;

procedure TZCheckBox.SetSwitchStyle(AValue: Boolean);
begin
  if FSwitchStyle = AValue then Exit;
  FSwitchStyle := AValue;
  Invalidate;
end;

procedure TZCheckBox.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

procedure TZCheckBox.MouseEnter;
begin
  inherited MouseEnter;
  FHover := True;
  Invalidate;
end;

procedure TZCheckBox.MouseLeave;
begin
  inherited MouseLeave;
  FHover := False;
  Invalidate;
end;

procedure TZCheckBox.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if Enabled and (Key = VK_SPACE) then
  begin
    Click;
    Key := 0;
  end;
end;

procedure TZCheckBox.Click;
begin
  if not Enabled then Exit;
  FUpdating := True;
  try
    FChecked := not FChecked;
    Invalidate;
  finally
    FUpdating := False;
  end;
  DoChange;
end;

procedure TZCheckBox.Paint;
var
  P: TEditorPalette;
  txt: TColor;
  box, track: TRect;
  bx, by, tx, th, knobX: Integer;
  savedFont: TFont;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := ParentBg(Self);
  Canvas.FillRect(ClientRect);
  txt := P.Text;
  if not Enabled then txt := P.TextMuted;

  savedFont := TFont.Create;
  try
    savedFont.Assign(Canvas.Font);
    Canvas.Font.Assign(Font);
    Canvas.Brush.Style := bsClear;

    if FSwitchStyle then
    begin
      track := Rect(2, (Height - 20) div 2, 38, (Height - 20) div 2 + 20);
      if FChecked then
        DrawRoundedBox(Canvas, track, 10, P.Accent, P.Accent)
      else
        DrawRoundedBox(Canvas, track, 10, P.Border, P.Border);
      if FChecked then
        knobX := 21
      else
        knobX := 5;
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := P.Surface;
      Canvas.Pen.Style := psSolid;
      Canvas.Pen.Width := 1;
      Canvas.Pen.Color := P.Border;
      Canvas.Ellipse(knobX, track.Top + 3, knobX + 14, track.Top + 17);
      tx := 46;
    end
    else
    begin
      bx := 2;
      by := (Height - 18) div 2;
      box := Rect(bx, by, bx + 18, by + 18);
      if FChecked then
        DrawRoundedBox(Canvas, box, 4, P.Accent, P.Accent)
      else if FHover then
        DrawRoundedBox(Canvas, box, 4, P.BtnHover, P.Accent)
      else
        DrawRoundedBox(Canvas, box, 4, P.Surface, P.Border);
      if FChecked then
      begin
        Canvas.Pen.Style := psSolid;
        Canvas.Pen.Width := 2;
        Canvas.Pen.Color := P.OnAccent;
        Canvas.MoveTo(bx + 4, by + 9);
        Canvas.LineTo(bx + 8, by + 13);
        Canvas.LineTo(bx + 14, by + 5);
      end;
      tx := 27;
    end;
    Canvas.Font.Color := txt;
    th := Canvas.TextHeight(FCaption);
    Canvas.TextOut(tx, (Height - th) div 2, FCaption);
    Canvas.Font.Assign(savedFont);
  finally
    savedFont.Free;
  end;
end;

{ ============================== TZBadge ================================== }

constructor TZBadge.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  ParentFont := True;
  Height := 30;
  Width := 86;
end;

procedure TZBadge.SetCaption(const AValue: string);
begin
  if FCaption = AValue then Exit;
  FCaption := AValue;
  Invalidate;
end;

procedure TZBadge.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

procedure TZBadge.Paint;
var
  P: TEditorPalette;
  tw, th, x, y: Integer;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := ParentBg(Self);
  Canvas.FillRect(ClientRect);
  DrawRoundedBox(Canvas, Rect(0, 0, Width, Height), 10, P.SurfaceAlt, P.BorderSoft);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := P.Text;
  tw := Canvas.TextWidth(FCaption);
  th := Canvas.TextHeight(FCaption);
  x := (Width - tw) div 2;
  y := (Height - th) div 2;
  Canvas.TextOut(x, y, FCaption);
end;

{ ============================== TZStatusBar ============================== }

constructor TZStatusBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  Height := 26;
  Font.Name := 'Microsoft YaHei UI';
  Font.Height := -14;
end;

procedure TZStatusBar.SetSimpleText(const AValue: string);
begin
  if FSimpleText = AValue then Exit;
  FSimpleText := AValue;
  Invalidate;
end;

procedure TZStatusBar.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

procedure TZStatusBar.Paint;
var
  P: TEditorPalette;
  th: Integer;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := P.SurfaceAlt;
  Canvas.FillRect(ClientRect);
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := P.BorderSoft;
  Canvas.MoveTo(0, 0);
  Canvas.LineTo(Width, 0);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := P.TextMuted;
  th := Canvas.TextHeight(FSimpleText);
  Canvas.TextOut(14, (Height - th) div 2, FSimpleText);
end;

{ ============================== TZColumnHeader =========================== }

constructor TZColumnHeader.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  Height := 30;
  ParentFont := False;
  Font.Name := 'Microsoft YaHei UI';
  Font.Height := -14;
end;

procedure TZColumnHeader.SetListView(AValue: TListView);
begin
  if FListView = AValue then Exit;
  FListView := AValue;
  Invalidate;
end;

procedure TZColumnHeader.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

procedure TZColumnHeader.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FListView) then
    FListView := nil;
end;

procedure TZColumnHeader.Paint;
var
  P: TEditorPalette;
  i, x, w, th: Integer;
  col: TListColumn;
  cell: TRect;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := P.SurfaceAlt;
  Canvas.FillRect(ClientRect);
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := P.BorderSoft;
  Canvas.MoveTo(0, Height - 1);
  Canvas.LineTo(Width, Height - 1);
  if FListView = nil then Exit;
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := P.TextMuted;
  th := Canvas.TextHeight('国');
  x := 0;
  for i := 0 to FListView.Columns.Count - 1 do
  begin
    col := FListView.Columns[i];
    w := col.Width;
    if w <= 0 then Continue;
    cell := Rect(x, 0, x + w, Height - 1);
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Color := P.BorderSoft;
    Canvas.MoveTo(x + w - 1, 7);
    Canvas.LineTo(x + w - 1, Height - 8);
    Canvas.TextOut(x + 10, (Height - th) div 2, col.Caption);
    x := x + w;
    if x >= Width then Break;
  end;
end;

{ ============================== TZTextView ================================ }

constructor TZTextView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque];
  FLines := TStringList.Create;
  TStringList(FLines).OnChange := LinesChanged;
  FVisual := TStringList.Create;
  FWordWrap := True;
  FPadX := 18;
  FPadY := 12;
  FScrollW := 8;
  FReadOnly := True;
  ParentFont := True;
  TabStop := False;
  Height := 120;
end;

destructor TZTextView.Destroy;
begin
  FVisual.Free;
  FLines.Free;
  inherited Destroy;
end;

procedure TZTextView.SetLines(AValue: TStrings);
begin
  FLines.Assign(AValue);
end;

procedure TZTextView.LinesChanged(Sender: TObject);
begin
  if not FAutoScrollToEnd then
    FScrollY := 0;
  Invalidate;
end;

procedure TZTextView.SetWordWrap(AValue: Boolean);
begin
  if FWordWrap = AValue then Exit;
  FWordWrap := AValue;
  FScrollY := 0;
  Invalidate;
end;

procedure TZTextView.SetAutoScrollToEnd(AValue: Boolean);
begin
  FAutoScrollToEnd := AValue;
  if AValue then ScrollToEnd;
end;

procedure TZTextView.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

procedure TZTextView.ScrollToEnd;
begin
  RebuildVisual;
  FScrollY := FMaxScroll;
  Invalidate;
end;

procedure TZTextView.ScrollToHome;
begin
  FScrollY := 0;
  Invalidate;
end;

procedure TZTextView.ScrollTextBy(ADelta: Integer);
var
  v: Integer;
begin
  RebuildVisual;
  v := FScrollY + ADelta;
  if v < 0 then v := 0;
  if v > FMaxScroll then v := FMaxScroll;
  if v <> FScrollY then
  begin
    FScrollY := v;
    Invalidate;
  end;
end;

procedure TZTextView.RebuildVisual;
var
  i, j, n, maxW: Integer;
  s, cur, ch: string;
  oldFont: TFont;
begin
  FVisual.BeginUpdate;
  try
    FVisual.Clear;
    oldFont := TFont.Create;
    try
      oldFont.Assign(Canvas.Font);
      Canvas.Font.Assign(Font);
      Canvas.Font.Style := [];
      FLineH := Canvas.TextHeight('国') + 4;
      if FLineH < 12 then FLineH := 20;
      maxW := ClientWidth - FPadX * 2 - FScrollW - 4;
      if maxW < 40 then maxW := 40;
      for i := 0 to FLines.Count - 1 do
      begin
        s := FLines[i];
        if (not FWordWrap) or (s = '') or (Canvas.TextWidth(s) <= maxW) then
        begin
          FVisual.Add(s);
          Continue;
        end;
        cur := '';
        n := UTF8Length(s);
        for j := 1 to n do
        begin
          ch := UTF8Copy(s, j, 1);
          if (cur <> '') and (Canvas.TextWidth(cur + ch) > maxW) then
          begin
            FVisual.Add(cur);
            cur := ch;
          end
          else
            cur := cur + ch;
        end;
        FVisual.Add(cur);
      end;
      Canvas.Font.Assign(oldFont);
    finally
      oldFont.Free;
    end;
  finally
    FVisual.EndUpdate;
  end;
  FContentH := FVisual.Count * FLineH + FPadY * 2;
  FMaxScroll := FContentH - ClientHeight;
  if FMaxScroll < 0 then FMaxScroll := 0;
  if FAutoScrollToEnd then
    FScrollY := FMaxScroll
  else if FScrollY > FMaxScroll then
    FScrollY := FMaxScroll;
end;

procedure TZTextView.UpdateScroll;
begin
  FContentH := FVisual.Count * FLineH + FPadY * 2;
  FMaxScroll := FContentH - ClientHeight;
  if FMaxScroll < 0 then FMaxScroll := 0;
  if FScrollY > FMaxScroll then FScrollY := FMaxScroll;
  if FScrollY < 0 then FScrollY := 0;
end;

procedure TZTextView.Resize;
begin
  inherited Resize;
  if HandleAllocated then
  begin
    RebuildVisual;
  end;
  Invalidate;
end;

procedure TZTextView.Paint;
var
  P: TEditorPalette;
  oldFont: TFont;
  i, y, trackTop, trackH, thumbH, thumbTop, x: Integer;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := P.Bg;
  Canvas.FillRect(ClientRect);

  RebuildVisual;
  oldFont := TFont.Create;
  try
    oldFont.Assign(Canvas.Font);
    Canvas.Font.Assign(Font);
    Canvas.Font.Style := [];
    Canvas.Font.Color := P.Text;
    Canvas.Brush.Style := bsClear;
    for i := 0 to FVisual.Count - 1 do
    begin
      y := FPadY + i * FLineH - FScrollY;
      if y + FLineH < 0 then Continue;
      if y > Height then Break;
      if FVisual[i] <> '' then
        Canvas.TextOut(FPadX, y, FVisual[i]);
    end;
    Canvas.Font.Assign(oldFont);
  finally
    oldFont.Free;
  end;

  if (FMaxScroll > 0) and (FContentH > 0) then
  begin
    x := Width - FScrollW - 4;
    trackTop := 4;
    trackH := Height - 8;
    if trackH < 12 then trackH := 12;
    thumbH := ClientHeight * ClientHeight div FContentH;
    if thumbH < 28 then thumbH := 28;
    if thumbH > trackH then thumbH := trackH;
    thumbTop := trackTop + (trackH - thumbH) * FScrollY div FMaxScroll;
    DrawRoundedBox(Canvas, Rect(x, trackTop, x + 6, trackTop + trackH), 3,
      P.SurfaceAlt, P.SurfaceAlt);
    DrawRoundedBox(Canvas, Rect(x, thumbTop, x + 6, thumbTop + thumbH), 3,
      P.Border, P.Border);
  end;
end;

procedure TZTextView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  trackH, thumbH, trackTop, maxThumbTop, thumbTop: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or (FMaxScroll <= 0) then Exit;
  if X < Width - 16 then Exit;
  trackTop := 4;
  trackH := Height - 8;
  thumbH := ClientHeight * ClientHeight div FContentH;
  if thumbH < 28 then thumbH := 28;
  if thumbH > trackH then thumbH := trackH;
  maxThumbTop := trackH - thumbH;
  if maxThumbTop <= 0 then Exit;
  thumbTop := trackTop + maxThumbTop * FScrollY div FMaxScroll;
  if (Y >= thumbTop) and (Y <= thumbTop + thumbH) then
    FDragOffset := Y - thumbTop
  else
  begin
    FDragOffset := thumbH div 2;
    FScrollY := (Y - trackTop - FDragOffset) * FMaxScroll div maxThumbTop;
    if FScrollY < 0 then FScrollY := 0;
    if FScrollY > FMaxScroll then FScrollY := FMaxScroll;
    Invalidate;
  end;
  FDragging := True;
end;

procedure TZTextView.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  trackH, thumbH, maxThumbTop, pos: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if not FDragging or (FMaxScroll <= 0) then Exit;
  trackH := Height - 8;
  thumbH := ClientHeight * ClientHeight div FContentH;
  if thumbH < 28 then thumbH := 28;
  if thumbH > trackH then thumbH := trackH;
  maxThumbTop := trackH - thumbH;
  if maxThumbTop <= 0 then Exit;
  pos := Y - 4 - FDragOffset;
  if pos < 0 then pos := 0;
  if pos > maxThumbTop then pos := maxThumbTop;
  FScrollY := pos * FMaxScroll div maxThumbTop;
  Invalidate;
end;

procedure TZTextView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FDragging := False;
  inherited MouseUp(Button, Shift, X, Y);
end;

procedure TZTextView.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  case Key of
    VK_UP: ScrollTextBy(-FLineH);
    VK_DOWN: ScrollTextBy(FLineH);
    VK_PRIOR: ScrollTextBy(-ClientHeight + FLineH * 2);
    VK_NEXT: ScrollTextBy(ClientHeight - FLineH * 2);
    VK_HOME: ScrollToHome;
    VK_END: ScrollToEnd;
  end;
end;

function TZTextView.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
begin
  if FMaxScroll > 0 then
  begin
    ScrollTextBy(-WheelDelta * FLineH * 2 div 120);
    Result := True;
  end
  else
    Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
end;

{ ============================== TZScrollOverlay ============================ }

constructor TZScrollOverlay.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse];
  Width := 18;
  ParentFont := False;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 150;
  FTimer.OnTimer := TimerTick;
  FTimer.Enabled := True;
end;

destructor TZScrollOverlay.Destroy;
begin
  FTimer.Enabled := False;
  inherited Destroy;
end;

procedure TZScrollOverlay.SetTarget(AValue: TWinControl);
begin
  if FTarget = AValue then Exit;
  if FTarget <> nil then FTarget.RemoveFreeNotification(Self);
  FTarget := AValue;
  if FTarget <> nil then FTarget.FreeNotification(Self);
  FHasScroll := False;
  Invalidate;
end;

procedure TZScrollOverlay.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FTarget) then
  begin
    FTarget := nil;
    FHasScroll := False;
    Invalidate;
  end;
end;

procedure TZScrollOverlay.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

procedure TZScrollOverlay.UpdateMetrics;
var
  si: TScrollInfo;
  page, rng, trackH, thumbH, maxPos: Integer;
begin
  FHasScroll := False;
  if (FTarget = nil) or not FTarget.HandleAllocated then Exit;
  FillChar(si, SizeOf(si), 0);
  si.cbSize := SizeOf(si);
  si.fMask := SIF_RANGE or SIF_PAGE or SIF_POS;
  if not GetScrollInfo(FTarget.Handle, SB_VERT, si) then Exit;
  page := Integer(si.nPage);
  rng := si.nMax - si.nMin + 1;
  if (page <= 0) or (rng <= page) then Exit;
  FHasScroll := True;
  FLastPos := si.nPos;
  FLastPage := page;
  FLastMax := si.nMax;
  FPageSize := page;
  FTrackRect := Rect(5, 3, Width - 5, Height - 3);
  trackH := FTrackRect.Bottom - FTrackRect.Top;
  thumbH := Round(trackH * page / rng);
  if thumbH < 28 then thumbH := 28;
  if thumbH > trackH then thumbH := trackH;
  maxPos := rng - page;
  FThumbRect.Top := FTrackRect.Top + Round((trackH - thumbH) * (si.nPos - si.nMin) / maxPos);
  FThumbRect := Rect(FTrackRect.Left, FThumbRect.Top, FTrackRect.Right, FThumbRect.Top + thumbH);
end;

procedure TZScrollOverlay.ApplyScrollPos(APos: Integer; ACmd: Word);
var
  wp: Integer;
begin
  if (FTarget = nil) or not FTarget.HandleAllocated then Exit;
  if ACmd = SB_THUMBTRACK then
    wp := (APos shl 16) or Integer(SB_THUMBTRACK)
  else
    wp := Integer(ACmd);
  SendMessage(FTarget.Handle, WM_VSCROLL, WPARAM(wp), 0);
  Invalidate;
end;

procedure TZScrollOverlay.TimerTick(Sender: TObject);
var
  si: TScrollInfo;
  changed: Boolean;
begin
  if (FTarget = nil) or not FTarget.HandleAllocated then Exit;
  FillChar(si, SizeOf(si), 0);
  si.cbSize := SizeOf(si);
  si.fMask := SIF_RANGE or SIF_PAGE or SIF_POS;
  if not GetScrollInfo(FTarget.Handle, SB_VERT, si) then
    changed := FHasScroll
  else
    changed := (Integer(si.nPos) <> FLastPos) or
      (Integer(si.nPage) <> FLastPage) or (si.nMax <> FLastMax);
  if changed then Invalidate;
end;

procedure TZScrollOverlay.Paint;
var
  P: TEditorPalette;
  thumbColor: TColor;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := P.Bg;
  Canvas.FillRect(ClientRect);
  UpdateMetrics;
  if not FHasScroll then Exit;
  DrawRoundedBox(Canvas, FTrackRect, 4, P.SurfaceAlt, P.SurfaceAlt);
  if P.Dark then
  begin
    if FHoverThumb or FDragging then thumbColor := RGB(100, 116, 139)
    else thumbColor := RGB(71, 85, 105);
  end
  else
  begin
    if FHoverThumb or FDragging then thumbColor := RGB(100, 116, 139)
    else thumbColor := RGB(148, 163, 184);
  end;
  DrawRoundedBox(Canvas, FThumbRect, 4, thumbColor, thumbColor);
end;

procedure TZScrollOverlay.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or not FHasScroll then Exit;
  UpdateMetrics;
  if not FHasScroll then Exit;
  if PtInRect(FThumbRect, Point(X, Y)) then
  begin
    FDragging := True;
    FHoverThumb := True;
    FDragOffset := Y - FThumbRect.Top;
    MouseCapture := True;
    Invalidate;
  end
  else if Y < FThumbRect.Top then
    ApplyScrollPos(0, SB_PAGEUP)
  else
    ApplyScrollPos(0, SB_PAGEDOWN);
end;

procedure TZScrollOverlay.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  topY, trackH, thumbH, maxPos, pos: Integer;
  hover: Boolean;
begin
  inherited MouseMove(Shift, X, Y);
  if FDragging and FHasScroll then
  begin
    topY := Y - FDragOffset;
    trackH := FTrackRect.Bottom - FTrackRect.Top;
    thumbH := FThumbRect.Bottom - FThumbRect.Top;
    maxPos := FLastMax + 1 - FPageSize;
    if maxPos < 1 then maxPos := 1;
    if trackH <= thumbH then
      pos := 0
    else
      pos := Round((topY - FTrackRect.Top) * maxPos / (trackH - thumbH));
    if pos < 0 then pos := 0;
    if pos > maxPos then pos := maxPos;
    ApplyScrollPos(pos, SB_THUMBTRACK);
  end
  else if FHasScroll then
  begin
    hover := PtInRect(FThumbRect, Point(X, Y));
    if hover <> FHoverThumb then
    begin
      FHoverThumb := hover;
      Invalidate;
    end;
  end;
end;

procedure TZScrollOverlay.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if FDragging then
  begin
    FDragging := False;
    MouseCapture := False;
    if (FTarget <> nil) and FTarget.HandleAllocated then
      SendMessage(FTarget.Handle, WM_VSCROLL, WPARAM(SB_ENDSCROLL), 0);
    Invalidate;
  end;
end;

procedure TZScrollOverlay.MouseLeave;
begin
  inherited MouseLeave;
  if FHoverThumb and not FDragging then
  begin
    FHoverThumb := False;
    Invalidate;
  end;
end;

{ ============================== TZMenuPanel ============================== }

constructor TZMenuPanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse, csClickEvents];
  TabStop := True;
  ParentFont := False;
  Font.Name := 'Microsoft YaHei UI';
  Font.Height := -16;
  Width := 220;
  Height := 240;
  FHotIndex := -1;
  Visible := False;
end;

procedure TZMenuPanel.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  Invalidate;
end;

function TZMenuPanel.GetItemAt(X, Y: Integer): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to High(FItemRects) do
    if PtInRect(FItemRects[i], Point(X, Y)) then
    begin
      if (FItems[i] <> nil) and (FItems[i].Caption <> '-') then
        Result := i;
      Exit;
    end;
end;

function TZMenuPanel.IsSelectable(AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(FItems)) and
    (FItems[AIndex] <> nil) and (FItems[AIndex].Caption <> '-') and
    FItems[AIndex].Enabled;
end;

procedure TZMenuPanel.MoveHot(ADelta: Integer);
var
  i, n: Integer;
begin
  n := Length(FItems);
  if n = 0 then Exit;
  i := FHotIndex;
  if i < 0 then
    i := 0
  else
    i := (i + ADelta + n) mod n;
  while (i >= 0) and (i < n) and not IsSelectable(i) do
    i := (i + ADelta + n) mod n;
  if IsSelectable(i) then
  begin
    FHotIndex := i;
    Invalidate;
  end;
end;

procedure TZMenuPanel.ExecuteItem(AIndex: Integer);
var
  item: TMenuItem;
begin
  if not IsSelectable(AIndex) then Exit;
  item := FItems[AIndex];
  CloseMenu;
  if (Parent is TWinControl) and TWinControl(Parent).CanFocus then
    TWinControl(Parent).SetFocus;
  if Assigned(item.OnClick) then item.OnClick(item);
end;

procedure TZMenuPanel.CMExit(var Message: TCMExit);
begin
  if Visible and not FDismissing then CloseMenu;
end;

procedure TZMenuPanel.CloseMenu;
begin
  if FDismissing then Exit;
  FDismissing := True;
  try
    if Visible then
    begin
      if MouseCapture then MouseCapture := False;
      Visible := False;
      FItems := nil;
      FItemRects := nil;
      FHotIndex := -1;
    end;
  finally
    FDismissing := False;
  end;
end;

procedure TZMenuPanel.ShowForMenu(AMenuItem: TMenuItem; ABelow: TControl);
var
  i, y, maxW, capW, scW: Integer;
  item: TMenuItem;
  cap, sc: string;
  p: TPoint;
begin
  CloseMenu;
  if (AMenuItem = nil) or (ABelow = nil) then Exit;
  SetLength(FItems, 0);
  for i := 0 to AMenuItem.Count - 1 do
  begin
    item := AMenuItem.Items[i];
    if (item = nil) or not item.Visible then Continue;
    SetLength(FItems, Length(FItems) + 1);
    FItems[High(FItems)] := item;
  end;
  if Length(FItems) = 0 then Exit;
  HandleNeeded;
  Canvas.Font.Assign(Font);
  maxW := 0;
  for i := 0 to High(FItems) do
  begin
    if FItems[i].Caption = '-' then Continue;
    cap := StripHotkey(FItems[i].Caption);
    sc := '';
    if FItems[i].ShortCut <> 0 then
    begin
      sc := ShortCutToText(FItems[i].ShortCut);
      if (sc = '') or SameText(sc, 'Unknown') then sc := '';
    end;
    capW := Canvas.TextWidth(cap);
    scW := 0;
    if sc <> '' then scW := Canvas.TextWidth(sc) + 30;
    if capW + scW + 44 > maxW then maxW := capW + scW + 44;
  end;
  if maxW < 196 then maxW := 196;
  if maxW > 440 then maxW := 440;
  Width := maxW;
  SetLength(FItemRects, Length(FItems));
  y := 8;
  for i := 0 to High(FItems) do
  begin
    if FItems[i].Caption = '-' then
    begin
      FItemRects[i] := Rect(5, y, Width - 9, y + 11);
      Inc(y, 11);
    end
    else
    begin
      FItemRects[i] := Rect(5, y, Width - 9, y + 34);
      Inc(y, 34);
    end;
  end;
  Height := y + 12;
  FHotIndex := -1;
  if Parent <> nil then
  begin
    p := ABelow.ClientToScreen(Point(0, ABelow.Height + 2));
    p := Parent.ScreenToClient(p);
    Left := p.X;
    Top := p.Y;
    if Left + Width > Parent.ClientWidth - 4 then
      Left := Parent.ClientWidth - Width - 4;
    if Left < 4 then Left := 4;
    if Top + Height > Parent.ClientHeight - 4 then
      Top := Parent.ClientHeight - Height - 4;
    if Top < 4 then Top := 4;
  end;
  Visible := True;
  BringToFront;
  try
    SetFocus;
  except
  end;
  MouseCapture := True;
  Invalidate;
end;

procedure TZMenuPanel.Paint;
var
  P: TEditorPalette;
  shadow, card, r: TRect;
  i, th, tw: Integer;
  cap, sc: string;
  txtColor, shadowColor: TColor;
begin
  P := MakeEditorPalette(FDarkTheme);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := P.Bg;
  Canvas.FillRect(ClientRect);
  if P.Dark then shadowColor := RGB(2, 6, 15)
  else shadowColor := RGB(214, 221, 232);
  shadow := Rect(4, 5, Width - 1, Height - 1);
  DrawRoundedBox(Canvas, shadow, 10, shadowColor, shadowColor);
  card := Rect(1, 1, Width - 4, Height - 4);
  DrawRoundedBox(Canvas, card, 10, P.Surface, P.Border);
  Canvas.Font.Assign(Font);
  Canvas.Font.Style := [];
  for i := 0 to High(FItems) do
  begin
    r := FItemRects[i];
    if FItems[i].Caption = '-' then
    begin
      Canvas.Pen.Style := psSolid;
      Canvas.Pen.Width := 1;
      Canvas.Pen.Color := P.BorderSoft;
      Canvas.MoveTo(r.Left + 8, r.Top + 5);
      Canvas.LineTo(r.Right - 8, r.Top + 5);
      Continue;
    end;
    if (i = FHotIndex) and IsSelectable(i) then
      DrawRoundedBox(Canvas, Rect(r.Left + 1, r.Top + 1, r.Right - 1, r.Bottom - 1),
        7, P.AccentSoft, P.AccentSoft);
    cap := StripHotkey(FItems[i].Caption);
    sc := '';
    if FItems[i].ShortCut <> 0 then
    begin
      sc := ShortCutToText(FItems[i].ShortCut);
      if (sc = '') or SameText(sc, 'Unknown') then sc := '';
    end;
    if FItems[i].Enabled then txtColor := P.Text else txtColor := P.TextMuted;
    th := Canvas.TextHeight('国');
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Color := txtColor;
    Canvas.TextOut(r.Left + 12, r.Top + (r.Height - th) div 2, cap);
    if sc <> '' then
    begin
      Canvas.Font.Color := P.TextMuted;
      tw := Canvas.TextWidth(sc);
      Canvas.TextOut(r.Right - 12 - tw, r.Top + (r.Height - th) div 2, sc);
    end;
  end;
end;

procedure TZMenuPanel.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  idx: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if not Visible then Exit;
  idx := GetItemAt(X, Y);
  if (idx >= 0) and not IsSelectable(idx) then idx := -1;
  if idx <> FHotIndex then
  begin
    FHotIndex := idx;
    Invalidate;
  end;
end;

procedure TZMenuPanel.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  idx: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Visible then Exit;
  if Button <> mbLeft then
  begin
    CloseMenu;
    Exit;
  end;
  idx := GetItemAt(X, Y);
  if (idx >= 0) and IsSelectable(idx) then
  begin
    FHotIndex := idx;
    Invalidate;
  end
  else if (idx < 0) then
    CloseMenu;
end;

procedure TZMenuPanel.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  idx: Integer;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if not Visible then Exit;
  if Button <> mbLeft then Exit;
  idx := GetItemAt(X, Y);
  if (idx >= 0) and IsSelectable(idx) then
    ExecuteItem(idx)
  else if (X < 0) or (Y < 0) or (X >= Width) or (Y >= Height) then
    CloseMenu;
end;

procedure TZMenuPanel.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if not Visible then Exit;
  case Key of
    VK_ESCAPE:
      begin
        CloseMenu;
        if (Parent is TWinControl) and TWinControl(Parent).CanFocus then
          TWinControl(Parent).SetFocus;
        Key := 0;
      end;
    VK_DOWN:
      begin
        MoveHot(1);
        Key := 0;
      end;
    VK_UP:
      begin
        MoveHot(-1);
        Key := 0;
      end;
    VK_RETURN:
      begin
        if FHotIndex >= 0 then ExecuteItem(FHotIndex);
        Key := 0;
      end;
  end;
end;

initialization
  RegisterClass(TZButton);
  RegisterClass(TZCheckBox);
  RegisterClass(TZBadge);
  RegisterClass(TZStatusBar);
  RegisterClass(TZColumnHeader);
  RegisterClass(TZTextView);
  RegisterClass(TZScrollOverlay);
  RegisterClass(TZMenuPanel);
end.