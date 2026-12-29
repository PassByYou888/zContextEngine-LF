unit zcontext_runner.main;

{ Mobile-style desktop front-end for the generic context engine runner.

  The static page scaffold (launcher, game chrome, system menu, save/load slot
  page) is declared in zcontext_runner.main.lfm.  Only the variable-length
  list rows (feed entries, state numbers, action buttons) are created at
  runtime inside the declared scroll boxes. }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

interface

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Classes, SysUtils, StrUtils, Math, Types, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, LCLIntf, LCLType, LMessages, fpjson, jsonparser,
  Z.ContextEngine.V2, Z.ContextRunner.Combat, Z.ContextRunner.Session, Z.ContextRunner.Embedded,
  Z.Ui.Sound, zcontext_runner.mediaviewer;

type
  TUiTheme = record
    Bg: TColor;
    Panel: TColor;
    TopBar: TColor;
    Card: TColor;
    Card2: TColor;
    FeedBg: TColor;
    StateBg: TColor;
    TaskBg: TColor;
    SystemBg: TColor;
    HighlightBg: TColor;
    Border: TColor;
    Text: TColor;
    Muted: TColor;
    Accent: TColor;
    AccentStrong: TColor;
    Link: TColor;
    Danger: TColor;
    ButtonBg: TColor;
    ButtonHover: TColor;
    ButtonBorder: TColor;
    ButtonFg: TColor;
    PrimaryBg: TColor;
    PrimaryText: TColor;
    HeroBg: TColor;
    HeroText: TColor;
    HeroMuted: TColor;
  end;

  TCanvasActionProc = procedure(const ATarget, AEvent, APayload: string) of object;

  TCardPanel = class(TPanel)
  private
    FCornerRadius: Integer;
    FStrokeColor: TColor;
    procedure SetCornerRadius(AValue: Integer);
    procedure SetStrokeColor(AValue: TColor);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure ApplyTheme(const ATheme: TUiTheme);
  published
    property CornerRadius: Integer read FCornerRadius write SetCornerRadius default 14;
    property StrokeColor: TColor read FStrokeColor write SetStrokeColor default clNone;
  end;

  TFlatButton = class(TCustomControl)
  private
    FTheme: TUiTheme;
    FCaption: string;
    FDetail: string;
    FPrimary: Boolean;
    FQuiet: Boolean;
    FDanger: Boolean;
    FHover: Boolean;
    FPressed: Boolean;
    FCanvasData: TJSONData;
    FCanvasActive: Boolean;
    FCanvasTarget: string;
    FCanvasResourceDir: string;
    FCanvasHits: TStringList;
    FCanvasDragX: Integer;
    FCanvasDragEnabled: Boolean;
    FCanvasDragMin: Integer;
    FCanvasDragMax: Integer;
    FCanvasDragThreshold: Integer;
    FCanvasDragEvent: string;
    FCanvasDragPayload: string;
    FOnCanvasAction: TCanvasActionProc;
    FDragScrollBox: TScrollBox;
    FDragStartY: Integer;
    FDragStartX: Integer;
    FDragScreenY: Integer;
    FDragScreenX: Integer;
    FDragStartPos: Integer;
    FDragMoved: Boolean;
    FSuppressClick: Boolean;
    procedure SetCaption(const AValue: string);
    procedure SetDetail(const AValue: string);
    procedure SetPrimary(AValue: Boolean);
    procedure SetQuiet(AValue: Boolean);
    procedure SetDanger(AValue: Boolean);
    procedure PaintCanvasButton;
    function HitCanvasButton(const ARec: string; X, Y: Integer): Boolean;
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure WMLButtonUp(var Message: TLMLButtonUp); message LM_LBUTTONUP;
  public
    CaptionAreaHeight: Integer;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ApplyTheme(const ATheme: TUiTheme);
    procedure SetCanvasSpec(const AJson, ATarget, AResourceDir: string; AOnAction: TCanvasActionProc);
    procedure ClearCanvasSpec;
    function HasCanvas: Boolean;
    function DesiredCanvasHeight(ADefault: Integer): Integer;
  published
    property Caption: string read FCaption write SetCaption;
    property Detail: string read FDetail write SetDetail;
    property Primary: Boolean read FPrimary write SetPrimary default False;
    property Quiet: Boolean read FQuiet write SetQuiet default False;
    property Danger: Boolean read FDanger write SetDanger default False;
    property DragScrollBox: TScrollBox read FDragScrollBox write FDragScrollBox;
    property Anchors;
    property AutoSize;
    property ParentBackground;
    property Color;
    property TabOrder;
    property TabStop;
    property Visible;
    property Enabled;
    property OnClick;
    property Tag;
    property Font;
    property ParentFont;
  end;

  TNumberTile = class(TPanel)
  private
    FTheme: TUiTheme;
    FMode, FName, FValue, FOnText, FOffText, FDesc: string;
    FRatio: Double;
    FIsOn, FClickable: Boolean;
    FPic: TPicture;
    FImageFile: string;
  protected
    procedure Paint; override;
  public
    ImageRoot: string;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Configure(const ATheme: TUiTheme; const AMode, AName, AValue: string;
      ARatio: Double; AIsOn: Boolean; const AOnText, AOffText, AImageOn, AImageOff, ADesc: string;
      AClickable: Boolean);
  end;

  TMainForm = class(TForm)
    BgPanel: TPanel;
    PageLauncher: TPanel;
    HeroPanel: TCardPanel;
    HeroAccent: TPanel;
    LblLauncherBadge: TLabel;
    LblLauncherTitle: TLabel;
    LblHeroSub: TLabel;
    LblHeroFeat1: TLabel;
    LblHeroFeat2: TLabel;
    LblHeroFeat3: TLabel;
    LblHeroFeat4: TLabel;
    LblLauncherHeroFoot: TLabel;
    LauncherBody: TPanel;
    LblLauncherList: TLabel;
    LblLauncherBodySub: TLabel;
    BtnLauncherTheme: TFlatButton;
    ListLauncher: TListBox;
    LblLauncherHint: TLabel;
    BtnLauncherPlay: TFlatButton;
    BtnLauncherOpenProject: TFlatButton;
    BtnLauncherOpenPackage: TFlatButton;
    PageGame: TPanel;
    GameHeader: TPanel;
    LblHeaderBrand: TLabel;
    LblHeaderGame: TLabel;
    TaskPill: TCardPanel;
    LblCurrentTask: TLabel;
    BtnHistory: TFlatButton;
    BtnSound: TFlatButton;
    BtnTheme: TFlatButton;
    BtnMenu: TFlatButton;
    GameBody: TPanel;
    LeftDock: TPanel;
    StatePanel: TCardPanel;
    LblStateTitle: TLabel;
    LblStateSub: TLabel;
    ScrollState: TScrollBox;
    StateBar: TScrollBar;
    RightDock: TPanel;
    ChoicePanel: TCardPanel;
    LblChoiceTitle: TLabel;
    LblChoiceSub: TLabel;
    ScrollChoice: TScrollBox;
    FeedPanel: TPanel;
    ScrollFeed: TScrollBox;
    BtnTaskSide: TFlatButton;
    SubMenuOverlay: TPanel;
    SubMenuCard: TCardPanel;
    SubMenuHeader: TCardPanel;
    LblSubMenuTitle: TLabel;
    BtnSubMenuClose: TFlatButton;
    LblSubMenuSubtitle: TLabel;
    ScrollSubMenu: TScrollBox;
    BattleOverlay: TPanel;
    BattleCard: TCardPanel;
    BattleHeader: TCardPanel;
    LblBattleTitle: TLabel;
    BtnBattleClose: TFlatButton;
    ScrollBattle: TScrollBox;
    PageMenu: TPanel;
    MenuHeader: TPanel;
    LblMenuTitle: TLabel;
    BtnMenuTheme: TFlatButton;
  BtnMenuLayout: TFlatButton;
    MenuBody: TPanel;
    MenuInfoCard: TCardPanel;
    LblGameTitle: TLabel;
    LblGameMeta: TLabel;
    LblGameStatus: TLabel;
    MenuActionCard: TCardPanel;
    BtnMenuRestart: TFlatButton;
    BtnMenuSave: TFlatButton;
    BtnMenuLoad: TFlatButton;
    BtnMenuTasks: TFlatButton;
    BtnMenuClear: TFlatButton;
    BtnMenuHistoryExport: TFlatButton;
    BtnMenuHistoryClear: TFlatButton;
    BtnMenuQuit: TFlatButton;
    MenuFooter: TPanel;
    BtnMenuBack: TFlatButton;
    PageSlots: TPanel;
    SlotsHeader: TPanel;
    LblSlotsTitle: TLabel;
    SlotsBody: TPanel;
    LblSlotsHint: TLabel;
    SlotsCard: TCardPanel;
    SlotBtn1: TFlatButton;
    SlotBtn2: TFlatButton;
    SlotBtn3: TFlatButton;
    SlotBtn4: TFlatButton;
    SlotsFooter: TPanel;
    BtnSlotsBack: TFlatButton;
    DlgOpenProject: TSelectDirectoryDialog;
    DlgOpenPackage: TOpenDialog;
    DlgSaveHistory: TSaveDialog;
    TimerPulse: TTimer;
    TimerSmoke: TTimer;
    ToastPanel: TPanel;
    ToastLabel: TLabel;
    ToastTimer: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure LayoutGamePage;
  procedure ApplyStyleWindowSize;
  procedure ApplyInterfaceStyle;
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure BtnLauncherPlayClick(Sender: TObject);
    procedure ListLauncherDblClick(Sender: TObject);
    procedure ListLauncherDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure BtnOpenProjectClick(Sender: TObject);
    procedure BtnOpenPackageClick(Sender: TObject);
    procedure BtnMenuClick(Sender: TObject);
    procedure BtnThemeClick(Sender: TObject);
  procedure BtnMenuLayoutClick(Sender: TObject);
    procedure StateBarChange(Sender: TObject);
    procedure BtnSoundClick(Sender: TObject);
    procedure BtnHistoryClick(Sender: TObject);
    procedure UpdateClickHistoryUi;
    procedure LblCurrentTaskClick(Sender: TObject);
    procedure BtnMenuBackClick(Sender: TObject);
    procedure BtnMenuRestartClick(Sender: TObject);
    procedure BtnMenuSaveClick(Sender: TObject);
    procedure BtnMenuLoadClick(Sender: TObject);
    procedure BtnMenuTasksClick(Sender: TObject);
    procedure BtnTaskSideClick(Sender: TObject);
    procedure BtnMenuClearClick(Sender: TObject);
    procedure BtnMenuHistoryExportClick(Sender: TObject);
    procedure BtnMenuHistoryClearClick(Sender: TObject);
    procedure BtnMenuQuitClick(Sender: TObject);
    procedure BtnSlotsBackClick(Sender: TObject);
    procedure SlotBtnClick(Sender: TObject);
    procedure ChoiceBtnClick(Sender: TObject);
    procedure StateNumberClick(Sender: TObject);
    procedure FeedClickLabelClick(Sender: TObject);
    procedure VideoCardClick(Sender: TObject);
    procedure MediaCardClick(Sender: TObject);
    procedure QueueRefresh;
    procedure BtnSubMenuCloseClick(Sender: TObject);
    procedure SubMenuItemClick(Sender: TObject);
    procedure SubMenuQuestionVideoClick(Sender: TObject);
    procedure BtnBattleCloseClick(Sender: TObject);
    procedure BattleActionBtnClick(Sender: TObject);
    procedure TimerPulseTimer(Sender: TObject);
    procedure TimerSmokeTimer(Sender: TObject);
    procedure ToastTimerTimer(Sender: TObject);
    procedure ToastPanelClick(Sender: TObject);
  private
    FSession: TContextRunnerSession;
    FMeasureBmp: TBitmap;
    FTheme: TUiTheme;
    FRecentPaths: TStringList;
    FLauncherPaths: TStringList;
    FLauncherTitles: TStringList;
    FLauncherKinds: TStringList;
    FLastChoiceSig: string;
    FLastStateSig: string;
    FLastStateStructSig: string;
    FImageCache: TStringList;
    FRefreshPending: Boolean;
    FLastHeaderSig: string;
    FLastFeedVersion: Integer;
    FLastFeedWidth: Integer;
    FLastTasksFeedSig: string;
    FTasksView: Boolean;
  FTabletStyle: Boolean;
    FStateHost: TPanel;
    FStateScrollPos: Integer;
    FSlotModeSave: Boolean;
    FInMenu: Boolean;
    FInSlots: Boolean;
    FShownOnce: Boolean;
    FSyncingTheme: Boolean;
    FLastMenuSig: string;
    FLastBattleSig: string;
    FLastAudioSeq: Integer;
    FLastFullscreenNoticeSeq: Integer;
    FDarkTheme: Boolean;
    FAppearance: TV2Appearance;
    FRuntimeSkin: string;
    FBgPic: TPicture;
    FSoundEnabled: Boolean;
    FCurrentBgm: string;
    FDesiredBgm: string;
    FAudio: TUiSoundEngine;
    FSmokeMode: Boolean;
    FSmokePath: string;
    FSmokeSaveFile: string;
    FSmokeResultFile: string;
    FSmokeSteps: Integer;
    FSmokeFailed: Boolean;
    FSmokeOutput: TStringList;
    function MakeFont(ASizePt: Integer; ABold, AItalic, AUnderline: Boolean; AColor: TColor): TFont;
    function LineHeightFor(AFont: TFont): Integer;
    function WrapText(const AText: string; AFont: TFont; AMaxWidth: Integer; out ALineCount: Integer): string;
    function MakeWrappedLabel(AParent: TWinControl; ALeft, ATop, AWidth: Integer;
      const AText: string; AFont: TFont; AColor: TColor;
      AAlign: TAlignment = taLeftJustify): TLabel;
    procedure ClearChildren(AControl: TWinControl);
    procedure InvalidateUiSignatures;
    procedure ApplyTheme;
    procedure HandleCanvasAction(const ATarget, AEvent, APayload: string);
    procedure PaintSkinPanel(Sender: TObject);
    procedure LoadSkinBackground;
    procedure CycleSkin;
    procedure SyncThemeChecks(ADark: Boolean);
    procedure ApplyCardTheme(ACard: TCardPanel; AColor: TColor; AStroke: TColor);
    procedure CenterOverlay(ACard: TCardPanel; AOverlay: TPanel; AWidth, AHeight: Integer);
    procedure BottomSheetOverlay(ACard: TCardPanel; AOverlay: TPanel; AWidth, AHeight: Integer);
    procedure RelayoutOverlayContents(ACard: TCardPanel);
    procedure LayoutOverlay(ACard: TCardPanel; AOverlay: TPanel; AFull: Boolean; AWidth, AHeight: Integer);
    procedure ShowToastMsg(const AText: string);
    procedure PlayUiClick;
    procedure BuildLauncherList;
    procedure AddRecent(const APath: string);
    procedure LoadRecent;
    procedure SaveRecent;
    function RepoRoot: string;
    function RecentFileName: string;
    function ReadProjectTitle(const ADir: string): string;
    procedure ShowLauncherPage;
    procedure ShowGamePage;
    procedure OpenMenuPage;
    procedure OpenSlots(ASave: Boolean);
    procedure RefreshMenuInfo;
    procedure RefreshSlots;
    procedure RefreshUI(AForceFeed: Boolean = False);
    function BuildTaskListRow(ATaskIndex, ATop, AWidth: Integer): Integer;
    procedure RefreshHeader;
    procedure RefreshState;
    procedure RefreshChoices;
    procedure RefreshFeed(AForce: Boolean = False);
    procedure RefreshSubMenu;
    procedure RefreshBattle;
    procedure ProcessAudioCues;
    procedure AsyncRefresh(Data: PtrInt);
    function ResourceFullPath(const ARel: string): string;
    function LoadCachedBitmap(const APath: string): Graphics.TBitmap;
    function BuildFeedRow(AIndex, ATop, AWidth: Integer): Integer;
    procedure LoadPathAndStart(const APath: string);
    function SlotButton(N: Integer): TFlatButton;
    procedure RunSmoke;
    procedure SmokeLog(const S: string);
  public
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

const
  UiFontName = 'Microsoft YaHei UI';

type
  TSetPreferredAppModeFn = function(AMode: Integer): Integer; stdcall;

function GetModuleHandleW(lpModuleName: PWideChar): Pointer; stdcall; external 'kernel32.dll' name 'GetModuleHandleW';
function LoadLibraryW(lpLibFileName: PWideChar): Pointer; stdcall; external 'kernel32.dll' name 'LoadLibraryW';
function GetProcAddress(hModule: Pointer; lpProcName: PAnsiChar): Pointer; stdcall; external 'kernel32.dll' name 'GetProcAddress';
function SetWindowTheme(hwnd: Pointer; pszSubAppName: PWideChar; pszSubIdList: PWideChar): LongInt; stdcall; external 'uxtheme.dll' name 'SetWindowTheme';

procedure ApplyNativeAppTheme(AWindow: PtrUInt; ADark: Boolean);
var
  ux: Pointer;
  pMode: TSetPreferredAppModeFn;
  themeName: WideString;
begin
  { Windows 10 1809+ 提供未公开的 uxtheme 导出（序号 135），用于让原生滚动条跟随深色模式。
    旧版 Windows 取不到导出时静默跳过，不影响界面功能。}
  ux := GetModuleHandleW('uxtheme.dll');
  if ux = nil then ux := LoadLibraryW('uxtheme.dll');
  if ux <> nil then
  begin
    pMode := TSetPreferredAppModeFn(GetProcAddress(ux, PAnsiChar(135)));
    if Assigned(pMode) then
      try
        if ADark then pMode(2) else pMode(3);
      except
      end;
  end;
  if AWindow <> 0 then
  begin
    if ADark then themeName := 'DarkMode_Explorer' else themeName := '';
    SetWindowTheme(Pointer(AWindow), PWideChar(themeName), nil);
  end;
end;

function DarkUiTheme: TUiTheme;
begin
  Result.Bg := RGBToColor(8, 7, 6);
  Result.Panel := RGBToColor(23, 19, 15);
  Result.TopBar := RGBToColor(24, 19, 15);
  Result.Card := RGBToColor(30, 26, 21);
  Result.Card2 := RGBToColor(36, 31, 24);
  Result.FeedBg := RGBToColor(16, 14, 12);
  Result.StateBg := RGBToColor(25, 21, 17);
  Result.TaskBg := RGBToColor(42, 33, 20);
  Result.SystemBg := RGBToColor(38, 29, 18);
  Result.HighlightBg := RGBToColor(27, 39, 31);
  Result.Border := RGBToColor(59, 48, 38);
  Result.Text := RGBToColor(243, 232, 214);
  Result.Muted := RGBToColor(185, 167, 144);
  Result.Accent := RGBToColor(245, 158, 11);
  Result.AccentStrong := RGBToColor(255, 176, 32);
  Result.Link := RGBToColor(255, 198, 97);
  Result.Danger := RGBToColor(255, 122, 107);
  Result.ButtonBg := RGBToColor(42, 31, 18);
  Result.ButtonHover := RGBToColor(58, 42, 22);
  Result.ButtonBorder := RGBToColor(124, 89, 40);
  Result.ButtonFg := RGBToColor(255, 228, 176);
  Result.PrimaryBg := RGBToColor(245, 158, 11);
  Result.PrimaryText := RGBToColor(26, 19, 11);
  Result.HeroBg := RGBToColor(21, 17, 13);
  Result.HeroText := RGBToColor(255, 243, 221);
  Result.HeroMuted := RGBToColor(201, 182, 156);
end;

function LightUiTheme: TUiTheme;
begin
  Result.Bg := RGBToColor(233, 224, 210);
  Result.Panel := RGBToColor(255, 249, 239);
  Result.TopBar := RGBToColor(255, 249, 239);
  Result.Card := RGBToColor(255, 250, 240);
  Result.Card2 := RGBToColor(241, 231, 213);
  Result.FeedBg := RGBToColor(247, 240, 228);
  Result.StateBg := RGBToColor(243, 234, 219);
  Result.TaskBg := RGBToColor(253, 241, 220);
  Result.SystemBg := RGBToColor(251, 233, 207);
  Result.HighlightBg := RGBToColor(230, 242, 233);
  Result.Border := RGBToColor(215, 199, 176);
  Result.Text := RGBToColor(46, 37, 27);
  Result.Muted := RGBToColor(116, 97, 78);
  Result.Accent := RGBToColor(180, 83, 9);
  Result.AccentStrong := RGBToColor(194, 65, 12);
  Result.Link := RGBToColor(154, 52, 18);
  Result.Danger := RGBToColor(185, 28, 28);
  Result.ButtonBg := RGBToColor(255, 247, 232);
  Result.ButtonHover := RGBToColor(247, 236, 217);
  Result.ButtonBorder := RGBToColor(205, 161, 105);
  Result.ButtonFg := RGBToColor(90, 52, 16);
  Result.PrimaryBg := RGBToColor(217, 119, 6);
  Result.PrimaryText := RGBToColor(255, 250, 240);
  Result.HeroBg := RGBToColor(45, 34, 23);
  Result.HeroText := RGBToColor(255, 247, 234);
  Result.HeroMuted := RGBToColor(215, 195, 168);
end;

constructor TCardPanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  ParentBackground := False;
  FCornerRadius := 14;
  FStrokeColor := clNone;
  DoubleBuffered := True;
end;

procedure TCardPanel.SetCornerRadius(AValue: Integer);
begin
  if FCornerRadius = AValue then Exit;
  FCornerRadius := AValue;
  Invalidate;
end;

procedure TCardPanel.SetStrokeColor(AValue: TColor);
begin
  if FStrokeColor = AValue then Exit;
  FStrokeColor := AValue;
  Invalidate;
end;

procedure TCardPanel.ApplyTheme(const ATheme: TUiTheme);
begin
  FStrokeColor := ATheme.Border;
  Invalidate;
end;

procedure TCardPanel.Paint;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  if FStrokeColor = clNone then
    Canvas.Pen.Style := psClear
  else
  begin
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := FStrokeColor;
  end;
  if FCornerRadius > 0 then
    Canvas.RoundRect(0, 0, ClientWidth, ClientHeight, FCornerRadius * 2, FCornerRadius * 2)
  else
    Canvas.FillRect(ClientRect);
end;

function JInt(O: TJSONObject; const Key: string; Def: Integer): Integer;
var d: TJSONData;
begin
  Result := Def;
  if O = nil then Exit;
  d := O.Find(Key);
  if (d <> nil) and (d.JSONType = jtNumber) then
    Result := d.AsInt64;
end;

function JStr(O: TJSONObject; const Key: string; const Def: string = ''): string;
var d: TJSONData;
begin
  Result := Def;
  if O = nil then Exit;
  d := O.Find(Key);
  if (d <> nil) and (d.JSONType = jtString) then
    Result := UTF8Encode(d.AsString);
end;

function JBool(O: TJSONObject; const Key: string; Def: Boolean = False): Boolean;
var d: TJSONData;
begin
  Result := Def;
  if O = nil then Exit;
  d := O.Find(Key);
  if (d <> nil) and (d.JSONType = jtBoolean) then
    Result := d.AsBoolean;
end;

function JObj(O: TJSONObject; const Key: string): TJSONObject;
var d: TJSONData;
begin
  Result := nil;
  if O = nil then Exit;
  d := O.Find(Key);
  if (d <> nil) and (d.JSONType = jtObject) then
    Result := TJSONObject(d);
end;

function ParseHexColor(const S: string; Def: TColor): TColor;
var t: string;
  v: Integer;
begin
  Result := Def;
  t := Trim(S);
  if Copy(t, 1, 1) = '#' then Delete(t, 1, 1);
  if Length(t) = 3 then
    t := t[1] + t[1] + t[2] + t[2] + t[3] + t[3];
  if Length(t) <> 6 then Exit;
  try
    v := StrToInt('$' + t);
    Result := RGBToColor((v shr 16) and $FF, (v shr 8) and $FF, v and $FF);
  except
  end;
end;

function CanvasSpecHasContent(D: TJSONData): Boolean;
var o: TJSONObject;
  arr: TJSONArray;
  st, dr: TJSONObject;
begin
  Result := False;
  if (D = nil) or (D.JSONType <> jtObject) then Exit;
  o := TJSONObject(D);
  if (o.Find('nodes') <> nil) and (o.Find('nodes').JSONType = jtArray) and
     (TJSONArray(o.Find('nodes')).Count > 0) then Exit(True);
  if (o.Find('lines') <> nil) and (o.Find('lines').JSONType = jtArray) and
     (TJSONArray(o.Find('lines')).Count > 0) then Exit(True);
  st := JObj(o, 'style');
  if (st <> nil) and (st.Count > 0) then Exit(True);
  dr := JObj(o, 'drag');
  if (dr <> nil) and JBool(dr, 'enabled', False) then Exit(True);
end;

procedure TFlatButton.SetCanvasSpec(const AJson, ATarget, AResourceDir: string;
  AOnAction: TCanvasActionProc);
var d: TJSONData;
  o, st, dr: TJSONObject;
begin
  ClearCanvasSpec;
  if Trim(AJson) = '' then Exit;
  d := nil;
  try
    d := GetJSON(AJson);
  except
    d := nil;
  end;
  if not CanvasSpecHasContent(d) then
  begin
    if d <> nil then d.Free;
    Exit;
  end;
  FCanvasData := d;
  FCanvasActive := True;
  FCanvasTarget := ATarget;
  FCanvasResourceDir := AResourceDir;
  FOnCanvasAction := AOnAction;
  FCanvasDragX := 0;
  o := TJSONObject(d);
  st := JObj(o, 'style');
  if st <> nil then
  begin
    if JStr(st, 'bg') <> '' then { style colors resolved at paint time }
      ;
  end;
  dr := JObj(o, 'drag');
  FCanvasDragEnabled := (dr <> nil) and JBool(dr, 'enabled', False);
  if FCanvasDragEnabled then
  begin
    FCanvasDragMin := JInt(dr, 'min', -100);
    FCanvasDragMax := JInt(dr, 'max', 100);
    if (FCanvasDragMin = 0) and (FCanvasDragMax = 0) then FCanvasDragMax := 100;
    FCanvasDragThreshold := Abs(JInt(dr, 'threshold', 80));
    if FCanvasDragThreshold < 10 then FCanvasDragThreshold := 10;
    FCanvasDragEvent := JStr(dr, 'event');
    FCanvasDragPayload := JStr(dr, 'payload');
  end;
  Invalidate;
end;

procedure TFlatButton.ClearCanvasSpec;
begin
  if FCanvasData <> nil then
  begin
    FCanvasData.Free;
    FCanvasData := nil;
  end;
  FCanvasActive := False;
  FCanvasDragEnabled := False;
  FCanvasDragX := 0;
  FDragMoved := False;
  FSuppressClick := False;
  if FCanvasHits <> nil then FCanvasHits.Clear;
end;

function TFlatButton.HasCanvas: Boolean;
begin
  Result := FCanvasActive and (FCanvasData <> nil);
end;

function TFlatButton.DesiredCanvasHeight(ADefault: Integer): Integer;
var o, n, st, dr: TJSONObject;
  nodes: TJSONArray;
  i, maxY, y, h, cnt: Integer;
  d: TJSONData;
begin
  Result := ADefault;
  if not HasCanvas then Exit;
  o := TJSONObject(FCanvasData);
  st := JObj(o, 'style');
  if st <> nil then
  begin
    d := st.Find('height');
    if (d <> nil) and (d.JSONType = jtNumber) then
      Result := Max(44, d.AsInt64);
  end;
  maxY := 0;
  nodes := nil;
  d := o.Find('nodes');
  if (d <> nil) and (d.JSONType = jtArray) then nodes := TJSONArray(d);
  if nodes <> nil then
    for i := 0 to nodes.Count - 1 do
    begin
      if nodes.Items[i].JSONType <> jtObject then Continue;
      n := TJSONObject(nodes.Items[i]);
      y := JInt(n, 'y', 0);
      h := JInt(n, 'h', 24);
      if y + h > maxY then maxY := y + h;
    end;
  d := o.Find('lines');
  if (d <> nil) and (d.JSONType = jtArray) and (TJSONArray(d).Count > 0) then
  begin
    cnt := TJSONArray(d).Count;
    if cnt * 24 + 12 > maxY then maxY := cnt * 24 + 12;
  end;
  dr := JObj(o, 'drag');
  if (dr <> nil) and JBool(dr, 'enabled', False) then
    Inc(maxY, 22);
  if maxY > 0 then Result := Max(Result, maxY + 12);
  Result := Max(44, Min(Result, 280));
end;

function TFlatButton.HitCanvasButton(const ARec: string; X, Y: Integer): Boolean;
var parts: TStringList;
  evt, pay, snd: string;
begin
  Result := False;
  if (ARec = '') then Exit;
  parts := TStringList.Create;
  try
    parts.StrictDelimiter := True;
    parts.Delimiter := #1;
    parts.DelimitedText := ARec;
    if parts.Count < 7 then Exit;
    if (X < StrToIntDef(parts[0], 0)) or (X > StrToIntDef(parts[2], 0)) or
       (Y < StrToIntDef(parts[1], 0)) or (Y > StrToIntDef(parts[3], 0)) then Exit;
    evt := parts[4];
    pay := parts[5];
    snd := parts[6];
    Result := True;
    if not Assigned(FOnCanvasAction) then Exit;
    if snd <> '' then FOnCanvasAction(FCanvasTarget, '@sound', snd);
    if evt <> '' then FOnCanvasAction(FCanvasTarget, evt, pay)
    else if snd = '' then Result := False;
  finally
    parts.Free;
  end;
end;

procedure TFlatButton.PaintCanvasButton;
var
  o, st, n, dr: TJSONObject;
  d, dn: TJSONData;
  nodes: TJSONArray;
  lines: TJSONArray;
  i, x, y, w, h, fs, radius, tw, ty, lh: Integer;
  bg, fg, bd, col, fill: TColor;
  ts: TTextStyle;
  txt, typ, role, evt, pay, snd, align, src, full: string;
  rr: TRect;
  pic: TPicture;
  ok: Boolean;
  dx, pct: Double;
  ratioBase: Integer;

  procedure AddHit(const AR: TRect; const AEvt, APay, ASnd: string);
  begin
    if FCanvasHits = nil then Exit;
    FCanvasHits.Add(IntToStr(AR.Left) + #1 + IntToStr(AR.Top) + #1 +
      IntToStr(AR.Right) + #1 + IntToStr(AR.Bottom) + #1 +
      StringReplace(AEvt, #1, '', [rfReplaceAll]) + #1 +
      StringReplace(APay, #1, '', [rfReplaceAll]) + #1 +
      StringReplace(ASnd, #1, '', [rfReplaceAll]));
  end;

  procedure DrawTextRect(const AR: TRect; const AText: string; AColor: TColor;
    ASizePx: Integer; ABold: Boolean; AAlign: TAlignment; ACenterV: Boolean = False);
  var r2: TRect;
  begin
    if Trim(AText) = '' then Exit;
    Canvas.Font.Name := UiFontName;
    Canvas.Font.Height := -Max(9, ASizePx);
    if ABold then Canvas.Font.Style := [fsBold] else Canvas.Font.Style := [];
    Canvas.Font.Color := AColor;
    FillChar(ts, SizeOf(ts), 0);
    ts.WordBreak := False;
    ts.SingleLine := True;
    ts.EndEllipsis := True;
    ts.Clipping := True;
    ts.ShowPrefix := False;
    ts.Alignment := AAlign;
    if ACenterV then ts.Layout := tlCenter else ts.Layout := tlTop;
    r2 := AR;
    Canvas.Brush.Style := bsClear;
    Canvas.TextRect(r2, r2.Left, r2.Top, AText, ts);
  end;

begin
  if FCanvasHits = nil then FCanvasHits := TStringList.Create;
  FCanvasHits.Clear;
  o := TJSONObject(FCanvasData);
  st := JObj(o, 'style');

  if not Enabled then bg := FTheme.StateBg
  else if FPressed then bg := ParseHexColor(JStr(st, 'pressedBg'), FTheme.Card2)
  else if FHover then bg := ParseHexColor(JStr(st, 'hoverBg', JStr(st, 'bg')), FTheme.ButtonHover)
  else bg := ParseHexColor(JStr(st, 'bg'), FTheme.ButtonBg);
  fg := ParseHexColor(JStr(st, 'color'), FTheme.ButtonFg);
  bd := ParseHexColor(JStr(st, 'border'), FTheme.ButtonBorder);
  radius := JInt(st, 'radius', 10);
  if radius < 0 then radius := 10;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := bg;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := bd;
  Canvas.RoundRect(0, 0, ClientWidth, ClientHeight, radius * 2, radius * 2);

  { lines fallback }
  d := o.Find('lines');
  lines := nil;
  if (d <> nil) and (d.JSONType = jtArray) then lines := TJSONArray(d);
  nodes := nil;
  d := o.Find('nodes');
  if (d <> nil) and (d.JSONType = jtArray) then nodes := TJSONArray(d);

  if ((nodes = nil) or (nodes.Count = 0)) and (lines <> nil) and (lines.Count > 0) then
  begin
    lh := Max(18, (ClientHeight - 10) div Max(1, lines.Count));
    y := 5;
    for i := 0 to lines.Count - 1 do
    begin
      if lines.Items[i].JSONType = jtString then txt := UTF8Encode(lines.Items[i].AsString)
      else txt := '';
      if i = 0 then
        DrawTextRect(Rect(14, y, ClientWidth - 14, y + lh), txt, fg, 16, True, taLeftJustify, False)
      else if i = 1 then
        DrawTextRect(Rect(14, y, ClientWidth - 14, y + lh), txt, ParseHexColor('#b9a790', FTheme.Muted), 12, False, taLeftJustify, False)
      else
        DrawTextRect(Rect(14, y, ClientWidth - 14, y + lh), txt, FTheme.Muted, 11, False, taLeftJustify, False);
      Inc(y, lh);
    end;
  end;

  if nodes <> nil then
  for i := 0 to nodes.Count - 1 do
  begin
    if nodes.Items[i].JSONType <> jtObject then Continue;
    n := TJSONObject(nodes.Items[i]);
    typ := LowerCase(JStr(n, 'type', 'text'));
    x := JInt(n, 'x', 6);
    y := JInt(n, 'y', 6);
    w := JInt(n, 'w', ClientWidth - x - 6);
    h := JInt(n, 'h', 22);
    { 自适应按钮宽度：保证右侧小按钮不越界，并保持至少 40x36 的可点击区域 }
    if typ = 'button' then
    begin
      w := Max(40, w);
      h := Max(36, h);
      x := Max(4, Min(x, Max(4, ClientWidth - w - 6)));
      y := Max(2, Min(y, Max(2, ClientHeight - h - 4)));
    end
    else if typ = 'text' then
    begin
      x := Max(4, Min(x, Max(4, ClientWidth - 44)));
      if JStr(n, 'w') <> '' then
        w := Min(w, Max(40, ClientWidth - x - 8))
      else
        w := Max(40, ClientWidth - x - 8);
    end
    else
      x := Max(2, Min(x, Max(2, ClientWidth - w - 6)));
    rr := Rect(x, y, x + w, y + h);
    if typ = 'shape' then
    begin
      fill := ParseHexColor(JStr(n, 'fill', JStr(n, 'bg')), FTheme.Border);
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := fill;
      Canvas.Pen.Style := psClear;
      if JStr(n, 'border') <> '' then
      begin
        Canvas.Pen.Style := psSolid;
        Canvas.Pen.Color := ParseHexColor(JStr(n, 'border'), FTheme.Border);
      end;
      radius := JInt(n, 'radius', 2);
      if JStr(n, 'shape') = 'circle' then
        Canvas.Ellipse(rr)
      else if radius > 0 then
        Canvas.RoundRect(rr.Left, rr.Top, rr.Right, rr.Bottom, radius * 2, radius * 2)
      else
        Canvas.FillRect(rr);
    end
    else if typ = 'image' then
    begin
      src := JStr(n, 'src', JStr(n, 'image'));
      if src <> '' then
      begin
        src := StringReplace(src, '/', PathDelim, [rfReplaceAll]);
        full := IncludeTrailingPathDelimiter(FCanvasResourceDir) + 'resources' + PathDelim + src;
        if FileExists(full) then
        begin
          pic := TPicture.Create;
          try
            try
              pic.LoadFromFile(full);
              Canvas.Brush.Style := bsClear;
              Canvas.StretchDraw(rr, pic.Graphic);
            except
            end;
          finally
            pic.Free;
          end;
        end;
      end;
    end
    else if typ = 'badge' then
    begin
      fill := ParseHexColor(JStr(n, 'fill', JStr(n, 'bg')), FTheme.Accent);
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := fill;
      Canvas.Pen.Style := psClear;
      radius := JInt(n, 'radius', 999);
      if radius > h then radius := h div 2;
      Canvas.RoundRect(rr.Left, rr.Top, rr.Right, rr.Bottom, radius * 2, radius * 2);
      DrawTextRect(rr, JStr(n, 'text'), ParseHexColor(JStr(n, 'color'), FTheme.PrimaryText),
        JInt(n, 'fontSize', 11), True, taCenter, True);
    end
    else if typ = 'button' then
    begin
      fill := ParseHexColor(JStr(n, 'fill', JStr(n, 'bg')), FTheme.Card2);
      bd := ParseHexColor(JStr(n, 'border'), FTheme.Border);
      Canvas.Brush.Style := bsSolid;
      Canvas.Brush.Color := fill;
      Canvas.Pen.Style := psSolid;
      Canvas.Pen.Width := 1;
      Canvas.Pen.Color := bd;
      radius := JInt(n, 'radius', 9);
      Canvas.RoundRect(rr.Left, rr.Top, rr.Right, rr.Bottom, radius * 2, radius * 2);
      DrawTextRect(rr, JStr(n, 'text', JStr(n, 'icon', '·')), ParseHexColor(JStr(n, 'color'), FTheme.Text),
        JInt(n, 'fontSize', 13), True, taCenter, True);
      evt := JStr(n, 'event');
      pay := JStr(n, 'payload', JStr(n, 'text'));
      snd := JStr(n, 'sound');
      AddHit(rr, evt, pay, snd);
    end
    else
    begin
      role := LowerCase(JStr(n, 'role'));
      if role = 'title' then fs := JInt(n, 'fontSize', 16)
      else if role = 'subtitle' then fs := JInt(n, 'fontSize', 12)
      else if role = 'caption' then fs := JInt(n, 'fontSize', 11)
      else fs := JInt(n, 'fontSize', 14);
      col := ParseHexColor(JStr(n, 'color'),
        IfThen((role = 'subtitle') or (role = 'caption'), FTheme.Muted, fg));
      align := LowerCase(JStr(n, 'align', 'left'));
      if JStr(n, 'w') = '' then rr.Right := ClientWidth - 14;
      ok := JBool(n, 'bold', role = 'title') or (role = 'title');
      Canvas.Font.Name := UiFontName;
      Canvas.Font.Height := -Max(9, fs);
      if ok then Canvas.Font.Style := [fsBold] else Canvas.Font.Style := [];
      while (fs > 10) and (Canvas.TextWidth(JStr(n, 'text')) > Max(20, rr.Right - rr.Left - 2)) do
      begin
        Dec(fs);
        Canvas.Font.Height := -Max(9, fs);
      end;
      if align = 'center' then
        DrawTextRect(rr, JStr(n, 'text'), col, fs, ok, taCenter, False)
      else if align = 'right' then
        DrawTextRect(rr, JStr(n, 'text'), col, fs, ok, taRightJustify, False)
      else
        DrawTextRect(rr, JStr(n, 'text'), col, fs, ok, taLeftJustify, False);
    end;
  end;

  { drag track }
  if FCanvasDragEnabled then
  begin
    ratioBase := Max(1, FCanvasDragMax - FCanvasDragMin);
    pct := (FCanvasDragX - FCanvasDragMin) / ratioBase;
    pct := Max(0.0, Min(1.0, pct));
    Canvas.Pen.Style := psClear;
    Canvas.Brush.Color := FTheme.Border;
    Canvas.RoundRect(14, ClientHeight - 10, ClientWidth - 14, ClientHeight - 6, 4, 4);
    dx := 14 + pct * (ClientWidth - 28);
    Canvas.Brush.Color := FTheme.Accent;
    Canvas.RoundRect(14, ClientHeight - 10, Round(dx), ClientHeight - 6, 4, 4);
    Canvas.Brush.Color := FTheme.Card;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Color := FTheme.Accent;
    Canvas.Ellipse(Round(dx) - 7, ClientHeight - 15, Round(dx) + 7, ClientHeight - 1);
    dr := JObj(o, 'drag');
    if (dr <> nil) and (JStr(dr, 'label') <> '') then
      DrawTextRect(Rect(10, ClientHeight - 34, ClientWidth - 10, ClientHeight - 14),
        JStr(dr, 'label'), FTheme.Muted, 11, True, taCenter, False);
  end;
end;

constructor TFlatButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTheme := DarkUiTheme;
  ControlStyle := ControlStyle + [csOpaque];
  DoubleBuffered := True;
  Font.Name := UiFontName;
  Font.Height := -16;
  Cursor := crHandPoint;
  TabStop := True;
  FPrimary := False;
  FQuiet := False;
  FDanger := False;
  FHover := False;
  FPressed := False;
  FCaption := '';
  FDetail := '';
  CaptionAreaHeight := 0;
  FCanvasData := nil;
  FCanvasActive := False;
  FCanvasDragEnabled := False;
  FCanvasDragX := 0;
  FCanvasHits := TStringList.Create;
  FSuppressClick := False;
  FDragMoved := False;
  FDragScrollBox := nil;
end;

destructor TFlatButton.Destroy;
begin
  FreeAndNil(FCanvasData);
  FreeAndNil(FCanvasHits);
  inherited Destroy;
end;

procedure TFlatButton.SetCaption(const AValue: string);
begin
  if FCaption = AValue then Exit;
  FCaption := AValue;
  Invalidate;
end;

procedure TFlatButton.SetDetail(const AValue: string);
begin
  if FDetail = AValue then Exit;
  FDetail := AValue;
  Invalidate;
end;

procedure TFlatButton.SetPrimary(AValue: Boolean);
begin
  if FPrimary = AValue then Exit;
  FPrimary := AValue;
  Invalidate;
end;

procedure TFlatButton.SetQuiet(AValue: Boolean);
begin
  if FQuiet = AValue then Exit;
  FQuiet := AValue;
  Invalidate;
end;

procedure TFlatButton.SetDanger(AValue: Boolean);
begin
  if FDanger = AValue then Exit;
  FDanger := AValue;
  Invalidate;
end;

procedure TFlatButton.ApplyTheme(const ATheme: TUiTheme);
begin
  FTheme := ATheme;
  Invalidate;
end;

procedure TFlatButton.MouseEnter;
begin
  FHover := True;
  Invalidate;
  inherited MouseEnter;
end;

procedure TFlatButton.MouseLeave;
begin
  FHover := False;
  FPressed := False;
  Invalidate;
  inherited MouseLeave;
end;

procedure TFlatButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbLeft then
  begin
    FPressed := True;
    FDragMoved := False;
    FSuppressClick := False;
    FDragStartY := Y;
    FDragStartX := X;
    FDragScreenY := Mouse.CursorPos.Y;
    FDragScreenX := Mouse.CursorPos.X;
    if FDragScrollBox <> nil then
    begin
      FDragStartPos := FDragScrollBox.VertScrollBar.Position;
      try MouseCapture := True; except end;
    end;
    Invalidate;
  end;
end;

procedure TFlatButton.MouseMove(Shift: TShiftState; X, Y: Integer);
var dx, dy: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  if (not FPressed) or (not (ssLeft in Shift)) then Exit;
  dx := Mouse.CursorPos.X - FDragScreenX;
  dy := Mouse.CursorPos.Y - FDragScreenY;
  { 横向拖动（Canvas 滑条）优先于列表纵向滚动；纵向手势仍交给滚动条 }
  if FCanvasActive and FCanvasDragEnabled then
  begin
    if (Abs(dx) > 6) and ((FDragScrollBox = nil) or (Abs(dx) >= Abs(dy))) then
    begin
      FDragMoved := True;
      FSuppressClick := True;
      FCanvasDragX := Max(FCanvasDragMin, Min(FCanvasDragMax, dx));
      Invalidate;
      Exit;
    end;
  end;
  if FDragScrollBox <> nil then
  begin
    if (not FDragMoved) and (Abs(dy) > 6) then
    begin
      FDragMoved := True;
      FSuppressClick := True;
    end;
    if FDragMoved then
    begin
      FDragScrollBox.VertScrollBar.Position := Max(0, FDragStartPos - dy);
      Invalidate;
    end;
    Exit;
  end;
end;

procedure TFlatButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var okDrag: Boolean;
  pay: string;
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDragMoved := FDragMoved and (Button = mbLeft);
  if FDragMoved and FCanvasActive and FCanvasDragEnabled then
  begin
    okDrag := (FCanvasDragX >= FCanvasDragThreshold) and (FCanvasDragMax >= FCanvasDragThreshold);
    if FCanvasDragMin <= -FCanvasDragThreshold then
      okDrag := okDrag or (FCanvasDragX <= -FCanvasDragThreshold);
    if okDrag and Assigned(FOnCanvasAction) then
    begin
      pay := FCanvasDragPayload;
      if pay = '' then pay := IntToStr(FCanvasDragX);
      if FCanvasDragEvent <> '' then
        FOnCanvasAction(FCanvasTarget, FCanvasDragEvent, pay);
    end;
    FCanvasDragX := 0;
  end;
  FPressed := False;
  if FDragScrollBox <> nil then
    try MouseCapture := False; except end;
  Invalidate;
  FDragMoved := False;
end;

procedure TFlatButton.WMLButtonUp(var Message: TLMLButtonUp);
var
  wasPressed: Boolean;
  k: Integer;
begin
  { LCL 默认在 Click 之后还会调用 DoMouseUp；若 OnClick 中重建了按钮列表，
    按钮对象已被释放，后续访问会触发 Access violation。这里先完成 MouseUp，
    把 Click 放到最后，触发后立即返回，不再访问 Self。 }
  if (csCaptureMouse in ControlStyle) and (mbLeft in CaptureMouseButtons) then
    MouseCapture := False;
  wasPressed := FPressed;
  DoMouseUp(Message, mbLeft);
  if FSuppressClick then
  begin
    FSuppressClick := False;
    Exclude(FControlState, csClicked);
    Exit;
  end;
  if wasPressed and (Message.Pos.X >= 0) and (Message.Pos.Y >= 0) and
     (Message.Pos.X < ClientWidth) and (Message.Pos.Y < ClientHeight) then
  begin
    if FCanvasActive and (FCanvasHits <> nil) and (FCanvasHits.Count > 0) then
    begin
      for k := 0 to FCanvasHits.Count - 1 do
      begin
        if HitCanvasButton(FCanvasHits[k], Message.Pos.X, Message.Pos.Y) then
        begin
          Exclude(FControlState, csClicked);
          Exit;
        end;
      end;
    end;
    Exclude(FControlState, csClicked);
    Click;
  end;
end;

procedure TFlatButton.Paint;
var
  bg, fg, bd: TColor;
  r, r2: TRect;
  radius: Integer;
  ts: TTextStyle;
begin
  if FCanvasActive and (FCanvasData <> nil) then
  begin
    PaintCanvasButton;
    Exit;
  end;
  if not Enabled then
  begin
    bg := FTheme.StateBg;
    fg := FTheme.Muted;
    bd := FTheme.Border;
  end
  else if FPrimary then
  begin
    bg := FTheme.PrimaryBg;
    fg := FTheme.PrimaryText;
    bd := FTheme.PrimaryBg;
    if FHover then bg := FTheme.AccentStrong;
    if FPressed then bg := FTheme.Accent;
  end
  else if FDanger then
  begin
    bg := FTheme.ButtonBg;
    fg := FTheme.Danger;
    bd := FTheme.Danger;
    if FHover then bg := FTheme.SystemBg;
  end
  else if FQuiet then
  begin
    bg := FTheme.TopBar;
    fg := FTheme.Text;
    bd := FTheme.TopBar;
    if FHover then
    begin
      bg := FTheme.ButtonHover;
      bd := FTheme.Border;
    end;
    if FPressed then bg := FTheme.Card2;
  end
  else
  begin
    bg := FTheme.ButtonBg;
    fg := FTheme.ButtonFg;
    bd := FTheme.ButtonBorder;
    if FHover then
    begin
      bg := FTheme.ButtonHover;
      bd := FTheme.Accent;
    end;
    if FPressed then bg := FTheme.Card2;
  end;

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := bg;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Width := 1;
  Canvas.Pen.Color := bd;
  radius := 10;
  if Height <= 34 then radius := 8;
  Canvas.RoundRect(0, 0, ClientWidth, ClientHeight, radius * 2, radius * 2);

  if Focused and Enabled then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Style := psDot;
    Canvas.Pen.Color := FTheme.Accent;
    Canvas.RoundRect(2, 2, ClientWidth - 2, ClientHeight - 2, radius * 2 - 4, radius * 2 - 4);
  end;

  Canvas.Brush.Style := bsClear;
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := fg;
  FillChar(ts, SizeOf(ts), 0);
  ts.WordBreak := True;
  ts.SingleLine := False;
  ts.Clipping := True;
  ts.ShowPrefix := False;
  if FDetail = '' then
  begin
    r := ClientRect;
    InflateRect(r, -12, -3);
    ts.Alignment := taCenter;
    ts.Layout := tlCenter;
    Canvas.TextRect(r, r.Left, r.Top, FCaption, ts);
  end
  else
  begin
    r := ClientRect;
    InflateRect(r, -14, 0);
    r.Top := 8;
    if CaptionAreaHeight > 0 then
      r.Bottom := 8 + CaptionAreaHeight
    else
      r.Bottom := 8 + Max(22, Abs(Font.Height) + 4);
    ts.Alignment := taLeftJustify;
    ts.Layout := tlTop;
    Canvas.TextRect(r, r.Left, r.Top, FCaption, ts);
    Canvas.Font.Height := -14;
    Canvas.Font.Style := [];
    if FPrimary then
      Canvas.Font.Color := FTheme.PrimaryText
    else
      Canvas.Font.Color := FTheme.Muted;
    r2 := ClientRect;
    InflateRect(r2, -14, 0);
    r2.Top := r.Bottom + 1;
    r2.Bottom := Height - 6;
    ts.Layout := tlTop;
    Canvas.TextRect(r2, r2.Left, r2.Top, FDetail, ts);
  end;
end;

function L(const S: UTF8String): string;
begin
  SetLength(Result, Length(S));
  if Length(S) > 0 then
    Move(S[1], Result[1], Length(S));
end;

function ReadRawFile(const AFile: string): string;
var
  fs: TFileStream;
begin
  Result := '';
  if not FileExists(AFile) then Exit;
  fs := TFileStream.Create(AFile, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(Result[1], fs.Size);
  finally
    fs.Free;
  end;
end;

procedure WriteRawFile(const AFile, AText: string);
var
  fs: TFileStream;
begin
  ForceDirectories(ExtractFileDir(AFile));
  fs := TFileStream.Create(AFile, fmCreate);
  try
    if Length(AText) > 0 then
      fs.WriteBuffer(AText[1], Length(AText));
  finally
    fs.Free;
  end;
end;

constructor TNumberTile.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  ParentBackground := False;
  DoubleBuffered := True;
  FPic := TPicture.Create;
  FMode := 'value';
end;

destructor TNumberTile.Destroy;
begin
  FPic.Free;
  inherited Destroy;
end;

procedure TNumberTile.Configure(const ATheme: TUiTheme; const AMode, AName, AValue: string;
  ARatio: Double; AIsOn: Boolean; const AOnText, AOffText, AImageOn, AImageOff, ADesc: string;
  AClickable: Boolean);
var
  imgRel, full, oldFull: string;
  keepImage: Boolean;
begin
  FTheme := ATheme;
  FMode := LowerCase(Trim(AMode));
  if (FMode <> 'progress') and (FMode <> 'pie') and (FMode <> 'toggle') and (FMode <> 'image') then
    FMode := 'value';
  FName := AName;
  FValue := AValue;
  FRatio := ARatio;
  if FRatio < 0 then FRatio := 0;
  if FRatio > 1 then FRatio := 1;
  FIsOn := AIsOn;
  FOnText := AOnText;
  FOffText := AOffText;
  if FOnText = '' then FOnText := L('开');
  if FOffText = '' then FOffText := L('关');
  FClickable := AClickable;
  FDesc := ADesc;
  oldFull := FImageFile;
  imgRel := '';
  if FIsOn then imgRel := AImageOn else imgRel := AImageOff;
  if Trim(imgRel) = '' then
  begin
    if FIsOn then imgRel := AImageOff else imgRel := AImageOn;
  end;
  full := '';
  if Trim(imgRel) <> '' then
  begin
    full := IncludeTrailingPathDelimiter(ImageRoot) + 'resources' + PathDelim +
      StringReplace(StringReplace(Trim(imgRel), '/', PathDelim, [rfReplaceAll]), '\', PathDelim, [rfReplaceAll]);
    if not FileExists(full) then full := '';
  end;
  keepImage := (full = oldFull);
  if not keepImage then
  begin
    FPic.Graphic := nil;
    FImageFile := '';
    if full <> '' then
    begin
      try
        FPic.LoadFromFile(full);
        FImageFile := full;
      except
        FPic.Graphic := nil;
      end;
    end;
  end;
  if FClickable then Cursor := crHandPoint else Cursor := crDefault;
  if FDesc <> '' then
  begin
    ShowHint := True;
    Hint := FDesc;
  end;
  Invalidate;
end;

procedure TNumberTile.Paint;
var
  W, H, cx, cy, rr, x, y, kn: Integer;
  bgc, bdc, fgc: TColor;
  bar: TRect;
  ts: TTextStyle;

  procedure Txt(const AR: TRect; const AText: string; AColor: TColor; ASize: Integer;
    ABold: Boolean; AAlign: TAlignment; ACenterV: Boolean = True);
  var
    r2: TRect;
  begin
    if Trim(AText) = '' then Exit;
    Canvas.Font.Name := UiFontName;
    Canvas.Font.Height := -Max(9, ASize);
    if ABold then Canvas.Font.Style := [fsBold] else Canvas.Font.Style := [];
    Canvas.Font.Color := AColor;
    FillChar(ts, SizeOf(ts), 0);
    ts.WordBreak := False;
    ts.SingleLine := True;
    ts.EndEllipsis := True;
    ts.Clipping := True;
    ts.ShowPrefix := False;
    ts.Alignment := AAlign;
    if ACenterV then ts.Layout := tlCenter else ts.Layout := tlTop;
    r2 := AR;
    Canvas.Brush.Style := bsClear;
    Canvas.TextRect(r2, r2.Left, r2.Top, AText, ts);
  end;

begin
  inherited Paint;
  W := ClientWidth;
  H := ClientHeight;
  if (W <= 2) or (H <= 2) then Exit;
  bgc := FTheme.StateBg;
  bdc := FTheme.Border;
  if FClickable then
  begin
    bgc := FTheme.HighlightBg;
    bdc := FTheme.Accent;
  end;
  fgc := FTheme.Text;
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := bgc;
  Canvas.Pen.Style := psSolid;
  Canvas.Pen.Color := bdc;
  Canvas.Pen.Width := 1;
  Canvas.RoundRect(1, 1, W - 1, H - 1, 12, 12);

  if FMode = 'progress' then
  begin
    Txt(Rect(10, 5, W - 76, 27), FName, fgc, 14, False, taLeftJustify);
    Txt(Rect(W - 78, 5, W - 10, 27), FValue, FTheme.Accent, 15, True, taRightJustify);
    bar := Rect(10, H - 19, W - 10, H - 9);
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := FTheme.Border;
    Canvas.Pen.Style := psClear;
    Canvas.RoundRect(bar.Left, bar.Top, bar.Right, bar.Bottom, 9, 9);
    x := bar.Left + Round((bar.Right - bar.Left) * FRatio);
    if x > bar.Left then
    begin
      Canvas.Brush.Color := FTheme.Accent;
      if x < bar.Left + 9 then x := bar.Left + 9;
      Canvas.RoundRect(bar.Left, bar.Top, x, bar.Bottom, 9, 9);
    end;
  end
  else if FMode = 'pie' then
  begin
    cx := 38;
    cy := H div 2;
    rr := 23;
    if rr > (H div 2) - 6 then rr := (H div 2) - 6;
    if rr < 8 then rr := 8;
    Canvas.Pen.Style := psClear;
    Canvas.Brush.Color := FTheme.Border;
    Canvas.Ellipse(cx - rr, cy - rr, cx + rr, cy + rr);
    if FRatio > 0 then
    begin
      Canvas.Brush.Color := FTheme.Accent;
      if FRatio >= 0.999 then
        Canvas.Ellipse(cx - rr, cy - rr, cx + rr, cy + rr)
      else
        Canvas.Pie(cx - rr, cy - rr, cx + rr, cy + rr, cx, cy - rr,
          cx + Round(rr * Cos(FRatio * 2 * Pi - Pi / 2)),
          cy + Round(rr * Sin(FRatio * 2 * Pi - Pi / 2)));
    end;
    Canvas.Brush.Color := bgc;
    Canvas.Ellipse(cx - Round(rr * 0.56), cy - Round(rr * 0.56),
      cx + Round(rr * 0.56), cy + Round(rr * 0.56));
    Txt(Rect(cx - rr, cy - 11, cx + rr, cy + 11), FValue, fgc, 12, True, taCenter);
    Txt(Rect(72, 3, W - 8, H div 2 + 2), FName, fgc, 14, False, taLeftJustify);
    if FClickable then
      Txt(Rect(72, H div 2 - 1, W - 8, H - 4), L('点击互动 ›'), FTheme.Link, 12, False, taLeftJustify);
  end
  else if FMode = 'toggle' then
  begin
    { 纵向：上面名称，下面横向加宽的开关按钮，适配窄状态栏。 }
    Txt(Rect(6, 3, W - 6, 24), FName, fgc, 13, True, taCenter);
    bar := Rect(8, H - 32, W - 8, H - 8);
    if bar.Right - bar.Left < 34 then bar.Right := bar.Left + 34;
    Canvas.Pen.Style := psClear;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := FTheme.Border;
    if FIsOn then Canvas.Brush.Color := FTheme.Accent;
    Canvas.RoundRect(bar.Left, bar.Top, bar.Right, bar.Bottom, 12, 12);
    Canvas.Brush.Color := clWhite;
    if FIsOn then kn := bar.Right - 23 else kn := bar.Left + 3;
    Canvas.Ellipse(kn, bar.Top + 3, kn + 18, bar.Bottom - 3);
    if FIsOn then
      Txt(Rect(bar.Left + 4, bar.Top, bar.Right - 24, bar.Bottom), FOnText,
        FTheme.PrimaryText, 11, True, taLeftJustify)
    else
      Txt(Rect(bar.Left + 24, bar.Top, bar.Right - 4, bar.Bottom), FOffText,
        FTheme.Muted, 11, True, taRightJustify);
  end
  else if FMode = 'image' then
  begin
    Txt(Rect(10, 4, W - 68, H - 4), FName, fgc, 14, False, taLeftJustify);
    if FClickable then
      Txt(Rect(10, H div 2 + 1, W - 68, H - 4), FValue, FTheme.Accent, 12, True, taLeftJustify);
    x := W - 58;
    y := (H - 46) div 2;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := FTheme.Card2;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Color := FTheme.Border;
    Canvas.RoundRect(x, y, x + 46, y + 46, 10, 10);
    if (FPic <> nil) and (FPic.Width > 0) and (FPic.Graphic <> nil) then
      Canvas.StretchDraw(Rect(x + 2, y + 2, x + 44, y + 44), FPic.Graphic)
    else
    begin
      Canvas.Brush.Color := FTheme.Border;
      Canvas.Pen.Style := psClear;
      Canvas.Ellipse(x + 11, y + 11, x + 35, y + 35);
    end;
  end
  else
  begin
    Txt(Rect(10, 2, W - 76, H - 2), FName, fgc, 14, False, taLeftJustify);
    Txt(Rect(W - 78, 2, W - 10, H - 2), FValue, FTheme.Accent, 15, True, taRightJustify);
  end;
end;

function TMainForm.SlotButton(N: Integer): TFlatButton;
begin
  case N of
    1: Result := SlotBtn1;
    2: Result := SlotBtn2;
    3: Result := SlotBtn3;
    4: Result := SlotBtn4;
  else
    Result := nil;
  end;
end;

function TMainForm.MakeFont(ASizePt: Integer; ABold, AItalic, AUnderline: Boolean; AColor: TColor): TFont;
begin
  Result := TFont.Create;
  Result.Name := UiFontName;
  Result.Height := -Round(ASizePt * 96.0 / 72.0);
  Result.Style := [];
  if ABold then Result.Style := Result.Style + [fsBold];
  if AItalic then Result.Style := Result.Style + [fsItalic];
  if AUnderline then Result.Style := Result.Style + [fsUnderline];
  Result.Color := AColor;
end;

function TMainForm.LineHeightFor(AFont: TFont): Integer;
begin
  Result := Round(Abs(AFont.Height) * 1.45);
  if Result < 20 then Result := 20;
end;

function TMainForm.WrapText(const AText: string; AFont: TFont; AMaxWidth: Integer; out ALineCount: Integer): string;
var
  u, paraU, curU, tokenU: UnicodeString;
  lines: TStringList;
  i, j, k, start: Integer;
  sToken, sTry: string;

  procedure SplitOversized(const AToken: UnicodeString);
  var
    q: Integer;
    piece: string;
  begin
    for q := 1 to Length(AToken) do
    begin
      piece := UTF8Encode(curU + AToken[q]);
      if (curU <> '') and (FMeasureBmp.Canvas.TextWidth(piece) > AMaxWidth) then
      begin
        lines.Add(UTF8Encode(curU));
        curU := AToken[q];
      end
      else
        curU := curU + AToken[q];
    end;
  end;

begin
  if AMaxWidth < 40 then AMaxWidth := 40;
  FMeasureBmp.Canvas.Font.Assign(AFont);
  lines := TStringList.Create;
  try
    u := UTF8Decode(AText);
    i := 1;
    while i <= Length(u) do
    begin
      start := i;
      while (i <= Length(u)) and (u[i] <> #13) and (u[i] <> #10) do
        Inc(i);
      paraU := Copy(u, start, i - start);
      if (i <= Length(u)) and (u[i] = #13) then Inc(i);
      if (i <= Length(u)) and (u[i] = #10) then Inc(i);

      if paraU = '' then
        lines.Add('')
      else
      begin
        curU := '';
        j := 1;
        while j <= Length(paraU) do
        begin
          if Ord(paraU[j]) >= 128 then
          begin
            tokenU := paraU[j];
            k := j + 1;
          end
          else
          begin
            k := j;
            while (k <= Length(paraU)) and (Ord(paraU[k]) < 128) and (paraU[k] <> ' ') do
              Inc(k);
            if k = j then
            begin
              tokenU := paraU[j];
              k := j + 1;
            end
            else
              tokenU := Copy(paraU, j, k - j);
          end;

          sToken := UTF8Encode(tokenU);
          if curU = '' then
          begin
            if FMeasureBmp.Canvas.TextWidth(sToken) <= AMaxWidth then
              curU := tokenU
            else
              SplitOversized(tokenU);
          end
          else
          begin
            sTry := UTF8Encode(curU + tokenU);
            if FMeasureBmp.Canvas.TextWidth(sTry) <= AMaxWidth then
              curU := curU + tokenU
            else
            begin
              lines.Add(UTF8Encode(curU));
              curU := '';
              if FMeasureBmp.Canvas.TextWidth(sToken) <= AMaxWidth then
                curU := tokenU
              else
                SplitOversized(tokenU);
            end;
          end;
          j := k;
        end;
        if curU <> '' then
          lines.Add(UTF8Encode(curU));
      end;
    end;

    if lines.Count = 0 then
      lines.Add('');
    ALineCount := lines.Count;
    Result := '';
    for i := 0 to lines.Count - 1 do
    begin
      if i > 0 then
        Result := Result + #13#10;
      Result := Result + lines[i];
    end;
  finally
    lines.Free;
  end;
end;

function TMainForm.MakeWrappedLabel(AParent: TWinControl; ALeft, ATop, AWidth: Integer;
  const AText: string; AFont: TFont; AColor: TColor; AAlign: TAlignment): TLabel;
var
  wrapped: string;
  lines: Integer;
begin
  wrapped := WrapText(AText, AFont, AWidth, lines);
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.AutoSize := False;
  Result.WordWrap := False;
  Result.Transparent := True;
  Result.Font.Name := AFont.Name;
  Result.Font.Height := AFont.Height;
  Result.Font.Style := AFont.Style;
  Result.Font.Color := AColor;
  Result.Alignment := AAlign;
  Result.Layout := tlTop;
  Result.SetBounds(ALeft, ATop, AWidth, lines * LineHeightFor(AFont) + 2);
  Result.Caption := wrapped;
end;

procedure TMainForm.ClearChildren(AControl: TWinControl);
var
  c: TControl;
begin
  if AControl = nil then Exit;
  while AControl.ControlCount > 0 do
  begin
    c := AControl.Controls[AControl.ControlCount - 1];
    c.Parent := nil;
    c.Free;
  end;
end;

procedure TMainForm.InvalidateUiSignatures;
begin
  FLastChoiceSig := #1;
  FLastStateSig := #1;
  FLastStateStructSig := #1;
  FLastHeaderSig := #1;
  FLastFeedVersion := -1;
  FLastFeedWidth := -1;
  FLastMenuSig := #1;
  FLastBattleSig := #1;
end;

procedure TMainForm.SyncThemeChecks(ADark: Boolean);
begin
  FSyncingTheme := True;
  try
    if BtnLauncherTheme <> nil then
    begin
      if ADark then BtnLauncherTheme.Caption := L('浅色主题')
      else BtnLauncherTheme.Caption := L('深色主题');
      BtnLauncherTheme.Hint := L('切换浅色 / 深色主题');
    end;
    if BtnTheme <> nil then
    begin
      if ADark then BtnTheme.Caption := L('浅色')
      else BtnTheme.Caption := L('深色');
      BtnTheme.Hint := L('切换浅色 / 深色主题');
    end;
    if BtnMenuTheme <> nil then
    begin
      if ADark then BtnMenuTheme.Caption := L('切换到浅色主题')
      else BtnMenuTheme.Caption := L('切换到深色主题');
      BtnMenuTheme.Hint := L('切换浅色 / 深色主题');
    end;
    if BtnSound <> nil then
    begin
      if FSoundEnabled then BtnSound.Caption := L('♪ 音效开')
      else BtnSound.Caption := L('音效关');
      BtnSound.Hint := L('打开 / 关闭音乐与音效');
    end;
  finally
    FSyncingTheme := False;
  end;
end;

procedure TMainForm.ApplyCardTheme(ACard: TCardPanel; AColor: TColor; AStroke: TColor);
begin
  if ACard = nil then Exit;
  ACard.Color := AColor;
  ACard.StrokeColor := AStroke;
  ACard.Invalidate;
end;

procedure TMainForm.PlayUiClick;
var
  full: string;
begin
  if (not FSoundEnabled) or (FAudio = nil) or (FSession = nil) then Exit;
  full := ResourceFullPath('audio/click.wav');
  if FileExists(full) then
    FAudio.PlaySound(full);
end;

procedure TMainForm.CenterOverlay(ACard: TCardPanel; AOverlay: TPanel;
  AWidth, AHeight: Integer);
var
  w, h: Integer;
begin
  if (ACard = nil) or (AOverlay = nil) then Exit;
  w := Min(AWidth, Max(520, AOverlay.ClientWidth - 80));
  h := Min(AHeight, Max(420, AOverlay.ClientHeight - 60));
  ACard.SetBounds((AOverlay.ClientWidth - w) div 2, (AOverlay.ClientHeight - h) div 2, w, h);
  RelayoutOverlayContents(ACard);
end;

procedure TMainForm.BottomSheetOverlay(ACard: TCardPanel; AOverlay: TPanel; AWidth, AHeight: Integer);
var
  w, h: Integer;
begin
  if (ACard = nil) or (AOverlay = nil) then Exit;
  w := Min(AWidth, Max(480, AOverlay.ClientWidth - 24));
  h := Min(AHeight, Max(220, AOverlay.ClientHeight - 12));
  ACard.SetBounds((AOverlay.ClientWidth - w) div 2, AOverlay.ClientHeight - h - 6, w, h);
  RelayoutOverlayContents(ACard);
end;

procedure TMainForm.LayoutOverlay(ACard: TCardPanel; AOverlay: TPanel; AFull: Boolean; AWidth, AHeight: Integer);
var
  normalH: Integer;
begin
  if (ACard = nil) or (AOverlay = nil) then Exit;
  if AFull then
  begin
    AOverlay.Align := alClient;
    AOverlay.SetBounds(0, 0, PageGame.ClientWidth, PageGame.ClientHeight);
    ACard.CornerRadius := 0;
    ACard.SetBounds(0, 0, AOverlay.ClientWidth, AOverlay.ClientHeight);
    RelayoutOverlayContents(ACard);
  end
  else
  begin
    normalH := IfThen(ACard = BattleCard, 380, 360);
    AOverlay.Align := alBottom;
    AOverlay.SetBounds(0, PageGame.ClientHeight - normalH, PageGame.ClientWidth, normalH);
    ACard.CornerRadius := 20;
    BottomSheetOverlay(ACard, AOverlay, AWidth, AHeight);
  end;
end;

procedure TMainForm.ShowToastMsg(const AText: string);
var
  tw: Integer;
begin
  if (ToastPanel = nil) or (ToastLabel = nil) then Exit;
  ToastLabel.Caption := AText;
  tw := ToastLabel.Canvas.TextWidth(AText) + 54;
  if tw < 280 then tw := 280;
  if tw > Max(300, PageGame.ClientWidth - 36) then tw := Max(300, PageGame.ClientWidth - 36);
  ToastPanel.Width := tw;
  ToastPanel.Height := 46;
  ToastPanel.Left := Max(0, (PageGame.ClientWidth - ToastPanel.Width) div 2);
  ToastPanel.Top := Max(20, PageGame.ClientHeight - 112);
  ToastPanel.Visible := True;
  ToastPanel.BringToFront;
  if ToastTimer <> nil then
  begin
    ToastTimer.Enabled := False;
    ToastTimer.Enabled := True;
  end;
end;

procedure TMainForm.ToastTimerTimer(Sender: TObject);
begin
  if ToastTimer <> nil then ToastTimer.Enabled := False;
  if ToastPanel <> nil then ToastPanel.Visible := False;
end;

procedure TMainForm.ToastPanelClick(Sender: TObject);
begin
  if ToastTimer <> nil then ToastTimer.Enabled := False;
  if ToastPanel <> nil then ToastPanel.Visible := False;
end;

procedure TMainForm.RelayoutOverlayContents(ACard: TCardPanel);
var
  top: Integer;
begin
  if ACard = SubMenuCard then
  begin
    SubMenuHeader.SetBounds(20, 16, ACard.ClientWidth - 40, 58);
    LblSubMenuSubtitle.SetBounds(24, 82, ACard.ClientWidth - 48, LblSubMenuSubtitle.Height);
    top := 82 + LblSubMenuSubtitle.Height + 8;
    ScrollSubMenu.SetBounds(16, top, ACard.ClientWidth - 32, Max(80, ACard.ClientHeight - top - 16));
  end
  else if ACard = BattleCard then
  begin
    BattleHeader.SetBounds(20, 16, ACard.ClientWidth - 40, 58);
    ScrollBattle.SetBounds(16, 86, ACard.ClientWidth - 32, Max(80, ACard.ClientHeight - 86 - 16));
  end;
end;

function ColorMix(C1, C2: TColor; T: Double): TColor;
var r1, g1, b1, r2, g2, b2, r, g, b: Integer;
begin
  T := Max(0.0, Min(1.0, T));
  r1 := Red(ColorToRGB(C1)); g1 := Green(ColorToRGB(C1)); b1 := Blue(ColorToRGB(C1));
  r2 := Red(ColorToRGB(C2)); g2 := Green(ColorToRGB(C2)); b2 := Blue(ColorToRGB(C2));
  r := Round(r1 + (r2 - r1) * T);
  g := Round(g1 + (g2 - g1) * T);
  b := Round(b1 + (b2 - b1) * T);
  Result := RGBToColor(r, g, b);
end;

function ThemeFromV2(A: TV2Appearance): TUiTheme;
var base: TUiTheme;
  bg, surf, card, accent, accentText, textCol, muted, border, buttonBg, buttonText: TColor;
begin
  base := DarkUiTheme;
  if A = nil then Exit(base);
  bg := ParseHexColor(string(A.Bg), base.Bg);
  surf := ParseHexColor(string(A.Surface), base.Panel);
  card := ParseHexColor(string(A.Card), base.Card);
  accent := ParseHexColor(string(A.Accent), base.Accent);
  accentText := ParseHexColor(string(A.AccentText), base.PrimaryText);
  textCol := ParseHexColor(string(A.TextColor), base.Text);
  muted := ParseHexColor(string(A.Muted), base.Muted);
  border := ParseHexColor(string(A.Border), base.Border);
  buttonBg := ParseHexColor(string(A.ButtonBg), base.ButtonBg);
  buttonText := ParseHexColor(string(A.ButtonText), base.ButtonFg);
  Result.Bg := bg;
  Result.Panel := surf;
  Result.TopBar := surf;
  Result.Card := card;
  Result.Card2 := ColorMix(card, textCol, 0.08);
  Result.FeedBg := ColorMix(bg, card, 0.45);
  Result.StateBg := ColorMix(card, textCol, 0.06);
  Result.TaskBg := ColorMix(card, accent, 0.11);
  Result.SystemBg := ColorMix(card, accent, 0.16);
  Result.HighlightBg := ColorMix(card, accent, 0.08);
  Result.Border := border;
  Result.Text := textCol;
  Result.Muted := muted;
  Result.Accent := accent;
  Result.AccentStrong := ColorMix(accent, textCol, 0.12);
  Result.Link := ColorMix(accent, textCol, 0.15);
  Result.Danger := ParseHexColor('#ff7a6b', base.Danger);
  Result.ButtonBg := buttonBg;
  Result.ButtonHover := ColorMix(buttonBg, textCol, 0.12);
  Result.ButtonBorder := ColorMix(border, accent, 0.42);
  Result.ButtonFg := buttonText;
  Result.PrimaryBg := accent;
  Result.PrimaryText := accentText;
  Result.HeroBg := ColorMix(card, bg, 0.40);
  Result.HeroText := textCol;
  Result.HeroMuted := muted;
end;

function SkinThemeById(const AID: string): TUiTheme;
var tmp: TV2Appearance;
begin
  tmp := TV2Appearance.Create;
  try
    tmp.ResetPreset(UTF8String(AID));
    Result := ThemeFromV2(tmp);
  finally
    tmp.Free;
  end;
end;

function SkinCaptionOf(const AID: string): string;
begin
  if AID = 'ink-dark' then Result := L('墨夜')
  else if AID = 'paper-light' then Result := L('宣纸')
  else if AID = 'jade' then Result := L('青玉')
  else if AID = 'crimson' then Result := L('朱砂')
  else if AID = 'ocean' then Result := L('沧澜')
  else Result := L('自定义');
end;

procedure TMainForm.HandleCanvasAction(const ATarget, AEvent, APayload: string);
var full: string;
begin
  if FSession = nil then Exit;
  if AEvent = '@sound' then
  begin
    full := ResourceFullPath(APayload);
    if FileExists(full) then
    begin
      if FSoundEnabled and (FAudio <> nil) then FAudio.PlaySound(full);
    end
    else
    begin
      FSession.CueSound(APayload);
      ProcessAudioCues;
    end;
    Exit;
  end;
  if AEvent = '' then Exit;
  if not FSession.CanvasEvent(ATarget, AEvent, APayload) then
  begin
    if Trim(FSession.LastError) <> '' then
      ShowMessage(L('按钮事件处理失败：') + FSession.LastError);
    Exit;
  end;
  Application.QueueAsyncCall(AsyncRefresh, 0);
end;

procedure TMainForm.PaintSkinPanel(Sender: TObject);
{$IFDEF WINDOWS}
var
  c: TWinControl;
  tmp: TBitmap;
  dc: HDC;
begin
  if not (Sender is TWinControl) then Exit;
  if (FBgPic = nil) or (FBgPic.Width <= 0) or (FBgPic.Graphic = nil) then Exit;
  c := TWinControl(Sender);
  if (c.ClientWidth <= 0) or (c.ClientHeight <= 0) then Exit;
  tmp := TBitmap.Create;
  try
    tmp.SetSize(c.ClientWidth, c.ClientHeight);
    tmp.Canvas.StretchDraw(Rect(0, 0, tmp.Width, tmp.Height), FBgPic.Graphic);
    dc := GetDC(c.Handle);
    if dc <> 0 then
    try
      BitBlt(dc, 0, 0, c.ClientWidth, c.ClientHeight, tmp.Canvas.Handle, 0, 0, SRCCOPY);
    finally
      ReleaseDC(c.Handle, dc);
    end;
  finally
    tmp.Free;
  end;
end;
{$ELSE}
begin
end;
{$ENDIF}

procedure TMainForm.LoadSkinBackground;
var
  full: string;
begin
  if FBgPic <> nil then FBgPic.Graphic := nil;
  if (FSession = nil) or (FAppearance = nil) then Exit;
  if Trim(string(FAppearance.BackgroundImage)) = '' then Exit;
  full := ResourceFullPath(string(FAppearance.BackgroundImage));
  if (not FileExists(full)) or (FBgPic = nil) then Exit;
  try
    FBgPic.LoadFromFile(full);
  except
    FBgPic.Graphic := nil;
  end;
end;

procedure TMainForm.CycleSkin;
const
  Order: array[0..4] of string = ('ink-dark', 'paper-light', 'jade', 'crimson', 'ocean');
var
  cur: string;
  i, idx: Integer;
begin
  if FRuntimeSkin <> '' then cur := FRuntimeSkin
  else if FAppearance <> nil then cur := string(FAppearance.Skin)
  else cur := 'ink-dark';
  idx := -1;
  for i := 0 to High(Order) do
    if Order[i] = cur then
    begin
      idx := i;
      Break;
    end;
  FRuntimeSkin := Order[(idx + 1) mod Length(Order)];
  PlayUiClick;
  ApplyTheme;
  if BgPanel <> nil then BgPanel.Invalidate;
  if PageLauncher <> nil then PageLauncher.Invalidate;
  if LauncherBody <> nil then LauncherBody.Invalidate;
  if PageGame <> nil then PageGame.Invalidate;
  if GameBody <> nil then GameBody.Invalidate;
  if LeftDock <> nil then LeftDock.Invalidate;
  if RightDock <> nil then RightDock.Invalidate;
  if PageMenu <> nil then PageMenu.Invalidate;
  if MenuBody <> nil then MenuBody.Invalidate;
  if PageSlots <> nil then PageSlots.Invalidate;
  if SlotsBody <> nil then SlotsBody.Invalidate;
end;

procedure TMainForm.ApplyTheme;
var
  i: Integer;
  lum: Double;
  curSkin: string;
  rgb: TColor;
begin
  if FRuntimeSkin <> '' then
    FTheme := SkinThemeById(FRuntimeSkin)
  else if FAppearance <> nil then
    FTheme := ThemeFromV2(FAppearance)
  else
    FTheme := DarkUiTheme;
  rgb := ColorToRGB(FTheme.Bg);
  lum := (0.2126 * Red(rgb) + 0.7152 * Green(rgb) + 0.0722 * Blue(rgb)) / 255.0;
  FDarkTheme := lum < 0.55;
  SyncThemeChecks(FDarkTheme);
  if FRuntimeSkin <> '' then curSkin := FRuntimeSkin
  else if FAppearance <> nil then curSkin := string(FAppearance.Skin)
  else curSkin := 'ink-dark';
  if BtnTheme <> nil then
  begin
    BtnTheme.Caption := L('皮肤：') + SkinCaptionOf(curSkin);
    BtnTheme.Font.Height := -13;
    BtnTheme.Hint := L('点击切换界面皮肤（墨夜 / 宣纸 / 青玉 / 朱砂 / 沧澜）');
  end;
  if BtnLauncherTheme <> nil then
  begin
    BtnLauncherTheme.Caption := L('界面皮肤：') + SkinCaptionOf(curSkin);
    BtnLauncherTheme.Hint := BtnTheme.Hint;
  end;
  if BtnMenuTheme <> nil then
  begin
    BtnMenuTheme.Caption := L('界面皮肤：') + SkinCaptionOf(curSkin);
    BtnMenuTheme.Hint := BtnTheme.Hint;
  end;

  Color := FTheme.Bg;
  BgPanel.Color := FTheme.Bg;
  BgPanel.ParentBackground := False;

  { Launcher }
  PageLauncher.Color := FTheme.Bg;
  LauncherBody.Color := FTheme.Bg;
  ApplyCardTheme(HeroPanel, FTheme.HeroBg, FTheme.Border);
  HeroAccent.Color := FTheme.Accent;
  LblLauncherBadge.Font.Color := FTheme.Accent;
  LblLauncherTitle.Font.Color := FTheme.HeroText;
  LblHeroSub.Font.Color := FTheme.HeroMuted;
  LblHeroFeat1.Font.Color := FTheme.HeroText;
  LblHeroFeat2.Font.Color := FTheme.HeroText;
  LblHeroFeat3.Font.Color := FTheme.HeroText;
  LblHeroFeat4.Font.Color := FTheme.HeroText;
  LblLauncherHeroFoot.Font.Color := FTheme.HeroMuted;
  LblLauncherList.Font.Color := FTheme.Text;
  LblLauncherBodySub.Font.Color := FTheme.Muted;
  LblLauncherHint.Font.Color := FTheme.Muted;
  ListLauncher.Color := FTheme.Card;
  ListLauncher.Font.Color := FTheme.Text;
  ListLauncher.Font.Name := UiFontName;
  ListLauncher.Font.Height := -16;

  { Game }
  PageGame.Color := FTheme.Bg;
  GameBody.Color := FTheme.Bg;
  GameHeader.Color := FTheme.TopBar;
  GameHeader.ParentBackground := False;
  LblHeaderBrand.Font.Color := FTheme.Accent;
  LblHeaderGame.Font.Color := FTheme.Text;
  LblCurrentTask.Font.Color := FTheme.Text;
  ApplyCardTheme(TaskPill, FTheme.Card2, FTheme.Border);
  LeftDock.Color := FTheme.Bg;
  RightDock.Color := FTheme.Bg;
  ApplyCardTheme(StatePanel, FTheme.Card, FTheme.Border);
  LblStateTitle.Font.Color := FTheme.Accent;
  LblStateSub.Font.Color := FTheme.Muted;
  ScrollState.Color := FTheme.Card;
  ApplyCardTheme(ChoicePanel, FTheme.Card, FTheme.Border);
  LblChoiceTitle.Font.Color := FTheme.Accent;
  LblChoiceSub.Font.Color := FTheme.Muted;
  ScrollChoice.Color := FTheme.Card;
  FeedPanel.Color := FTheme.FeedBg;
  FeedPanel.ParentBackground := False;
  ScrollFeed.Color := FTheme.FeedBg;

  SubMenuOverlay.Color := FTheme.Bg;
  ApplyCardTheme(SubMenuCard, FTheme.Card, FTheme.Border);
  SubMenuHeader.Color := FTheme.Card2;
  SubMenuHeader.ParentBackground := False;
  LblSubMenuTitle.Font.Color := FTheme.Text;
  LblSubMenuSubtitle.Font.Color := FTheme.Muted;
  ScrollSubMenu.Color := FTheme.FeedBg;
  BattleOverlay.Color := FTheme.Bg;
  ApplyCardTheme(BattleCard, FTheme.Card, FTheme.Border);
  BattleHeader.Color := FTheme.Card2;
  BattleHeader.ParentBackground := False;
  LblBattleTitle.Font.Color := FTheme.Text;
  ScrollBattle.Color := FTheme.FeedBg;

  PageMenu.Color := FTheme.Bg;
  MenuHeader.Color := FTheme.TopBar;
  MenuHeader.ParentBackground := False;
  MenuBody.Color := FTheme.Bg;
  MenuFooter.Color := FTheme.Bg;
  LblMenuTitle.Font.Color := FTheme.Text;
  ApplyCardTheme(MenuInfoCard, FTheme.Card, FTheme.Border);
  ApplyCardTheme(MenuActionCard, FTheme.Card, FTheme.Border);
  LblGameTitle.Font.Color := FTheme.Text;
  LblGameMeta.Font.Color := FTheme.Muted;
  LblGameStatus.Font.Color := FTheme.Accent;

  PageSlots.Color := FTheme.Bg;
  SlotsHeader.Color := FTheme.TopBar;
  SlotsHeader.ParentBackground := False;
  SlotsBody.Color := FTheme.Bg;
  SlotsFooter.Color := FTheme.Bg;
  LblSlotsTitle.Font.Color := FTheme.Text;
  LblSlotsHint.Font.Color := FTheme.Muted;
  ApplyCardTheme(SlotsCard, FTheme.Card, FTheme.Border);

  for i := 0 to ComponentCount - 1 do
  begin
    if Components[i] is TFlatButton then
      TFlatButton(Components[i]).ApplyTheme(FTheme)
    else if Components[i] is TCardPanel then
      TCardPanel(Components[i]).ApplyTheme(FTheme);
  end;
  if BtnLauncherPlay <> nil then
  begin
    BtnLauncherPlay.Font.Height := -18;
    BtnLauncherPlay.Font.Style := [fsBold];
  end;
  if BtnLauncherTheme <> nil then
  begin
    BtnLauncherTheme.Font.Height := -14;
  end;
  if BtnMenuBack <> nil then BtnMenuBack.Font.Style := [fsBold];
  if BtnMenuQuit <> nil then BtnMenuQuit.Danger := True;

  ApplyNativeAppTheme(PtrUInt(Handle), FDarkTheme);
  if ScrollChoice <> nil then ApplyNativeAppTheme(PtrUInt(ScrollChoice.Handle), FDarkTheme);
  if ScrollState <> nil then ApplyNativeAppTheme(PtrUInt(ScrollState.Handle), FDarkTheme);
  if ScrollFeed <> nil then ApplyNativeAppTheme(PtrUInt(ScrollFeed.Handle), FDarkTheme);
  if ScrollSubMenu <> nil then ApplyNativeAppTheme(PtrUInt(ScrollSubMenu.Handle), FDarkTheme);
  if ScrollBattle <> nil then ApplyNativeAppTheme(PtrUInt(ScrollBattle.Handle), FDarkTheme);
  if ListLauncher <> nil then ApplyNativeAppTheme(PtrUInt(ListLauncher.Handle), FDarkTheme);
  ListLauncher.Invalidate;
  InvalidateUiSignatures;
  if (FSession <> nil) and PageGame.Visible then
    RefreshUI(True);
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FSession := TContextRunnerSession.Create;
  FMeasureBmp := Graphics.TBitmap.Create;
  FMeasureBmp.SetSize(8, 8);
  FRecentPaths := TStringList.Create;
  FLauncherPaths := TStringList.Create;
  FLauncherTitles := TStringList.Create;
  FLauncherKinds := TStringList.Create;
  FSmokeOutput := TStringList.Create;
  FImageCache := TStringList.Create;
  FImageCache.CaseSensitive := False;
  FLastChoiceSig := #1;
  FLastStateSig := #1;
  FLastStateStructSig := #1;
  FLastHeaderSig := #1;
  FLastFeedVersion := -1;
  FLastFeedWidth := -1;
  FDarkTheme := True;
  FAppearance := TV2Appearance.Create;
  FAppearance.ResetPreset('ink-dark');
  FRuntimeSkin := '';
  FBgPic := TPicture.Create;
  FSoundEnabled := True;
  FCurrentBgm := '';
  FDesiredBgm := '';
  FAudio := TUiSoundEngine.Create;
  ToastPanel := TPanel.Create(PageGame);
  ToastPanel.Parent := PageGame;
  ToastPanel.BevelOuter := bvNone;
  ToastPanel.Color := $00222222;
  ToastPanel.Visible := False;
  ToastLabel := TLabel.Create(ToastPanel);
  ToastLabel.Parent := ToastPanel;
  ToastLabel.Align := alClient;
  ToastLabel.Alignment := taCenter;
  ToastLabel.Layout := tlCenter;
  ToastLabel.WordWrap := True;
  ToastLabel.Font.Name := UiFontName;
  ToastLabel.Font.Height := -15;
  ToastLabel.Font.Style := [fsBold];
  ToastLabel.Font.Color := clWhite;
  ToastPanel.OnClick := ToastPanelClick;
  ToastLabel.OnClick := ToastPanelClick;
  ToastTimer := TTimer.Create(Self);
  ToastTimer.Interval := 2600;
  ToastTimer.Enabled := False;
  ToastTimer.OnTimer := ToastTimerTimer;
  LoadRecent;
  { 背景图只用于启动页的底层容器；游戏页保持纯色干净背景，避免背景图层从文字和面板背后透出。 }
  BgPanel.OnPaint := PaintSkinPanel;
  PageLauncher.OnPaint := PaintSkinPanel;
  LauncherBody.OnPaint := PaintSkinPanel;
  FTabletStyle := True;
  ApplyTheme;
  ShowLauncherPage;
  BuildLauncherList;
  SyncThemeChecks(FDarkTheme);
end;

procedure TMainForm.FormDestroy(Sender: TObject);
var
  I: Integer;
begin
  FreeAndNil(FBgPic);
  FreeAndNil(FAppearance);
  FreeAndNil(FAudio);
  FreeAndNil(FSession);
  FreeAndNil(FMeasureBmp);
  FreeAndNil(FRecentPaths);
  FreeAndNil(FLauncherPaths);
  FreeAndNil(FLauncherTitles);
  FreeAndNil(FLauncherKinds);
  FreeAndNil(FSmokeOutput);
  if FImageCache <> nil then
  begin
    for I := 0 to FImageCache.Count - 1 do
      if FImageCache.Objects[I] <> nil then FImageCache.Objects[I].Free;
    FreeAndNil(FImageCache);
  end;
end;

procedure TMainForm.LayoutGamePage;
var
  w, h, bandH, dockH, feedH, rightW, mainW, stateH: Integer;
begin
  if (PageGame = nil) or (GameBody = nil) or (LeftDock = nil) or
     (RightDock = nil) or (FeedPanel = nil) then Exit;
  w := GameBody.ClientWidth;
  h := GameBody.ClientHeight;
  if (w < 360) or (h < 300) then Exit;

  { 顶部栏：手机与平板两种风格共用，右侧按钮从右边界倒排，避免旧宽屏锚点压缩重叠。 }
  if GameHeader <> nil then
  begin
    if LblHeaderBrand <> nil then
      LblHeaderBrand.Visible := w >= 980;
    if BtnMenu <> nil then
    begin
      BtnMenu.Anchors := [];
      BtnMenu.SetBounds(w - 16 - 70, 16, 70, 36);
    end;
    if BtnTheme <> nil then
    begin
      BtnTheme.Anchors := [];
      BtnTheme.SetBounds(w - 16 - 70 - 8 - 116, 16, 116, 36);
    end;
    if BtnSound <> nil then
    begin
      BtnSound.Anchors := [];
      BtnSound.SetBounds(BtnTheme.Left - 8 - 92, 16, 92, 36);
    end;
    if BtnHistory <> nil then
    begin
      BtnHistory.Anchors := [];
      BtnHistory.SetBounds(BtnSound.Left - 8 - 84, 16, 84, 36);
    end;
    if LblHeaderGame <> nil then
    begin
      LblHeaderGame.Anchors := [akLeft, akTop];
      if w >= 980 then
        LblHeaderGame.SetBounds(178, 17, 184, 32)
      else
        LblHeaderGame.SetBounds(20, 17, 190, 32);
    end;
    if (TaskPill <> nil) and (LblHeaderGame <> nil) and (BtnHistory <> nil) then
    begin
      TaskPill.Anchors := [];
      TaskPill.SetBounds(LblHeaderGame.Left + LblHeaderGame.Width + 8, 14,
        Max(70, BtnHistory.Left - 12 - (LblHeaderGame.Left + LblHeaderGame.Width + 8)), 40);
    end;
  end;

  if LblStateSub <> nil then
    LblStateSub.Caption := L('角色当前数值');

  if FTabletStyle then
  begin
    { 平板竖屏风格：左侧主信息流，右侧上方状态栏 + 下方行动栏；模板打开时只用中间覆盖层，不与侧栏争夺位置。 }
    rightW := EnsureRange(w div 3, 290, 420);
    mainW := Max(320, w - rightW);
    feedH := h;
    stateH := EnsureRange((h * 34) div 100, 230, 360);

    FeedPanel.Align := alNone;
    FeedPanel.SetBounds(0, 0, mainW, feedH);
    LeftDock.Align := alNone;
    LeftDock.SetBounds(mainW, 0, rightW, stateH);
    RightDock.Align := alNone;
    RightDock.SetBounds(mainW, stateH, rightW, Max(180, h - stateH));

    if StatePanel <> nil then
    begin
      StatePanel.Anchors := [akLeft, akTop, akRight, akBottom];
      StatePanel.SetBounds(8, 8, Max(200, rightW - 16), Max(100, stateH - 16));
    end;
    if LblStateTitle <> nil then
      LblStateTitle.SetBounds(20, 10, 70, 26);
    if LblStateSub <> nil then
      LblStateSub.SetBounds(88, 14, Max(80, rightW - 120), 20);
    if ScrollState <> nil then
    begin
      ScrollState.Anchors := [akLeft, akTop, akRight, akBottom];
      ScrollState.AutoScroll := False;
      ScrollState.HorzScrollBar.Visible := False;
      ScrollState.VertScrollBar.Visible := False;
      ScrollState.SetBounds(12, 40, Max(80, rightW - 52), Max(48, stateH - 52));
    end;
    if StateBar <> nil then
    begin
      StateBar.Anchors := [];
      StateBar.Visible := True;
      StateBar.SetBounds(Max(90, rightW - 36), 40, 14, Max(48, stateH - 52));
    end;

    if ChoicePanel <> nil then
      ChoicePanel.SetBounds(8, 6, Max(200, rightW - 16), Max(160, RightDock.Height - 12));
    if LblChoiceTitle <> nil then
      LblChoiceTitle.SetBounds(20, 12, 200, 28);
    if LblChoiceSub <> nil then
      LblChoiceSub.SetBounds(20, 42, Max(100, rightW - 70), 20);
    if ScrollChoice <> nil then
    begin
      ScrollChoice.Anchors := [akLeft, akTop, akRight, akBottom];
      ScrollChoice.SetBounds(12, 68, Max(100, rightW - 36), Max(80, RightDock.Height - 82));
      ScrollChoice.HorzScrollBar.Visible := False;
    end;
    if ScrollFeed <> nil then
    begin
      ScrollFeed.Anchors := [akLeft, akTop, akRight, akBottom];
      ScrollFeed.SetBounds(14, 10, Max(100, mainW - 70), Max(80, feedH - 20));
      ScrollFeed.HorzScrollBar.Visible := False;
    end;
    if BtnTaskSide <> nil then
    begin
      BtnTaskSide.AutoSize := False;
      BtnTaskSide.SetBounds(mainW - 54, (feedH div 2) - 40, 44, 80);
      if FTasksView then
        BtnTaskSide.Caption := '返回'
      else
        BtnTaskSide.Caption := '任务';
      BtnTaskSide.Visible := True;
      BtnTaskSide.BringToFront;
    end;
  end
  else
  begin
    { 手机竖屏风格：顶部状态数值、中间主信息流、底部行动栏。 }
    bandH := 164;
    if h < 760 then bandH := 140;
    dockH := EnsureRange(h div 3, 250, 360);

    LeftDock.Align := alNone;
    LeftDock.SetBounds(0, 0, w, bandH);
    FeedPanel.Align := alNone;
    FeedPanel.SetBounds(0, bandH, w, Max(140, h - bandH - dockH));
    feedH := FeedPanel.Height;
    RightDock.Align := alNone;
    RightDock.SetBounds(0, h - dockH, w, dockH);

    if StatePanel <> nil then
    begin
      StatePanel.Anchors := [akLeft, akTop, akRight, akBottom];
      StatePanel.SetBounds(14, 8, Max(240, w - 28), bandH - 16);
    end;
    if LblStateTitle <> nil then
      LblStateTitle.SetBounds(20, 10, 70, 26);
    if LblStateSub <> nil then
      LblStateSub.SetBounds(88, 14, Max(120, w - 120), 20);
    if ScrollState <> nil then
    begin
      ScrollState.Anchors := [akLeft, akTop, akRight, akBottom];
      ScrollState.SetBounds(12, 40, Max(100, w - 40), Max(48, bandH - 52));
      ScrollState.VertScrollBar.Visible := False;
    end;
    if StateBar <> nil then
      StateBar.Visible := False;

    if ChoicePanel <> nil then
      ChoicePanel.SetBounds(8, 6, Max(240, w - 16), Max(180, dockH - 12));
    if LblChoiceTitle <> nil then
      LblChoiceTitle.SetBounds(20, 12, 200, 28);
    if LblChoiceSub <> nil then
      LblChoiceSub.SetBounds(20, 42, Max(100, w - 70), 20);
    if ScrollChoice <> nil then
    begin
      ScrollChoice.Anchors := [akLeft, akTop, akRight, akBottom];
      ScrollChoice.SetBounds(12, 68, Max(100, w - 40), Max(80, dockH - 82));
      ScrollChoice.HorzScrollBar.Visible := False;
    end;
    if ScrollFeed <> nil then
    begin
      ScrollFeed.Anchors := [akLeft, akTop, akRight, akBottom];
      ScrollFeed.SetBounds(14, 10, Max(100, w - 70), Max(80, feedH - 20));
      ScrollFeed.HorzScrollBar.Visible := False;
    end;
    if BtnTaskSide <> nil then
    begin
      BtnTaskSide.AutoSize := False;
      BtnTaskSide.SetBounds(w - 54, bandH + (feedH div 2) - 40, 44, 80);
      if FTasksView then
        BtnTaskSide.Caption := '返回'
      else
        BtnTaskSide.Caption := '任务';
      BtnTaskSide.Visible := True;
      BtnTaskSide.BringToFront;
    end;
  end;

  if (LeftDock <> nil) then LeftDock.Invalidate;
  if (RightDock <> nil) then RightDock.Invalidate;
end;

procedure TMainForm.ApplyStyleWindowSize;
var
  w, h, maxW, maxH: Integer;
begin
  if FSmokeMode then Exit;
  if FTabletStyle then
  begin
    Constraints.MinWidth := 860;
    Constraints.MinHeight := 760;
    w := 900;
    h := 1180;
  end
  else
  begin
    Constraints.MinWidth := 720;
    Constraints.MinHeight := 760;
    w := 820;
    h := 980;
  end;
  maxW := (Screen.WorkAreaRect.Right - Screen.WorkAreaRect.Left) - 40;
  maxH := (Screen.WorkAreaRect.Bottom - Screen.WorkAreaRect.Top) - 40;
  if (maxW > 400) and (w > maxW) then w := maxW;
  if (maxH > 400) and (h > maxH) then h := maxH;
  ClientWidth := w;
  ClientHeight := h;
  Left := Screen.WorkAreaRect.Left +
    (Screen.WorkAreaRect.Right - Screen.WorkAreaRect.Left - Width) div 2;
  Top := Screen.WorkAreaRect.Top +
    (Screen.WorkAreaRect.Bottom - Screen.WorkAreaRect.Top - Height) div 2;
  if Left < Screen.WorkAreaRect.Left then Left := Screen.WorkAreaRect.Left;
  if Top < Screen.WorkAreaRect.Top then Top := Screen.WorkAreaRect.Top;
end;

procedure TMainForm.ApplyInterfaceStyle;
begin
  ApplyStyleWindowSize;
  if (PageGame <> nil) and PageGame.Visible then
  begin
    InvalidateUiSignatures;
    LayoutGamePage;
    RefreshUI(True);
  end;
  if (PageMenu <> nil) and PageMenu.Visible then
    RefreshMenuInfo;
end;

procedure TMainForm.FormResize(Sender: TObject);
begin
  if (FSession = nil) or (not PageGame.Visible) then Exit;
  LayoutGamePage;
  if SubMenuOverlay.Visible then LayoutOverlay(SubMenuCard, SubMenuOverlay, FSession.MenuDisplayMode = 'full', 780, 350);
  if BattleOverlay.Visible then LayoutOverlay(BattleCard, BattleOverlay, True, 900, 370);
  RefreshState;
  RefreshChoices;
  RefreshFeed(False);
end;

function TMainForm.RepoRoot: string;
var
  d: string;
begin
  d := ExtractFileDir(ExtractFileDir(ParamStr(0)));
  if DirectoryExists(IncludeTrailingPathDelimiter(d) + 'demos') or
     DirectoryExists(IncludeTrailingPathDelimiter(d) + 'games') then
    Result := ExcludeTrailingPathDelimiter(d)
  else
    Result := ExcludeTrailingPathDelimiter(GetCurrentDir);
end;

function TMainForm.RecentFileName: string;
begin
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'recent.txt';
end;

procedure TMainForm.LoadRecent;
var
  raw: string;
  sl: TStringList;
  i: Integer;
  p: string;
begin
  if FRecentPaths = nil then Exit;
  FRecentPaths.Clear;
  raw := ReadRawFile(RecentFileName);
  if raw = '' then Exit;
  sl := TStringList.Create;
  try
    sl.Text := raw;
    for i := 0 to sl.Count - 1 do
    begin
      p := Trim(sl[i]);
      if p = '' then Continue;
      p := StringReplace(p, '/', PathDelim, [rfReplaceAll]);
      if (not (DirectoryExists(p) or FileExists(p))) and
         (not ((Length(p) >= 2) and (p[2] = ':'))) then
      begin
        if DirectoryExists(IncludeTrailingPathDelimiter(RepoRoot) + p) then
          p := IncludeTrailingPathDelimiter(RepoRoot) + p
        else if FileExists(IncludeTrailingPathDelimiter(RepoRoot) + p) then
          p := IncludeTrailingPathDelimiter(RepoRoot) + p;
      end;
      if DirectoryExists(p) or FileExists(p) then
        FRecentPaths.Add(ExpandFileName(p));
      if FRecentPaths.Count >= 8 then Break;
    end;
  finally
    sl.Free;
  end;
end;

procedure TMainForm.SaveRecent;
var
  i: Integer;
  raw: string;
begin
  raw := '';
  for i := 0 to FRecentPaths.Count - 1 do
  begin
    raw := raw + FRecentPaths[i] + #13#10;
  end;
  try
    WriteRawFile(RecentFileName, raw);
  except
  end;
end;

procedure TMainForm.AddRecent(const APath: string);
var
  p, t: string;
  idx: Integer;
begin
  p := ExcludeTrailingPathDelimiter(Trim(APath));
  if p = '' then Exit;
  p := ExpandFileName(p);
  t := '';
  if DirectoryExists(p) then t := ReadProjectTitle(p)
  else if FileExists(p) then t := StringReplace(ExtractFileName(p), ExtractFileExt(p), '', []);
  idx := FRecentPaths.Count - 1;
  while idx >= 0 do
  begin
    if SameText(ExpandFileName(FRecentPaths[idx]), p) then
      FRecentPaths.Delete(idx)
    else if (Trim(t) <> '') and DirectoryExists(FRecentPaths[idx]) and
            (SameText(ReadProjectTitle(FRecentPaths[idx]), t)) then
      FRecentPaths.Delete(idx);
    Dec(idx);
  end;
  FRecentPaths.Insert(0, p);
  while FRecentPaths.Count > 8 do
    FRecentPaths.Delete(FRecentPaths.Count - 1);
  SaveRecent;
end;

function TMainForm.ReadProjectTitle(const ADir: string): string;
var
  fn, raw, s: string;
  p, q: Integer;
begin
  Result := '';
  fn := IncludeTrailingPathDelimiter(ADir) + 'project.json';
  raw := ReadRawFile(fn);
  if raw = '' then
  begin
    Result := ExtractFileName(ExcludeTrailingPathDelimiter(ADir));
    Exit;
  end;
  p := Pos('"title"', raw);
  if p <= 0 then
  begin
    Result := ExtractFileName(ExcludeTrailingPathDelimiter(ADir));
    Exit;
  end;
  p := p + Length('"title"');
  while (p <= Length(raw)) and (raw[p] <> ':') do Inc(p);
  if p > Length(raw) then Exit;
  Inc(p);
  while (p <= Length(raw)) and (raw[p] <> '"') do Inc(p);
  if p > Length(raw) then Exit;
  Inc(p);
  q := p;
  while q <= Length(raw) do
  begin
    if raw[q] = '\' then Inc(q, 2)
    else if raw[q] = '"' then Break
    else Inc(q);
  end;
  if q > Length(raw) then Exit;
  s := Copy(raw, p, q - p);
  Result := s;
  if Trim(Result) = '' then
    Result := ExtractFileName(ExcludeTrailingPathDelimiter(ADir));
end;

procedure TMainForm.BuildLauncherList;
var
  bases: array[0..1] of string;
  b, base, p, title: string;
  sr: TSearchRec;
  i: Integer;

  procedure AddPath(const APath: string; ARecent: Boolean);
  var
    t, key, kind: string;
  begin
    if DirectoryExists(APath) then
    begin
      if not FileExists(IncludeTrailingPathDelimiter(APath) + 'project.json') then Exit;
      key := ExcludeTrailingPathDelimiter(ExpandFileName(APath));
      t := ReadProjectTitle(key);
      kind := ExtractFileName(key);
    end
    else if FileExists(APath) then
    begin
      key := ExpandFileName(APath);
      t := ExtractFileName(key);
      kind := '游戏包';
    end
    else
      Exit;
    if FLauncherPaths.IndexOf(key) >= 0 then Exit;
    if (Trim(t) <> '') and (FLauncherTitles.IndexOf(t) >= 0) then Exit;
    FLauncherPaths.Add(key);
    FLauncherTitles.Add(t);
    FLauncherKinds.Add(kind);
    if ARecent then
      ListLauncher.Items.Add(L('最近 · ') + t + '  [' + kind + ']')
    else
      ListLauncher.Items.Add(t + '  ·  ' + kind);
  end;

begin
  ListLauncher.Items.BeginUpdate;
  FLauncherPaths.Clear;
  FLauncherTitles.Clear;
  FLauncherKinds.Clear;
  ListLauncher.Items.Clear;
  try
    bases[0] := IncludeTrailingPathDelimiter(RepoRoot) + 'games';
    bases[1] := IncludeTrailingPathDelimiter(RepoRoot) + 'demos';
    for i := 0 to 1 do
    begin
      base := bases[i];
      if not DirectoryExists(base) then Continue;
      if FindFirst(IncludeTrailingPathDelimiter(base) + '*', faDirectory, sr) = 0 then
      begin
        try
          repeat
            if (sr.Name <> '.') and (sr.Name <> '..') and
               ((sr.Attr and faDirectory) <> 0) then
            begin
              p := IncludeTrailingPathDelimiter(base) + sr.Name;
              AddPath(p, False);
            end;
          until FindNext(sr) <> 0;
        finally
          FindClose(sr);
        end;
      end;
    end;
    for i := 0 to FRecentPaths.Count - 1 do
      AddPath(FRecentPaths[i], True);
  finally
    ListLauncher.Items.EndUpdate;
  end;
  if ListLauncher.Items.Count > 0 then
    ListLauncher.ItemIndex := 0;
end;

procedure TMainForm.ShowLauncherPage;
begin
  if not FSmokeMode then
  begin
    Constraints.MinWidth := 1180;
    Constraints.MinHeight := 740;
    ClientWidth := 1280;
    ClientHeight := 820;
  end;
  PageLauncher.Visible := True;
  PageGame.Visible := False;
  PageMenu.Visible := False;
  PageSlots.Visible := False;
  FInMenu := False;
  FInSlots := False;
  TimerPulse.Enabled := False;
  Caption := 'Z Context 运行端';
  PageLauncher.BringToFront;
end;

procedure TMainForm.ShowGamePage;
begin
  ApplyStyleWindowSize;
  FTasksView := False;
  if BtnTaskSide <> nil then BtnTaskSide.Caption := '任务';
  PageLauncher.Visible := False;
  PageMenu.Visible := False;
  PageSlots.Visible := False;
  PageGame.Visible := True;
  PageGame.BringToFront;
  LayoutGamePage;
  FInMenu := False;
  FInSlots := False;
  if FSession <> nil then
  begin
    if FSession.Title <> '' then
    begin
      Caption := FSession.Title + ' · Z Context 运行端';
      if LblHeaderGame <> nil then LblHeaderGame.Caption := FSession.Title;
    end
    else
    begin
      Caption := 'Z Context 运行端';
      if LblHeaderGame <> nil then LblHeaderGame.Caption := '运行端';
    end;
    TimerPulse.Enabled := (FSession.Engine <> nil) and (not FSmokeMode);
  end
  else
    TimerPulse.Enabled := False;
  RefreshUI(True);
  if SubMenuOverlay.Visible then LayoutOverlay(SubMenuCard, SubMenuOverlay, FSession.MenuDisplayMode = 'full', 780, 350);
  if BattleOverlay.Visible then LayoutOverlay(BattleCard, BattleOverlay, True, 900, 370);
end;

procedure TMainForm.OpenMenuPage;
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  FInMenu := True;
  FInSlots := False;
  PageGame.Visible := False;
  PageSlots.Visible := False;
  PageMenu.Visible := True;
  PageMenu.BringToFront;
  RefreshMenuInfo;
end;

procedure TMainForm.OpenSlots(ASave: Boolean);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  FSlotModeSave := ASave;
  FInMenu := True;
  FInSlots := True;
  PageGame.Visible := False;
  PageMenu.Visible := False;
  PageSlots.Visible := True;
  PageSlots.BringToFront;
  RefreshSlots;
end;

procedure TMainForm.RefreshMenuInfo;
var
  meta, s, wrappedMeta, wrappedStatus: string;
  metaLines, statusLines, wrapW: Integer;
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if FSession.Title <> '' then
    LblGameTitle.Caption := FSession.Title
  else
    LblGameTitle.Caption := L('未命名作品');
  meta := '';
  if FSession.ModuleAuthor <> '' then
    meta := L('作者：') + FSession.ModuleAuthor;
  if FSession.ModuleWeb <> '' then
  begin
    if meta <> '' then meta := meta + #13#10;
    meta := meta + L('网站：') + FSession.ModuleWeb;
  end;
  if FSession.ModuleWelcome <> '' then
  begin
    if meta <> '' then meta := meta + #13#10;
    meta := meta + FSession.ModuleWelcome;
  end;
  if meta = '' then
    meta := L('这是一个由 v2 数据与 Pascal 脚本驱动的文字对话作品。');
  wrapW := MenuInfoCard.ClientWidth - 64;
  if wrapW < 220 then wrapW := 220;
  wrappedMeta := WrapText(meta, LblGameMeta.Font, wrapW, metaLines);
  LblGameMeta.WordWrap := False;
  LblGameMeta.Caption := wrappedMeta;
  LblGameMeta.Height := metaLines * LineHeightFor(LblGameMeta.Font) + 4;

  s := Format(L('选项 %d ｜ 数值 %d ｜ 任务 %d ｜ 脚本调用 %d'),
    [FSession.ChoiceCount, FSession.OpenNumberCount, FSession.TaskCount,
     FSession.ExecutedCalls]);
  wrappedStatus := WrapText(s, LblGameStatus.Font, wrapW, statusLines);
  LblGameStatus.WordWrap := False;
  LblGameStatus.Caption := wrappedStatus;
  LblGameStatus.Height := statusLines * LineHeightFor(LblGameStatus.Font) + 4;
  LblGameStatus.Top := LblGameMeta.Top + LblGameMeta.Height + 18;

  if BtnMenuLayout <> nil then
  begin
    if FTabletStyle then
      BtnMenuLayout.Caption := L('界面风格：平板竖屏（右侧栏）')
    else
      BtnMenuLayout.Caption := L('界面风格：手机竖屏（底部栏）');
    BtnMenuLayout.Hint := L('点击切换手机竖屏 / 平板竖屏风格');
    BtnMenuLayout.Invalidate;
  end;
  BtnMenuSave.Enabled := FSession.CanSave;
  BtnMenuLoad.Enabled := FSession.CanSave;
  BtnMenuSave.Invalidate;
  BtnMenuLoad.Invalidate;
  UpdateClickHistoryUi;
end;

procedure TMainForm.RefreshSlots;
var
  i: Integer;
  btn: TFlatButton;
  exists: Boolean;
  cap: string;
  info: string;
begin
  if FSession = nil then Exit;
  if FSlotModeSave then
  begin
    LblSlotsTitle.Caption := L('保存进度');
    LblSlotsHint.Caption := L('点击一个存档位保存当前进度；如果该位置已有进度，会先询问是否覆盖。');
  end
  else
  begin
    LblSlotsTitle.Caption := L('读取进度');
    LblSlotsHint.Caption := L('点击一个已有存档位读取进度；空存档位会显示“空存档”。');
  end;
  for i := 1 to ContextRunnerSlotCount do
  begin
    btn := SlotButton(i);
    if btn = nil then Continue;
    exists := FSession.SlotExists(i);
    info := FSession.SlotInfo(i);
    if FSlotModeSave then
    begin
      if exists then
        cap := Format(L('[%d] 覆盖保存 · '), [i]) + info
      else
        cap := Format(L('[%d] 保存到空存档位 · 空存档'), [i]);
      btn.Primary := exists;
    end
    else
    begin
      if exists then
        cap := Format(L('[%d] 读取进度 · '), [i]) + info
      else
        cap := Format(L('[%d] 空存档'), [i]);
      btn.Primary := exists;
      btn.Enabled := exists;
    end;
    if FSlotModeSave then btn.Enabled := True;
    btn.Caption := cap;
    btn.Invalidate;
  end;
end;

procedure TMainForm.LoadPathAndStart(const APath: string);
var
  src: string;
begin
  if (FSession = nil) or (Trim(APath) = '') then Exit;
  src := APath;
  try
    if not FSession.LoadPath(src) then
    begin
      MessageDlg(L('无法载入作品') + LineEnding + FSession.LastError, mtError, [mbOK], 0);
      Exit;
    end;
  except
    on E: Exception do
    begin
      MessageDlg(L('无法载入作品') + LineEnding + E.Message, mtError, [mbOK], 0);
      Exit;
    end;
  end;
  if FSession.SourceName <> '' then
    AddRecent(FSession.SourceName)
  else
    AddRecent(src);
  if (FSession.Project <> nil) and (FSession.Project.Appearance <> nil) and (FAppearance <> nil) then
    FAppearance.Assign(FSession.Project.Appearance);
  FRuntimeSkin := '';
  LoadSkinBackground;
  ApplyTheme;
  InvalidateUiSignatures;
  ShowGamePage;
end;

procedure TMainForm.BtnLauncherPlayClick(Sender: TObject);
var
  idx: Integer;
begin
  idx := ListLauncher.ItemIndex;
  if (idx < 0) or (idx >= FLauncherPaths.Count) then
  begin
    LblLauncherHint.Caption := L('请先在列表中选择一个作品，或使用下方按钮打开工程或游戏包。');
    Exit;
  end;
  LoadPathAndStart(FLauncherPaths[idx]);
end;

procedure TMainForm.ListLauncherDblClick(Sender: TObject);
begin
  BtnLauncherPlayClick(Sender);
end;

procedure TMainForm.ListLauncherDrawItem(Control: TWinControl; Index: Integer;
  ARect: TRect; State: TOwnerDrawState);
var
  lb: TListBox;
  raw, title, kind, prefix: string;
  r, tr: TRect;
  bg, bd, fg, subFg: TColor;
  p: Integer;
  ts: TTextStyle;
begin
  if (Control = nil) or (Index < 0) or (Index >= TListBox(Control).Items.Count) then Exit;
  lb := TListBox(Control);
  raw := lb.Items[Index];
  if Index < FLauncherTitles.Count then
    title := FLauncherTitles[Index]
  else
    title := raw;

  if Pos('  [', raw) > 0 then
    prefix := L('最近打开')
  else
    prefix := L('本地作品');
  kind := '';
  if Index < FLauncherKinds.Count then
    kind := FLauncherKinds[Index]
  else
    p := Pos('  [', raw);
  if Trim(kind) = '' then kind := L('作品');

  if odSelected in State then
  begin
    bg := FTheme.SystemBg;
    bd := FTheme.Accent;
    fg := FTheme.Accent;
    subFg := FTheme.Muted;
  end
  else
  begin
    bg := FTheme.Card;
    bd := FTheme.Border;
    fg := FTheme.Text;
    subFg := FTheme.Muted;
  end;

  lb.Canvas.Brush.Style := bsSolid;
  lb.Canvas.Brush.Color := FTheme.Card;
  lb.Canvas.FillRect(ARect);

  r := ARect;
  InflateRect(r, -4, -5);
  lb.Canvas.Brush.Color := bg;
  lb.Canvas.Pen.Style := psSolid;
  lb.Canvas.Pen.Width := 1;
  lb.Canvas.Pen.Color := bd;
  lb.Canvas.RoundRect(r.Left, r.Top, r.Right, r.Bottom, 22, 22);

  if odSelected in State then
  begin
    lb.Canvas.Brush.Style := bsSolid;
    lb.Canvas.Brush.Color := FTheme.Accent;
    lb.Canvas.Pen.Style := psClear;
    lb.Canvas.RoundRect(r.Left + 12, r.Top + 18, r.Left + 16, r.Bottom - 18, 4, 4);
  end;

  lb.Canvas.Brush.Style := bsClear;
  lb.Canvas.Font.Name := UiFontName;
  lb.Canvas.Font.Height := -20;
  lb.Canvas.Font.Style := [fsBold];
  lb.Canvas.Font.Color := fg;
  tr := Rect(r.Left + 28, r.Top + 10, r.Right - 18, r.Top + 42);
  FillChar(ts, SizeOf(ts), 0);
  ts.Alignment := taLeftJustify;
  ts.Layout := tlCenter;
  ts.SingleLine := True;
  ts.EndEllipsis := True;
  ts.Clipping := True;
  ts.WordBreak := False;
  lb.Canvas.TextRect(tr, tr.Left, tr.Top, title, ts);

  lb.Canvas.Font.Height := -14;
  lb.Canvas.Font.Style := [];
  lb.Canvas.Font.Color := subFg;
  tr := Rect(r.Left + 28, r.Top + 42, r.Right - 18, r.Bottom - 8);
  lb.Canvas.TextRect(tr, tr.Left, tr.Top, prefix + '  ·  ' + kind, ts);
end;

procedure TMainForm.BtnThemeClick(Sender: TObject);
begin
  if FSyncingTheme then Exit;
  CycleSkin;
  if PageLauncher.Visible then
    ListLauncher.Invalidate;
  if PageMenu.Visible then
    RefreshMenuInfo;
  if PageSlots.Visible then
    RefreshSlots;
end;

procedure TMainForm.BtnMenuLayoutClick(Sender: TObject);
begin
  FTabletStyle := not FTabletStyle;
  FStateScrollPos := 0;
  ApplyInterfaceStyle;
end;

procedure TMainForm.StateBarChange(Sender: TObject);
var
  p: Integer;
begin
  if not FTabletStyle then Exit;
  p := Max(0, StateBar.Position);
  if FStateHost <> nil then
    p := EnsureRange(p, 0, Max(0, FStateHost.Height - ScrollState.ClientHeight));
  FStateScrollPos := p;
  if FStateHost <> nil then
    FStateHost.Top := -p;
end;

procedure TMainForm.UpdateClickHistoryUi;
var
  n: Integer;
  cap: string;
begin
  if BtnHistory <> nil then
  begin
    if FSession = nil then
      cap := L('历史 关')
    else if FSession.ClickHistoryEnabled then
    begin
      n := FSession.ClickHistoryCount;
      if n > 0 then
        cap := Format(L('历史 开·%d'), [n])
      else
        cap := L('历史 开');
    end
    else
      cap := L('历史 关');
    if BtnHistory.Caption <> cap then
    begin
      BtnHistory.Caption := cap;
      BtnHistory.Hint := L('点击历史记录开关：开启后自动记录每次点击、默认选择与画面变化，可导出 JSON 给 AI');
      BtnHistory.Invalidate;
    end;
  end;
  if BtnMenuHistoryExport <> nil then
  begin
    if FSession <> nil then
      n := FSession.ClickHistoryCount
    else
      n := 0;
    BtnMenuHistoryExport.Enabled := n > 0;
    BtnMenuHistoryExport.Caption := Format(L('导出点击历史 JSON…（%d 条）'), [n]);
    BtnMenuHistoryExport.Invalidate;
  end;
  if BtnMenuHistoryClear <> nil then
  begin
    if FSession <> nil then
      n := FSession.ClickHistoryCount
    else
      n := 0;
    BtnMenuHistoryClear.Enabled := n > 0;
    BtnMenuHistoryClear.Invalidate;
  end;
end;

procedure TMainForm.BtnHistoryClick(Sender: TObject);
begin
  if FSession = nil then Exit;
  FSession.SetClickHistoryEnabled(not FSession.ClickHistoryEnabled);
  UpdateClickHistoryUi;
  if FSession.ClickHistoryEnabled then
    ShowMessage(L('点击历史已开启：之后每次点击按钮、默认选择与画面变化都会自动记录。'))
  else
    ShowMessage(L('点击历史已关闭：已记录内容仍然保留，可在菜单中导出或清空。'));
end;

procedure TMainForm.BtnSoundClick(Sender: TObject);
begin
  FSoundEnabled := not FSoundEnabled;
  if FAudio <> nil then
    FAudio.SetEnabled(FSoundEnabled);
  if not FSoundEnabled then
  begin
    FCurrentBgm := '';
  end
  else
  begin
    if (FDesiredBgm <> '') and (FAudio <> nil) and FileExists(FDesiredBgm) then
    begin
      FAudio.PlayMusic(FDesiredBgm);
      FCurrentBgm := FDesiredBgm;
    end;
    PlayUiClick;
  end;
  SyncThemeChecks(FDarkTheme);
  if BtnSound <> nil then BtnSound.Invalidate;
end;

procedure TMainForm.BtnOpenProjectClick(Sender: TObject);
begin
  DlgOpenProject.InitialDir := RepoRoot;
  if DlgOpenProject.Execute then
    LoadPathAndStart(DlgOpenProject.FileName);
end;

procedure TMainForm.BtnOpenPackageClick(Sender: TObject);
begin
  DlgOpenPackage.InitialDir := RepoRoot;
  if DlgOpenPackage.Execute then
    LoadPathAndStart(DlgOpenPackage.FileName);
end;

procedure TMainForm.BtnMenuClick(Sender: TObject);
begin
  OpenMenuPage;
end;

procedure TMainForm.LblCurrentTaskClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if FSession.ToggleCurrentTaskCard then
    RefreshUI(False)
  else
    Beep;
end;

procedure TMainForm.BtnMenuBackClick(Sender: TObject);
begin
  ShowGamePage;
end;

procedure TMainForm.BtnMenuRestartClick(Sender: TObject);
var
  src: string;
begin
  if (FSession = nil) or (FSession.SourceName = '') then Exit;
  if MessageDlg(L('确定重新开始当前作品吗？未存档的进度会丢失。'),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  src := FSession.SourceName;
  if FSession.LoadPath(src) then
  begin
    InvalidateUiSignatures;
    ShowGamePage;
  end
  else
    MessageDlg(L('重新开始失败') + LineEnding + FSession.LastError,
      mtError, [mbOK], 0);
end;

procedure TMainForm.BtnMenuSaveClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  // PC 端固定使用 1 号存档直接保存，不再弹出存档位页面。
  if FSession.SlotExists(1) then
  begin
    if MessageDlg(L('固定存档已有进度：') + LineEnding + FSession.SlotInfo(1) +
      LineEnding + LineEnding + L('确定要覆盖这个固定存档吗？'),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  end;
  if FSession.SaveSlot(1) then
  begin
    ShowGamePage;
    MessageDlg(L('进度已保存到固定存档。'), mtInformation, [mbOK], 0);
  end
  else
    MessageDlg(L('保存进度失败') + LineEnding + FSession.LastError,
      mtError, [mbOK], 0);
end;

procedure TMainForm.BtnMenuLoadClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  // PC 端直接从固定存档读取，不再弹出存档位页面。
  if not FSession.SlotExists(1) then
  begin
    MessageDlg(L('还没有固定存档，请先保存一次进度。'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if FSession.LoadSlot(1) then
  begin
    InvalidateUiSignatures;
    ShowGamePage;
  end
  else
    MessageDlg(L('读取进度失败') + LineEnding + FSession.LastError,
      mtError, [mbOK], 0);
end;

procedure TMainForm.BtnMenuTasksClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if FSession.ShowAllDisplayTasks = 0 then
  begin
    MessageDlg(L('当前作品没有显示中的任务。'), mtInformation, [mbOK], 0);
    Exit;
  end;
  InvalidateUiSignatures;
  ShowGamePage;
end;

procedure TMainForm.BtnTaskSideClick(Sender: TObject);
begin
  if FSession = nil then Exit;
  FTasksView := not FTasksView;
  FLastFeedVersion := -1;
  LayoutGamePage;
  RefreshFeed(True);
end;

procedure TMainForm.BtnMenuClearClick(Sender: TObject);
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  FSession.ClearScreen;
  InvalidateUiSignatures;
  ShowGamePage;
end;

procedure TMainForm.BtnMenuHistoryExportClick(Sender: TObject);
var
  name: string;
begin
  if FSession = nil then Exit;
  if FSession.ClickHistoryCount <= 0 then
  begin
    ShowMessage(L('暂无点击历史。请先点击顶部的“历史”按钮开启记录，再点击游戏按钮。'));
    Exit;
  end;
  name := FSession.Title;
  name := StringReplace(name, '\', '_', [rfReplaceAll]);
  name := StringReplace(name, '/', '_', [rfReplaceAll]);
  name := StringReplace(name, ':', '_', [rfReplaceAll]);
  name := StringReplace(name, '*', '_', [rfReplaceAll]);
  name := StringReplace(name, '?', '_', [rfReplaceAll]);
  name := StringReplace(name, '"', '_', [rfReplaceAll]);
  name := StringReplace(name, '<', '_', [rfReplaceAll]);
  name := StringReplace(name, '>', '_', [rfReplaceAll]);
  name := StringReplace(name, '|', '_', [rfReplaceAll]);
  if Trim(name) = '' then name := 'game';
  if DirectoryExists(FSession.ProjectDir) then
    DlgSaveHistory.InitialDir := FSession.ProjectDir;
  DlgSaveHistory.FileName := '点击历史_' + name + '.json';
  if not DlgSaveHistory.Execute then Exit;
  if FSession.SaveClickHistory(DlgSaveHistory.FileName) then
    ShowMessage(Format(L('点击历史已导出：%s'), [DlgSaveHistory.FileName]))
  else
    MessageDlg(L('导出点击历史失败') + LineEnding + FSession.LastError, mtError, [mbOK], 0);
end;

procedure TMainForm.BtnMenuHistoryClearClick(Sender: TObject);
begin
  if FSession = nil then Exit;
  if FSession.ClickHistoryCount <= 0 then
  begin
    ShowMessage(L('当前没有已记录的点击历史。'));
    Exit;
  end;
  if MessageDlg(L('确定清空已记录的全部点击历史吗？此操作不可恢复。'),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  FSession.ClearClickHistory;
  UpdateClickHistoryUi;
  ShowMessage(L('点击历史已清空。'));
end;

procedure TMainForm.BtnMenuQuitClick(Sender: TObject);
begin
  if MessageDlg(L('确定要退出当前游戏并返回启动页吗？未保存的进度会丢失。'),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
  ShowLauncherPage;
  BuildLauncherList;
end;

procedure TMainForm.BtnSlotsBackClick(Sender: TObject);
begin
  PageSlots.Visible := False;
  FInSlots := False;
  PageMenu.Visible := True;
  PageMenu.BringToFront;
  FInMenu := True;
  RefreshMenuInfo;
end;

procedure TMainForm.SlotBtnClick(Sender: TObject);
var
  n: Integer;
  info: string;
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if Sender is TControl then
    n := TControl(Sender).Tag
  else
    Exit;
  if (n < 1) or (n > ContextRunnerSlotCount) then Exit;

  if FSlotModeSave then
  begin
    if FSession.SlotExists(n) then
    begin
      info := FSession.SlotInfo(n);
      if MessageDlg(Format(L('存档位 %d 已经有进度：'), [n]) + LineEnding + info +
        LineEnding + LineEnding + L('确定要覆盖这个进度吗？'),
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    end;
    if FSession.SaveSlot(n) then
    begin
      RefreshSlots;
      LblSlotsHint.Caption := Format(L('进度已经保存到存档位 %d。'), [n]);
    end
    else
      MessageDlg(L('保存进度失败') + LineEnding + FSession.LastError,
        mtError, [mbOK], 0);
  end
  else
  begin
    if not FSession.SlotExists(n) then
    begin
      MessageDlg(L('空存档'), mtInformation, [mbOK], 0);
      Exit;
    end;
    if FSession.LoadSlot(n) then
    begin
      InvalidateUiSignatures;
      ShowGamePage;
    end
    else
      MessageDlg(L('读取进度失败') + LineEnding + FSession.LastError,
        mtError, [mbOK], 0);
  end;
end;

procedure TMainForm.RefreshUI(AForceFeed: Boolean);
begin
  if FSession = nil then Exit;
  if FSession.FullscreenNoticeSeq > FLastFullscreenNoticeSeq then
  begin
    FLastFullscreenNoticeSeq := FSession.FullscreenNoticeSeq;
    ShowToastMsg('全屏模式下不能发送滚动信息');
  end;
  RefreshHeader;
  RefreshState;
  RefreshChoices;
  RefreshFeed(AForceFeed);
  RefreshSubMenu;
  RefreshBattle;
  ProcessAudioCues;
end;

procedure TMainForm.RefreshHeader;
var
  s: string;
begin
  UpdateClickHistoryUi;
  if (FSession = nil) or (FSession.Engine = nil) then
  begin
    LblCurrentTask.Caption := L('暂无任务');
    Exit;
  end;
  s := Trim(FSession.CurrentTaskText);
  if s = '' then
  begin
    s := Trim(FSession.HeaderText);
    if s = '' then
      s := L('暂无任务');
  end;
  if s <> FLastHeaderSig then
  begin
    FLastHeaderSig := s;
    LblCurrentTask.Caption := s;
    LblCurrentTask.Hint := s;
    LblCurrentTask.ShowHint := True;
    LblCurrentTask.Cursor := crHandPoint;
  end;
end;

procedure TMainForm.RefreshState;
var
  sig, structSig, group, name, val, lastGroup, mode: string;
  i, j, x, y, tileW, tileH, tileX, tileY, tileHits: Integer;
  tile: TNumberTile;
  host: TPanel;
  ownerCtl: TWinControl;
  needH: Integer;
  lblName: TLabel;
  fBold: TFont;
  clickable: Boolean;
  ratio: Double;
  isOn: Boolean;
begin
  if (FSession = nil) or (FSession.Engine = nil) then
  begin
    FStateHost := nil;
    ClearChildren(ScrollState);
    FLastStateSig := #1;
    Exit;
  end;

  sig := IntToStr(ScrollState.ClientWidth) + #1 + IntToStr(ScrollState.ClientHeight) + #1;
  structSig := sig + IntToStr(FSession.OpenNumberCount) + #1;
  for i := 0 to FSession.OpenNumberCount - 1 do
  begin
    sig := sig + FSession.OpenNumberGroup(i) + #1 + FSession.OpenNumberName(i) + #1 +
      FSession.OpenNumberValue(i) + #1 + FSession.OpenNumberDisplay(i) + #1 +
      FloatToStr(FSession.OpenNumberRatio(i)) + #1 +
      BoolToStr(FSession.OpenNumberIsOn(i), True) + #1 +
      FSession.OpenNumberImageOn(i) + #1 + FSession.OpenNumberImageOff(i) + #1 +
      FSession.OpenNumberOnText(i) + #1 + FSession.OpenNumberOffText(i) + #1 +
      BoolToStr(FSession.OpenNumberClickable(i), True) + #1;
    structSig := structSig + FSession.OpenNumberGroup(i) + #1 + FSession.OpenNumberName(i) + #1 +
      FSession.OpenNumberDisplay(i) + #1 +
      FSession.OpenNumberImageOn(i) + #1 + FSession.OpenNumberImageOff(i) + #1 +
      FSession.OpenNumberOnText(i) + #1 + FSession.OpenNumberOffText(i) + #1 +
      FSession.OpenNumberDesc(i) + #1 +
      BoolToStr(FSession.OpenNumberClickable(i), True) + #1;
  end;
  if sig = FLastStateSig then Exit;
  { 高频进度刷新时只更新现有数值瓦片的数值/比例/开关，不销毁重建整块状态区。 }
  if (structSig = FLastStateStructSig) and (FSession.OpenNumberCount > 0) then
  begin
    if FTabletStyle then
      ownerCtl := FStateHost
    else
      ownerCtl := ScrollState;
    if ownerCtl <> nil then
    begin
      tileHits := 0;
      for j := 0 to ownerCtl.ControlCount - 1 do
        if ownerCtl.Controls[j] is TNumberTile then
        begin
          tile := TNumberTile(ownerCtl.Controls[j]);
          i := tile.Tag;
          if (i >= 0) and (i < FSession.OpenNumberCount) then
          begin
            tile.Configure(FTheme, FSession.OpenNumberDisplay(i),
              FSession.OpenNumberName(i), FSession.OpenNumberValue(i),
              FSession.OpenNumberRatio(i), FSession.OpenNumberIsOn(i),
              FSession.OpenNumberOnText(i), FSession.OpenNumberOffText(i),
              FSession.OpenNumberImageOn(i), FSession.OpenNumberImageOff(i),
              FSession.OpenNumberDesc(i), FSession.OpenNumberClickable(i));
            Inc(tileHits);
          end;
        end;
      if tileHits = FSession.OpenNumberCount then
      begin
        FLastStateSig := sig;
        Exit;
      end;
    end;
  end;
  FLastStateSig := sig;
  FLastStateStructSig := structSig;

  { 先在旧子控件仍在时把滚动位置归零，避免清空后设置 Position 触发 ScrollBy 把新宿主搬走。 }
  FStateHost := nil;
  ScrollState.VertScrollBar.Position := 0;
  ScrollState.HorzScrollBar.Position := 0;
  ClearChildren(ScrollState);
  { 所有状态卡片放进单一宿主面板，由 TScrollBox 只移动这一个子控件。
    宿主尺寸必须在创建子控件之前一次定好：LCL 在已有子控件时缩放父面板会按比例重排子坐标。 }
  tileH := 66;
  needH := 4;
  lastGroup := '';
  for i := 0 to FSession.OpenNumberCount - 1 do
  begin
    group := FSession.OpenNumberGroup(i);
    if (i = 0) or (group <> lastGroup) then
    begin
      if i > 0 then Inc(needH, 10);
      Inc(needH, 24);
      lastGroup := group;
    end;
    Inc(needH, tileH + 8);
  end;
  host := nil;
  if FTabletStyle then
  begin
    host := TPanel.Create(ScrollState);
    host.Parent := ScrollState;
    host.BevelOuter := bvNone;
    host.Anchors := [];
    host.SetBounds(0, 0, Max(100, ScrollState.ClientWidth), Max(10, needH + 4));
    ownerCtl := host;
  end
  else
    ownerCtl := ScrollState;
  x := 4;
  y := 4;
  lastGroup := '';
  for i := 0 to FSession.OpenNumberCount - 1 do
  begin
    group := FSession.OpenNumberGroup(i);
    if (i = 0) or (group <> lastGroup) then
    begin
      if i > 0 then
      begin
        if FTabletStyle then Inc(y, 10) else Inc(x, 10);
      end;
      fBold := MakeFont(11, True, False, False, FTheme.Accent);
      try
        if FTabletStyle then
          lblName := MakeWrappedLabel(ownerCtl, 4, y,
            Max(120, ownerCtl.ClientWidth - 12), group, fBold, FTheme.Accent)
        else
          lblName := MakeWrappedLabel(ownerCtl, x, 0, 160, group, fBold, FTheme.Accent);
        lblName.Tag := -1;
        lblName.Transparent := True;
      finally
        fBold.Free;
      end;
      if FTabletStyle then Inc(y, 24);
      lastGroup := group;
    end;

    clickable := FSession.OpenNumberClickable(i);
    name := FSession.OpenNumberName(i);
    val := FSession.OpenNumberValue(i);
    mode := FSession.OpenNumberDisplay(i);
    ratio := FSession.OpenNumberRatio(i);
    isOn := FSession.OpenNumberIsOn(i);
    if FTabletStyle then
      tileW := Max(120, ownerCtl.ClientWidth - 12)
    else if mode = 'progress' then tileW := 204
    else if mode = 'pie' then tileW := 196
    else if mode = 'toggle' then tileW := 204
    else if mode = 'image' then tileW := 214
    else tileW := 156;

    if FTabletStyle then
    begin
      tileX := 4;
      tileY := y;
    end
    else
    begin
      tileX := x;
      tileY := 22;
    end;
    tile := TNumberTile.Create(ownerCtl);
    tile.Parent := ownerCtl;
    tile.Anchors := [];
    tile.SetBounds(tileX, tileY, tileW, tileH);
    tile.Tag := i;
    if FSession <> nil then tile.ImageRoot := FSession.ProjectDir;
    tile.Configure(FTheme, mode, name, val, ratio, isOn,
      FSession.OpenNumberOnText(i), FSession.OpenNumberOffText(i),
      FSession.OpenNumberImageOn(i), FSession.OpenNumberImageOff(i),
      FSession.OpenNumberDesc(i), clickable);
    if clickable then
      tile.OnClick := StateNumberClick;
    if FTabletStyle then
      Inc(y, tileH + 8)
    else
      Inc(x, tileW + 8);
  end;
  if FSession.OpenNumberCount = 0 then
  begin
    fBold := MakeFont(11, False, False, False, FTheme.Muted);
    try
      if FTabletStyle then
        lblName := MakeWrappedLabel(ownerCtl, 8, 18,
          Max(120, ownerCtl.ClientWidth - 16), L('暂时没有显示中的状态数值'),
          fBold, FTheme.Muted)
      else
        lblName := MakeWrappedLabel(ownerCtl, 8, 18,
          Max(120, ownerCtl.ClientWidth - 16), L('暂时没有显示中的状态数值'),
          fBold, FTheme.Muted);
      lblName.Tag := -1;
      lblName.Transparent := True;
    finally
      fBold.Free;
    end;
  end;
  if FTabletStyle then
  begin
    { 平板状态区使用独立竖向滚动条，不用 TScrollBox 自带滚动：只移动单一宿主面板，避免 LCL 滚动改写子卡片坐标。 }
    ScrollState.AutoScroll := False;
    ScrollState.HorzScrollBar.Visible := False;
    ScrollState.VertScrollBar.Visible := False;
    FStateHost := host;
    if StateBar <> nil then
    begin
      StateBar.Visible := host.Height > ScrollState.ClientHeight;
      StateBar.Enabled := StateBar.Visible;
      if StateBar.Visible then
      begin
        FStateScrollPos := EnsureRange(FStateScrollPos, 0, Max(0, host.Height - ScrollState.ClientHeight));
        StateBar.Min := 0;
        StateBar.Max := Max(1, host.Height);
        StateBar.PageSize := Max(1, ScrollState.ClientHeight);
        StateBar.Position := FStateScrollPos;
      end
      else
      begin
        FStateScrollPos := 0;
        StateBar.Position := 0;
      end;
    end;
    host.Left := 0;
    host.Top := -FStateScrollPos;
  end
  else
  begin
    FStateHost := nil;
    if StateBar <> nil then
      StateBar.Visible := False;
    ScrollState.HorzScrollBar.Range := x + 8;
    ScrollState.HorzScrollBar.Page := Max(20, ScrollState.ClientWidth);
    ScrollState.HorzScrollBar.Visible := (x + 8) > ScrollState.ClientWidth;
    ScrollState.VertScrollBar.Range := tileH + 32;
    ScrollState.VertScrollBar.Visible := False;
  end;
end;

procedure TMainForm.RefreshChoices;
var
  sig, cap, detail, hintText, resDir: string;
  i, idx, y, w, h, availW, capLines, detLines, capH, detH, minH, cnt: Integer;
  cols, col, rowH, gapX, rowCountInRow, baseFontSize: Integer;
  scale: Double;
  b: TFlatButton;
  lbl: TLabel;
  f, df: TFont;
  rowXs: array[0..2] of Integer;
  rowWs: array[0..2] of Integer;
begin
  if (FSession = nil) or (FSession.Engine = nil) then
  begin
    ClearChildren(ScrollChoice);
    FLastChoiceSig := #1;
    Exit;
  end;
  cols := 1;
  cols := EnsureRange(FSession.ChoiceColumns, 1, 3);
  if (cols <= 0) and (FAppearance <> nil) then cols := EnsureRange(FAppearance.ChoiceColumns, 1, 3);
  sig := IntToStr(ScrollChoice.ClientWidth) + #1 + IntToStr(cols) + #1;
  for i := 0 to FSession.ChoiceCount - 1 do
    sig := sig + FSession.ChoiceText(i) + #1 + FSession.ChoiceDetail(i) + #1 +
      FSession.ChoiceCanvas(i) + #1;
  if sig = FLastChoiceSig then Exit;
  FLastChoiceSig := sig;

  ClearChildren(ScrollChoice);
  w := ScrollChoice.ClientWidth - 12;
  if w < 100 then w := 100;
  y := 4;
  cnt := FSession.ChoiceCount;
  if (cnt <= 1) or (cols > cnt) then cols := 1;
  if cnt > 1 then cols := Min(cols, cnt);
  if cols < 1 then cols := 1;
  gapX := 6;
  scale := (FAppearance.ButtonScale / 100.0);
  if scale < 0.70 then scale := 0.70;
  if scale > 1.0 then scale := 1.0;
  if cols > 1 then
    scale := Max(0.78, scale * 0.94)
  else if cnt > 8 then scale := Max(0.70, scale * 0.90)
  else if cnt > 5 then scale := Max(0.76, scale * 0.95);
  minH := FAppearance.MinButtonHeight;
  if minH < 44 then minH := 44;
  if minH > 72 then minH := 72;
  if cnt > 5 then
  begin
    if cols > 1 then
      hintText := Format(L('共 %d 项 · 每行 %d 个 · 点选 / 上下拖动'), [cnt, cols])
    else
      hintText := Format(L('共 %d 项 · 点选 / 上下拖动'), [cnt]);
    f := MakeFont(10, False, False, False, FTheme.Muted);
    try
      lbl := MakeWrappedLabel(ScrollChoice, 8, y, w - 16, hintText, f, FTheme.Muted);
      lbl.Tag := -1;
      lbl.Anchors := [akLeft, akTop, akRight];
      Inc(y, lbl.Height + 4);
    finally
      f.Free;
    end;
  end;
  resDir := FSession.ProjectDir;
  i := 0;
  while i < cnt do
  begin
    rowCountInRow := Min(cols, cnt - i);
    rowH := 0;
    for col := 0 to rowCountInRow - 1 do
    begin
      idx := i + col;
      if cols = 1 then
      begin
        rowXs[col] := 4;
        rowWs[col] := w;
      end
      else
      begin
        rowWs[col] := (w - gapX * (cols - 1)) div cols;
        rowXs[col] := 4 + col * (rowWs[col] + gapX) +
          ((w - (rowWs[col] * cols + gapX * (cols - 1))) div 2);
      end;
      cap := Trim(FSession.ChoiceText(idx));
      if cap = '' then
        cap := L('（继续）');
      detail := Trim(FSession.ChoiceDetail(idx));
      b := TFlatButton.Create(ScrollChoice);
      b.Parent := ScrollChoice;
      if cols = 1 then
        b.Anchors := [akLeft, akTop, akRight]
      else
        b.Anchors := [akLeft, akTop];
      baseFontSize := IfThen(cols >= 3, 15, IfThen(cols = 2, 16, 18));
      b.Font.Height := -Max(13, Round(baseFontSize * scale));
      b.Font.Style := [fsBold];
      b.Caption := cap;
      b.Detail := detail;
      b.Tag := idx;
      b.Primary := cnt = 1;
      b.ShowHint := detail <> '';
      b.Hint := detail;
      b.TabOrder := idx;
      b.ApplyTheme(FTheme);
      b.SetCanvasSpec(FSession.ChoiceCanvas(idx), 'choice:' + IntToStr(idx),
        resDir, HandleCanvasAction);
      availW := rowWs[col] - 24;
      if availW < 50 then availW := 50;
      if b.HasCanvas then
      begin
        h := b.DesiredCanvasHeight(IfThen(cols > 1, 48, minH));
        if detail <> '' then b.CaptionAreaHeight := 0;
      end
      else if detail <> '' then
      begin
        WrapText(cap, b.Font, availW, capLines);
        capH := capLines * LineHeightFor(b.Font);
        df := MakeFont(11, False, False, False, FTheme.Muted);
        df.Height := -Max(10, Round(IfThen(cols > 1, 12, 14) * scale));
        try
          WrapText(detail, df, availW, detLines);
          detH := detLines * LineHeightFor(df);
          if detLines >= 2 then detH := detH + LineHeightFor(df);
        finally
          df.Free;
        end;
        b.CaptionAreaHeight := capH + 2;
        h := 8 + capH + 2 + 1 + detH + 8;
        if h < Max(minH, Round(IfThen(cols > 1, 50, 60) * scale)) then
          h := Max(minH, Round(IfThen(cols > 1, 50, 60) * scale));
      end
      else
      begin
        WrapText(cap, b.Font, availW, capLines);
        capH := capLines * LineHeightFor(b.Font);
        b.CaptionAreaHeight := 0;
        h := 18 + capH;
        if h < minH then h := minH;
      end;
      b.SetBounds(rowXs[col], y, rowWs[col], h);
      b.OnClick := ChoiceBtnClick;
      b.DragScrollBox := ScrollChoice;
      if h > rowH then rowH := h;
    end;
    { 每个按钮保留按自身文字计算的高度，不做矩阵等高拉伸；下一行从本行最高按钮之后开始。 }
    Inc(y, rowH + Max(6, Round(8 * scale)));
    Inc(i, rowCountInRow);
  end;
  if FSession.ChoiceCount = 0 then
  begin
    f := MakeFont(12, False, False, False, FTheme.Muted);
    try
      lbl := MakeWrappedLabel(ScrollChoice, 10, 10, w - 4,
        L('当前没有可用的行动按钮。可以打开系统选单读取进度、重新开始或退出。'),
        f, FTheme.Muted);
      lbl.Tag := -1;
      Inc(y, lbl.Height + 16);
    finally
      f.Free;
    end;
  end;
  ScrollChoice.VertScrollBar.Range := y + 8;
  ScrollChoice.VertScrollBar.Increment := 36;
  ScrollChoice.HorzScrollBar.Visible := False;
  ScrollChoice.VertScrollBar.Visible := (y + 8) > ScrollChoice.ClientHeight;
  if ScrollChoice.VertScrollBar.Position > 0 then
    ScrollChoice.VertScrollBar.Position := 0;
end;

function TMainForm.BuildTaskListRow(ATaskIndex, ATop, AWidth: Integer): Integer;
const
  Pad = 14;
var
  txt, body: string;
  prog, innerW, y, h, barW, lineH: Integer;
  f, f2: TFont;
  p: TCardPanel;
  lbl: TLabel;
  barBg, barFill: TPanel;
begin
  Result := 0;
  if (FSession = nil) or (ATaskIndex < 0) or (ATaskIndex >= FSession.TaskCount) then Exit;
  if not FSession.TaskStarted(ATaskIndex) then Exit;
  txt := FSession.TaskText(ATaskIndex);
  body := FSession.TaskDetail(ATaskIndex);
  prog := 0;
  if Pos('已完成', txt) > 0 then prog := 100
  else if Pos('进行中', txt) > 0 then prog := 50;
  innerW := AWidth - Pad * 2;
  if innerW < 80 then innerW := 80;
  f2 := MakeFont(14, True, False, False, FTheme.Accent);
  f := MakeFont(12, False, False, False, FTheme.Muted);
  try
    WrapText(txt, f2, innerW, y);
    h := Pad + y * LineHeightFor(f2) + 2 + 8 + 12 + 8;
    if Trim(body) <> '' then
    begin
      WrapText(body, f, innerW, y);
      h := h + y * LineHeightFor(f) + 2;
    end;
    h := h + Pad;
    if h < 76 then h := 76;
    p := TCardPanel.Create(ScrollFeed);
    p.Parent := ScrollFeed;
    p.BevelOuter := bvNone;
    p.ParentBackground := False;
    p.Color := FTheme.TaskBg;
    p.Anchors := [akLeft, akTop, akRight];
    p.CornerRadius := 14;
    p.StrokeColor := FTheme.Border;
    p.SetBounds(8, ATop, AWidth, h);
    lbl := MakeWrappedLabel(p, Pad, Pad - 2, innerW, txt, f2, FTheme.Accent);
    lbl.Tag := -1;
    y := Pad + lbl.Height + 8;
    barW := innerW - 4;
    if barW < 40 then barW := 40;
    barBg := TPanel.Create(p);
    barBg.Parent := p;
    barBg.BevelOuter := bvNone;
    barBg.ParentBackground := False;
    barBg.Color := FTheme.Border;
    barBg.SetBounds(Pad, y, barW, 10);
    barFill := TPanel.Create(p);
    barFill.Parent := p;
    barFill.BevelOuter := bvNone;
    barFill.ParentBackground := False;
    barFill.Color := FTheme.Accent;
    barFill.SetBounds(Pad, y, (barW * prog) div 100, 10);
    Inc(y, 18);
    if Trim(body) <> '' then
    begin
      lbl := MakeWrappedLabel(p, Pad, y, innerW, body, f, FTheme.Muted);
      lbl.Tag := -1;
    end;
    Result := h + 12;
  finally
    f.Free;
    f2.Free;
  end;
end;

function TMainForm.BuildFeedRow(AIndex, ATop, AWidth: Integer): Integer;
const
  Pad = 12;
var
  it: TContextFeedItem;
  p: TCardPanel;
  accentBar, barBg, barFill: TPanel;
  lbl, lbl2, lbl3, lblPlay: TLabel;
  img: TImage;
  f, f2: TFont;
  txt, title, body, norm, full: string;
  kind: TContextFeedKind;
  style: TContextFeedStyle;
  y, innerW, h, prog, barW, imgW, imgH, imgX: Integer;
  textLeft, textW: Integer;
  clickable, isImageClick: Boolean;

  procedure StylePanel(APanel: TCardPanel; AColor: TColor);
  begin
    APanel.BevelOuter := bvNone;
    APanel.ParentBackground := False;
    APanel.Color := AColor;
    APanel.Anchors := [akLeft, akTop, akRight];
    APanel.CornerRadius := 14;
    APanel.StrokeColor := FTheme.Border;
  end;

  procedure MakeClickable(AControl: TControl);
  begin
    AControl.Tag := AIndex;
    AControl.Cursor := crHandPoint;
    AControl.OnClick := FeedClickLabelClick;
  end;

begin
  Result := 0;
  if (FSession = nil) or (AIndex < 0) or (AIndex >= FSession.FeedCount) then Exit;
  it := FSession.FeedItem(AIndex);
  if it = nil then Exit;
  kind := it.Kind;
  style := it.Style;
  innerW := AWidth - Pad * 2;
  if innerW < 80 then innerW := 80;

  if kind = cfkText then
  begin
    txt := it.Text;
    if txt = '' then
    begin
      Result := 4;
      Exit;
    end;
    norm := StringReplace(txt, #13#10, #10, [rfReplaceAll]);
    norm := StringReplace(norm, #13, #10, [rfReplaceAll]);

    if style = cfsScene then
    begin
      title := '';
      body := norm;
      y := Pos(#10, norm);
      if y > 0 then
      begin
        title := Copy(norm, 1, y - 1);
        body := Copy(norm, y + 1, MaxInt);
      end;
      f := MakeFont(13, False, False, False, FTheme.Text);
      f2 := MakeFont(18, True, False, False, FTheme.Text);
      try
        h := Pad;
        if title <> '' then
        begin
          lbl := nil;
          // compute wrapped height without a label
          WrapText(title, f2, innerW, y);
          h := h + y * LineHeightFor(f2) + 2 + 6;
        end;
        if Trim(body) <> '' then
        begin
          WrapText(body, f, innerW, y);
          h := h + y * LineHeightFor(f) + 2;
        end;
        h := h + Pad;
        if h < 44 then h := 44;

        p := TCardPanel.Create(ScrollFeed);
        p.Parent := ScrollFeed;
        StylePanel(p, FTheme.Card);
        p.SetBounds(8, ATop, AWidth, h);

        accentBar := TPanel.Create(p);
        accentBar.Parent := p;
        accentBar.BevelOuter := bvNone;
        accentBar.ParentBackground := False;
        accentBar.Color := FTheme.Accent;
        accentBar.SetBounds(16, 16, 4, h - 32);
        accentBar.Anchors := [akLeft, akTop, akBottom];

        y := Pad;
        if title <> '' then
        begin
          lbl := MakeWrappedLabel(p, Pad + 14, y, innerW - 14, title, f2, FTheme.Text);
          lbl.Tag := -1;
          Inc(y, lbl.Height + 6);
        end;
        if Trim(body) <> '' then
        begin
          lbl := MakeWrappedLabel(p, Pad + 14, y, innerW - 14, body, f, FTheme.Text);
          lbl.Tag := -1;
        end;
        Result := h + 10;
      finally
        f.Free;
        f2.Free;
      end;
      Exit;
    end;

    if style = cfsHeader then
    begin
      f := MakeFont(14, True, False, False, FTheme.Accent);
      try
        txt := StringReplace(norm, #10, #13#10, [rfReplaceAll]);
        lbl := MakeWrappedLabel(ScrollFeed, 12, ATop, AWidth - 24, txt, f, FTheme.Accent);
        lbl.Tag := -1;
        Result := lbl.Height + 8;
      finally
        f.Free;
      end;
      Exit;
    end;

    if style = cfsFooter then
    begin
      f := MakeFont(12, False, True, False, FTheme.Muted);
      try
        txt := StringReplace(norm, #10, #13#10, [rfReplaceAll]);
        lbl := MakeWrappedLabel(ScrollFeed, 12, ATop, AWidth - 24, txt, f, FTheme.Muted, taCenter);
        lbl.Tag := -1;
        Result := lbl.Height + 8;
      finally
        f.Free;
      end;
      Exit;
    end;

    if style = cfsNumberInfo then
    begin
      f := MakeFont(12, False, False, False, FTheme.Muted);
      f2 := MakeFont(12, True, False, False, FTheme.Text);
      try
        txt := StringReplace(norm, #10, #13#10, [rfReplaceAll]);
        WrapText(txt, f, innerW, y);
        h := Pad + y * LineHeightFor(f) + 2 + Pad;
        p := TCardPanel.Create(ScrollFeed);
        p.Parent := ScrollFeed;
        StylePanel(p, FTheme.Card);
        p.SetBounds(8, ATop, AWidth, h);
        lbl := MakeWrappedLabel(p, Pad, Pad, innerW, txt, f, FTheme.Muted);
        lbl.Tag := -1;
        Result := h + 8;
      finally
        f.Free;
        f2.Free;
      end;
      Exit;
    end;

    if style = cfsSystem then
    begin
      f := MakeFont(12, True, False, False, FTheme.Accent);
      try
        txt := StringReplace(norm, #10, #13#10, [rfReplaceAll]);
        WrapText(txt, f, innerW, y);
        h := Pad + y * LineHeightFor(f) + 2 + Pad - 2;
        p := TCardPanel.Create(ScrollFeed);
        p.Parent := ScrollFeed;
        StylePanel(p, FTheme.SystemBg);
        p.SetBounds(8, ATop, AWidth, h);
        lbl := MakeWrappedLabel(p, Pad, Pad - 2, innerW, txt, f, FTheme.Accent);
        lbl.Tag := -1;
        Result := h + 8;
      finally
        f.Free;
      end;
      Exit;
    end;

    { normal text }
    f := MakeFont(12, False, False, False, FTheme.Text);
    try
      txt := StringReplace(norm, #10, #13#10, [rfReplaceAll]);
      WrapText(txt, f, AWidth - 16, y);
      h := y * LineHeightFor(f) + 4;
      p := TCardPanel.Create(ScrollFeed);
      p.Parent := ScrollFeed;
      StylePanel(p, FTheme.FeedBg);
      p.SetBounds(8, ATop, AWidth, h);
      lbl := MakeWrappedLabel(p, 4, 2, AWidth - 16, txt, f, FTheme.Text);
      lbl.Tag := -1;
      Result := h + 8;
    finally
      f.Free;
    end;
    Exit;
  end;

  if kind = cfkHighlight then
  begin
    clickable := it.HasClick;
    txt := it.LeftText + it.ClickText + it.RightText;
    if clickable then
      txt := '▸ ' + txt;
    f := MakeFont(12, clickable, False, clickable, FTheme.Link);
    if not clickable then
      f.Color := FTheme.Text;
    try
      txt := StringReplace(txt, #13#10, #10, [rfReplaceAll]);
      txt := StringReplace(txt, #10, #13#10, [rfReplaceAll]);
      WrapText(txt, f, innerW, y);
      h := Pad + y * LineHeightFor(f) + 2 + Pad - 4;
      if clickable then
        p := TCardPanel.Create(ScrollFeed)
      else
        p := TCardPanel.Create(ScrollFeed);
      p.Parent := ScrollFeed;
      if clickable then
        StylePanel(p, FTheme.HighlightBg)
      else
        StylePanel(p, FTheme.FeedBg);
      p.SetBounds(8, ATop, AWidth, h);
      lbl := MakeWrappedLabel(p, Pad, Pad - 2, innerW, txt, f, f.Color);
      if clickable then
      begin
        MakeClickable(p);
        MakeClickable(lbl);
      end
      else
        lbl.Tag := -1;
      Result := h + 8;
    finally
      f.Free;
    end;
    Exit;
  end;

  if kind = cfkRich then
  begin
    title := Trim(it.TopText);
    body := Trim(it.BottomText);
    img := nil;
    imgW := 0;
    imgH := 0;
    full := ResourceFullPath(it.ImageFile);
    if (Trim(it.ImageFile) <> '') and (full <> '') and FileExists(full) then
    begin
      try
        img := TImage.Create(ScrollFeed);
        img.Parent := ScrollFeed;
        img.Picture.Bitmap.Assign(LoadCachedBitmap(full));
        img.Stretch := True;
        img.Proportional := True;
        img.AutoSize := False;
        imgW := 64;
        imgH := 64;
        img.Tag := AIndex;
        img.Cursor := crHandPoint;
        if it.MediaFullscreen then
        begin
          img.Hint := L('点击查看全屏大图');
          img.ShowHint := True;
          img.OnClick := MediaCardClick;
        end;
      except
        FreeAndNil(img);
        imgW := 0;
        imgH := 0;
      end;
    end;
    textLeft := Pad;
    textW := innerW;
    if img <> nil then
    begin
      textLeft := Pad + imgW + 10;
      textW := innerW - imgW - 10;
      if textW < 60 then textW := 60;
    end;
    p := TCardPanel.Create(ScrollFeed);
    p.Parent := ScrollFeed;
    StylePanel(p, FTheme.Card);
    p.SetBounds(8, ATop, AWidth, 10);
    y := Pad;
    if title <> '' then
    begin
      f2 := MakeFont(14, True, False, False, FTheme.Accent);
      try
        lbl := MakeWrappedLabel(p, textLeft, y, textW, title, f2, FTheme.Accent);
        lbl.Tag := -1;
        Inc(y, lbl.Height + 4);
      finally
        f2.Free;
      end;
    end;
    if body <> '' then
    begin
      f := MakeFont(12, False, False, False, FTheme.Muted);
      try
        lbl2 := MakeWrappedLabel(p, textLeft, y, textW, body, f, FTheme.Muted);
        lbl2.Tag := -1;
        Inc(y, lbl2.Height + 2);
      finally
        f.Free;
      end;
    end;
    if y < Pad + imgH then y := Pad + imgH;
    if img <> nil then
    begin
      img.Parent := p;
      img.SetBounds(Pad, Pad, imgW, imgH);
    end;
    p.Height := y + Pad;
    Result := p.Height + 14;
    Exit;
  end;

  if kind = cfkImage then
  begin
    isImageClick := it.HasClick;
    full := ResourceFullPath(it.ImageFile);
    title := Trim(it.TopText);
    body := Trim(it.BottomText);
    img := nil;
    imgW := 0;
    imgH := 0;
    if (full <> '') and FileExists(full) then
    begin
      try
        img := TImage.Create(ScrollFeed);
        img.Parent := ScrollFeed;
        img.Picture.Bitmap.Assign(LoadCachedBitmap(full));
        img.Stretch := True;
        img.Proportional := True;
        img.AutoSize := False;
        imgW := innerW - 4;
        if img.Picture.Width > 0 then
          imgH := (imgW * img.Picture.Height) div img.Picture.Width
        else
          imgH := 160;
        if imgH > 340 then
        begin
          imgH := 340;
          if img.Picture.Height > 0 then
            imgW := (imgH * img.Picture.Width) div img.Picture.Height;
        end;
        if imgH < 60 then imgH := 60;
      except
        FreeAndNil(img);
        imgW := 0;
        imgH := 0;
      end;
    end;
    if (title = '') and (img = nil) then
      title := L('[图片] ') + it.ImageFile;
    p := TCardPanel.Create(ScrollFeed);
    p.Parent := ScrollFeed;
    StylePanel(p, FTheme.Card);
    p.SetBounds(8, ATop, AWidth, 10);
    y := Pad;
    if title <> '' then
    begin
      f := MakeFont(13, True, False, False, FTheme.Accent);
      try
        lbl := MakeWrappedLabel(p, Pad, y, innerW, title, f, FTheme.Accent);
        if isImageClick then MakeClickable(lbl) else lbl.Tag := -1;
        Inc(y, lbl.Height + 6);
      finally
        f.Free;
      end;
    end;
    if img <> nil then
    begin
      img.Parent := p;
      imgX := Pad + ((innerW - imgW) div 2);
      if imgX < Pad then imgX := Pad;
      img.SetBounds(imgX, y, imgW, imgH);
      img.Tag := AIndex;
      img.Cursor := crHandPoint;
      if it.MediaFullscreen then
      begin
        img.Hint := L('点击全屏查看，支持放大、缩小与拖动');
        img.ShowHint := True;
        img.OnClick := MediaCardClick;
      end
      else if isImageClick then
        MakeClickable(img);
      Inc(y, imgH + 8);
    end;
    if body <> '' then
    begin
      f2 := MakeFont(12, False, False, False, FTheme.Muted);
      try
        lbl2 := MakeWrappedLabel(p, Pad, y, innerW, body, f2, FTheme.Muted);
        if isImageClick then MakeClickable(lbl2) else lbl2.Tag := -1;
        Inc(y, lbl2.Height + 4);
      finally
        f2.Free;
      end;
    end;
    p.Height := y + Pad;
    if isImageClick then MakeClickable(p);
    Result := p.Height + 16;
    Exit;
  end;

  if kind = cfkVideo then
  begin
    title := Trim(it.TopText);
    if title = '' then title := L('视频消息');
    p := TCardPanel.Create(ScrollFeed);
    p.Parent := ScrollFeed;
    StylePanel(p, FTheme.SystemBg);
    p.SetBounds(8, ATop, AWidth, 10);

    f := MakeFont(24, True, False, False, FTheme.Accent);
    try
      lblPlay := MakeWrappedLabel(p, Pad + 4, Pad + 12, 58, '▶', f, FTheme.Accent, taCenter);
    finally
      f.Free;
    end;
    lblPlay.Tag := AIndex;
    lblPlay.Cursor := crHandPoint;
    lblPlay.OnClick := VideoCardClick;

    f := MakeFont(15, True, False, False, FTheme.Text);
    try
      lbl := MakeWrappedLabel(p, Pad + 74, Pad + 2, innerW - 74, title, f, FTheme.Text);
      lbl.Tag := AIndex;
      lbl.Cursor := crHandPoint;
      lbl.OnClick := VideoCardClick;
      y := Pad + 2 + lbl.Height + 4;
    finally
      f.Free;
    end;
    f2 := MakeFont(11, False, False, False, FTheme.Muted);
    try
      body := L('点击播放视频  ·  ') + it.VideoFile;
      if it.MediaFullscreen then
    begin
      body := L('点击全屏播放  ·  ') + it.VideoFile;
      p.ShowHint := True;
      p.Hint := L('点击全屏播放，支持缩小放大与拖动');
    end
    else
    begin
      body := L('点击播放视频  ·  ') + it.VideoFile;
      p.ShowHint := True;
      p.Hint := L('点击用系统播放器播放视频');
    end;
    lbl2 := MakeWrappedLabel(p, Pad + 74, y, innerW - 74, body, f2, FTheme.Muted);
      lbl2.Tag := AIndex;
      lbl2.Cursor := crHandPoint;
      lbl2.OnClick := VideoCardClick;
      Inc(y, lbl2.Height + 2);
      if Trim(it.BottomText) <> '' then
      begin
        lbl3 := MakeWrappedLabel(p, Pad + 74, y, innerW - 74, Trim(it.BottomText), f2, FTheme.Muted);
        lbl3.Tag := AIndex;
        lbl3.Cursor := crHandPoint;
        lbl3.OnClick := VideoCardClick;
        Inc(y, lbl3.Height + 2);
      end;
    finally
      f2.Free;
    end;
    if y + 2 < Pad + 64 then y := Pad + 62;
    p.Height := y + Pad - 2;
    p.Tag := AIndex;
    p.Cursor := crHandPoint;
    p.OnClick := VideoCardClick;
    Result := p.Height + 16;
    Exit;
  end;

  { cfkTask }
  txt := FSession.FeedTitle(AIndex);
  body := FSession.FeedBody(AIndex);
  prog := FSession.FeedProgress(AIndex);
  if prog < 0 then prog := 0;
  if prog > 100 then prog := 100;
  f2 := MakeFont(13, True, False, False, FTheme.Accent);
  f := MakeFont(12, False, False, False, FTheme.Muted);
  try
    WrapText(txt, f2, innerW, y);
    h := Pad + y * LineHeightFor(f2) + 2 + 8;
    barW := innerW - 4;
    if barW < 40 then barW := 40;
    h := h + 10 + 8;
    if Trim(body) <> '' then
    begin
      WrapText(body, f, innerW, y);
      h := h + y * LineHeightFor(f) + 2;
    end;
    h := h + Pad - 2;
    p := TCardPanel.Create(ScrollFeed);
    p.Parent := ScrollFeed;
    StylePanel(p, FTheme.TaskBg);
    p.SetBounds(8, ATop, AWidth, h);

    lbl := MakeWrappedLabel(p, Pad, Pad - 2, innerW, txt, f2, FTheme.Accent);
    lbl.Tag := -1;
    y := Pad + lbl.Height + 8;

    barBg := TPanel.Create(p);
    barBg.Parent := p;
    barBg.BevelOuter := bvNone;
    barBg.ParentBackground := False;
    barBg.Color := FTheme.Border;
    barBg.SetBounds(Pad, y, barW, 10);
    barFill := TPanel.Create(p);
    barFill.Parent := p;
    barFill.BevelOuter := bvNone;
    barFill.ParentBackground := False;
    barFill.Color := FTheme.Accent;
    barFill.SetBounds(Pad, y, (barW * prog) div 100, 10);
    Inc(y, 18);
    if Trim(body) <> '' then
    begin
      lbl2 := MakeWrappedLabel(p, Pad, y, innerW, body, f, FTheme.Muted);
      lbl2.Tag := -1;
    end;
    Result := h + 10;
  finally
    f.Free;
    f2.Free;
  end;
end;

procedure TMainForm.RefreshFeed(AForce: Boolean);
var
  i, y, w, rowH: Integer;
  keepVersion: Integer;
  tasksSig: string;
  startedTasks: Integer;
begin
  if (FSession = nil) or (ScrollFeed = nil) then Exit;
  w := ScrollFeed.ClientWidth - 20;
  if w < 120 then w := 120;
  if FTasksView then
  begin
    tasksSig := '';
    for i := 0 to FSession.TaskCount - 1 do
      if FSession.TaskStarted(i) then
        tasksSig := tasksSig + FSession.TaskText(i) + '|' + FSession.TaskDetail(i) + #10;
    if (not AForce) and (tasksSig = FLastTasksFeedSig) and (FLastFeedWidth = w) then Exit;
    FLastTasksFeedSig := tasksSig;
  end
  else
    FLastTasksFeedSig := '';
  if (not AForce) and (not FTasksView) and (FLastFeedVersion = FSession.FeedVersion) and
     (FLastFeedWidth = w) then Exit;

  keepVersion := FSession.FeedVersion;
  ClearChildren(ScrollFeed);
  ScrollFeed.VertScrollBar.Position := 0;
  y := 8;
  if FTasksView then
  begin
    startedTasks := 0;
    for i := 0 to FSession.TaskCount - 1 do
    begin
      if not FSession.TaskStarted(i) then Continue;
      rowH := BuildTaskListRow(i, y, w);
      if rowH > 0 then
      begin
        Inc(y, rowH);
        Inc(startedTasks);
      end;
    end;
    if startedTasks = 0 then
    begin
      y := 80;
    end;
  end
  else
  begin
    for i := 0 to FSession.FeedCount - 1 do
    begin
      rowH := BuildFeedRow(i, y, w);
      if rowH > 0 then
        Inc(y, rowH);
    end;
  end;
  if y < 24 then y := 24;
  ScrollFeed.VertScrollBar.Range := y + 12;
  ScrollFeed.HorzScrollBar.Visible := False;
  if (not FTasksView) and ((y + 12) > ScrollFeed.ClientHeight) then
  begin
    ScrollFeed.VertScrollBar.Visible := True;
    ScrollFeed.VertScrollBar.Position := (y + 12) - ScrollFeed.ClientHeight;
  end
  else
  begin
    ScrollFeed.VertScrollBar.Position := 0;
    ScrollFeed.VertScrollBar.Visible := (y + 12) > ScrollFeed.ClientHeight;
  end;
  FLastFeedVersion := keepVersion;
  FLastFeedWidth := w;
end;

procedure TMainForm.ChoiceBtnClick(Sender: TObject);
var
  idx: Integer;
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if not (Sender is TControl) then Exit;
  idx := TControl(Sender).Tag;
  try
    if not FSession.ClickChoice(idx) then
    begin
      if FSession.LastError <> '' then
        MessageDlg(L('选项处理失败') + LineEnding + FSession.LastError,
          mtError, [mbOK], 0);
    end;
  except
    on E: Exception do
      MessageDlg(L('选项处理异常：') + E.Message, mtError, [mbOK], 0);
  end;
  QueueRefresh;
end;

procedure TMainForm.StateNumberClick(Sender: TObject);
var
  idx: Integer;
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if Sender is TControl then
    idx := TControl(Sender).Tag
  else
    Exit;
  if idx < 0 then Exit;
  try
    if not FSession.ClickOpenNumber(idx) then
    begin
      if FSession.LastError <> '' then
        MessageDlg(L('数值操作失败') + LineEnding + FSession.LastError,
          mtError, [mbOK], 0);
    end;
  except
    on E: Exception do
      MessageDlg(L('数值操作异常：') + E.Message, mtError, [mbOK], 0);
  end;
  QueueRefresh;
end;

procedure TMainForm.FeedClickLabelClick(Sender: TObject);
var
  idx: Integer;
begin
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if Sender is TControl then
    idx := TControl(Sender).Tag
  else
    Exit;
  if idx < 0 then Exit;
  try
    if not FSession.ClickFeed(idx) then
    begin
      if FSession.LastError <> '' then
        MessageDlg(L('交互失败') + LineEnding + FSession.LastError,
          mtError, [mbOK], 0);
    end;
  except
    on E: Exception do
      MessageDlg(L('交互异常：') + E.Message, mtError, [mbOK], 0);
  end;
  QueueRefresh;
end;

function TMainForm.ResourceFullPath(const ARel: string): string;
var
  rel: string;
begin
  Result := '';
  if (FSession = nil) or (Trim(ARel) = '') then Exit;
  rel := StringReplace(Trim(ARel), '/', PathDelim, [rfReplaceAll]);
  rel := StringReplace(rel, '\', PathDelim, [rfReplaceAll]);
  Result := IncludeTrailingPathDelimiter(FSession.ProjectDir) + 'resources' + PathDelim + rel;
end;

function TMainForm.LoadCachedBitmap(const APath: string): Graphics.TBitmap;
var
  idx: Integer;
  bmp: Graphics.TBitmap;
begin
  Result := nil;
  if (Trim(APath) = '') or (not FileExists(APath)) then Exit;
  if FImageCache = nil then
  begin
    bmp := Graphics.TBitmap.Create;
    try
      bmp.LoadFromFile(APath);
      Result := bmp;
    except
      bmp.Free;
    end;
    Exit;
  end;
  idx := FImageCache.IndexOf(APath);
  if idx >= 0 then
  begin
    Result := Graphics.TBitmap(FImageCache.Objects[idx]);
    Exit;
  end;
  bmp := Graphics.TBitmap.Create;
  try
    bmp.LoadFromFile(APath);
  except
    bmp.Free;
    Exit;
  end;
  FImageCache.AddObject(APath, bmp);
  Result := bmp;
end;

procedure TMainForm.MediaCardClick(Sender: TObject);
var
  idx: Integer;
  it: TContextFeedItem;
  full: string;
  isVideo: Boolean;
begin
  if FSession = nil then Exit;
  if Sender is TControl then idx := TControl(Sender).Tag else Exit;
  it := FSession.FeedItem(idx);
  if it = nil then Exit;
  isVideo := it.Kind = cfkVideo;
  if isVideo then full := ResourceFullPath(Trim(it.VideoFile))
  else full := ResourceFullPath(Trim(it.ImageFile));
  if (full <> '') and FileExists(full) then
  begin
    if not ShowMediaViewer(Self, full, Trim(it.TopText), isVideo) then
    begin
      if isVideo then
        MessageDlg(L('无法打开视频：') + full, mtWarning, [mbOK], 0)
      else
        MessageDlg(L('无法打开图片：') + full, mtWarning, [mbOK], 0);
    end;
  end
  else if isVideo then
    MessageDlg(L('找不到视频文件：') + it.VideoFile, mtWarning, [mbOK], 0)
  else
    MessageDlg(L('找不到图片文件：') + it.ImageFile, mtWarning, [mbOK], 0);
end;

procedure TMainForm.VideoCardClick(Sender: TObject);
var
  idx: Integer;
  it: TContextFeedItem;
  full: string;
begin
  if FSession = nil then Exit;
  if Sender is TControl then idx := TControl(Sender).Tag else Exit;
  it := FSession.FeedItem(idx);
  if (it = nil) or (Trim(it.VideoFile) = '') then Exit;
  full := ResourceFullPath(it.VideoFile);
  if it.MediaFullscreen then
  begin
    MediaCardClick(Sender);
    Exit;
  end;
  if FileExists(full) then
    OpenDocument(full)
  else
    MessageDlg(L('找不到视频文件：') + it.VideoFile, mtWarning, [mbOK], 0);
end;

procedure TMainForm.SubMenuQuestionVideoClick(Sender: TObject);
var
  full: string;
begin
  if FSession = nil then Exit;
  full := ResourceFullPath(Trim(FSession.MenuQuestionVideo));
  if FileExists(full) then
    OpenDocument(full)
  else
    MessageDlg(L('找不到题目视频文件：') + FSession.MenuQuestionVideo, mtWarning, [mbOK], 0);
end;

procedure TMainForm.AsyncRefresh(Data: PtrInt);
begin
  try
    RefreshUI(False);
  except
    on E: Exception do
    begin
      FRefreshPending := False;
      try
        with TStringList.Create do
          try
            Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' RefreshUI: ' + E.Message);
            if (FSession <> nil) and (FSession.ProjectDir <> '') then
              SaveToFile(IncludeTrailingPathDelimiter(FSession.ProjectDir) + 'runner_error.log')
            else
              SaveToFile(IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'runner_error.log');
          finally
            Free;
          end;
      except
      end;
    end;
  end;
  FRefreshPending := False;
end;

procedure TMainForm.QueueRefresh;
begin
  if FRefreshPending then Exit;
  FRefreshPending := True;
  Application.QueueAsyncCall(AsyncRefresh, 0);
end;

procedure TMainForm.BtnSubMenuCloseClick(Sender: TObject);
begin
  if FSession <> nil then FSession.CloseMenuByID;
  FLastMenuSig := '';
  if SubMenuOverlay <> nil then
  begin
    SubMenuOverlay.Visible := False;
    SubMenuOverlay.SendToBack;
  end;
  QueueRefresh;
end;

procedure TMainForm.SubMenuItemClick(Sender: TObject);
var
  idx: Integer;
  full: Boolean;
begin
  if (FSession = nil) or (not (Sender is TControl)) then Exit;
  idx := TControl(Sender).Tag;
  full := FSession.MenuActive and (FSession.MenuDisplayMode = 'full');
  if full then
  begin
    // 全屏模板固定模式：点击任意按钮立即关闭模板，后续交给脚本处理。
    FLastMenuSig := '';
    SubMenuOverlay.Visible := False;
    SubMenuOverlay.SendToBack;
  end;
  if not FSession.ClickMenu(idx) then
  begin
    if FSession.LastError <> '' then
      MessageDlg(L('子菜单操作失败') + LineEnding + FSession.LastError, mtError, [mbOK], 0);
  end;
  QueueRefresh;
end;

procedure TMainForm.BtnBattleCloseClick(Sender: TObject);
begin
  if (FSession <> nil) and (FSession.Battle <> nil) then
  begin
    if FSession.Battle.Finished then
      FSession.BattleAction('close')
    else
      FSession.BattleAction('exit');
  end;
  QueueRefresh;
end;

procedure TMainForm.BattleActionBtnClick(Sender: TObject);
var
  idx: Integer;
  actID: string;
begin
  if (FSession = nil) or (FSession.Battle = nil) or (not (Sender is TControl)) then Exit;
  idx := TControl(Sender).Tag;
  if (idx < 0) or (idx >= FSession.Battle.ActionCount) then Exit;
  actID := FSession.Battle.ActionAt(idx).ID;
  if not FSession.BattleAction(actID) then
  begin
    if FSession.LastError <> '' then
      MessageDlg(L('战斗操作失败') + LineEnding + FSession.LastError, mtError, [mbOK], 0);
  end;
  Application.QueueAsyncCall(AsyncRefresh, 0);
end;

procedure TMainForm.RefreshSubMenu;
var
  i, y, w, h, lines, gap: Integer;
  sig, cap, detail, subtitle, icon, qimg, qvideo, timerLine: string;
  p: TCardPanel;
  lbl, lblDetail: TLabel;
  fTitle, fDetail: TFont;
  compact, full: Boolean;
  qimgCtl: TImage;
  btnQ, btnC: TFlatButton;
begin
  if (FSession = nil) or (SubMenuOverlay = nil) then Exit;
  if not FSession.MenuActive then
  begin
    if SubMenuOverlay.Visible or (FLastMenuSig <> '') then
    begin
      SubMenuOverlay.Visible := False;
      FLastMenuSig := '';
      ClearChildren(ScrollSubMenu);
    end;
    Exit;
  end;
  sig := 'm|' + FSession.MenuID + '|' + FSession.MenuTitle + '|' + FSession.MenuSubtitle + '|' +
    BoolToStr(FSession.MenuCompact, True) + '|' + FSession.MenuDisplayMode + '|' + FSession.MenuQuestionImage + '|' +
    FSession.MenuQuestionVideo + '|' + FSession.MenuQuestionSound;
  for i := 0 to FSession.MenuItemCount - 1 do
    sig := sig + '|' + FSession.MenuItemText(i) + '|' + FSession.MenuItemDetail(i) +
      '|' + BoolToStr(FSession.MenuItemDisabled(i), True) + '|' + FSession.MenuCanvas(i);
  timerLine := '';
  if FSession.MenuTimeoutSeconds > 0 then
    timerLine := Format(L('  ⏳ %d 秒后默认：'), [FSession.MenuRemainingSeconds]) + FSession.MenuDefaultText;
  LblSubMenuTitle.Caption := FSession.MenuTitle + timerLine;
  if (sig = FLastMenuSig) and SubMenuOverlay.Visible then Exit;
  FLastMenuSig := sig;

  full := FSession.MenuDisplayMode = 'full';
  SubMenuOverlay.Visible := True;
  SubMenuOverlay.BringToFront;
  LayoutOverlay(SubMenuCard, SubMenuOverlay, full, 780, 350);
  subtitle := Trim(FSession.MenuSubtitle);
  if subtitle = '' then
    subtitle := L('请选择接下来要进行的操作');
  LblSubMenuSubtitle.Visible := True;
  LblSubMenuSubtitle.Caption := subtitle;
  WrapText(subtitle, LblSubMenuSubtitle.Font, Max(120, SubMenuCard.ClientWidth - 72), lines);
  h := 8 + lines * LineHeightFor(LblSubMenuSubtitle.Font);
  if h < 30 then h := 30;
  if h > 120 then h := 120;
  LblSubMenuSubtitle.Height := h;
  RelayoutOverlayContents(SubMenuCard);

  ClearChildren(ScrollSubMenu);
  ScrollSubMenu.VertScrollBar.Position := 0;
  w := ScrollSubMenu.ClientWidth - 20;
  if w < 180 then w := 180;
  y := 8;
  compact := FSession.MenuCompact and (not full);
  qimg := Trim(FSession.MenuQuestionImage);
  qvideo := Trim(FSession.MenuQuestionVideo);
  if qimg <> '' then
  begin
    fTitle := MakeFont(11, False, False, False, FTheme.Muted);
    try
      lbl := MakeWrappedLabel(ScrollSubMenu, 12, y, w - 24, L('[题目图片] ') + qimg, fTitle, FTheme.Muted);
      lbl.Tag := -1;
      Inc(y, lbl.Height + 4);
    finally
      fTitle.Free;
    end;
    if FileExists(ResourceFullPath(qimg)) then
    begin
      qimgCtl := TImage.Create(ScrollSubMenu);
      qimgCtl.Parent := ScrollSubMenu;
      qimgCtl.Anchors := [akLeft, akTop, akRight];
      qimgCtl.Stretch := True;
      qimgCtl.Proportional := True;
      qimgCtl.SetBounds(8, y, w, 170);
      try
        qimgCtl.Picture.LoadFromFile(ResourceFullPath(qimg));
      except
      end;
      Inc(y, 178);
    end;
  end;
  if qvideo <> '' then
  begin
    btnQ := TFlatButton.Create(ScrollSubMenu);
    btnQ.Parent := ScrollSubMenu;
    btnQ.Anchors := [akLeft, akTop, akRight];
    btnQ.SetBounds(8, y, w, 40);
    btnQ.ApplyTheme(FTheme);
    btnQ.Caption := L('🎬 点击播放题目视频：') + qvideo;
    btnQ.OnClick := SubMenuQuestionVideoClick;
    Inc(y, 46);
  end;
  if Trim(FSession.MenuQuestionSound) <> '' then
  begin
    fTitle := MakeFont(11, False, False, False, FTheme.Accent);
    try
      lbl := MakeWrappedLabel(ScrollSubMenu, 12, y, w - 24, L('🔊 本题带声音提示'), fTitle, FTheme.Accent);
      lbl.Tag := -1;
      Inc(y, lbl.Height + 4);
    finally
      fTitle.Free;
    end;
  end;
  for i := 0 to FSession.MenuItemCount - 1 do
  begin
    icon := Trim(FSession.MenuItemIcon(i));
    cap := Trim(FSession.MenuItemText(i));
    if icon <> '' then cap := icon + '  ' + cap;
    if cap = '' then cap := L('菜单项');
    detail := Trim(FSession.MenuItemDetail(i));
    if compact then detail := '';

    { 脚本 Canvas 节点按钮优先：支持多行文字、小按钮、背景图、左右拖动 }
    btnC := TFlatButton.Create(ScrollSubMenu);
    btnC.Parent := ScrollSubMenu;
    btnC.Anchors := [akLeft, akTop, akRight];
    btnC.ApplyTheme(FTheme);
    btnC.SetCanvasSpec(FSession.MenuCanvas(i), 'menu:' + IntToStr(i),
      FSession.ProjectDir, HandleCanvasAction);
    if btnC.HasCanvas then
    begin
      btnC.Enabled := not FSession.MenuItemDisabled(i);
      btnC.Caption := FSession.MenuItemText(i);
      btnC.Hint := FSession.MenuItemDetail(i);
      btnC.Tag := i;
      btnC.OnClick := SubMenuItemClick;
      btnC.DragScrollBox := ScrollSubMenu;
      h := btnC.DesiredCanvasHeight(IfThen(compact, 40, 48));
      btnC.SetBounds(8, y, w, h);
      if compact then Inc(y, h + 6) else Inc(y, h + 8);
      Continue;
    end;
    btnC.Free;

    if compact then
      fTitle := MakeFont(12, True, False, False, FTheme.Text)
    else
      fTitle := MakeFont(13, True, False, False, FTheme.Text);
    fDetail := MakeFont(12, False, False, False, FTheme.Muted);
    try
      WrapText(cap, fTitle, w - 24, lines);
      if compact then
      begin
        h := 8 + lines * LineHeightFor(fTitle) + 4;
        if h < 36 then h := 36;
      end
      else
      begin
        h := 12 + lines * LineHeightFor(fTitle) + 4;
        if detail <> '' then
        begin
          WrapText(detail, fDetail, w - 24, gap);
          h := h + gap * LineHeightFor(fDetail) + 4;
        end;
        if h < 48 then h := 48;
      end;

      p := TCardPanel.Create(ScrollSubMenu);
      p.Parent := ScrollSubMenu;
      p.Anchors := [akLeft, akTop, akRight];
      p.CornerRadius := 12;
      if FSession.MenuItemDisabled(i) then
      begin
        p.Color := FTheme.Card2;
        p.StrokeColor := FTheme.Border;
      end
      else
      begin
        p.Color := FTheme.Card;
        p.StrokeColor := FTheme.Border;
      end;
      p.SetBounds(8, y, w, h);
      p.Tag := i;

      if compact then
        lbl := MakeWrappedLabel(p, 10, 5, w - 20, cap, fTitle,
          IfThen(FSession.MenuItemDisabled(i), FTheme.Muted, FTheme.Text))
      else
        lbl := MakeWrappedLabel(p, 12, 8, w - 24, cap, fTitle,
          IfThen(FSession.MenuItemDisabled(i), FTheme.Muted, FTheme.Text));
      lbl.Tag := i;
      if detail <> '' then
      begin
        lblDetail := MakeWrappedLabel(p, 12, 8 + lines * LineHeightFor(fTitle) + 4, w - 24,
          detail, fDetail, FTheme.Muted);
        lblDetail.Tag := i;
      end;
      if not FSession.MenuItemDisabled(i) then
      begin
        p.Cursor := crHandPoint;
        p.OnClick := SubMenuItemClick;
        lbl.Cursor := crHandPoint;
        lbl.OnClick := SubMenuItemClick;
        if detail <> '' then
        begin
          lblDetail.Cursor := crHandPoint;
          lblDetail.OnClick := SubMenuItemClick;
        end;
      end
      else
      begin
        p.Hint := L('当前不可选择');
        lbl.Hint := p.Hint;
      end;
      if compact then Inc(y, h + 6) else Inc(y, h + 8);
    finally
      fTitle.Free;
      fDetail.Free;
    end;
  end;
  if FSession.MenuItemCount = 0 then
  begin
    fTitle := MakeFont(12, False, False, False, FTheme.Muted);
    try
      lbl := MakeWrappedLabel(ScrollSubMenu, 12, 12, w - 8, L('子菜单没有可用条目。'), fTitle, FTheme.Muted);
      lbl.Tag := -1;
      Inc(y, lbl.Height + 12);
    finally
      fTitle.Free;
    end;
  end;
  ScrollSubMenu.VertScrollBar.Range := y + 8;
  ScrollSubMenu.VertScrollBar.Increment := 36;
  ScrollSubMenu.HorzScrollBar.Visible := False;
  ScrollSubMenu.VertScrollBar.Visible := (y + 8) > ScrollSubMenu.ClientHeight;
end;

procedure TMainForm.RefreshBattle;
var
  b: TCombatEngine;
  sig, line, subline, logText: string;
  i, j, y, w, sideW, lines, lh: Integer;
  p: TCardPanel;
  barBg, barFill: TPanel;
  lbl, lbl2: TLabel;
  img: TImage;
  btn: TFlatButton;
  f, fBold: TFont;
  side: TCombatSideState;
  act: TCombatActionInfo;
  entry: TCombatLogEntry;
  full, bcap, bdet: string;
  bavailW, bcapLines, bdetLines, bcapH, bdetH, bh: Integer;
  bdf: TFont;

  procedure AddSide(ALeft: Integer; ASide: TCombatSideState; AEnemy: Boolean);
  var
    sp: TCardPanel;
    sl, sl2: TLabel;
    sb, sf: TPanel;
    si: TImage;
    sfull: string;
    sW: Integer;
  begin
    if ASide = nil then Exit;
    sp := TCardPanel.Create(ScrollBattle);
    sp.Parent := ScrollBattle;
    sp.Color := FTheme.Card;
    sp.StrokeColor := FTheme.Border;
    sp.CornerRadius := 14;
    sp.Anchors := [akLeft, akTop, akRight];
    sp.SetBounds(8 + ALeft, y, sideW, 166);

    fBold := MakeFont(13, True, False, False, FTheme.Text);
    try
      sl := MakeWrappedLabel(sp, 10, 8, sideW - 64, ASide.Name, fBold, FTheme.Text);
      sl.Tag := -1;
    finally
      fBold.Free;
    end;
    f := MakeFont(11, False, False, False, FTheme.Muted);
    try
      if ASide.Title <> '' then
      begin
        sl := MakeWrappedLabel(sp, 10, 30, sideW - 64, ASide.Title, f, FTheme.Muted);
        sl.Tag := -1;
      end;
    finally
      f.Free;
    end;
    sfull := ResourceFullPath(ASide.Icon);
    if FileExists(sfull) then
    begin
      try
        si := TImage.Create(sp);
        si.Parent := sp;
        si.Stretch := True;
        si.Proportional := True;
        si.SetBounds(sideW - 54, 8, 44, 44);
        si.Picture.LoadFromFile(sfull);
      except
      end;
    end;

    sW := sideW - 20;
    f := MakeFont(11, False, False, False, FTheme.Text);
    try
      sl := MakeWrappedLabel(sp, 10, 58, sW, Format(L('气血  %d / %d'), [ASide.Hp, ASide.MaxHp]), f, FTheme.Text);
      sl.Tag := -1;
    finally
      f.Free;
    end;
    sb := TPanel.Create(sp);
    sb.Parent := sp;
    sb.BevelOuter := bvNone;
    sb.ParentBackground := False;
    sb.Color := FTheme.Border;
    sb.SetBounds(10, 78, sW, 8);
    sf := TPanel.Create(sp);
    sf.Parent := sp;
    sf.BevelOuter := bvNone;
    sf.ParentBackground := False;
    sf.Color := FTheme.Danger;
    sf.SetBounds(10, 78, (sW * Max(0, Min(100, ASide.HpPercent))) div 100, 8);

    f := MakeFont(11, False, False, False, FTheme.Text);
    try
      sl := MakeWrappedLabel(sp, 10, 92, sW, Format(L('内力  %d / %d'), [ASide.Qi, ASide.MaxQi]), f, FTheme.Text);
      sl.Tag := -1;
    finally
      f.Free;
    end;
    sb := TPanel.Create(sp);
    sb.Parent := sp;
    sb.BevelOuter := bvNone;
    sb.ParentBackground := False;
    sb.Color := FTheme.Border;
    sb.SetBounds(10, 112, sW, 8);
    sf := TPanel.Create(sp);
    sf.Parent := sp;
    sf.BevelOuter := bvNone;
    sf.ParentBackground := False;
    sf.Color := FTheme.Link;
    if ASide.MaxQi > 0 then
      sf.SetBounds(10, 112, (sW * Max(0, Min(100, (ASide.Qi * 100) div ASide.MaxQi))) div 100, 8)
    else
      sf.SetBounds(10, 112, 0, 8);

    line := Trim(ASide.Status);
    if ASide.Guard then line := Trim(line + ' ' + L('守势'));
    if ASide.Stunned then line := Trim(line + ' ' + L('破绽'));
    if AEnemy and (ASide.IntentText <> '') then
    begin
      if line <> '' then line := line + ' · ';
      line := line + L('意图：') + ASide.IntentText;
    end;
    if line <> '' then
    begin
      fBold := MakeFont(11, True, False, False, FTheme.Accent);
      try
        sl2 := MakeWrappedLabel(sp, 10, 128, sW, line, fBold, FTheme.Accent);
        sl2.Tag := -1;
        sl2.ShowHint := Trim(ASide.IntentDetail) <> '';
        sl2.Hint := ASide.IntentDetail;
      finally
        fBold.Free;
      end;
    end;
  end;

begin
  if (FSession = nil) or (BattleOverlay = nil) then Exit;
  b := FSession.Battle;
  if b = nil then
  begin
    if BattleOverlay.Visible or (FLastBattleSig <> '') then
    begin
      BattleOverlay.Visible := False;
      BtnBattleClose.Visible := False;
      FLastBattleSig := '';
      ClearChildren(ScrollBattle);
    end;
    Exit;
  end;
  line := b.Title + ' · ' + b.ModeName;
  subline := '';
  if (not b.Finished) and (FSession.BattleTurnSeconds > 0) then
  begin
    subline := Format(L('⏳ %d 秒后默认：'), [FSession.BattleTurnRemainingSeconds]);
    if Trim(FSession.BattleDefaultActionText) <> '' then
      subline := subline + FSession.BattleDefaultActionText
    else
      subline := subline + FSession.BattleDefaultActionID;
  end;
  if (not b.Finished) and (FSession.BattleTotalRemainingSeconds > 0) then
  begin
    if subline <> '' then subline := subline + '  ·  ';
    subline := subline + Format(L('总时限 %d 秒'), [FSession.BattleTotalRemainingSeconds]);
  end;
  if subline <> '' then
    LblBattleTitle.Caption := line + LineEnding + subline
  else
    LblBattleTitle.Caption := line;
  LblBattleTitle.Hint := line + ' · ' + subline;
  sig := 'b|' + b.ID + '|' + IntToStr(b.Round) + '|' + IntToStr(b.Player.Hp) + '|' +
    IntToStr(b.Player.Qi) + '|' + IntToStr(b.Enemy.Hp) + '|' + IntToStr(b.Enemy.Qi) + '|' +
    IntToStr(b.LogCount) + '|' + BoolToStr(b.Finished, True) + '|' + IntToStr(Ord(b.Outcome));
  for i := 0 to b.ActionCount - 1 do
    if b.ActionAt(i) <> nil then
      sig := sig + '|' + FSession.BattleCanvas(b.ActionAt(i).ID);
  if (sig = FLastBattleSig) and BattleOverlay.Visible then Exit;
  FLastBattleSig := sig;

  BattleOverlay.Visible := True;
  BattleOverlay.BringToFront;
  LayoutOverlay(BattleCard, BattleOverlay, True, 900, 370);
  BtnBattleClose.Visible := True;
  if b.Finished then
    BtnBattleClose.Caption := L('结束战斗')
  else
    BtnBattleClose.Caption := L('退出战斗');

  ClearChildren(ScrollBattle);
  ScrollBattle.VertScrollBar.Position := 0;
  w := ScrollBattle.ClientWidth - 20;
  if w < 200 then w := 200;
  y := 8;
  line := b.ModeName + ' · ' + b.PhaseText;
  fBold := MakeFont(12, True, False, False, FTheme.Accent);
  try
    lbl := MakeWrappedLabel(ScrollBattle, 12, y, w - 8, line, fBold, FTheme.Accent);
    lbl.Tag := -1;
    Inc(y, lbl.Height + 4);
  finally
    fBold.Free;
  end;
  if Trim(b.Description) <> '' then
  begin
    f := MakeFont(11, False, False, False, FTheme.Muted);
    try
      WrapText(b.Description, f, w - 8, lines);
      lbl := MakeWrappedLabel(ScrollBattle, 12, y, w - 8, b.Description, f, FTheme.Muted);
      lbl.Tag := -1;
      Inc(y, lbl.Height + 8);
    finally
      f.Free;
    end;
  end;

  sideW := (w - 8) div 2;
  if sideW < 120 then sideW := 120;
  AddSide(0, b.Enemy, True);
  AddSide(sideW + 8, b.Player, False);
  Inc(y, 174);

  if b.Finished then
  begin
    fBold := MakeFont(13, True, False, False, FTheme.Accent);
    try
      lbl := MakeWrappedLabel(ScrollBattle, 12, y, w - 8, b.OutcomeText, fBold, FTheme.Accent);
      lbl.Tag := -1;
      Inc(y, lbl.Height + 8);
    finally
      fBold.Free;
    end;
  end;

  { action buttons before the log so they stay visible without scrolling }
  for i := 0 to b.ActionCount - 1 do
  begin
    act := b.ActionAt(i);
    if act = nil then Continue;
    btn := TFlatButton.Create(ScrollBattle);
    btn.Parent := ScrollBattle;
    btn.Anchors := [akLeft, akTop, akRight];
    bcap := Trim(act.Text);
    bdet := Trim(act.Detail);
    bavailW := w - 4 - 28;
    if bavailW < 60 then bavailW := 60;
    btn.Font.Height := -18;
    btn.Font.Style := [fsBold];
    WrapText(bcap, btn.Font, bavailW, bcapLines);
    bcapH := bcapLines * LineHeightFor(btn.Font);
    if bdet <> '' then
    begin
      bdf := MakeFont(11, False, False, False, FTheme.Muted);
      bdf.Height := -14;
      try
        WrapText(bdet, bdf, bavailW, bdetLines);
        bdetH := bdetLines * LineHeightFor(bdf);
        if bdetLines >= 2 then bdetH := bdetH + LineHeightFor(bdf);
      finally
        bdf.Free;
      end;
      btn.CaptionAreaHeight := bcapH + 2;
      bh := 8 + bcapH + 2 + 1 + bdetH + 8;
      if bh < 58 then bh := 58;
    end
    else
    begin
      btn.CaptionAreaHeight := 0;
      bh := 18 + bcapH;
      if bh < 46 then bh := 46;
    end;
    btn.ApplyTheme(FTheme);
    btn.Caption := bcap;
    btn.Detail := bdet;
    btn.SetCanvasSpec(FSession.BattleCanvas(act.ID), 'battle:' + LowerCase(act.ID),
      FSession.ProjectDir, HandleCanvasAction);
    if btn.HasCanvas then
      bh := btn.DesiredCanvasHeight(48);
    btn.SetBounds(8, y, w - 4, bh);
    btn.Enabled := act.Enabled;
    btn.Tag := i;
    btn.OnClick := BattleActionBtnClick;
    btn.DragScrollBox := ScrollBattle;
    Inc(y, btn.Height + 8);
  end;
  Inc(y, 4);

  logText := '';
  j := 0;
  if b.LogCount > 12 then j := b.LogCount - 12;
  for i := j to b.LogCount - 1 do
  begin
    entry := b.LogAt(i);
    if entry = nil then Continue;
    if logText <> '' then logText := logText + #13#10;
    logText := logText + Format(L('第%d回合 · '), [entry.Round]) + entry.Text;
  end;
  if logText <> '' then
  begin
    f := MakeFont(12, False, False, False, FTheme.Text);
    try
      WrapText(logText, f, w - 24, lines);
      p := TCardPanel.Create(ScrollBattle);
      p.Parent := ScrollBattle;
      p.Color := FTheme.Card;
      p.StrokeColor := FTheme.Border;
      p.CornerRadius := 12;
      p.Anchors := [akLeft, akTop, akRight];
      lh := lines * LineHeightFor(f);
      p.SetBounds(8, y, w, lh + 20);
      lbl := MakeWrappedLabel(p, 10, 10, w - 24, logText, f, FTheme.Text);
      lbl.Tag := -1;
      Inc(y, lh + 28);
    finally
      f.Free;
    end;
  end;

  ScrollBattle.VertScrollBar.Range := y + 12;
  ScrollBattle.VertScrollBar.Increment := 36;
  ScrollBattle.HorzScrollBar.Visible := False;
  ScrollBattle.VertScrollBar.Visible := (y + 12) > ScrollBattle.ClientHeight;
end;

procedure TMainForm.ProcessAudioCues;
var
  i, seq: Integer;
  kind, cueFile, full, low: string;
begin
  if (FSession = nil) or FSmokeMode then Exit;
  if FAudio = nil then Exit;
  if FSession.AudioSeq < FLastAudioSeq then
  begin
    FLastAudioSeq := 0;
    FCurrentBgm := '';
    FDesiredBgm := '';
    FAudio.StopAll;
  end;
  if FSession.AudioSeq = FLastAudioSeq then Exit;
  for i := 0 to FSession.AudioCueCount - 1 do
  begin
    seq := FSession.AudioCueSeq(i);
    if seq <= FLastAudioSeq then Continue;
    kind := LowerCase(FSession.AudioCueKind(i));
    cueFile := Trim(FSession.AudioCueFile(i));
    full := ResourceFullPath(cueFile);
    if kind = 'bgm' then
    begin
      if (cueFile = '') or (not FileExists(full)) then
      begin
        FDesiredBgm := '';
        FCurrentBgm := '';
        FAudio.StopMusic;
      end
      else
      begin
        FDesiredBgm := full;
        if FSoundEnabled then
        begin
          if FCurrentBgm <> full then
          begin
            FAudio.PlayMusic(full);
            FCurrentBgm := full;
          end;
        end;
      end;
    end
    else if kind = 'sound' then
    begin
      if FileExists(full) and FSoundEnabled then
        FAudio.PlaySound(full);
    end;
  end;
  FLastAudioSeq := FSession.AudioSeq;
end;
procedure TMainForm.TimerPulseTimer(Sender: TObject);
begin
  if FSmokeMode then Exit;
  if (FSession = nil) or (FSession.Engine = nil) then Exit;
  if (not PageGame.Visible) or FInMenu or FInSlots then Exit;
  try
    FSession.Progress(0.1);
    RefreshUI(False);
  except
    on E: Exception do
    try
      with TStringList.Create do
        try
          Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' Progress: ' + E.Message);
          SaveToFile(IncludeTrailingPathDelimiter(FSession.ProjectDir) + 'runner_error.log');
        finally
          Free;
        end;
    except
    end;
  end;
end;

procedure TMainForm.TimerSmokeTimer(Sender: TObject);
begin
  TimerSmoke.Enabled := False;
  Close;
end;

procedure TMainForm.SmokeLog(const S: string);
begin
  if FSmokeOutput <> nil then
    FSmokeOutput.Add(S);
end;

procedure TMainForm.RunSmoke;
var
  i, fails, stepsRun, clickIdx: Integer;
  beforeScene, resultText: string;
begin
  fails := 0;
  stepsRun := 0;
  SmokeLog('smoke: path=' + FSmokePath);
  if not FSession.LoadPath(FSmokePath) then
  begin
    Inc(fails);
    SmokeLog('load=FAIL ' + FSession.LastError);
  end
  else
  begin
    SmokeLog('load=OK title=' + FSession.Title);
    SmokeLog(Format('sceneLen=%d choices=%d numbers=%d openNumbers=%d tasks=%d feed=%d scripts=%s calls=%d',
      [Length(FSession.SceneText), FSession.ChoiceCount, FSession.NumberCount,
       FSession.OpenNumberCount, FSession.TaskCount, FSession.FeedCount,
       BoolToStr(FSession.HasScripts, True), FSession.ExecutedCalls]));
    if (FSession.SceneText = '') and (FSession.FeedCount = 0) then
    begin
      Inc(fails);
      SmokeLog('scene=FAIL empty');
    end;
    for i := 1 to FSmokeSteps do
    begin
      if FSession.ChoiceCount = 0 then
      begin
        SmokeLog('step ' + IntToStr(i) + '=STOP no choices');
        Break;
      end;
      if not FSession.ClickChoice(0) then
      begin
        Inc(fails);
        SmokeLog('click=' + IntToStr(i) + ' FAIL ' + FSession.LastError);
        Break;
      end;
      Inc(stepsRun);
    end;
    SmokeLog(Format('stepsRun=%d calls=%d feed=%d openNumbers=%d',
      [stepsRun, FSession.ExecutedCalls, FSession.FeedCount, FSession.OpenNumberCount]));

    if FSession.OpenNumberCount > 0 then
      if not FSession.ClickOpenNumber(0) then
      begin
        Inc(fails);
        SmokeLog('openNumberClick=FAIL ' + FSession.LastError);
      end
      else
        SmokeLog('openNumberClick=OK');

    clickIdx := -1;
    for i := 0 to FSession.FeedCount - 1 do
      if FSession.FeedHasClick(i) then
      begin
        clickIdx := i;
        Break;
      end;
    if clickIdx >= 0 then
    begin
      if not FSession.ClickFeed(clickIdx) then
      begin
        Inc(fails);
        SmokeLog('feedClick=FAIL ' + FSession.LastError);
      end
      else
        SmokeLog('feedClick=OK index=' + IntToStr(clickIdx));
    end;

    if FSmokeSaveFile <> '' then
    begin
      beforeScene := FSession.SceneText;
      if not FSession.SaveState(FSmokeSaveFile) then
      begin
        Inc(fails);
        SmokeLog('save=FAIL ' + FSession.LastError);
      end
      else
      begin
        SmokeLog('save=OK ' + FSmokeSaveFile);
        if not FSession.LoadState(FSmokeSaveFile) then
        begin
          Inc(fails);
          SmokeLog('loadstate=FAIL ' + FSession.LastError);
        end
        else
        begin
          if FSession.SceneText <> beforeScene then
          begin
            Inc(fails);
            SmokeLog('loadstate=FAIL scene changed');
          end
          else
            SmokeLog('loadstate=OK sceneSame=TRUE choices=' + IntToStr(FSession.ChoiceCount));
        end;
      end;
    end;
    if FSession.HasScripts and (FSession.ExecutedCalls = 0) then
    begin
      Inc(fails);
      SmokeLog('scripts=FAIL never executed');
    end;
  end;
  FSmokeFailed := fails <> 0;
  SmokeLog('RESULT: ' + BoolToStr(not FSmokeFailed, 'PASS', 'FAIL') + ' fails=' + IntToStr(fails));
  resultText := '';
  for i := 0 to FSmokeOutput.Count - 1 do
  begin
    if i > 0 then resultText := resultText + #13#10;
    resultText := resultText + FSmokeOutput[i];
  end;
  resultText := resultText + #13#10;
  if FSmokeResultFile <> '' then
  begin
    try
      WriteRawFile(FSmokeResultFile, resultText);
    except
    end;
  end;
end;

procedure TMainForm.FormShow(Sender: TObject);
var
  i: Integer;
  p, argPath, embDir, embPkg: string;

  function ResolveArgPath(const APath: string): string;
  var
    base, cand: string;
  begin
    Result := APath;
    if (APath = '') or (ExtractFileDrive(APath) <> '') or
       ((Length(APath) >= 2) and (APath[1] = '\') and (APath[2] = '\')) then Exit;
    base := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
    cand := base + '\' + APath;
    if FileExists(cand) or DirectoryExists(cand) then
      Result := cand;
  end;

begin
  if FShownOnce then Exit;
  FShownOnce := True;
  FSmokeMode := False;
  FSmokePath := '';
  FSmokeSaveFile := '';
  FSmokeResultFile := '';
  FSmokeSteps := 5;
  argPath := '';
  for i := 1 to ParamCount do
  begin
    p := ParamStr(i);
    if p = '--smoke' then
      FSmokeMode := True
    else if Copy(p, 1, 8) = '--steps=' then
      FSmokeSteps := StrToIntDef(Copy(p, 9, MaxInt), 5)
    else if Copy(p, 1, 7) = '--save=' then
      FSmokeSaveFile := Copy(p, 8, MaxInt)
    else if Copy(p, 1, 9) = '--result=' then
      FSmokeResultFile := Copy(p, 10, MaxInt)
    else if Copy(p, 1, 2) <> '--' then
      argPath := p;
  end;
  // 单文件便携包：exe 尾部内嵌游戏包时，自动释放并作为默认作品载入。
  if EnsureEmbeddedPayloadExtracted(embDir, embPkg) and (argPath = '') then
    argPath := embPkg;
  if FSmokeMode then
  begin
    FSmokePath := ResolveArgPath(argPath);
    TimerPulse.Enabled := False;
    RunSmoke;
    TimerSmoke.Enabled := True;
  end
  else if argPath <> '' then
    LoadPathAndStart(ResolveArgPath(argPath));
end;

end.
