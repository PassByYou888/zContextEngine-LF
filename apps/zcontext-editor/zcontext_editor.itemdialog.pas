unit zcontext_editor.itemdialog;

{ 旧 TextGame 风格的非模态属性/脚本编辑窗口。
  布局全部在 zcontext_editor.itemdialog.lfm 中声明；本单元负责绑定模型、
  属性回写、中文界面、PascalScript 语法检查，以及 SynEdit + TSynCompletion
  提供的正规脚本编辑、补全、错误行定位。多个窗口可同时打开互相参照。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, Types, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, LCLType, LCLIntf, Menus, Buttons, ComCtrls, LazUTF8,
  SynEdit, SynEditTypes, SynHighlighterPas, SynCompletion,
  Z.ContextEngine.V2, Z.ContextEditor.Core,
  zcontext_editor.visuals, zcontext_editor.scriptcheck, zcontext_editor.intellisense,
  zcontext_editor.signhint, zcontext_editor.textdialog, zcontext_editor.nodepicker,
  zcontext_editor.symbolsearch, zcontext_editor.templates, zcontext_editor.respicker;

type
  TItemEditorKind = (ikNode, ikTask, ikNumber, ikScriptUnit);

  { 单行多按钮编辑：切换按钮标签页或取消时用于恢复节点原始内容。 }
  TRowSlotSnapshot = class
  public
    Text, Detail, Jump, Bgm, Sound, Menu, Battle: UTF8String;
    Visible, UsesPopupJump, UsedPlanJump, NoVisibleTimeCanShowEffect: Boolean;
    LinkTaskProgress, ActivePlanIndex: Integer;
    Images, Videos, PlanJumpTable, ScriptCode: TStringList;
    ScriptActive, ScriptUsedSymbolName: Boolean;
    ScriptSymbolName: UTF8String;
    constructor Create;
    destructor Destroy; override;
  end;

  TItemEditorDialog = class(TForm)
    ImagesDialog: TImageList;
    PanelHeader: TPanel;
    LblDialogTitle: TLabel;
    LblDialogSubtitle: TLabel;
    LblDialogMeta: TLabel;
    LblModified: TLabel;
    PanelFooter: TPanel;
    LblDialogStatus: TLabel;
    BtnExpandScript: TBitBtn;
    BtnCheckData: TBitBtn;
    BtnApply: TBitBtn;
    BtnCancel: TBitBtn;
    BtnOK: TBitBtn;
    PanelProps: TPanel;
    LblPropsHeader: TLabel;
    ScrollProps: TScrollBox;
    LblID: TLabel;
    EdID: TEdit;
    LblClass: TLabel;
    EdClass: TEdit;
    CbClass: TComboBox;
    ChkExpanded: TCheckBox;
    LblSymbol: TLabel;
    EdSymbol: TEdit;
    LblText: TLabel;
    EdText: TEdit;
    LblDetail: TLabel;
    EdDetail: TEdit;
    LblRowButtons: TLabel;
    CbRowButtons: TComboBox;
    LblRowTabs: TLabel;
    BtnSlot1: TBitBtn;
    BtnSlot2: TBitBtn;
    BtnSlot3: TBitBtn;
    LblLinkTask: TLabel;
    CbLinkTask: TComboBox;
    LblNodePick: TLabel;
    EdNodePath: TEdit;
    BtnBrowseNode: TBitBtn;
    LblOriginList: TLabel;
    ListViewContexts: TListView;
    BtnContextAdd: TBitBtn;
    BtnContextDel: TBitBtn;
    BtnContextProp: TBitBtn;
    LblOriginIndex: TLabel;
    EdOriginIndex: TEdit;
    LblRichHint: TLabel;
    LblRichLine: TLabel;
    CbRichLine: TComboBox;
    LblRichStyle: TLabel;
    CbRichStyle: TComboBox;
    LblRichIcon: TLabel;
    EdRichIcon: TEdit;
    BtnPickRichIcon: TBitBtn;
    LblPlanList: TLabel;
    ListViewPlan: TListView;
    BtnPlanAdd: TBitBtn;
    BtnPlanDel: TBitBtn;
    BtnPlanProp: TBitBtn;
    LblPlanIndex: TLabel;
    EdPlanIndex: TEdit;
    LblF1: TLabel;
    EdF1: TEdit;
    LblF2: TLabel;
    EdF2: TEdit;
    LblF3: TLabel;
    EdF3: TEdit;
    LblF4: TLabel;
    EdF4: TEdit;
    LblNumberDisplay: TLabel;
    CbNumberDisplay: TComboBox;
    LblNumberRange: TLabel;
    EdNumberMin: TEdit;
    EdNumberMax: TEdit;
    LblNumberImageOn: TLabel;
    EdNumberImageOn: TEdit;
    BtnNumberImageOn: TBitBtn;
    LblNumberImageOff: TLabel;
    EdNumberImageOff: TEdit;
    BtnNumberImageOff: TBitBtn;
    LblNumberStateText: TLabel;
    EdNumberOnText: TEdit;
    EdNumberOffText: TEdit;
    LblNumberTip: TLabel;
    ChkVisibledTitle: TCheckBox;
    ChkPrintTrigger: TCheckBox;
    ChkVisible: TCheckBox;
    ChkUsesPopupJump: TCheckBox;
    ChkUsedPlanJump: TCheckBox;
    ChkNoVisibleEffect: TCheckBox;
    ChkTaskExtracted: TCheckBox;
    ChkTaskSilence: TCheckBox;
    ChkTaskOpened: TCheckBox;
    ChkTaskFinished: TCheckBox;
    ChkTaskTimer: TCheckBox;
    LblMain: TLabel;
    MemoMain: TMemo;
    LblDetailMemo: TLabel;
    MemoDetail: TMemo;
    LblImages: TLabel;
    MemoImages: TMemo;
    BtnPickImages: TBitBtn;
    BtnDelImage: TBitBtn;
    LblVideos: TLabel;
    MemoVideos: TMemo;
    BtnPickVideos: TBitBtn;
    BtnDelVideo: TBitBtn;
    LblNodeBgm: TLabel;
    EdNodeBgm: TEdit;
    BtnPickBgm: TBitBtn;
    LblNodeSound: TLabel;
    EdNodeSound: TEdit;
    BtnPickSound: TBitBtn;
    LblNodeAudioTip: TLabel;
    LblNodeMenu: TLabel;
    CbNodeMenu: TComboBox;
    LblNodeMenuTip: TLabel;
    LblNodeBattle: TLabel;
    CbNodeBattle: TComboBox;
    LblNodeBattleTip: TLabel;
    LblTaskHelp: TLabel;
    PanelScript: TPanel;
    PanelScriptHeader: TPanel;
    LblScriptTitle: TLabel;
    ChkScriptActive: TCheckBox;
    ChkScriptUsedSymbol: TCheckBox;
    LblScriptSymbol: TLabel;
    EdScriptSymbol: TEdit;
    LblScriptNote: TLabel;
    BtnCompletion: TBitBtn;
    BtnCheckSyntax: TBitBtn;
    PanelScriptStatus: TPanel;
    LblScriptStatus: TLabel;
    EditorScript: TSynEdit;
    BtnScriptTemplate: TBitBtn;
    BtnRefLibrary: TBitBtn;
    LblScriptLibraryTip: TLabel;
    PanelHover: TPanel;
    MemoHover: TMemo;
    TimerLint: TTimer;
    TimerCompletion: TTimer;
    PnlMessageOverlay: TPanel;
    PnlMessageCard: TPanel;
    PnlMessageHead: TPanel;
    LblMessageBadge: TLabel;
    LblMessageTitle: TLabel;
    PnlMessageFoot: TPanel;
    BtnMessageOk: TButton;
    MemoMessageBody: TMemo;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormResize(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ControlChanged(Sender: TObject);
    procedure ComboClassChange(Sender: TObject);
    procedure ChkUsedPlanJumpChange(Sender: TObject);
    procedure BtnBrowseNodeClick(Sender: TObject);
    procedure BtnContextAddClick(Sender: TObject);
    procedure BtnContextDelClick(Sender: TObject);
    procedure BtnContextPropClick(Sender: TObject);
    procedure ListViewContextsDblClick(Sender: TObject);
    procedure BtnPlanAddClick(Sender: TObject);
    procedure BtnPlanDelClick(Sender: TObject);
    procedure BtnPlanPropClick(Sender: TObject);
    procedure ListViewPlanDblClick(Sender: TObject);
    procedure EditorScriptChange(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure BtnApplyClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
    procedure BtnCheckDataClick(Sender: TObject);
    procedure BtnMessageOkClick(Sender: TObject);
    procedure PnlMessageOverlayResize(Sender: TObject);
    procedure BtnExpandScriptClick(Sender: TObject);
    procedure BtnCompletionClick(Sender: TObject);
    procedure BtnCheckSyntaxClick(Sender: TObject);
    procedure BtnGoDeclClick(Sender: TObject);
    procedure BtnFindSymbolsClick(Sender: TObject);
    procedure BtnPickImagesClick(Sender: TObject);
    procedure BtnDelImageClick(Sender: TObject);
    procedure BtnPickVideosClick(Sender: TObject);
    procedure BtnDelVideoClick(Sender: TObject);
    procedure CbRichLineChange(Sender: TObject);
    procedure CbRichStyleChange(Sender: TObject);
    procedure EdRichIconChange(Sender: TObject);
    procedure BtnPickRichIconClick(Sender: TObject);
    procedure BtnPickBgmClick(Sender: TObject);
    procedure BtnPickSoundClick(Sender: TObject);
    procedure BtnNumberImageOnClick(Sender: TObject);
    procedure BtnNumberImageOffClick(Sender: TObject);
    procedure BtnScriptTemplateClick(Sender: TObject);
    procedure BtnRefLibraryClick(Sender: TObject);
    procedure RowModeChange(Sender: TObject);
    procedure SlotTabClick(Sender: TObject);
    procedure RefLibraryUnitClick(Sender: TObject);
    procedure TimerLintTimer(Sender: TObject);
    procedure TimerCompletionTimer(Sender: TObject);
    procedure TimerSignatureTimer(Sender: TObject);
    procedure TimerHoverTimer(Sender: TObject);
    procedure EditorScriptKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditorScriptKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure EditorScriptMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure EditorScriptMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: Integer);
    procedure EditorScriptMouseLeave(Sender: TObject);
    procedure EditorScriptExit(Sender: TObject);
    procedure CompletionExecute(Sender: TObject);
    procedure CompletionBeforeExecute(ASender: TSynBaseCompletion;
      var ACurrentString: String; var APosition: Integer;
      var AnX, AnY: Integer; var AnResult: TOnBeforeExeucteFlags);
  private
    FKind: TItemEditorKind;
    FProject: TV2Project;
    FProjectDir: string;
    FNodeMenuIDs: TStringList;
    FNodeBattleIDs: TStringList;
    FRefLibraryMenu: TPopupMenu;
    FNode: TV2Node;
    FTask: TV2Task;
    FNumber: TV2Number;
    FUnit: TV2ScriptUnit;
    FScript: TV2Script;
    FClassOverride: string;
    FSelectedPath: string;
    FOriginEntries: TList;
    FPlanPaths: TStringList;
    FLinkTaskIDs: TList;
    FLoading: Boolean;
    FModified: Boolean;
    FOnChanged: TNotifyEvent;
    FScriptExpanded: Boolean;
    FScriptSupported: Boolean;
    FScriptUnitMode: Boolean;
    FDarkTheme: Boolean;
    FProjectSymbols: TStringList;
    FProjectUnits: TStringList;
    FLastLintOk: Boolean;
    FShowingSignature: Boolean;
    FSignatureBusy: Boolean;
    TimerSignature: TTimer;
    FHighlighter: TSynFreePascalSyn;
    FCompletion: TSynCompletion;
    FSignHint: TSignHintForm;
    FIntelliSense: TEditorIntelliSense;
    FCompletionDetails: TStringList;
    FInCompletion: Boolean;
    FRichStyles: TStringList;
    FRichIcons: TStringList;
    FRichLoading: Boolean;
    FLastSignature: TEditorSignature;
    FHasSignature: Boolean;
    FHoverTimer: TTimer;
    FHoverX: Integer;
    FHoverY: Integer;
    FBackHistory: array of TPoint;
    FBackCount: Integer;
    FRowParent: TV2Node;
    FRowSlots: TList;
    FRowSnapshots: TList;
    FRowIndex: Integer;
    FRowMode: Integer;
    FRowOrigMode: Integer;
    FRowLoading: Boolean;
    function CandidateField(const ALine: string; AIndex: Integer): string;
    function CurrentScriptSource: string;
    procedure AddCompletionCandidate(const AName, ADetail: string);
    procedure CollectGeneralCompletion;
    function CompletionPaintItem(const AKey: string; ACanvas: TCanvas;
      X, Y: Integer; Selected: Boolean; Index: Integer): Boolean;
    procedure ScheduleCompletion;
    procedure ScheduleSignatureHint;
    procedure HideSignatureHint;
    procedure UpdateSignatureHint;
    procedure ShowScriptCompletion;
    procedure UpdateCallHint;
    function ScriptHasSymbolFields: Boolean;
    function NodeClassHasScript(const AClass: string): Boolean;
    function ScriptContext: TEditorScriptContext;
    procedure UpdateScriptHeaderFields;
    procedure JumpToDiagnosticLine(ALine: Integer);
    procedure JumpToLineCol(ALine, ACharCol: Integer);
    procedure JumpToDeclarationAt(ALine, ACharCol: Integer; APushHistory: Boolean = True);
    procedure PushBackHistory;
    procedure BackToPrevious;
    procedure HideHover;
    procedure ShowHoverAtPoint(AX, AY: Integer);
    procedure OpenSymbolSearch;
    procedure SetDarkTheme(AValue: Boolean);
    procedure ApplyModifiedStyle;
    procedure SetSyntaxStatus(const AText: string; AState: Integer);
    procedure UpdateKindVisuals;
    function EffectiveItemClass: string;
    function SelectedLinkTaskID: Integer;
    function NodeTitle(const APath: string): string;
    function NodeDisplayLabel(const APath: string): string;
    procedure UpdateNodePathDisplay;
    procedure EnsureRichRows;
    procedure LoadRichRow(AIndex: Integer);
    procedure CommitRichRow(AIndex: Integer);
    procedure RebuildRichLineCombo;
    procedure SetupClassCombo(const AValues: array of string; const ACurrent: string);
    procedure ClearOriginEntries;
    procedure RebuildContextList;
    procedure RebuildPlanList;
    procedure UpdatePlanChecks;
    procedure RebuildLinkTaskCombo;
    procedure MarkPropertyChanged(const AMsg: string);
    procedure ResetRowEditor;
    procedure InitRowEditor;
    procedure UpdateSlotTabs;
    procedure SaveCurrentSlotToNode;
    procedure LoadSlotNode(AIndex: Integer);
    function FindParentNode(ANode: TV2Node): TV2Node;
    procedure CollectRowSlots(AParent: TV2Node; AList: TList);
    procedure RebuildRowSlots(AParent: TV2Node; ACurrent: TV2Node; ACols: Integer);
    function CaptureSnapshot(ANode: TV2Node): TRowSlotSnapshot;
    procedure RestoreSnapshot(ANode: TV2Node; ASnap: TRowSlotSnapshot);
    procedure RestoreRowOnCancel;
    procedure HideAllOptional;
    procedure LayoutProps;
    procedure ScrollPropsMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure CollectDataIssues(AList: TStrings; var AHasError: Boolean);
    procedure ShowModernMessage(const ATitle, AText: string; AError: Boolean);
    function ValidateCurrentData(AShowDialog: Boolean): Boolean;
    procedure SetRow(AIndex: Integer; const ALabel, AValue: string);
    procedure ConfigureNode;
    procedure ConfigureTask;
    procedure ConfigureNumber;
    procedure ConfigureScriptUnit;
    procedure ApplyScriptPaneLayout;
    procedure UpdateScriptLibraryMenu;
    procedure InsertLibraryUnit(const AUnitName: string);
    procedure LoadNodeValues;
    procedure LoadTaskValues;
    procedure LoadNumberValues;
    procedure LoadScriptFields;
    procedure SetModified(AValue: Boolean);
    procedure ScheduleLint;
    function RunSyntaxCheck(AShowMessage: Boolean; AJumpToError: Boolean = True): Boolean;
  public
    procedure SetProjectContext(AProject: TV2Project; const AProjectDir: string = '');
    procedure SetProjectSymbols(ASymbols: TStrings);
    procedure BindNode(ANode: TV2Node; const ADesc: string = '');
    procedure BindTask(ATask: TV2Task; const ADesc: string = '');
    procedure BindNumber(ANumber: TV2Number; const ADesc: string = '');
    procedure BindScriptUnit(AUnit: TV2ScriptUnit; const ADesc: string = '');
    function ApplyEdits: Boolean;
    function CheckScriptSyntax(AShowMessage: Boolean = False): Boolean;
    procedure FocusScript;
    property Kind: TItemEditorKind read FKind;
    property Node: TV2Node read FNode;
    property Task: TV2Task read FTask;
    property Number: TV2Number read FNumber;
    property ScriptUnit: TV2ScriptUnit read FUnit;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme;
    property Modified: Boolean read FModified;
    property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
    property ExpandScriptOnOpen: Boolean read FScriptExpanded write FScriptExpanded;
  end;

function VariantFromDialogText(const s: string; const Old: Variant): Variant;

implementation

{$R *.lfm}

constructor TRowSlotSnapshot.Create;
begin
  inherited Create;
  Images := TStringList.Create;
  Videos := TStringList.Create;
  PlanJumpTable := TStringList.Create;
  ScriptCode := TStringList.Create;
  LinkTaskProgress := -1;
  ActivePlanIndex := -1;
  Visible := True;
end;

destructor TRowSlotSnapshot.Destroy;
begin
  Images.Free;
  Videos.Free;
  PlanJumpTable.Free;
  ScriptCode.Free;
  inherited Destroy;
end;

function VariantFromDialogText(const s: string; const Old: Variant): Variant;
var
  t: string;
  i64: Int64;
  d: Double;
  vt: Integer;
begin
  t := Trim(s);
  vt := VarType(Old) and varTypeMask;
  case vt of
    varBoolean:
      begin
        if SameText(t, 'true') or (t = '1') then
          Exit(True)
        else if SameText(t, 'false') or (t = '0') then
          Exit(False);
      end;
    varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64:
      begin
        if TryStrToInt64(t, i64) then
        begin
          if (i64 >= Low(Integer)) and (i64 <= High(Integer)) then
            Exit(Integer(i64))
          else
            Exit(i64);
        end;
        if TryStrToFloat(t, d) then
          Exit(d);
      end;
    varSingle, varDouble, varCurrency:
      begin
        if TryStrToFloat(t, d) then
          Exit(d);
        if TryStrToInt64(t, i64) then
          Exit(Double(i64));
      end;
  end;
  Result := Variant(U8Text(s));
end;

function TaskClassDisplay(const AClass: string): string;
begin
  if SameText(AClass, '!Base') or SameText(AClass, 'Base') then
    Result := '基础任务（!Base）'
  else if SameText(AClass, 'ClockTimeBase') then
    Result := '计时任务（ClockTimeBase）'
  else
    Result := AClass;
end;

function TaskClassFromDisplay(const AText: string): string;
var
  s: string;
begin
  s := Trim(AText);
  if (s = '基础任务（!Base）') or (s = '基础任务（Base）') or SameText(s, '!Base') then
    Result := '!Base'
  else if (s = '计时任务（ClockTimeBase）') or SameText(s, 'ClockTimeBase') then
    Result := 'ClockTimeBase'
  else
    Result := s;
end;

function BattleModeLabel(const AMode: string): string;
begin
  if SameText(AMode, 'duel') then Result := '回合对决'
  else if SameText(AMode, 'tactical') then Result := '见招拆招'
  else if SameText(AMode, 'quick') then Result := '快速推演'
  else Result := AMode;
end;

{ ============================ lifecycle ================================ }

procedure TItemEditorDialog.FormCreate(Sender: TObject);
begin
  FKind := ikNode;
  FProject := nil;
  FProjectDir := '';
  FNodeMenuIDs := TStringList.Create;
  FNodeBattleIDs := TStringList.Create;
  FRefLibraryMenu := TPopupMenu.Create(Self);
  FNode := nil;
  FTask := nil;
  FNumber := nil;
  FUnit := nil;
  FScript := nil;
  FClassOverride := '';
  FSelectedPath := '';
  FOriginEntries := TList.Create;
  FPlanPaths := TStringList.Create;
  FLinkTaskIDs := TList.Create;
  FLoading := False;
  FModified := False;
  FScriptExpanded := True;
  FScriptSupported := False;
  FScriptUnitMode := False;
  FDarkTheme := False;
  FLastLintOk := True;
  FProjectSymbols := TStringList.Create;
  FProjectUnits := TStringList.Create;
  TimerLint.Enabled := False;
  KeyPreview := True;
  OnResize := FormResize;
  OnShow := FormShow;
  if Assigned(ScrollProps) then
  begin
    { 关闭 TScrollBox 的自动范围计算：窗体里许多隐藏字段仍保留设计期 Top，
      AutoScroll 会把它们算进滚动范围，导致滚动条过长、滚轮滚半天。 }
    ScrollProps.AutoScroll := False;
    ScrollProps.HorzScrollBar.Visible := False;
    ScrollProps.VertScrollBar.Visible := True;
    ScrollProps.VertScrollBar.Increment := 64;
    ScrollProps.VertScrollBar.Smooth := False;
    { 拖动滚动条滑块时必须实时跟踪（SB_THUMBTRACK），否则拖动过程内容不跟动。 }
    ScrollProps.VertScrollBar.Tracking := True;
    ScrollProps.OnMouseWheel := ScrollPropsMouseWheel;
  end;
  LoadToolIcons(ImagesDialog);
  FHighlighter := TSynFreePascalSyn.Create(Self);
  ConfigureDelphiPascalHighlighter(FHighlighter);
  EditorScript.Highlighter := FHighlighter;
  EditorScript.Font.Name := 'Consolas';
  EditorScript.Font.Height := -16;
  EditorScript.Gutter.Visible := True;
  EditorScript.Gutter.AutoSize := True;
  EditorScript.Options := EditorScript.Options + [eoAutoIndent, eoTabsToSpaces,
    eoBracketHighlight, eoPersistentCaret];
  EditorScript.TabWidth := 2;
  FCompletion := TSynCompletion.Create(Self);
  FIntelliSense := TEditorIntelliSense.Create;
  FCompletionDetails := TStringList.Create;
  FRichStyles := TStringList.Create;
  FRichIcons := TStringList.Create;
  if CbRichStyle <> nil then
  begin
    CbRichStyle.Items.Clear;
    CbRichStyle.Items.Add('正常');
    CbRichStyle.Items.Add('高亮');
    CbRichStyle.Items.Add('低亮');
    CbRichStyle.ItemIndex := 0;
  end;
  FCompletionDetails.CaseSensitive := False;
  FHasSignature := False;
  FCompletion.Editor := EditorScript;
  FCompletion.OnExecute := CompletionExecute;
  FCompletion.OnBeforeExecute := CompletionBeforeExecute;
  FCompletion.OnPaintItem := CompletionPaintItem;
  FCompletion.LinesInWindow := 11;
  FCompletion.Width := 420;
  FCompletion.ShowSizeDrag := False;
  FCompletion.AutoUseSingleIdent := False;
  FCompletion.ShortCut := ShortCut(VK_SPACE, [ssCtrl]);
  try
    FCompletion.TheForm.Color := clWhite;
  except
  end;
  FSignHint := TSignHintForm.Create(Self);
  TimerCompletion := TTimer.Create(Self);
  TimerCompletion.Interval := 30;
  TimerCompletion.Enabled := False;
  TimerCompletion.OnTimer := TimerCompletionTimer;
  FSignatureBusy := False;
  TimerSignature := TTimer.Create(Self);
  TimerSignature.Interval := 90;
  TimerSignature.Enabled := False;
  TimerSignature.OnTimer := TimerSignatureTimer;
  EditorScript.OnKeyUp := EditorScriptKeyUp;
  EditorScript.OnKeyDown := EditorScriptKeyDown;
  EditorScript.OnMouseDown := EditorScriptMouseDown;
  EditorScript.OnMouseMove := EditorScriptMouseMove;
  EditorScript.OnMouseLeave := EditorScriptMouseLeave;
  EditorScript.OnExit := EditorScriptExit;
  FHoverTimer := TTimer.Create(Self);
  FHoverTimer.Enabled := False;
  FHoverTimer.Interval := 350;
  FHoverTimer.OnTimer := TimerHoverTimer;
  FHoverX := 0;
  FHoverY := 0;
  FBackCount := 0;
  FRowParent := nil;
  FRowSlots := TList.Create;
  FRowSnapshots := TList.Create;
  FRowIndex := 0;
  FRowMode := 0;
  FRowOrigMode := 0;
  FRowLoading := False;
  if PanelHover <> nil then
    PanelHover.Visible := False;
  if MemoHover <> nil then
  begin
    MemoHover.Color := clWhite;
    MemoHover.Font.Color := RGBColor(38, 38, 38);
    MemoHover.Font.Name := 'Microsoft YaHei UI';
    MemoHover.Font.Height := -13;
    MemoHover.ParentFont := False;
  end;
  ChkScriptActive.Visible := False;
  ChkScriptUsedSymbol.Visible := False;
  LblScriptSymbol.Visible := False;
  EdScriptSymbol.Visible := False;
  BtnExpandScript.Visible := True;
  BtnExpandScript.Caption := '折叠脚本';
  BtnExpandScript.Hint := '折叠或展开右侧脚本编辑区';
  BtnExpandScript.ShowHint := True;
  { 上下文正文表 / 计划跳转表的操作按钮改为图标按钮，文字放进 Hint，避免属性区一排文字按钮。 }
  BtnContextAdd.Caption := ''; BtnContextAdd.Hint := '新增正文条目'; BtnContextAdd.ShowHint := True;
  BtnContextDel.Caption := ''; BtnContextDel.Hint := '删除所选正文条目'; BtnContextDel.ShowHint := True;
  BtnContextProp.Caption := ''; BtnContextProp.Hint := '编辑所选正文条目'; BtnContextProp.ShowHint := True;
  BtnPlanAdd.Caption := ''; BtnPlanAdd.Hint := '添加计划跳转条目'; BtnPlanAdd.ShowHint := True;
  BtnPlanDel.Caption := ''; BtnPlanDel.Hint := '删除所选计划跳转'; BtnPlanDel.ShowHint := True;
  BtnPlanProp.Caption := ''; BtnPlanProp.Hint := '编辑所选计划跳转'; BtnPlanProp.ShowHint := True;
  if ListViewPlan <> nil then
    ListViewPlan.Checkboxes := True;
  ApplyModifiedStyle;
  SetSyntaxStatus('语法状态：尚未检查', 0);
  LblDialogStatus.Caption := '修改后点击“应用”写入内存，点击“确定”应用并关闭；可同时打开多个窗口互相参照。';
end;

procedure TItemEditorDialog.FormDestroy(Sender: TObject);
begin
  if Assigned(FSignHint) then
    FSignHint.HideSignature;
  if Assigned(TimerSignature) then
  begin
    TimerSignature.Enabled := False;
    TimerSignature.Free;
    TimerSignature := nil;
  end;
  if Assigned(FHoverTimer) then
  begin
    FHoverTimer.Enabled := False;
    FHoverTimer.Free;
    FHoverTimer := nil;
  end;
  FCompletionDetails.Free;
  FRichStyles.Free;
  FRichIcons.Free;
  FIntelliSense.Free;
  ClearOriginEntries;
  FOriginEntries.Free;
  FPlanPaths.Free;
  FLinkTaskIDs.Free;
  FProjectUnits.Free;
  FProjectSymbols.Free;
  FNodeMenuIDs.Free;
  FNodeBattleIDs.Free;
  ResetRowEditor;
  FRowSlots.Free;
  FRowSnapshots.Free;
end;

procedure TItemEditorDialog.FormShow(Sender: TObject);
begin
  if Trim(EditorScript.Text) <> '' then
    ScheduleLint;
end;

procedure TItemEditorDialog.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FModified then
  begin
    if MessageDlg('当前窗口有尚未应用的修改，确定放弃？', mtConfirmation,
      [mbYes, mbNo], 0) <> mrYes then
      CanClose := False;
  end;
end;

procedure TItemEditorDialog.FormResize(Sender: TObject);
begin
  if PanelProps.Visible and not FScriptUnitMode then
    LayoutProps;
end;

procedure TItemEditorDialog.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Assigned(PnlMessageOverlay) and PnlMessageOverlay.Visible then
  begin
    if (Key = VK_ESCAPE) or (Key = VK_RETURN) then
    begin
      PnlMessageOverlay.Visible := False;
      Key := 0;
    end;
    Exit;
  end;
  if (Key = VK_RETURN) and (ActiveControl is TEdit) then
  begin
    BtnOKClick(Sender);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = EditorScript) and (Key = VK_F12) then
  begin
    HideHover;
    JumpToDeclarationAt(EditorScript.CaretY, EditorScript.CaretX, True);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = EditorScript) and (Key = Ord('F')) and
     (ssCtrl in Shift) and (ssShift in Shift) then
  begin
    HideHover;
    OpenSymbolSearch;
    Key := 0;
    Exit;
  end;
  if (ActiveControl = EditorScript) and (Key = VK_LEFT) and (ssAlt in Shift) then
  begin
    BackToPrevious;
    Key := 0;
    Exit;
  end;
  if Key = VK_F7 then
  begin
    HideSignatureHint;
    RunSyntaxCheck(True);
    Key := 0;
  end
  else if (Key = 32) and (ssCtrl in Shift) then
  begin
    ShowScriptCompletion;
    Key := 0;
  end
  else if (Key = VK_ESCAPE) and (FSignHint <> nil) and FSignHint.IsShown then
  begin
    HideSignatureHint;
    Key := 0;
  end;
end;

{ ============================ state / status ========================== }

procedure TItemEditorDialog.SetDarkTheme(AValue: Boolean);
begin
  { 编辑器统一使用 Windows 原生单主题；保留属性以兼容调用方。 }
  FDarkTheme := False;
end;

procedure TItemEditorDialog.ApplyModifiedStyle;
begin
  if FModified then
  begin
    LblModified.Caption := '已修改 · 待应用';
    LblModified.Font.Color := clMaroon;
  end
  else
  begin
    LblModified.Caption := '未修改';
    LblModified.Font.Color := clGray;
  end;
end;

procedure TItemEditorDialog.SetSyntaxStatus(const AText: string; AState: Integer);
begin
  LblScriptStatus.Caption := AText;
  case AState of
    1: LblScriptStatus.Font.Color := clGreen;
    2: LblScriptStatus.Font.Color := clRed;
    3: LblScriptStatus.Font.Color := clOlive;
  else
    LblScriptStatus.Font.Color := clGray;
  end;
end;

procedure TItemEditorDialog.UpdateKindVisuals;
begin
  { 原生界面不再绘制彩色类型徽标，类型信息显示在标题与元信息中。 }
end;

procedure TItemEditorDialog.SetModified(AValue: Boolean);
begin
  FModified := AValue;
  ApplyModifiedStyle;
end;

procedure TItemEditorDialog.ControlChanged(Sender: TObject);
begin
  if FLoading then Exit;
  SetModified(True);
  LblDialogStatus.Caption := '属性已修改，尚未写入内存。';
  if Sender = EdPlanIndex then
    UpdatePlanChecks;
  if Sender = ChkScriptUsedSymbol then
  begin
    UpdateScriptHeaderFields;
    ScheduleLint;
  end;
  if (Sender = ChkScriptActive) or (Sender = EdScriptSymbol) or
     (FScriptUnitMode and (Sender = EdText)) then
    ScheduleLint;
end;

procedure TItemEditorDialog.ComboClassChange(Sender: TObject);
var
  newCls, saveID, saveText, saveSym: string;
  saveExpanded, saveScriptActive, saveUsedSym: Boolean;
  saveLines: TStringList;
begin
  if FLoading then Exit;
  if (CbClass = nil) or (CbClass.ItemIndex < 0) then Exit;
  newCls := Trim(CbClass.Text);
  if newCls = '' then Exit;
  if FKind = ikTask then
    newCls := TaskClassFromDisplay(newCls);
  if SameText(newCls, EffectiveItemClass) then Exit;

  saveID := EdID.Text;
  saveText := EdText.Text;
  saveExpanded := ChkExpanded.Checked;
  saveScriptActive := ChkScriptActive.Checked;
  saveUsedSym := (ChkScriptUsedSymbol <> nil) and ChkScriptUsedSymbol.Checked;
  saveSym := EdScriptSymbol.Text;
  saveLines := TStringList.Create;
  try
    saveLines.Assign(EditorScript.Lines);
    FClassOverride := newCls;
    if FIntelliSense <> nil then
      FIntelliSense.SetContext(ScriptContext, EffectiveItemClass);
    FLoading := True;
    try
      if FKind = ikNode then
      begin
        ConfigureNode;
        LoadNodeValues;
        EdID.Text := saveID;
        EdText.Text := saveText;
        ChkExpanded.Checked := saveExpanded;
        LoadScriptFields;
      end
      else if FKind = ikTask then
      begin
        ConfigureTask;
        LoadTaskValues;
        LoadScriptFields;
      end;
      if FScript <> nil then
      begin
        ChkScriptActive.Checked := saveScriptActive;
        if ChkScriptUsedSymbol <> nil then
          ChkScriptUsedSymbol.Checked := saveUsedSym;
        EdScriptSymbol.Text := saveSym;
        EditorScript.Lines.Assign(saveLines);
        UpdateScriptHeaderFields;
      end;
    finally
      FLoading := False;
    end;
  finally
    saveLines.Free;
  end;
  MarkPropertyChanged('类型已切换为 ' + newCls + '，点击“应用”写入模型。');
end;

procedure TItemEditorDialog.ChkUsedPlanJumpChange(Sender: TObject);
begin
  if FLoading then Exit;
  ControlChanged(Sender);
  if ChkUsedPlanJump.Checked and (FPlanPaths.Count = 0) then
  begin
    if Trim(FSelectedPath) <> '' then
    begin
      FPlanPaths.Add(FSelectedPath);
      RebuildPlanList;
      EdPlanIndex.Text := '0';
      LblDialogStatus.Caption := '已使用默认跳转节点创建第 0 条计划跳转。';
    end
    else
      LblDialogStatus.Caption := '计划跳转表为空：请先选择“默认跳转节点”，再点击“添加”。';
  end;
end;

procedure TItemEditorDialog.BtnBrowseNodeClick(Sender: TObject);
var
  cls, prompt, p: string;
begin
  if FProject = nil then
  begin
    ShowMessage('当前没有工程上下文，无法选择节点。');
    Exit;
  end;
  cls := EffectiveItemClass;
  if SameText(cls, 'Root') then
    prompt := '选择根节点的入口节点：'
  else if SameText(cls, 'Introduce') then
    prompt := '选择引导目标节点：'
  else
    prompt := '选择默认跳转节点：';
  p := TNodePickerDialog.PickNode(FProject, FSelectedPath, prompt);
  if p <> '' then
  begin
    FSelectedPath := p;
    UpdateNodePathDisplay;
    MarkPropertyChanged('已选择节点：' + p);
  end;
end;

procedure TItemEditorDialog.BtnContextAddClick(Sender: TObject);
var
  entry: TStringList;
begin
  entry := TStringList.Create;
  try
    entry.Assign(MemoMain.Lines);
    if not TTextEditDialog.EditText('新增正文条目',
      '输入正文条目（OriginTextTable）内容，可多行：', entry) then
      Exit;
    FOriginEntries.Add(entry);
    entry := nil;
  finally
    entry.Free;
  end;
  RebuildContextList;
  MarkPropertyChanged('已新增正文表条目，点击“应用”写入模型。');
end;

procedure TItemEditorDialog.BtnContextDelClick(Sender: TObject);
var
  i: Integer;
  deleted: Boolean;
begin
  if ListViewContexts.SelCount = 0 then Exit;
  deleted := False;
  for i := ListViewContexts.Items.Count - 1 downto 0 do
    if ListViewContexts.Items[i].Selected then
    begin
      TStringList(FOriginEntries[i]).Free;
      FOriginEntries.Delete(i);
      deleted := True;
    end;
  if deleted then
  begin
    RebuildContextList;
    MarkPropertyChanged('已删除正文表条目，点击“应用”写入模型。');
  end;
end;

procedure TItemEditorDialog.BtnContextPropClick(Sender: TObject);
var
  idx: Integer;
  entry: TStringList;
begin
  if ListViewContexts.SelCount <> 1 then Exit;
  idx := ListViewContexts.Selected.Index;
  if (idx < 0) or (idx >= FOriginEntries.Count) then Exit;
  entry := TStringList(FOriginEntries[idx]);
  if TTextEditDialog.EditText('编辑正文条目',
    '修改正文条目（OriginTextTable）内容，可多行：', entry) then
  begin
    RebuildContextList;
    ListViewContexts.ItemIndex := idx;
    MarkPropertyChanged('已修改正文表条目，点击“应用”写入模型。');
  end;
end;

procedure TItemEditorDialog.ListViewContextsDblClick(Sender: TObject);
begin
  BtnContextPropClick(Sender);
end;

procedure TItemEditorDialog.BtnPlanAddClick(Sender: TObject);
var
  p: string;
begin
  if FProject = nil then
  begin
    ShowMessage('当前没有工程上下文，无法选择计划跳转目标。');
    Exit;
  end;
  p := TNodePickerDialog.PickNode(FProject, FSelectedPath,
    '添加计划跳转目标节点：');
  if p = '' then Exit;
  FPlanPaths.Add(p);
  RebuildPlanList;
  if ListViewPlan.Items.Count > 0 then
    ListViewPlan.ItemIndex := ListViewPlan.Items.Count - 1;
  MarkPropertyChanged('已添加计划跳转目标，点击“应用”写入模型。');
end;

procedure TItemEditorDialog.BtnPlanDelClick(Sender: TObject);
var
  i: Integer;
  deleted: Boolean;
begin
  if ListViewPlan.SelCount = 0 then Exit;
  deleted := False;
  for i := ListViewPlan.Items.Count - 1 downto 0 do
    if ListViewPlan.Items[i].Selected then
    begin
      if (i >= 0) and (i < FPlanPaths.Count) then
        FPlanPaths.Delete(i);
      deleted := True;
    end;
  if deleted then
  begin
    RebuildPlanList;
    MarkPropertyChanged('已删除计划跳转目标，点击“应用”写入模型。');
  end;
end;

procedure TItemEditorDialog.BtnPlanPropClick(Sender: TObject);
var
  idx: Integer;
  p: string;
begin
  if ListViewPlan.SelCount <> 1 then Exit;
  idx := ListViewPlan.Selected.Index;
  if (idx < 0) or (idx >= FPlanPaths.Count) then Exit;
  if FProject = nil then
  begin
    ShowMessage('当前没有工程上下文，无法选择计划跳转目标。');
    Exit;
  end;
  p := TNodePickerDialog.PickNode(FProject, FPlanPaths[idx],
    '替换计划跳转目标节点：');
  if p = '' then Exit;
  FPlanPaths[idx] := p;
  RebuildPlanList;
  if idx < ListViewPlan.Items.Count then
    ListViewPlan.ItemIndex := idx;
  MarkPropertyChanged('已修改计划跳转目标，点击“应用”写入模型。');
end;

procedure TItemEditorDialog.ListViewPlanDblClick(Sender: TObject);
begin
  BtnPlanPropClick(Sender);
end;

procedure TItemEditorDialog.EditorScriptChange(Sender: TObject);
var
  lastCh: Char;
begin
  if FLoading then Exit;
  HideHover;
  SetModified(True);
  LblDialogStatus.Caption := '脚本已修改，尚未写入内存。';
  { 键入任何字符后旧签名已过期，立即收起，避免用旧提示误导；
    新签名由 OnChange 字符上下文/防抖计时器统一调度，不能每次按键都同步解析。 }
  if (not FShowingSignature) and FHasSignature then
    HideSignatureHint;
  UpdateCallHint;
  if (not FShowingSignature) and
     (not (Assigned(FCompletion) and FCompletion.IsActive)) then
  begin
    lastCh := EditorLineCharBeforeCaret(EditorScript.LineText, EditorScript.CaretX);
    if (lastCh = '(') or (lastCh = ',') then
      ScheduleSignatureHint;
  end;
  if (not FInCompletion) and (not FCompletion.IsActive) and
     EditorLineHasMemberDot(EditorScript.LineText, EditorScript.CaretX) then
    ScheduleCompletion;
  ScheduleLint;
end;

procedure TItemEditorDialog.ScheduleLint;
begin
  if FLoading then Exit;
  TimerLint.Enabled := False;
  TimerLint.Enabled := True;
  SetSyntaxStatus('语法状态：内容已修改，等待自动检查…', 0);
end;

procedure TItemEditorDialog.TimerLintTimer(Sender: TObject);
begin
  TimerLint.Enabled := False;
  if FLoading then Exit;
  { 自动检查只更新状态，不抢光标/选区，避免打断输入。 }
  RunSyntaxCheck(False, False);
end;

procedure TItemEditorDialog.JumpToDiagnosticLine(ALine: Integer);
var
  p: TPoint;
  lineLen: Integer;
begin
  if ALine < 1 then ALine := 1;
  if ALine > EditorScript.Lines.Count then
    ALine := EditorScript.Lines.Count;
  if ALine < 1 then Exit;
  lineLen := Length(UTF8String(EditorScript.Lines[ALine - 1]));
  EditorScript.CaretX := 1;
  EditorScript.CaretY := ALine;
  p.X := 1;
  p.Y := ALine;
  EditorScript.BlockBegin := p;
  p.X := lineLen + 1;
  EditorScript.BlockEnd := p;
  EditorScript.SetFocus;
  EditorScript.MoveCaretToVisibleArea;
end;

procedure TItemEditorDialog.JumpToLineCol(ALine, ACharCol: Integer);
var
  lineLen: Integer;
begin
  if ALine < 1 then ALine := 1;
  if ALine > EditorScript.Lines.Count then
    ALine := EditorScript.Lines.Count;
  if ALine < 1 then Exit;
  lineLen := Length(UTF8String(EditorScript.Lines[ALine - 1]));
  if ACharCol < 1 then ACharCol := 1;
  if ACharCol > lineLen + 1 then ACharCol := lineLen + 1;
  EditorScript.CaretX := ACharCol;
  EditorScript.CaretY := ALine;
  EditorScript.BlockBegin := Point(ACharCol, ALine);
  EditorScript.BlockEnd := Point(ACharCol, ALine);
  EditorScript.SetFocus;
  EditorScript.MoveCaretToVisibleArea;
end;

procedure TItemEditorDialog.PushBackHistory;
begin
  if FBackCount >= Length(FBackHistory) then
    SetLength(FBackHistory, Length(FBackHistory) + 16);
  FBackHistory[FBackCount] := Point(EditorScript.CaretX, EditorScript.CaretY);
  Inc(FBackCount);
  if FBackCount > 64 then
  begin
    Move(FBackHistory[1], FBackHistory[0], (FBackCount - 1) * SizeOf(TPoint));
    Dec(FBackCount);
  end;
end;

procedure TItemEditorDialog.BackToPrevious;
var
  p: TPoint;
begin
  HideHover;
  if FBackCount <= 0 then
  begin
    LblDialogStatus.Caption := '没有可返回的脚本位置。';
    Exit;
  end;
  Dec(FBackCount);
  p := FBackHistory[FBackCount];
  JumpToLineCol(p.Y, p.X);
  LblDialogStatus.Caption := Format('已返回上一个脚本位置（第 %d 行，第 %d 列）。', [p.Y, p.X]);
end;

procedure TItemEditorDialog.JumpToDeclarationAt(ALine, ACharCol: Integer;
  APushHistory: Boolean);
var
  decl: TEditorDeclaration;
begin
  if FLoading or (Trim(EditorScript.Text) = '') then Exit;
  decl := FIntelliSense.QueryDeclaration(CurrentScriptSource, ALine, ACharCol);
  if (not decl.Found) or (Trim(decl.QualifiedName) = '') then
  begin
    if Trim(decl.Diagnostic) <> '' then
      LblDialogStatus.Caption := '未找到声明：' + decl.Diagnostic
    else
      LblDialogStatus.Caption := '光标处没有可定位的声明。';
    Exit;
  end;
  if decl.Jumpable then
  begin
    if APushHistory then PushBackHistory;
    JumpToLineCol(decl.Line, decl.Column);
    LblDialogStatus.Caption := Format('已跳转到声明 [%s] %s（第 %d 行，第 %d 列）',
      [decl.KindName, decl.QualifiedName, decl.Line, decl.Column]);
  end
  else
  begin
    if Trim(decl.KindName) <> '' then
      LblDialogStatus.Caption := Format('声明 [%s] %s 属于注入头部或宿主类，没有可跳转的脚本源码。',
        [decl.KindName, decl.QualifiedName])
    else
      LblDialogStatus.Caption := '该声明来自注入头部或宿主类，没有可跳转的脚本源码。';
  end;
end;

procedure TItemEditorDialog.HideHover;
begin
  if Assigned(FHoverTimer) then
    FHoverTimer.Enabled := False;
  if Assigned(PanelHover) and PanelHover.Visible then
    PanelHover.Visible := False;
end;

procedure TItemEditorDialog.ShowHoverAtPoint(AX, AY: Integer);
var
  pt, sp: TPoint;
  decl, p: TEditorDeclaration;
  lines: TStringList;
  flags, loc, footer, sig: string;
  w, h, i, textW: Integer;
  l: string;
begin
  if (PanelHover = nil) or (MemoHover = nil) or FLoading or EditorScript.ReadOnly then
  begin
    HideHover;
    Exit;
  end;
  pt := EditorScript.PixelsToRowColumn(Point(AX, AY));
  if (pt.Y < 1) or (pt.Y > EditorScript.Lines.Count) or (pt.X < 1) then
  begin
    HideHover;
    Exit;
  end;
  decl := FIntelliSense.QueryDeclaration(CurrentScriptSource, pt.Y, pt.X);
  if (not decl.Found) or (Trim(decl.QualifiedName) = '') then
  begin
    HideHover;
    Exit;
  end;
  lines := TStringList.Create;
  try
    lines.Add(Format('[%s] %s', [decl.KindName, decl.QualifiedName]));
    sig := Trim(decl.Signature);
    if sig = '' then sig := Trim(decl.TypeName);
    if sig = '' then sig := Trim(decl.Identifier);
    if sig <> '' then lines.Add(sig);
    loc := '';
    if Trim(decl.UnitName) <> '' then loc := '单元 ' + decl.UnitName;
    if decl.Jumpable then
    begin
      if loc <> '' then loc := loc + ' · ';
      loc := loc + Format('第 %d 行 第 %d 列', [decl.Line, decl.Column]);
    end
    else if loc = '' then
      loc := '注入头部 / 宿主类 / 引擎内置符号';
    if loc <> '' then lines.Add(loc);
    flags := '';
    if decl.IsInherited then flags := flags + '继承成员  ';
    if decl.IsStatic or decl.IsClassMember then flags := flags + '静态/类成员  ';
    if decl.IsLocal then flags := flags + '局部声明  ';
    if decl.IsOverload then flags := flags + '重载  ';
    if Trim(flags) <> '' then lines.Add('属性：' + Trim(flags));
    if decl.Jumpable then
      footer := 'F12 / Ctrl+Click 跳转声明 · Alt+← 返回'
    else
      footer := '该符号无脚本源码位置';
    if decl.MatchCount > 1 then
      footer := footer + Format(' · 共 %d 处声明', [decl.MatchCount]);
    lines.Add(footer);

    MemoHover.Lines.BeginUpdate;
    try
      MemoHover.Lines.Assign(lines);
    finally
      MemoHover.Lines.EndUpdate;
    end;

    w := 480;
    if w > PanelScript.ClientWidth - 12 then w := PanelScript.ClientWidth - 12;
    if w < 220 then w := 220;
    h := 22 + lines.Count * 19;
    if h < 78 then h := 78;
    if h > 190 then h := 190;
    sp := PanelScript.ScreenToClient(EditorScript.ClientToScreen(Point(AX, AY)));
    Inc(sp.X, 16);
    Inc(sp.Y, 18);
    if sp.X + w > PanelScript.ClientWidth - 6 then
      sp.X := PanelScript.ClientWidth - w - 6;
    if sp.X < 6 then sp.X := 6;
    if sp.Y + h > PanelScript.ClientHeight - 6 then
      sp.Y := sp.Y - h - 28;
    if sp.Y < 6 then sp.Y := 6;
    if sp.Y + h > PanelScript.ClientHeight - 6 then
      sp.Y := PanelScript.ClientHeight - h - 6;
    PanelHover.SetBounds(sp.X, sp.Y, w, h);
    PanelHover.Visible := True;
    PanelHover.BringToFront;
  finally
    lines.Free;
  end;
end;

procedure TItemEditorDialog.OpenSymbolSearch;
var
  initial: string;
  selected: TEditorSymbolItem;
begin
  if FLoading then Exit;
  HideSignatureHint;
  HideHover;
  initial := EditorWordAt(EditorScript.LineText, EditorScript.CaretX);
  if not TEditorSymbolSearchDialog.Choose(Self, FIntelliSense,
    CurrentScriptSource, initial, selected) then
  begin
    EditorScript.SetFocus;
    Exit;
  end;
  if selected.Jumpable then
  begin
    PushBackHistory;
    JumpToLineCol(selected.Line, selected.Column);
    LblDialogStatus.Caption := Format('已跳转到符号 [%s] %s（第 %d 行，第 %d 列）',
      [selected.KindName, selected.QualifiedName, selected.Line, selected.Column]);
  end
  else
  begin
    EditorScript.SetFocus;
    LblDialogStatus.Caption := Format('符号 [%s] %s 属于宿主/内置符号，没有可跳转的脚本源码。',
      [selected.KindName, selected.QualifiedName]);
  end;
end;

function TItemEditorDialog.RunSyntaxCheck(AShowMessage: Boolean; AJumpToError: Boolean): Boolean;
var
  kind: TZEditorScriptKind;
  report, firstPart, src, unitName, head: string;
  errLine: Integer;
begin
  src := EditorScript.Text;
  if Trim(src) = '' then
  begin
    FLastLintOk := True;
    SetSyntaxStatus('语法状态：脚本为空，不会随工程编译。', 0);
    Result := True;
    Exit;
  end;
  unitName := 'ZEditorCheck';
  if FKind = ikScriptUnit then
  begin
    if FUnit <> nil then
      unitName := string(FUnit.Name);
    head := Trim(Copy(StringReplace(src, #13#10, #10, [rfReplaceAll]), 1, 5));
    if SameText(Copy(head, 1, 5), 'unit ') or SameText(head, 'unit'#10) then
      kind := eskPascalUnit
    else
      kind := eskLegacyLibrary;
  end
  else
    kind := eskLegacyFragment;

  SetSyntaxStatus('语法状态：正在检查…', 0);
  Application.ProcessMessages;
  try
    Result := CheckPascalScriptSource(src, kind, unitName, FProjectUnits, report);
  except
    on E: Exception do
    begin
      Result := False;
      report := '检查过程发生异常，已安全恢复：' + E.Message;
    end;
  end;
  FLastLintOk := Result;
  if Result then
  begin
    SetSyntaxStatus('语法状态：通过 ✓  ' + report, 1);
    LblDialogStatus.Caption := report;
  end
  else
  begin
    firstPart := StringReplace(report, #13#10, '；', [rfReplaceAll]);
    firstPart := StringReplace(firstPart, #10, '；', [rfReplaceAll]);
    if UTF8Length(firstPart) > 140 then
      firstPart := UTF8Copy(firstPart, 1, 139) + '…';
    SetSyntaxStatus('语法状态：未通过 — ' + firstPart, 2);
    errLine := FirstDiagnosticLine(report);
    if errLine > 0 then
    begin
      if AJumpToError then
      begin
        JumpToDiagnosticLine(errLine);
        LblDialogStatus.Caption := '语法检测未通过，已定位到第 ' + IntToStr(errLine) + ' 行。';
      end
      else
        LblDialogStatus.Caption := '语法检测未通过（第 ' + IntToStr(errLine) + ' 行）：' + firstPart;
    end
    else
      LblDialogStatus.Caption := '语法检测未通过：' + firstPart;
  end;
end;

function TItemEditorDialog.CheckScriptSyntax(AShowMessage: Boolean): Boolean;
begin
  TimerLint.Enabled := False;
  Result := RunSyntaxCheck(AShowMessage);
end;

{ ============================ completion ============================== }

function TItemEditorDialog.CurrentScriptSource: string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to EditorScript.Lines.Count - 1 do
  begin
    if i > 0 then
      Result := Result + #10;
    Result := Result + EditorScript.Lines[i];
  end;
end;

function TItemEditorDialog.CandidateField(const ALine: string; AIndex: Integer): string;
var
  parts: TStringList;
begin
  Result := '';
  parts := TStringList.Create;
  try
    parts.StrictDelimiter := True;
    parts.Delimiter := #9;
    parts.DelimitedText := ALine;
    if (AIndex >= 0) and (AIndex < parts.Count) then
      Result := parts[AIndex];
  finally
    parts.Free;
  end;
end;

procedure TItemEditorDialog.AddCompletionCandidate(const AName, ADetail: string);
var
  i: Integer;
  detail: string;
begin
  if Trim(AName) = '' then Exit;
  for i := 0 to FCompletion.ItemList.Count - 1 do
    if SameText(FCompletion.ItemList[i], AName) then Exit;
  FCompletion.ItemList.Add(AName);
  detail := ADetail;
  if UTF8Length(detail) > 280 then
    detail := UTF8Copy(detail, 1, 279) + '…';
  FCompletionDetails.Values[AName] := detail;
end;

procedure TItemEditorDialog.CollectGeneralCompletion;
const
  Keywords: array[0..34] of string = (
    'begin', 'end', 'if', 'then', 'else', 'case', 'of', 'for', 'to', 'downto',
    'while', 'do', 'repeat', 'until', 'try', 'except', 'finally', 'raise',
    'var', 'const', 'procedure', 'function', 'uses', 'unit', 'interface',
    'implementation', 'and', 'or', 'not', 'nil', 'true', 'false', 'array',
    'record', 'set'
  );
  Types: array[0..18] of string = (
    'Integer', 'Boolean', 'String', 'Double', 'Single', 'Variant', 'TObject',
    'TStringList', 'TNumberModule', 'TTaskBase', 'TTaskForTimeClock',
    'TContextGameHost', 'TContextInterfaceDataEngine', 'TContextEngineNode',
    'TContextEngineNodeBase', 'TContextEngineInteractiveNode',
    'TContextEngineInteractiveSubNode', 'TContextEngineNodeRoot',
    'TContextEngineInteractivePopupBackNode'
  );
  Builtins: array[0..29] of string = (
    'Length', 'Copy', 'Pos', 'Delete', 'Insert', 'Trim', 'LowerCase', 'UpperCase',
    'IntToStr', 'StrToInt', 'StrToIntDef', 'FloatToStr', 'StrToFloat', 'Format',
    'Inc', 'Dec', 'Ord', 'Chr', 'Round', 'Trunc', 'Abs', 'Sqr', 'Sqrt', 'Min',
    'Max', 'Assigned', 'Now', 'Date', 'Time', 'FormatDateTime'
  );
  HostFuncs: array[0..17] of string = (
    'HostGame', 'SelfObject', 'UVGet', 'UVSet', 'NMVarToStr', 'DeleteFirstStr',
    'RandomRange', 'IncMilliSecond', 'LongDateToStr', 'LongTimeToStr',
    'StrToLongDateTime', 'DateYearOf', 'DateMonthOf', 'DateDayOf', 'TimeHourOf',
    'TimeMinuteOf', 'TimeSecondOf', 'TimeMilliSecondOf'
  );
var
  i: Integer;
  n, k, d: string;
begin
  for i := 0 to High(Keywords) do
    AddCompletionCandidate(Keywords[i], '关键字');
  for i := 0 to High(Types) do
    AddCompletionCandidate(Types[i], '类型');
  for i := 0 to High(Builtins) do
    AddCompletionCandidate(Builtins[i], '内置函数');
  for i := 0 to High(HostFuncs) do
    AddCompletionCandidate(HostFuncs[i], '宿主函数');
  AddCompletionCandidate('Game', '宿主对象 · TContextGameHost');
  if FIntelliSense <> nil then
  begin
    case FKind of
      ikTask: AddCompletionCandidate('task', '任务对象 · TTaskBase');
      ikNumber: AddCompletionCandidate('NM', '数值模块 · TNumberModule');
      ikScriptUnit: ;
    else
      AddCompletionCandidate('Node', '上下文节点 · ' + EffectiveItemClass);
    end;
  end;
  for i := 0 to FProjectSymbols.Count - 1 do
  begin
    n := CandidateField(FProjectSymbols[i], 0);
    k := CandidateField(FProjectSymbols[i], 1);
    d := CandidateField(FProjectSymbols[i], 2);
    if k <> '' then
      AddCompletionCandidate(n, k + ' · ' + d)
    else
      AddCompletionCandidate(n, d);
  end;
end;

procedure TItemEditorDialog.CompletionExecute(Sender: TObject);
var
  src: string;
  res: TEditorCompletionResult;
  i: Integer;
begin
  if Sender <> FCompletion then Exit;
  if FInCompletion then Exit;
  FInCompletion := True;
  try
    try
      FCompletionDetails.Clear;
      FCompletion.ItemList.Clear;
      src := CurrentScriptSource;
      res := FIntelliSense.QueryMember(src, EditorScript.LineText,
        EditorScript.CaretY, EditorScript.CaretX);
      try
        if res.ReceiverExpr <> '' then
        begin
          for i := 0 to High(res.Items) do
            AddCompletionCandidate(res.Items[i].Name, res.Items[i].Detail);
        end;
      finally
        res.Free;
      end;
      if FCompletion.ItemList.Count = 0 then
        CollectGeneralCompletion;
    except
      on E: Exception do
      begin
        FCompletion.ItemList.Clear;
        FCompletionDetails.Clear;
        CollectGeneralCompletion;
        LblDialogStatus.Caption := '补全提示已降级为通用列表：' + E.Message;
      end;
    end;
  finally
    FInCompletion := False;
  end;
end;

procedure TItemEditorDialog.CompletionBeforeExecute(ASender: TSynBaseCompletion;
  var ACurrentString: String; var APosition: Integer;
  var AnX, AnY: Integer; var AnResult: TOnBeforeExeucteFlags);
var
  mon: TMonitor;
  r: TRect;
  w, h: Integer;
begin
  AnResult := [];
  w := FCompletion.Width + 36;
  h := (FCompletion.FontHeight + 2) * FCompletion.LinesInWindow + 40;
  mon := Screen.MonitorFromPoint(Point(AnX, AnY));
  if mon <> nil then
  begin
    r := mon.WorkAreaRect;
    if AnX + w > r.Right then AnX := r.Right - w;
    if AnX < r.Left then AnX := r.Left;
    if AnY + h > r.Bottom then AnY := r.Bottom - h;
    if AnY < r.Top then AnY := r.Top;
  end;
end;

function TItemEditorDialog.CompletionPaintItem(const AKey: string;
  ACanvas: TCanvas; X, Y: Integer; Selected: Boolean; Index: Integer): Boolean;
var
  right, h, ty, nameW, detailW, avail, maxW: Integer;
  detail: string;
begin
  Result := True;
  if ACanvas = nil then Exit;
  { SynCompletion 的绘制画布宽度包含右侧垂直滚动条，预留 20px，
    避免右侧详情文字被滚动条盖住或在边缘硬截断。 }
  right := ACanvas.ClipRect.Right - 20;
  if right <= X + 20 then
    right := X + 400;
  h := FCompletion.FontHeight;
  if h < 18 then h := 18;

  ACanvas.Brush.Style := bsSolid;
  ACanvas.Pen.Style := psClear;
  if Selected then
    ACanvas.Brush.Color := RGBColor(216, 233, 247)
  else
    ACanvas.Brush.Color := clWhite;
  ACanvas.FillRect(Rect(X, Y, right, Y + h));
  ACanvas.Pen.Style := psSolid;

  ACanvas.Font.Name := 'Microsoft YaHei UI';
  ACanvas.Font.Height := -15;
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := RGBColor(32, 32, 32);
  ty := Y + (h - ACanvas.TextHeight('Ag')) div 2;
  if ty < Y then ty := Y;
  ACanvas.TextOut(X + 6, ty, AKey);

  detail := Trim(FCompletionDetails.Values[AKey]);
  if detail <> '' then
  begin
    ACanvas.Font.Color := RGBColor(112, 112, 112);
    nameW := ACanvas.TextWidth(AKey);
    detailW := ACanvas.TextWidth(detail);
    avail := right - (X + 10 + nameW + 14);
    if (avail > 30) and (detailW <= avail) then
    begin
      ACanvas.TextOut(right - 6 - detailW, ty, detail);
    end
    else if (avail > 30) and (detailW > avail) then
    begin
      { 截断到可用宽度，保证只显示在一行内，避免越界覆盖。 }
      maxW := 0;
      while (maxW < UTF8Length(detail)) and
        (ACanvas.TextWidth(UTF8Copy(detail, 1, maxW + 1)) <= avail - 14) do
        Inc(maxW);
      if maxW > 1 then
      begin
        detail := UTF8Copy(detail, 1, maxW) + '…';
        detailW := ACanvas.TextWidth(detail);
        ACanvas.TextOut(right - 6 - detailW, ty, detail);
      end;
    end;
  end;
end;

procedure TItemEditorDialog.EditorScriptKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  { 物理键盘的 '.' 键在 OnKeyUp 里是虚拟键码 VK_OEM_PERIOD(190) 或小键盘
    VK_DECIMAL(110)，不是字符 Ord('.')；同时 OnChange 也会触发补全。 }
  if (Key = $BE) or (Key = $6E) or (Key = Ord('.')) then
    ScheduleCompletion
  else if (Key = Ord(')')) or
    (Key in [VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN, VK_HOME, VK_END,
    VK_PRIOR, VK_NEXT, VK_ESCAPE]) then
  begin
    if FHasSignature then
      HideSignatureHint
    else
      UpdateCallHint;
  end;
end;

procedure TItemEditorDialog.EditorScriptExit(Sender: TObject);
begin
  if not FShowingSignature then
    HideSignatureHint;
end;

procedure TItemEditorDialog.ScheduleCompletion;
begin
  TimerCompletion.Enabled := False;
  TimerCompletion.Enabled := True;
end;

procedure TItemEditorDialog.ScheduleSignatureHint;
begin
  if FLoading or EditorScript.ReadOnly then Exit;
  if not Assigned(TimerSignature) then Exit;
  TimerSignature.Enabled := False;
  TimerSignature.Enabled := True;
end;

procedure TItemEditorDialog.TimerSignatureTimer(Sender: TObject);
begin
  TimerSignature.Enabled := False;
  if FLoading or EditorScript.ReadOnly or FSignatureBusy then Exit;
  if not EditorScript.Focused then Exit;
  if Assigned(FCompletion) and FCompletion.IsActive then
  begin
    HideSignatureHint;
    Exit;
  end;
  UpdateSignatureHint;
end;

procedure TItemEditorDialog.TimerCompletionTimer(Sender: TObject);
begin
  TimerCompletion.Enabled := False;
  if FLoading or EditorScript.ReadOnly or FInCompletion then Exit;
  if not EditorScript.Focused then Exit;
  { 上一次补全弹窗仍处于激活状态时，让 SynCompletion 自己处理筛选；
    不能再嵌套调用 Execute，否则在下一次输入“.”时会出现补全状态错乱/报错。 }
  if FCompletion.IsActive then Exit;
  if EditorLineHasMemberDot(EditorScript.LineText, EditorScript.CaretX) then
    ShowScriptCompletion;
end;

procedure TItemEditorDialog.HideSignatureHint;
begin
  FHasSignature := False;
  if Assigned(FSignHint) then
    FSignHint.HideSignature;
end;

procedure TItemEditorDialog.UpdateSignatureHint;
var
  src: string;
  sig: TEditorSignature;
  pt: TPoint;
  mon: TMonitor;
  r: TRect;
begin
  if FSignatureBusy then Exit;
  FSignatureBusy := True;
  try
    try
      FHasSignature := False;
      if (not Assigned(FSignHint)) or FLoading or EditorScript.ReadOnly then
      begin
        HideSignatureHint;
        Exit;
      end;
      src := CurrentScriptSource;
      FillChar(sig, SizeOf(sig), 0);
      if not FIntelliSense.QuerySignature(src, EditorScript.CaretY,
        EditorScript.CaretX, sig) then
      begin
        HideSignatureHint;
        Exit;
      end;
      FLastSignature := sig;
      FHasSignature := True;
      pt := EditorScript.ClientToScreen(Point(EditorScript.CaretXPix, EditorScript.CaretYPix));
      mon := Screen.MonitorFromPoint(pt);
      if mon <> nil then
        r := mon.WorkAreaRect
      else
        r := Screen.WorkAreaRect;
      FShowingSignature := True;
      try
        FSignHint.ShowSignature(sig, pt.X, pt.Y + EditorScript.LineHeight + 4, pt.Y, r);
        if not EditorScript.Focused then
          EditorScript.SetFocus;
      finally
        FShowingSignature := False;
      end;
    except
      on E: Exception do
      begin
        FShowingSignature := False;
        FHasSignature := False;
        try
          if Assigned(FSignHint) then
            FSignHint.HideSignature;
        except
        end;
        if Assigned(LblDialogStatus) then
          LblDialogStatus.Caption := '调用提示已安全取消：' + E.Message;
      end;
    end;
  finally
    FSignatureBusy := False;
    UpdateCallHint;
  end;
end;

procedure TItemEditorDialog.UpdateCallHint;
begin
  if not Assigned(LblScriptNote) then Exit;
  if FHasSignature and (Trim(FLastSignature.Title) <> '') then
    LblScriptNote.Caption := '调用提示：' + FLastSignature.Title + '(...)'
  else if FHasSignature and (Trim(FLastSignature.CallName) <> '') then
    LblScriptNote.Caption := '调用提示：' + FLastSignature.CallName + '(...)'
  else
    LblScriptNote.Caption := '脚本提示：. 成员补全 · ( 签名 · F12/Ctrl+Click 声明 · Ctrl+Shift+F 搜索 · Alt+← 返回 · F7 检查';
end;

procedure TItemEditorDialog.ShowScriptCompletion;
begin
  if EditorScript.ReadOnly or FInCompletion then Exit;
  HideHover;
  HideSignatureHint;
  EditorScript.SetFocus;
  if FCompletion.IsActive then FCompletion.Deactivate;
  try
    EditorScript.CommandProcessor(ecSynCompletionExecute, '', nil);
  except
    on E: Exception do
    begin
      try
        if FCompletion.IsActive then FCompletion.Deactivate;
      except
      end;
      LblDialogStatus.Caption := '补全提示执行失败，已安全取消：' + E.Message;
    end;
  end;
end;

{ ============================ props layout ============================ }

procedure TItemEditorDialog.HideAllOptional;
begin
  if LblRowButtons <> nil then LblRowButtons.Visible := False;
  if CbRowButtons <> nil then CbRowButtons.Visible := False;
  if LblRowTabs <> nil then LblRowTabs.Visible := False;
  if BtnSlot1 <> nil then BtnSlot1.Visible := False;
  if BtnSlot2 <> nil then BtnSlot2.Visible := False;
  if BtnSlot3 <> nil then BtnSlot3.Visible := False;
  LblID.Visible := False; EdID.Visible := False;
  LblClass.Visible := False; EdClass.Visible := False; CbClass.Visible := False;
  ChkExpanded.Visible := False;
  LblSymbol.Visible := False; EdSymbol.Visible := False;
  LblText.Visible := False; EdText.Visible := False;
  LblDetail.Visible := False; EdDetail.Visible := False;
  if LblLinkTask <> nil then LblLinkTask.Visible := False;
  if CbLinkTask <> nil then CbLinkTask.Visible := False;
  if LblNodePick <> nil then LblNodePick.Visible := False;
  if EdNodePath <> nil then EdNodePath.Visible := False;
  if BtnBrowseNode <> nil then BtnBrowseNode.Visible := False;
  if LblOriginList <> nil then LblOriginList.Visible := False;
  if ListViewContexts <> nil then ListViewContexts.Visible := False;
  if BtnContextAdd <> nil then BtnContextAdd.Visible := False;
  if BtnContextDel <> nil then BtnContextDel.Visible := False;
  if BtnContextProp <> nil then BtnContextProp.Visible := False;
  if LblOriginIndex <> nil then LblOriginIndex.Visible := False;
  if EdOriginIndex <> nil then EdOriginIndex.Visible := False;
  if LblRichHint <> nil then LblRichHint.Visible := False;
  if LblRichLine <> nil then LblRichLine.Visible := False;
  if CbRichLine <> nil then CbRichLine.Visible := False;
  if LblRichStyle <> nil then LblRichStyle.Visible := False;
  if CbRichStyle <> nil then CbRichStyle.Visible := False;
  if LblRichIcon <> nil then LblRichIcon.Visible := False;
  if EdRichIcon <> nil then EdRichIcon.Visible := False;
  if BtnPickRichIcon <> nil then BtnPickRichIcon.Visible := False;
  if LblPlanList <> nil then LblPlanList.Visible := False;
  if ListViewPlan <> nil then ListViewPlan.Visible := False;
  if BtnPlanAdd <> nil then BtnPlanAdd.Visible := False;
  if BtnPlanDel <> nil then BtnPlanDel.Visible := False;
  if BtnPlanProp <> nil then BtnPlanProp.Visible := False;
  if LblPlanIndex <> nil then LblPlanIndex.Visible := False;
  if EdPlanIndex <> nil then EdPlanIndex.Visible := False;
  LblF1.Visible := False; EdF1.Visible := False;
  LblF2.Visible := False; EdF2.Visible := False;
  LblF3.Visible := False; EdF3.Visible := False;
  LblF4.Visible := False; EdF4.Visible := False;
  if LblNumberDisplay <> nil then LblNumberDisplay.Visible := False;
  if CbNumberDisplay <> nil then CbNumberDisplay.Visible := False;
  if LblNumberRange <> nil then LblNumberRange.Visible := False;
  if EdNumberMin <> nil then EdNumberMin.Visible := False;
  if EdNumberMax <> nil then EdNumberMax.Visible := False;
  if LblNumberImageOn <> nil then LblNumberImageOn.Visible := False;
  if EdNumberImageOn <> nil then EdNumberImageOn.Visible := False;
  if BtnNumberImageOn <> nil then BtnNumberImageOn.Visible := False;
  if LblNumberImageOff <> nil then LblNumberImageOff.Visible := False;
  if EdNumberImageOff <> nil then EdNumberImageOff.Visible := False;
  if BtnNumberImageOff <> nil then BtnNumberImageOff.Visible := False;
  if LblNumberStateText <> nil then LblNumberStateText.Visible := False;
  if EdNumberOnText <> nil then EdNumberOnText.Visible := False;
  if EdNumberOffText <> nil then EdNumberOffText.Visible := False;
  if LblNumberTip <> nil then LblNumberTip.Visible := False;
  ChkVisibledTitle.Visible := False;
  ChkPrintTrigger.Visible := False;
  ChkVisible.Visible := False;
  ChkUsesPopupJump.Visible := False;
  ChkUsedPlanJump.Visible := False;
  ChkNoVisibleEffect.Visible := False;
  ChkTaskExtracted.Visible := False;
  ChkTaskSilence.Visible := False;
  ChkTaskOpened.Visible := False;
  ChkTaskFinished.Visible := False;
  ChkTaskTimer.Visible := False;
  LblMain.Visible := False; MemoMain.Visible := False;
  LblDetailMemo.Visible := False; MemoDetail.Visible := False;
  ChkScriptActive.Visible := False;
  LblScriptSymbol.Visible := False;
  EdScriptSymbol.Visible := False;
  if LblImages <> nil then LblImages.Visible := False;
  if MemoImages <> nil then MemoImages.Visible := False;
  if BtnPickImages <> nil then BtnPickImages.Visible := False;
  if BtnDelImage <> nil then BtnDelImage.Visible := False;
  if LblVideos <> nil then LblVideos.Visible := False;
  if MemoVideos <> nil then MemoVideos.Visible := False;
  if BtnPickVideos <> nil then BtnPickVideos.Visible := False;
  if BtnDelVideo <> nil then BtnDelVideo.Visible := False;
  if LblNodeBgm <> nil then LblNodeBgm.Visible := False;
  if EdNodeBgm <> nil then EdNodeBgm.Visible := False;
  if BtnPickBgm <> nil then BtnPickBgm.Visible := False;
  if LblNodeSound <> nil then LblNodeSound.Visible := False;
  if EdNodeSound <> nil then EdNodeSound.Visible := False;
  if BtnPickSound <> nil then BtnPickSound.Visible := False;
  if LblNodeAudioTip <> nil then LblNodeAudioTip.Visible := False;
  if LblNodeMenu <> nil then LblNodeMenu.Visible := False;
  if CbNodeMenu <> nil then CbNodeMenu.Visible := False;
  if LblNodeMenuTip <> nil then LblNodeMenuTip.Visible := False;
  if LblNodeBattle <> nil then LblNodeBattle.Visible := False;
  if CbNodeBattle <> nil then CbNodeBattle.Visible := False;
  if LblNodeBattleTip <> nil then LblNodeBattleTip.Visible := False;
  if LblTaskHelp <> nil then LblTaskHelp.Visible := False;
end;

procedure TItemEditorDialog.SetRow(AIndex: Integer; const ALabel, AValue: string);
begin
  case AIndex of
    1: begin LblF1.Visible := True; EdF1.Visible := True; LblF1.Caption := ALabel; EdF1.Text := AValue; end;
    2: begin LblF2.Visible := True; EdF2.Visible := True; LblF2.Caption := ALabel; EdF2.Text := AValue; end;
    3: begin LblF3.Visible := True; EdF3.Visible := True; LblF3.Caption := ALabel; EdF3.Text := AValue; end;
    4: begin LblF4.Visible := True; EdF4.Visible := True; LblF4.Caption := ALabel; EdF4.Text := AValue; end;
  end;
end;

procedure TItemEditorDialog.MarkPropertyChanged(const AMsg: string);
begin
  if FLoading then Exit;
  SetModified(True);
  if AMsg <> '' then
    LblDialogStatus.Caption := AMsg;
end;

function TItemEditorDialog.EffectiveItemClass: string;
begin
  Result := Trim(FClassOverride);
  if Result <> '' then Exit;
  if (FKind = ikNode) and (FNode <> nil) then
    Result := string(FNode.Cls)
  else if (FKind = ikTask) and (FTask <> nil) then
    Result := string(FTask.Cls);
end;

procedure TItemEditorDialog.SetupClassCombo(const AValues: array of string;
  const ACurrent: string);
var
  i, idx: Integer;
begin
  if CbClass = nil then Exit;
  CbClass.Items.BeginUpdate;
  try
    CbClass.Items.Clear;
    for i := Low(AValues) to High(AValues) do
      CbClass.Items.Add(AValues[i]);
    if (Trim(ACurrent) <> '') and (CbClass.Items.IndexOf(ACurrent) < 0) then
      CbClass.Items.Add(ACurrent);
  finally
    CbClass.Items.EndUpdate;
  end;
  idx := CbClass.Items.IndexOf(ACurrent);
  if idx >= 0 then
    CbClass.ItemIndex := idx
  else
  begin
    CbClass.ItemIndex := -1;
    CbClass.Text := ACurrent;
  end;
end;

function TItemEditorDialog.NodeTitle(const APath: string): string;
var
  n: TV2Node;
  t: string;
  p: Integer;
begin
  if Trim(APath) = '' then Exit('（未选择）');
  if FProject <> nil then
  begin
    n := FindNodeByPath(FProject, U8Text(APath));
    if n <> nil then
    begin
      t := LclText(n.Text);
      p := Pos(#10, t);
      if p > 0 then t := Copy(t, 1, p - 1);
      p := Pos(#13, t);
      if p > 0 then t := Copy(t, 1, p - 1);
      t := Trim(t);
      if t = '' then t := '（无文本）';
      Exit(t);
    end;
    Exit('（未找到）' + APath);
  end;
  Result := APath;
end;

function TItemEditorDialog.NodeDisplayLabel(const APath: string): string;
var
  n: TV2Node;
begin
  if Trim(APath) = '' then Exit('（未选择）');
  if FProject = nil then Exit(APath);
  n := FindNodeByPath(FProject, U8Text(APath));
  if n = nil then Exit('（未找到）' + APath);
  Result := NodeTitle(APath) + '  [' + string(n.Cls) + ' · ' + APath + ']';
end;

procedure TItemEditorDialog.UpdateNodePathDisplay;
begin
  if EdNodePath <> nil then
  begin
    if Trim(FSelectedPath) = '' then
      EdNodePath.Text := '（未选择）'
    else
      EdNodePath.Text := NodeTitle(FSelectedPath) + '  [' + FSelectedPath + ']';
    EdNodePath.Hint := NodeDisplayLabel(FSelectedPath);
  end;
  if EdSymbol <> nil then
    EdSymbol.Text := FSelectedPath;
end;

procedure TItemEditorDialog.ClearOriginEntries;
var
  i: Integer;
begin
  if FOriginEntries = nil then Exit;
  for i := 0 to FOriginEntries.Count - 1 do
    TStringList(FOriginEntries[i]).Free;
  FOriginEntries.Clear;
end;

procedure TItemEditorDialog.RebuildContextList;
var
  i: Integer;
  entry: TStringList;
  firstLine: string;
begin
  if (ListViewContexts = nil) or (FOriginEntries = nil) then Exit;
  ListViewContexts.Items.BeginUpdate;
  try
    ListViewContexts.Items.Clear;
    for i := 0 to FOriginEntries.Count - 1 do
    begin
      entry := TStringList(FOriginEntries[i]);
      firstLine := '';
      if entry.Count > 0 then
        firstLine := entry[0];
      with ListViewContexts.Items.Add do
      begin
        Caption := IntToStr(i);
        SubItems.Add(firstLine);
      end;
    end;
  finally
    ListViewContexts.Items.EndUpdate;
  end;
end;

procedure TItemEditorDialog.RebuildPlanList;
var
  i: Integer;
begin
  if (ListViewPlan = nil) or (FPlanPaths = nil) then Exit;
  ListViewPlan.Items.BeginUpdate;
  try
    ListViewPlan.Items.Clear;
    for i := 0 to FPlanPaths.Count - 1 do
    begin
      with ListViewPlan.Items.Add do
      begin
        Caption := NodeTitle(FPlanPaths[i]);
        SubItems.Add(IntToStr(i));
      end;
    end;
  finally
    ListViewPlan.Items.EndUpdate;
  end;
  UpdatePlanChecks;
end;

procedure TItemEditorDialog.UpdatePlanChecks;
var
  i, activeIdx: Integer;
begin
  if (ListViewPlan = nil) or (EdPlanIndex = nil) then Exit;
  activeIdx := StrToIntDef(Trim(EdPlanIndex.Text), -1);
  for i := 0 to ListViewPlan.Items.Count - 1 do
    ListViewPlan.Items[i].Checked := (i = activeIdx);
end;

procedure TItemEditorDialog.RebuildLinkTaskCombo;
  procedure AddTasks(ATask: TV2Task);
  var
    k: Integer;
    cap: string;
    child: TV2Task;
  begin
    if ATask = nil then Exit;
    if ATask <> FProject.TaskRoot then
    begin
      cap := LclText(ATask.Text);
      if Pos(#10, cap) > 0 then cap := Copy(cap, 1, Pos(#10, cap) - 1);
      if Pos(#13, cap) > 0 then cap := Copy(cap, 1, Pos(#13, cap) - 1);
      cap := Trim(cap);
      if cap = '' then cap := Trim(LclText(ATask.Name));
      if cap = '' then cap := '任务 #' + IntToStr(ATask.ID);
      CbLinkTask.Items.Add(cap);
      FLinkTaskIDs.Add(Pointer(PtrInt(ATask.ID)));
    end;
    for k := 0 to ATask.Children.Count - 1 do
    begin
      child := TV2Task(ATask.Children[k]);
      AddTasks(child);
    end;
  end;

begin
  if CbLinkTask = nil then Exit;
  CbLinkTask.Items.BeginUpdate;
  try
    CbLinkTask.Items.Clear;
    FLinkTaskIDs.Clear;
    CbLinkTask.Items.Add('<无>');
    FLinkTaskIDs.Add(nil);
    if (FProject <> nil) and (FProject.TaskRoot <> nil) then
      AddTasks(FProject.TaskRoot);
    CbLinkTask.ItemIndex := 0;
  finally
    CbLinkTask.Items.EndUpdate;
  end;
end;

function TItemEditorDialog.SelectedLinkTaskID: Integer;
begin
  Result := -1;
  if (CbLinkTask = nil) or (FLinkTaskIDs = nil) then Exit;
  if (CbLinkTask.ItemIndex > 0) and (CbLinkTask.ItemIndex < FLinkTaskIDs.Count) then
    Result := PtrInt(FLinkTaskIDs[CbLinkTask.ItemIndex]);
end;

procedure TItemEditorDialog.LayoutProps;
var
  y, innerW, x, maxPos, tabW: Integer;

  procedure PlacePair(ALabel: TLabel; AControl: TControl);
  begin
    if (ALabel = nil) or (AControl = nil) or (not ALabel.Visible) then Exit;
    AControl.Visible := True;
    ALabel.Left := 12;
    ALabel.Top := y + 3;
    ALabel.Width := 120;
    AControl.Left := 138;
    AControl.Top := y;
    AControl.Width := innerW - 138;
    Inc(y, 32);
  end;

  procedure PlaceCheck(ACheck: TCheckBox);
  begin
    if (ACheck = nil) or (not ACheck.Visible) then Exit;
    ACheck.Left := 12;
    ACheck.Top := y;
    ACheck.Width := innerW - 24;
    Inc(y, 26);
  end;

  procedure PlaceMemo(ALabel: TLabel; AMemo: TMemo; AHeight: Integer);
  begin
    if (ALabel = nil) or (AMemo = nil) or (not ALabel.Visible) then Exit;
    AMemo.Visible := True;
    ALabel.Left := 12;
    ALabel.Top := y;
    ALabel.Width := innerW - 24;
    Inc(y, 22);
    AMemo.Left := 12;
    AMemo.Top := y;
    AMemo.Width := innerW - 20;
    AMemo.Height := AHeight;
    Inc(y, AHeight + 10);
  end;

  procedure PlacePicker(ALabel: TLabel; AEdit: TEdit; AButton: TControl);
  var
    btnW, editW: Integer;
  begin
    if (ALabel = nil) or (AEdit = nil) or (AButton = nil) or (not ALabel.Visible) then Exit;
    AEdit.Visible := True;
    AButton.Visible := True;
    btnW := 92;
    ALabel.Left := 12;
    ALabel.Top := y + 3;
    ALabel.Width := 120;
    editW := innerW - 138 - btnW - 8;
    if editW < 80 then editW := 80;
    AEdit.Left := 138;
    AEdit.Top := y;
    AEdit.Width := editW;
    AButton.Left := 138 + editW + 6;
    AButton.Top := y;
    AButton.Width := btnW;
    AButton.Height := 28;
    Inc(y, 34);
  end;

  procedure PlaceMemoPicker(ALabel: TLabel; AMemo: TMemo; AButton, ADelete: TControl;
    AHeight: Integer);
  var
    btnW: Integer;
  begin
    if (ALabel = nil) or (AMemo = nil) or (not ALabel.Visible) then Exit;
    AMemo.Visible := True;
    AMemo.ReadOnly := True;
    if AButton <> nil then
      AButton.Visible := True;
    if ADelete <> nil then
      ADelete.Visible := True;
    btnW := 84;
    ALabel.Left := 12;
    ALabel.Top := y + 4;
    ALabel.Width := innerW - btnW * 2 - 36;
    if AButton <> nil then
    begin
      AButton.Left := innerW - btnW - 4;
      AButton.Top := y;
      AButton.Width := btnW;
      AButton.Height := 28;
    end;
    if ADelete <> nil then
    begin
      ADelete.Left := innerW - btnW * 2 - 8;
      ADelete.Top := y;
      ADelete.Width := btnW;
      ADelete.Height := 28;
    end;
    Inc(y, 30);
    AMemo.Left := 12;
    AMemo.Top := y;
    AMemo.Width := innerW - 20;
    AMemo.Height := AHeight;
    Inc(y, AHeight + 10);
  end;

  procedure PlaceWideLabel(ALabel: TLabel; AHeight: Integer);
  begin
    if (ALabel = nil) or (not ALabel.Visible) then Exit;
    ALabel.Left := 12;
    ALabel.Top := y;
    ALabel.Width := innerW - 24;
    ALabel.Height := AHeight;
    ALabel.WordWrap := True;
    Inc(y, AHeight + 8);
  end;

  procedure PlaceSmallButton(AButton: TControl);
  begin
    if (AButton = nil) or (not AButton.Visible) then Exit;
    AButton.Left := x;
    AButton.Top := y;
    AButton.Width := 36;
    AButton.Height := 28;
    Inc(x, 42);
  end;

  procedure PlaceListBlock(ALabel: TLabel; AListView: TListView;
    ABtn1, ABtn2, ABtn3: TControl; AIndexLabel: TLabel; AIndexEdit: TEdit;
    AFirstColumnNarrow: Boolean);
  begin
    if (ALabel = nil) or (AListView = nil) or (not ALabel.Visible) then Exit;
    AListView.Visible := True;
    ALabel.Left := 12;
    ALabel.Top := y;
    ALabel.Width := innerW - 24;
    Inc(y, 22);
    AListView.Left := 12;
    AListView.Top := y;
    AListView.Width := innerW - 20;
    AListView.Height := 108;
    if AListView.Columns.Count >= 2 then
    begin
      if AFirstColumnNarrow then
      begin
        AListView.Columns[0].Width := 58;
        AListView.Columns[1].Width := AListView.Width - 66;
      end
      else
      begin
        AListView.Columns[1].Width := 58;
        AListView.Columns[0].Width := AListView.Width - 66;
      end;
    end;
    Inc(y, 114);
    x := 12;
    PlaceSmallButton(ABtn1);
    PlaceSmallButton(ABtn2);
    PlaceSmallButton(ABtn3);
    if (ABtn1 <> nil) and ABtn1.Visible then
      Inc(y, 32);
    if (AIndexLabel <> nil) and AIndexLabel.Visible then
      PlacePair(AIndexLabel, AIndexEdit);
    Inc(y, 2);
  end;

begin
  if ScrollProps = nil then Exit;
  innerW := ScrollProps.Width - 20;
  if innerW < 380 then innerW := 380;
  y := 8;
  if FScriptUnitMode then
  begin
    ScrollProps.HorzScrollBar.Range := 400;
    if ScrollProps.ClientHeight > 0 then
      ScrollProps.VertScrollBar.Page := ScrollProps.ClientHeight
    else
      ScrollProps.VertScrollBar.Page := 1;
    ScrollProps.VertScrollBar.Range := ScrollProps.VertScrollBar.Page;
    ScrollProps.VertScrollBar.Position := 0;
    Exit;
  end;
  if FKind = ikNode then
  begin
    if (LblRowButtons <> nil) and LblRowButtons.Visible then
    begin
      LblRowButtons.Left := 12;
      LblRowButtons.Top := y + 3;
      LblRowButtons.Width := 120;
      CbRowButtons.Visible := True;
      CbRowButtons.Left := 138;
      CbRowButtons.Top := y;
      CbRowButtons.Width := innerW - 138;
      Inc(y, 34);
      LblRowTabs.Left := 12;
      LblRowTabs.Top := y + 2;
      LblRowTabs.Width := innerW - 24;
      Inc(y, 26);
      tabW := (innerW - 24 - 12) div 3;
      BtnSlot1.Visible := True; BtnSlot1.Left := 12; BtnSlot1.Top := y; BtnSlot1.Width := tabW; BtnSlot1.Height := 30;
      BtnSlot2.Visible := True; BtnSlot2.Left := 12 + tabW + 6; BtnSlot2.Top := y; BtnSlot2.Width := tabW; BtnSlot2.Height := 30;
      BtnSlot3.Visible := True; BtnSlot3.Left := 12 + (tabW + 6) * 2; BtnSlot3.Top := y; BtnSlot3.Width := tabW; BtnSlot3.Height := 30;
      Inc(y, 40);
    end;
    PlacePair(LblID, EdID);
    PlacePair(LblClass, CbClass);
    PlaceCheck(ChkExpanded);
    PlacePair(LblText, EdText);
    PlacePair(LblDetail, EdDetail);
    PlacePair(LblLinkTask, CbLinkTask);
    PlaceCheck(ChkVisibledTitle);
    PlaceCheck(ChkPrintTrigger);
    PlaceCheck(ChkVisible);
    PlaceCheck(ChkUsesPopupJump);
    PlaceCheck(ChkUsedPlanJump);
    PlaceCheck(ChkNoVisibleEffect);
    PlacePicker(LblNodePick, EdNodePath, BtnBrowseNode);
    PlaceMemo(LblMain, MemoMain, 100);
    PlaceWideLabel(LblRichHint, 34);
    PlacePair(LblRichLine, CbRichLine);
    PlacePair(LblRichStyle, CbRichStyle);
    PlacePicker(LblRichIcon, EdRichIcon, BtnPickRichIcon);
    PlaceMemoPicker(LblImages, MemoImages, BtnPickImages, BtnDelImage, 62);
    PlaceMemoPicker(LblVideos, MemoVideos, BtnPickVideos, BtnDelVideo, 54);
    PlacePicker(LblNodeBgm, EdNodeBgm, BtnPickBgm);
    PlacePicker(LblNodeSound, EdNodeSound, BtnPickSound);
    PlaceWideLabel(LblNodeAudioTip, 34);
    PlacePair(LblNodeMenu, CbNodeMenu);
    PlaceWideLabel(LblNodeMenuTip, 34);
    PlacePair(LblNodeBattle, CbNodeBattle);
    PlaceWideLabel(LblNodeBattleTip, 34);
    PlaceListBlock(LblOriginList, ListViewContexts, BtnContextAdd,
      BtnContextDel, BtnContextProp, LblOriginIndex, EdOriginIndex, True);
    PlaceListBlock(LblPlanList, ListViewPlan, BtnPlanAdd,
      BtnPlanDel, BtnPlanProp, LblPlanIndex, EdPlanIndex, False);
  end
  else
  begin
    PlacePair(LblID, EdID);
    PlacePair(LblClass, CbClass);
    PlacePair(LblSymbol, EdSymbol);
    PlaceWideLabel(LblTaskHelp, 124);
    PlacePair(LblText, EdText);
    PlacePair(LblDetail, EdDetail);
    PlacePair(LblF1, EdF1);
    PlacePair(LblF2, EdF2);
    PlacePair(LblF3, EdF3);
    PlacePair(LblF4, EdF4);
    if FKind = ikNumber then
    begin
      PlacePair(LblNumberDisplay, CbNumberDisplay);
      if (LblNumberRange <> nil) and LblNumberRange.Visible then
      begin
        LblNumberRange.Left := 12; LblNumberRange.Top := y + 4;
        LblNumberRange.Width := 120; LblNumberRange.Height := 22;
        EdNumberMin.Left := 138; EdNumberMin.Top := y;
        EdNumberMin.Width := (innerW - 138 - 8) div 2; EdNumberMin.Height := 26;
        EdNumberMax.Left := 138 + EdNumberMin.Width + 8; EdNumberMax.Top := y;
        EdNumberMax.Width := EdNumberMin.Width; EdNumberMax.Height := 26;
        EdNumberMin.Visible := True; EdNumberMax.Visible := True;
        Inc(y, 36);
      end;
      if (LblNumberImageOn <> nil) and LblNumberImageOn.Visible then
        PlacePicker(LblNumberImageOn, EdNumberImageOn, BtnNumberImageOn);
      if (LblNumberImageOff <> nil) and LblNumberImageOff.Visible then
        PlacePicker(LblNumberImageOff, EdNumberImageOff, BtnNumberImageOff);
      if (LblNumberStateText <> nil) and LblNumberStateText.Visible then
      begin
        LblNumberStateText.Left := 12; LblNumberStateText.Top := y + 4;
        LblNumberStateText.Width := 120; LblNumberStateText.Height := 22;
        EdNumberOnText.Left := 138; EdNumberOnText.Top := y;
        EdNumberOnText.Width := (innerW - 138 - 8) div 2; EdNumberOnText.Height := 26;
        EdNumberOffText.Left := 138 + EdNumberOnText.Width + 8; EdNumberOffText.Top := y;
        EdNumberOffText.Width := EdNumberOnText.Width; EdNumberOffText.Height := 26;
        EdNumberOnText.Visible := True; EdNumberOffText.Visible := True;
        Inc(y, 36);
      end;
      if (LblNumberTip <> nil) and LblNumberTip.Visible then
        PlaceWideLabel(LblNumberTip, 40);
    end;
    PlaceCheck(ChkVisibledTitle);
    PlaceCheck(ChkPrintTrigger);
    PlaceCheck(ChkVisible);
    PlaceCheck(ChkUsesPopupJump);
    PlaceCheck(ChkUsedPlanJump);
    PlaceCheck(ChkNoVisibleEffect);
    PlaceCheck(ChkTaskExtracted);
    PlaceCheck(ChkTaskSilence);
    PlaceCheck(ChkTaskOpened);
    PlaceCheck(ChkTaskFinished);
    PlaceCheck(ChkTaskTimer);
    PlaceMemo(LblMain, MemoMain, 104);
    PlaceMemo(LblDetailMemo, MemoDetail, 78);
  end;
  ScrollProps.HorzScrollBar.Range := innerW;
  if ScrollProps.ClientHeight > 0 then
    ScrollProps.VertScrollBar.Page := ScrollProps.ClientHeight
  else
    ScrollProps.VertScrollBar.Page := 1;
  if y + 8 <= ScrollProps.VertScrollBar.Page then
    ScrollProps.VertScrollBar.Range := ScrollProps.VertScrollBar.Page
  else
    ScrollProps.VertScrollBar.Range := y + 8;
  maxPos := ScrollProps.VertScrollBar.Range - ScrollProps.VertScrollBar.Page;
  if maxPos < 0 then maxPos := 0;
  if ScrollProps.VertScrollBar.Position > maxPos then
    ScrollProps.VertScrollBar.Position := maxPos;
end;

procedure TItemEditorDialog.ScrollPropsMouseWheel(Sender: TObject;
  Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint;
  var Handled: Boolean);
var
  delta, step, maxPos, newPos: Integer;
begin
  if (ScrollProps = nil) or FScriptUnitMode then Exit;
  if WheelDelta = 0 then Exit;
  step := (Abs(WheelDelta) div 120) * 72;
  if step <= 0 then step := 72;
  if WheelDelta < 0 then
    delta := step
  else
    delta := -step;
  maxPos := ScrollProps.VertScrollBar.Range - ScrollProps.VertScrollBar.Page;
  if maxPos < 0 then maxPos := 0;
  newPos := ScrollProps.VertScrollBar.Position + delta;
  if newPos < 0 then newPos := 0;
  if newPos > maxPos then newPos := maxPos;
  ScrollProps.VertScrollBar.Position := newPos;
  Handled := True;
end;

function TItemEditorDialog.ScriptContext: TEditorScriptContext;
begin
  case FKind of
    ikTask: Result := escTask;
    ikNumber: Result := escNumber;
    ikScriptUnit: Result := escScriptUnit;
  else
    Result := escNode;
  end;
end;

function TItemEditorDialog.NodeClassHasScript(const AClass: string): Boolean;
var
  c: string;
begin
  c := LowerCase(Trim(AClass));
  Result := (c <> 'base') and (c <> '!base') and (c <> 'container') and
    (c <> 'introduce');
end;

function TItemEditorDialog.ScriptHasSymbolFields: Boolean;
var
  c: string;
begin
  Result := False;
  if (FScript = nil) or (not PanelScript.Visible) then Exit;
  if FKind <> ikNode then Exit;
  c := LowerCase(Trim(EffectiveItemClass));
  Result := (c = 'interactive') or (c = 'interactivesub') or
    (Pos('popupback', c) > 0) or (Pos('popup_back', c) > 0);
end;

procedure TItemEditorDialog.UpdateScriptLibraryMenu;
var
  i: Integer;
  mi: TMenuItem;
begin
  if FRefLibraryMenu = nil then Exit;
  FRefLibraryMenu.Items.Clear;
  for i := 0 to FProjectUnits.Count - 1 do
  begin
    mi := TMenuItem.Create(FRefLibraryMenu);
    mi.Caption := FProjectUnits[i];
    mi.Tag := i;
    mi.OnClick := RefLibraryUnitClick;
    FRefLibraryMenu.Items.Add(mi);
  end;
end;

procedure TItemEditorDialog.UpdateScriptHeaderFields;
var
  i: Integer;
  unitsText: string;
begin
  if (ChkScriptActive = nil) or (ChkScriptUsedSymbol = nil) then Exit;
  ChkScriptActive.Visible := (FScript <> nil) and PanelScript.Visible;
  if ScriptHasSymbolFields then
  begin
    ChkScriptUsedSymbol.Visible := True;
    LblScriptSymbol.Visible := True;
    EdScriptSymbol.Visible := True;
    EdScriptSymbol.Enabled := ChkScriptUsedSymbol.Checked;
    if ChkScriptUsedSymbol.Checked then
      EdScriptSymbol.Color := clWindow
    else
      EdScriptSymbol.Color := clBtnFace;
  end
  else
  begin
    ChkScriptUsedSymbol.Visible := False;
    LblScriptSymbol.Visible := False;
    EdScriptSymbol.Visible := False;
    EdScriptSymbol.Enabled := False;
  end;
  if BtnScriptTemplate <> nil then
  begin
    BtnScriptTemplate.Visible := PanelScript.Visible;
    if FScriptUnitMode then
      BtnScriptTemplate.Caption := '单元模板'
    else
      BtnScriptTemplate.Caption := '脚本模板';
    BtnScriptTemplate.Hint := '生成与当前对象事件回调匹配的完整脚本模板';
    BtnScriptTemplate.ShowHint := True;
  end;
  if BtnRefLibrary <> nil then
  begin
    BtnRefLibrary.Visible := PanelScript.Visible and (not FScriptUnitMode);
    BtnRefLibrary.Hint := '把脚本库单元加入当前脚本的 uses，之后可直接调用其中的公共函数';
    BtnRefLibrary.ShowHint := True;
  end;
  if LblScriptLibraryTip <> nil then
  begin
    LblScriptLibraryTip.Visible := PanelScript.Visible;
    unitsText := '';
    for i := 0 to FProjectUnits.Count - 1 do
    begin
      if unitsText <> '' then unitsText := unitsText + '、';
      unitsText := unitsText + FProjectUnits[i];
    end;
    if FScriptUnitMode then
      LblScriptLibraryTip.Caption := '脚本库单元供节点 / 任务 / 数值脚本通过 uses 引用，公共函数只需写一份。'
    else if unitsText <> '' then
      LblScriptLibraryTip.Caption := '脚本库 = 项目公共脚本单元（' + unitsText + '）；点“引用脚本库”加入 uses 后可直接调用其中函数。'
    else
      LblScriptLibraryTip.Caption := '脚本库 = 项目公共脚本单元（可在主界面“脚本库”页新建），供节点/任务/数值脚本引用并共享函数。';
  end;
  UpdateScriptLibraryMenu;
end;

procedure TItemEditorDialog.ConfigureNode;
var
  cls: string;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  FScriptExpanded := True;
  PanelProps.Visible := True;
  cls := EffectiveItemClass;
  if SameText(cls, 'InteractiveSub') then
  begin
    LblRowButtons.Visible := True;
    CbRowButtons.Visible := True;
    LblRowTabs.Visible := True;
    BtnSlot1.Visible := True;
    BtnSlot2.Visible := True;
    BtnSlot3.Visible := True;
  end;
  FScriptSupported := NodeClassHasScript(cls);
  PanelScript.Visible := FScriptSupported;
  LblDialogTitle.Caption := '节点属性编辑器';
  LblDialogSubtitle.Caption := '修改上下文文本、跳转关系与触发脚本；确定或应用后写入工程。';
  LblDialogMeta.Caption := '上下文节点 · ' + TypeClassLabel(cls);
  if Trim(cls) <> '' then
    LblDialogMeta.Caption := LblDialogMeta.Caption + '；' + cls;
  LblClass.Caption := '节点类型';
  LblID.Caption := '节点编号';
  ChkExpanded.Caption := '在结构树中默认展开此节点';
  ChkExpanded.Visible := True;
  LblID.Visible := True; EdID.Visible := True;
  LblClass.Visible := True;
  SetupClassCombo(['Root', 'Container', 'Base', 'Interactive', 'InteractiveSub',
    'InteractivePopupBack', 'Introduce'], cls);
  CbClass.Visible := True;
  EdClass.Visible := False;
  EdClass.Text := cls;
  LblText.Visible := True; EdText.Visible := True;
  LblText.Caption := '显示文本';

  ChkVisibledTitle.Caption := '可见标题';
  ChkPrintTrigger.Caption := '输出触发信息';
  ChkVisible.Caption := '在游戏中可见';
  ChkUsesPopupJump.Caption := '使用弹窗跳转';
  ChkUsedPlanJump.Caption := '使用计划跳转';
  ChkNoVisibleEffect.Caption := '无可见时间也能触发效果';
  LblDetail.Caption := '选项详情';
  LblLinkTask.Caption := '关联任务';
  LblNodePick.Caption := '跳转节点';
  LblOriginList.Caption := '正文表（OriginTextTable）';
  LblOriginIndex.Caption := '当前正文索引';
  LblPlanList.Caption := '计划跳转表（PlanJumpTable）';
  LblPlanIndex.Caption := '当前计划索引';

  if SameText(cls, 'Root') then
  begin
    LblText.Caption := '根节点文本';
    LblNodePick.Visible := True;
    LblNodePick.Caption := '入口节点';
    EdNodePath.Visible := True;
    BtnBrowseNode.Visible := True;
    BtnBrowseNode.Caption := '选择…';
  end
  else if SameText(cls, 'Interactive') then
  begin
    LblText.Caption := '章节标题';
    ChkVisibledTitle.Visible := True;
    ChkPrintTrigger.Visible := True;
    LblMain.Visible := True;
    LblMain.Caption := '章节正文（OriginText）';
    MemoMain.Visible := True;
    LblOriginList.Visible := True;
    ListViewContexts.Visible := True;
    BtnContextAdd.Visible := True;
    BtnContextDel.Visible := True;
    BtnContextProp.Visible := True;
    LblOriginIndex.Visible := True;
    EdOriginIndex.Visible := True;
  end
  else if SameText(cls, 'InteractiveSub') then
  begin
    LblText.Caption := '选项文本';
    LblDetail.Visible := True; EdDetail.Visible := True;
    LblLinkTask.Visible := True;
    CbLinkTask.Visible := True;
    ChkVisible.Visible := True;
    ChkUsesPopupJump.Visible := True;
    ChkUsedPlanJump.Visible := True;
    ChkNoVisibleEffect.Visible := True;
    LblNodePick.Visible := True;
    LblNodePick.Caption := '默认跳转节点';
    EdNodePath.Visible := True;
    BtnBrowseNode.Visible := True;
    BtnBrowseNode.Caption := '选择…';
    LblPlanList.Visible := True;
    ListViewPlan.Visible := True;
    BtnPlanAdd.Visible := True;
    BtnPlanDel.Visible := True;
    BtnPlanProp.Visible := True;
    LblPlanIndex.Visible := True;
    EdPlanIndex.Visible := True;
  end
  else if IsPopupBackClass(cls) then
  begin
    ChkVisible.Visible := True;
  end
  else if SameText(cls, 'Introduce') then
  begin
    LblText.Caption := '引导节点文本';
    LblNodePick.Visible := True;
    LblNodePick.Caption := '引导目标节点';
    EdNodePath.Visible := True;
    BtnBrowseNode.Visible := True;
    BtnBrowseNode.Caption := '选择…';
  end;
  if SameText(cls, 'Interactive') then
  begin
    LblRichHint.Visible := True;
    LblRichHint.Caption := '富卡片：按“章节正文”逐行设样式/图标；高亮+低亮合并为左图右文卡。';
    LblRichLine.Visible := True; CbRichLine.Visible := True;
    LblRichStyle.Visible := True; CbRichStyle.Visible := True;
    LblRichIcon.Visible := True; EdRichIcon.Visible := True; BtnPickRichIcon.Visible := True;
  end;
  LblImages.Caption := '附加图片（点“添加”加入，选中条目点“删除”）';
  LblImages.Visible := True; MemoImages.Visible := True; MemoImages.ReadOnly := True;
  BtnPickImages.Visible := True; BtnPickImages.Caption := '添加图片…';
  BtnDelImage.Visible := True; BtnDelImage.Caption := '删除选中';
  LblVideos.Caption := '视频消息（点“添加”加入，选中条目点“删除”）';
  LblVideos.Visible := True; MemoVideos.Visible := True; MemoVideos.ReadOnly := True;
  BtnPickVideos.Visible := True; BtnPickVideos.Caption := '添加视频…';
  BtnDelVideo.Visible := True; BtnDelVideo.Caption := '删除选中';
  LblNodeBgm.Caption := '背景音乐 BGM';
  LblNodeBgm.Visible := True; EdNodeBgm.Visible := True;
  BtnPickBgm.Visible := True; BtnPickBgm.Caption := '选择…';
  LblNodeSound.Caption := '触发音效 Sound';
  LblNodeSound.Visible := True; EdNodeSound.Visible := True;
  BtnPickSound.Visible := True; BtnPickSound.Caption := '选择…';
  LblNodeAudioTip.Caption := 'BGM 与音效均可用“选择…”从工程资源中挑选；音效还可直接选音效别名（如 sword）。输入框留空表示不播放。';
  LblNodeAudioTip.Visible := True;
  LblNodeMenu.Caption := '自动弹出子菜单';
  LblNodeMenu.Visible := True; CbNodeMenu.Visible := True;
  LblNodeMenuTip.Caption := '进入本节点时自动在屏幕弹出所选子菜单（由“扩展配置→子菜单”定义）；“无”表示不自动弹出。';
  LblNodeMenuTip.Visible := True;
  LblNodeBattle.Caption := '进入战斗';
  LblNodeBattle.Visible := True; CbNodeBattle.Visible := True;
  LblNodeBattleTip.Caption := '进入本节点后自动进入所选战斗；战斗模式（回合对决 / 见招拆招 / 快速推演）在“扩展配置→战斗”中定义。';
  LblNodeBattleTip.Visible := True;
  ApplyScriptPaneLayout;
end;

procedure TItemEditorDialog.ConfigureTask;
var
  cls: string;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  FScriptSupported := True;
  FScriptExpanded := True;
  PanelProps.Visible := True;
  PanelScript.Visible := True;
  cls := EffectiveItemClass;
  LblDialogTitle.Caption := '任务属性编辑器';
  LblDialogSubtitle.Caption := '修改任务名称、状态、计时参数与任务脚本。';
  LblDialogMeta.Caption := '任务 · ' + cls;
  LblID.Visible := True; EdID.Visible := True; LblID.Caption := '任务编号';
  LblClass.Visible := True; LblClass.Caption := '任务类型';
  SetupClassCombo([TaskClassDisplay('!Base'), TaskClassDisplay('ClockTimeBase')], TaskClassDisplay(cls));
  CbClass.Visible := True;
  EdClass.Visible := False;
  EdClass.Text := cls;
  LblSymbol.Visible := True; EdSymbol.Visible := True; LblSymbol.Caption := '任务标记';
  LblTaskHelp.Visible := True;
  LblTaskHelp.Caption := '任务编号：脚本在 Open / Close / Finish 中按此 ID 判断当前任务。' + #13#10 +
    '任务类型：基础任务（!Base）由脚本或关联操作启停；计时任务（ClockTimeBase）按计时周期自动触发 OnTimer。' + #13#10 +
    '任务标记：脚本引用本任务用的唯一名称（如 T_Ch1），通过 Game.T_Ch1 访问。';
  LblText.Visible := True; EdText.Visible := True; LblText.Caption := '任务名称';
  LblDetail.Visible := False; EdDetail.Visible := False;
  if SameText(cls, 'ClockTimeBase') then
  begin
    SetRow(1, '计时周期（秒）', '');
    SetRow(2, '已用时间（秒）', '');
  end;
  ChkVisible.Visible := True; ChkVisible.Caption := '可见';
  ChkTaskExtracted.Visible := False;
  ChkTaskSilence.Visible := True; ChkTaskSilence.Caption := '静默任务';
  ChkTaskOpened.Visible := True; ChkTaskOpened.Caption := '任务已打开';
  ChkTaskFinished.Visible := True; ChkTaskFinished.Caption := '任务已完成';
  if SameText(cls, 'ClockTimeBase') then
  begin
    ChkTaskTimer.Visible := True; ChkTaskTimer.Caption := '启用计时';
  end;
  LblMain.Visible := True; LblMain.Caption := '任务文本'; MemoMain.Visible := True;
  LblDetailMemo.Visible := True; LblDetailMemo.Caption := '任务描述（每行一条）'; MemoDetail.Visible := True;
  ApplyScriptPaneLayout;
end;

procedure TItemEditorDialog.ConfigureNumber;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  FScriptSupported := True;
  FScriptExpanded := True;
  PanelProps.Visible := True;
  PanelScript.Visible := True;
  LblDialogTitle.Caption := '数值模块属性编辑器';
  LblDialogSubtitle.Caption := '修改数值名称、符号、初始值/当前值与脚本。';
  LblDialogMeta.Caption := '数值模块 · ' + string(FNumber.Name);
  LblSymbol.Visible := True; EdSymbol.Visible := True; LblSymbol.Caption := '符号名称';
  LblText.Visible := True; EdText.Visible := True; LblText.Caption := '显示名称';
  SetRow(1, '初始值', '');
  SetRow(2, '当前值', '');
  LblMain.Visible := True; LblMain.Caption := '说明'; MemoMain.Visible := True;
  LblDetailMemo.Visible := True; LblDetailMemo.Caption := '详细说明'; MemoDetail.Visible := True;
  LblNumberDisplay.Visible := True; CbNumberDisplay.Visible := True;
  LblNumberRange.Visible := True; EdNumberMin.Visible := True; EdNumberMax.Visible := True;
  LblNumberImageOn.Visible := True; EdNumberImageOn.Visible := True; BtnNumberImageOn.Visible := True;
  LblNumberImageOff.Visible := True; EdNumberImageOff.Visible := True; BtnNumberImageOff.Visible := True;
  LblNumberStateText.Visible := True; EdNumberOnText.Visible := True; EdNumberOffText.Visible := True;
  LblNumberTip.Visible := True;
  ApplyScriptPaneLayout;
end;

procedure TItemEditorDialog.ConfigureScriptUnit;
begin
  HideAllOptional;
  FScriptUnitMode := True;
  FScriptSupported := True;
  FScriptExpanded := True;
  PanelProps.Visible := True;
  PanelScript.Visible := True;
  LblDialogTitle.Caption := '脚本库单元编辑器';
  LblDialogSubtitle.Caption := '编辑项目脚本库单元；右侧为 SynEdit Pascal 脚本编辑器。';
  LblDialogMeta.Caption := '脚本库单元 · PascalScript';
  LblText.Visible := True; EdText.Visible := True;
  LblText.Left := 12; LblText.Width := 120; LblText.Top := 16; LblText.Caption := '脚本单元名称';
  EdText.Left := 138; EdText.Top := 12; EdText.Width := 250; EdText.Height := 26;
  ScrollProps.HorzScrollBar.Range := 400;
  ScrollProps.VertScrollBar.Range := 80;
  LblScriptTitle.Caption := '脚本源码';
  ChkScriptActive.Visible := False;
  LblScriptSymbol.Visible := False;
  EdScriptSymbol.Visible := False;
  LblScriptNote.Caption := '脚本库源码（PascalScript）：保存后随工程写入。';
  BtnExpandScript.Visible := False;
  EditorScript.ReadOnly := False;
end;

procedure TItemEditorDialog.ApplyScriptPaneLayout;
begin
  if (PanelProps = nil) or (PanelScript = nil) then Exit;
  if FScriptUnitMode then
  begin
    BtnExpandScript.Visible := False;
    Exit;
  end;
  if not FScriptSupported then
  begin
    BtnExpandScript.Visible := False;
    PanelScript.Visible := False;
    PanelProps.Align := alClient;
    LayoutProps;
    Exit;
  end;
  BtnExpandScript.Visible := True;
  if FScriptExpanded then
  begin
    PanelProps.Align := alLeft;
    PanelProps.Width := 430;
      PanelScript.Visible := True;
    BtnExpandScript.Caption := '折叠脚本';
  end
  else
  begin
    PanelProps.Align := alClient;
    PanelScript.Visible := False;
    BtnExpandScript.Caption := '展开脚本';
  end;
  LayoutProps;
end;

procedure TItemEditorDialog.InsertLibraryUnit(const AUnitName: string);
var
  u, newSrc: string;
begin
  u := Trim(AUnitName);
  if u = '' then Exit;
  newSrc := InsertProjectLibraryUse(EditorScript.Text, u);
  if newSrc = EditorScript.Text then
  begin
    LblDialogStatus.Caption := '当前脚本已经引用脚本库单元 ' + u + '，无需重复添加。';
    Exit;
  end;
  EditorScript.Text := newSrc;
  EditorScript.TopLine := 1;
  MarkPropertyChanged('已引用脚本库单元 ' + u + '；现在可直接调用其中的公共函数。');
  ScheduleLint;
end;

procedure TItemEditorDialog.LoadScriptFields;
begin
  LblScriptNote.Visible := True;
  if FScript <> nil then
  begin
    ChkScriptActive.Checked := FScript.Active;
    if ChkScriptUsedSymbol <> nil then
      ChkScriptUsedSymbol.Checked := FScript.UsedSymbolName;
    if EdScriptSymbol <> nil then
      EdScriptSymbol.Text := LclText(FScript.SymbolName);
    EditorScript.Lines.Assign(FScript.Code);
  end
  else
  begin
    ChkScriptActive.Checked := False;
    if ChkScriptUsedSymbol <> nil then
      ChkScriptUsedSymbol.Checked := False;
    if EdScriptSymbol <> nil then
      EdScriptSymbol.Text := '';
    EditorScript.Text := '';
  end;
  UpdateScriptHeaderFields;
end;

procedure TItemEditorDialog.EnsureRichRows;
var
  n: Integer;
begin
  if MemoMain = nil then Exit;
  n := MemoMain.Lines.Count;
  while FRichStyles.Count < n do FRichStyles.Add('normal');
  while FRichStyles.Count > n do FRichStyles.Delete(FRichStyles.Count - 1);
  while FRichIcons.Count < n do FRichIcons.Add('');
  while FRichIcons.Count > n do FRichIcons.Delete(FRichIcons.Count - 1);
end;

procedure TItemEditorDialog.LoadRichRow(AIndex: Integer);
var
  st: string;
begin
  EnsureRichRows;
  if (AIndex < 0) or (AIndex >= FRichStyles.Count) then Exit;
  FRichLoading := True;
  try
    st := LowerCase(Trim(FRichStyles[AIndex]));
    if CbRichStyle <> nil then
    begin
      if st = 'highlight' then CbRichStyle.ItemIndex := 1
      else if st = 'muted' then CbRichStyle.ItemIndex := 2
      else CbRichStyle.ItemIndex := 0;
    end;
    if EdRichIcon <> nil then
    begin
      if AIndex < FRichIcons.Count then EdRichIcon.Text := FRichIcons[AIndex]
      else EdRichIcon.Text := '';
    end;
  finally
    FRichLoading := False;
  end;
end;

procedure TItemEditorDialog.CommitRichRow(AIndex: Integer);
var
  st: string;
  ic: string;
begin
  EnsureRichRows;
  if (AIndex < 0) or (AIndex >= FRichStyles.Count) then Exit;
  if CbRichStyle <> nil then
  begin
    case CbRichStyle.ItemIndex of
      1: st := 'highlight';
      2: st := 'muted';
    else
      st := 'normal';
    end;
    FRichStyles[AIndex] := st;
  end;
  if (EdRichIcon <> nil) and (AIndex < FRichIcons.Count) then
  begin
    ic := Trim(EdRichIcon.Text);
    FRichIcons[AIndex] := ic;
  end;
end;

procedure TItemEditorDialog.RebuildRichLineCombo;
var
  i, idx: Integer;
  txt: string;
begin
  if CbRichLine = nil then Exit;
  EnsureRichRows;
  idx := CbRichLine.ItemIndex;
  CbRichLine.Items.BeginUpdate;
  try
    CbRichLine.Items.Clear;
    if MemoMain <> nil then
      for i := 0 to MemoMain.Lines.Count - 1 do
      begin
        txt := Trim(MemoMain.Lines[i]);
        if UTF8Length(txt) > 28 then txt := UTF8Copy(txt, 1, 28) + '…';
        CbRichLine.Items.Add(Format('第 %d 行：%s', [i + 1, txt]));
      end;
  finally
    CbRichLine.Items.EndUpdate;
  end;
  if CbRichLine.Items.Count > 0 then
  begin
    if (idx < 0) or (idx >= CbRichLine.Items.Count) then idx := 0;
    CbRichLine.ItemIndex := idx;
  end
  else
    CbRichLine.ItemIndex := -1;
end;

procedure TItemEditorDialog.LoadNodeValues;
var
  cls: string;
  i, idx, taskIdx: Integer;
  entry: TStringList;
  m: TV2MenuDef;
  bt: TV2BattleDef;
begin
  cls := EffectiveItemClass;
  EdID.Text := IntToStr(FNode.ID);
  EdClass.Text := cls;
  if CbClass <> nil then
  begin
    idx := CbClass.Items.IndexOf(cls);
    if idx >= 0 then
      CbClass.ItemIndex := idx;
  end;
  ChkExpanded.Checked := FNode.Expanded;
  EdSymbol.Text := '';
  EdText.Text := LclText(FNode.Text);
  EdDetail.Text := '';
  EdF1.Text := ''; EdF2.Text := ''; EdF3.Text := ''; EdF4.Text := '';
  ChkVisibledTitle.Checked := False;
  ChkPrintTrigger.Checked := False;
  ChkVisible.Checked := False;
  ChkUsesPopupJump.Checked := False;
  ChkUsedPlanJump.Checked := False;
  ChkNoVisibleEffect.Checked := False;
  MemoMain.Lines.Clear;
  MemoDetail.Lines.Clear;
  FRichStyles.Clear;
  FRichIcons.Clear;
  EdOriginIndex.Text := '-1';
  EdPlanIndex.Text := '-1';
  FSelectedPath := '';
  ClearOriginEntries;
  FPlanPaths.Clear;
  if CbLinkTask <> nil then
    RebuildLinkTaskCombo;
  if MemoImages <> nil then MemoImages.Lines.Clear;
  if MemoVideos <> nil then MemoVideos.Lines.Clear;
  if EdNodeBgm <> nil then EdNodeBgm.Text := '';
  if EdNodeSound <> nil then EdNodeSound.Text := '';
  if CbNodeMenu <> nil then
  begin
    CbNodeMenu.Items.Clear;
    FNodeMenuIDs.Clear;
    CbNodeMenu.Items.Add('（无：不自动弹出子菜单）');
    FNodeMenuIDs.Add('');
    if FProject <> nil then
      for i := 0 to FProject.Menus.Count - 1 do
      begin
        m := TV2MenuDef(FProject.Menus[i]);
        CbNodeMenu.Items.Add(string(m.ID) + ' · ' + LclText(m.Title) +
          '（' + IntToStr(m.Items.Count) + ' 个选项）');
        FNodeMenuIDs.Add(string(m.ID));
      end;
    CbNodeMenu.ItemIndex := 0;
  end;
  if CbNodeBattle <> nil then
  begin
    CbNodeBattle.Items.Clear;
    FNodeBattleIDs.Clear;
    CbNodeBattle.Items.Add('（无：不进入战斗）');
    FNodeBattleIDs.Add('');
    if FProject <> nil then
      for i := 0 to FProject.Battles.Count - 1 do
      begin
        bt := TV2BattleDef(FProject.Battles[i]);
        CbNodeBattle.Items.Add(string(bt.ID) + ' · ' + LclText(bt.Title) +
          '（' + BattleModeLabel(string(bt.Mode)) + '）');
        FNodeBattleIDs.Add(string(bt.ID));
      end;
    CbNodeBattle.ItemIndex := 0;
  end;
  if FNode <> nil then
  begin
    if MemoImages <> nil then MemoImages.Lines.Assign(FNode.Images);
    if MemoVideos <> nil then MemoVideos.Lines.Assign(FNode.Videos);
    if EdNodeBgm <> nil then EdNodeBgm.Text := LclText(FNode.Bgm);
    if EdNodeSound <> nil then EdNodeSound.Text := LclText(FNode.Sound);
    if CbNodeMenu <> nil then
    begin
      if Trim(string(FNode.Menu)) = '' then
        CbNodeMenu.ItemIndex := 0
      else
      begin
        idx := FNodeMenuIDs.IndexOf(string(FNode.Menu));
        if idx < 0 then
        begin
          CbNodeMenu.Items.Add(string(FNode.Menu) + '（未在扩展配置中定义）');
          FNodeMenuIDs.Add(string(FNode.Menu));
          idx := CbNodeMenu.Items.Count - 1;
        end;
        CbNodeMenu.ItemIndex := idx;
      end;
    end;
    if CbNodeBattle <> nil then
    begin
      if Trim(string(FNode.Battle)) = '' then
        CbNodeBattle.ItemIndex := 0
      else
      begin
        idx := FNodeBattleIDs.IndexOf(string(FNode.Battle));
        if idx < 0 then
        begin
          CbNodeBattle.Items.Add(string(FNode.Battle) + '（未在扩展配置中定义）');
          FNodeBattleIDs.Add(string(FNode.Battle));
          idx := CbNodeBattle.Items.Count - 1;
        end;
        CbNodeBattle.ItemIndex := idx;
      end;
    end;
  end;

  if SameText(cls, 'Root') then
  begin
    FSelectedPath := LclText(FNode.Entry);
    UpdateNodePathDisplay;
  end
  else if SameText(cls, 'Interactive') then
  begin
    EdOriginIndex.Text := IntToStr(FNode.ActiveOriginTextIndex);
    ChkVisibledTitle.Checked := FNode.VisibledTitle;
    ChkPrintTrigger.Checked := FNode.PrintTriggerInfo;
    MemoMain.Lines.Assign(FNode.OriginText);
    FRichStyles.Clear;
    FRichIcons.Clear;
    for i := 0 to MemoMain.Lines.Count - 1 do
    begin
      if i < FNode.OriginTextStyles.Count then
        FRichStyles.Add(LowerCase(Trim(FNode.OriginTextStyles[i])))
      else
        FRichStyles.Add('normal');
      if i < FNode.OriginTextIcons.Count then
        FRichIcons.Add(Trim(FNode.OriginTextIcons[i]))
      else
        FRichIcons.Add('');
    end;
    RebuildRichLineCombo;
    LoadRichRow(0);
    for i := 0 to FNode.OriginTextTable.Count - 1 do
    begin
      entry := TStringList.Create;
      entry.Assign(TStrings(FNode.OriginTextTable[i]));
      FOriginEntries.Add(entry);
    end;
    RebuildContextList;
  end
  else if SameText(cls, 'InteractiveSub') then
  begin
    EdDetail.Text := LclText(FNode.Detail);
    FSelectedPath := LclText(FNode.Jump);
    UpdateNodePathDisplay;
    taskIdx := 0;
    if (CbLinkTask <> nil) and (FLinkTaskIDs <> nil) then
    begin
      for i := 1 to FLinkTaskIDs.Count - 1 do
        if PtrInt(FLinkTaskIDs[i]) = FNode.LinkTaskProgress then
        begin
          taskIdx := i;
          Break;
        end;
      if taskIdx < CbLinkTask.Items.Count then
        CbLinkTask.ItemIndex := taskIdx;
    end;
    ChkVisible.Checked := FNode.Visible;
    ChkUsesPopupJump.Checked := FNode.UsesPopupJump;
    ChkUsedPlanJump.Checked := FNode.UsedPlanJump;
    ChkNoVisibleEffect.Checked := FNode.NoVisibleTimeCanShowEffect;
    FPlanPaths.Clear;
    for i := 0 to FNode.PlanJumpTable.Count - 1 do
      FPlanPaths.Add(LclText(FNode.PlanJumpTable[i]));
    EdPlanIndex.Text := IntToStr(FNode.ActivePlanIndex);
    RebuildPlanList;
  end
  else if IsPopupBackClass(cls) then
    ChkVisible.Checked := FNode.Visible
  else if SameText(cls, 'Introduce') then
  begin
    FSelectedPath := LclText(FNode.IntroduceNode);
    UpdateNodePathDisplay;
  end;
end;

procedure TItemEditorDialog.LoadTaskValues;
var
  cls: string;
  idx: Integer;
begin
  cls := EffectiveItemClass;
  EdID.Text := IntToStr(FTask.ID);
  EdClass.Text := cls;
  if CbClass <> nil then
  begin
    idx := CbClass.Items.IndexOf(TaskClassDisplay(cls));
    if idx >= 0 then
      CbClass.ItemIndex := idx;
  end;
  EdSymbol.Text := LclText(FTask.Flag);
  EdText.Text := LclText(FTask.Name);
  EdDetail.Text := LclText(FTask.StateInformation);
  EdF1.Text := FloatToStr(FTask.TriggerCycle);
  EdF2.Text := FloatToStr(FTask.UsedTime);
  EdF3.Text := ''; EdF4.Text := '';
  ChkVisible.Checked := FTask.Visible;
  ChkTaskExtracted.Checked := FTask.Extracted;
  ChkTaskSilence.Checked := FTask.Silence;
  ChkTaskOpened.Checked := FTask.StateOpened;
  ChkTaskFinished.Checked := FTask.StateFinished;
  ChkTaskTimer.Checked := FTask.EnabledTimer;
  MemoMain.Text := LclText(FTask.Text);
  MemoDetail.Lines.Assign(FTask.Description);
end;

procedure TItemEditorDialog.LoadNumberValues;
var
  disp: string;
  idx: Integer;
begin
  EdSymbol.Text := LclText(FNumber.SymbolName);
  EdText.Text := LclText(FNumber.Name);
  EdF1.Text := VarToStr(FNumber.Origin);
  EdF2.Text := VarToStr(FNumber.Current);
  EdF3.Text := ''; EdF4.Text := '';
  MemoMain.Text := LclText(FNumber.Description);
  MemoDetail.Text := LclText(FNumber.DetailDescription);
  disp := LowerCase(Trim(string(FNumber.DisplayMode)));
  if disp = 'progress' then idx := 1
  else if disp = 'pie' then idx := 2
  else if disp = 'toggle' then idx := 3
  else if disp = 'image' then idx := 4
  else idx := 0;
  if CbNumberDisplay <> nil then CbNumberDisplay.ItemIndex := idx;
  if EdNumberMin <> nil then EdNumberMin.Text := FormatFloat('0.####', FNumber.RangeMin);
  if EdNumberMax <> nil then EdNumberMax.Text := FormatFloat('0.####', FNumber.RangeMax);
  if EdNumberImageOn <> nil then EdNumberImageOn.Text := LclText(FNumber.ImageOn);
  if EdNumberImageOff <> nil then EdNumberImageOff.Text := LclText(FNumber.ImageOff);
  if EdNumberOnText <> nil then EdNumberOnText.Text := LclText(FNumber.OnText);
  if EdNumberOffText <> nil then EdNumberOffText.Text := LclText(FNumber.OffText);
end;

procedure TItemEditorDialog.BindNode(ANode: TV2Node; const ADesc: string);
begin
  FKind := ikNode;
  FNode := ANode; FTask := nil; FNumber := nil; FUnit := nil; FScript := nil;
  FClassOverride := '';
  FSelectedPath := '';
  FLoading := True;
  TimerLint.Enabled := False;
  try
    if ANode = nil then Exit;
    FClassOverride := string(ANode.Cls);
    FScript := ANode.Script;
    if FIntelliSense <> nil then
      FIntelliSense.SetContext(ScriptContext, EffectiveItemClass);
    ConfigureNode;
    LoadNodeValues;
    LoadScriptFields;
    UpdateKindVisuals;
    ResetRowEditor;
    InitRowEditor;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入节点属性；修改后点击“应用”或“确定”。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindTask(ATask: TV2Task; const ADesc: string);
begin
  FKind := ikTask;
  FNode := nil; FTask := ATask; FNumber := nil; FUnit := nil; FScript := nil;
  FClassOverride := '';
  FSelectedPath := '';
  FLoading := True;
  TimerLint.Enabled := False;
  try
    ResetRowEditor;
    if ATask = nil then Exit;
    FClassOverride := string(ATask.Cls);
    FScript := ATask.Script;
    if FIntelliSense <> nil then
      FIntelliSense.SetContext(ScriptContext, EffectiveItemClass);
    ConfigureTask;
    LoadTaskValues;
    LoadScriptFields;
    UpdateKindVisuals;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入任务属性；修改后点击“应用”或“确定”。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindNumber(ANumber: TV2Number; const ADesc: string);
begin
  FKind := ikNumber;
  FNode := nil; FTask := nil; FNumber := ANumber; FUnit := nil; FScript := nil;
  FLoading := True;
  TimerLint.Enabled := False;
  try
    ResetRowEditor;
    if ANumber = nil then Exit;
    FScript := ANumber.Script;
    if FIntelliSense <> nil then
      FIntelliSense.SetContext(ScriptContext, EffectiveItemClass);
    ConfigureNumber;
    LoadNumberValues;
    LoadScriptFields;
    UpdateKindVisuals;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入数值模块属性；修改后点击“应用”或“确定”。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindScriptUnit(AUnit: TV2ScriptUnit; const ADesc: string);
begin
  FKind := ikScriptUnit;
  FNode := nil; FTask := nil; FNumber := nil; FUnit := AUnit; FScript := nil;
  FLoading := True;
  TimerLint.Enabled := False;
  try
    ResetRowEditor;
    if AUnit = nil then Exit;
    if FIntelliSense <> nil then
      FIntelliSense.SetContext(ScriptContext, EffectiveItemClass);
    ConfigureScriptUnit;
    UpdateScriptHeaderFields;
    EdText.Text := LclText(AUnit.Name);
    EditorScript.Lines.Assign(AUnit.Source);
    EditorScript.ReadOnly := False;
    UpdateKindVisuals;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入脚本库单元；右侧编辑器支持高亮、补全与语法检测。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.SetProjectContext(AProject: TV2Project; const AProjectDir: string);
var
  i, j: Integer;
  sym, detail, unitName: string;
  n: TV2Number;
  u: TV2ScriptUnit;

  procedure AddNodeSymbols(N: TV2Node);
  var
    k: Integer;
  begin
    if N = nil then Exit;
    sym := 'Node_' + IntToStr(N.ID);
    detail := '上下文节点：' + string(N.Text);
    FProjectSymbols.Add(sym + #9'工程'#9 + detail);
    for k := 0 to N.Children.Count - 1 do
      AddNodeSymbols(TV2Node(N.Children[k]));
  end;

  procedure AddTaskSymbols(ATask: TV2Task);
  var
    k: Integer;
  begin
    if ATask = nil then Exit;
    sym := string(ATask.Name);
    if sym <> '' then
    begin
      if not SameText(Copy(sym, 1, 2), 'T_') then
        sym := 'T_' + sym;
      detail := string(ATask.Text);
      if Pos(#10, detail) > 0 then detail := Copy(detail, 1, Pos(#10, detail) - 1);
      FProjectSymbols.Add(sym + #9'任务'#9 + detail);
    end;
    if ATask.Children <> nil then
      for k := 0 to ATask.Children.Count - 1 do
        AddTaskSymbols(TV2Task(ATask.Children[k]));
  end;

begin
  FProject := AProject;
  FProjectDir := AProjectDir;
  if FIntelliSense <> nil then
    FIntelliSense.SetProject(AProject);
  FClassOverride := '';
  FSelectedPath := '';
  FProjectSymbols.Clear;
  FProjectUnits.Clear;
  if AProject = nil then Exit;
  AddNodeSymbols(AProject.Root);
  for i := 0 to AProject.Numbers.Count - 1 do
  begin
    n := TV2Number(AProject.Numbers[i]);
    sym := string(n.SymbolName);
    if sym = '' then sym := string(n.Name);
    if not SameText(Copy(sym, 1, 3), 'NM_') then sym := 'NM_' + sym;
    detail := string(n.Name);
    if string(n.Description) <> '' then
      detail := detail + ' · ' + string(n.Description);
    FProjectSymbols.Add(sym + #9'数值'#9 + detail);
  end;
  AddTaskSymbols(AProject.TaskRoot);
  for i := 0 to AProject.ScriptUnits.Count - 1 do
  begin
    u := TV2ScriptUnit(AProject.ScriptUnits[i]);
    unitName := string(u.Name);
    if unitName = '' then Continue;
    FProjectUnits.Add(unitName);
    FProjectSymbols.Add(unitName + #9'脚本库'#9'项目脚本库单元');
  end;
  for j := FProjectUnits.Count - 1 downto 0 do
    if SameText(FProjectUnits[j], 'Game') then
      FProjectUnits.Delete(j);
end;

procedure TItemEditorDialog.SetProjectSymbols(ASymbols: TStrings);
begin
  if ASymbols <> nil then
  begin
    FProjectSymbols.Text := ASymbols.Text;
  end;
end;

procedure TItemEditorDialog.FocusScript;
begin
  if FScriptSupported and (not FScriptUnitMode) and (not FScriptExpanded) then
  begin
    FScriptExpanded := True;
    ApplyScriptPaneLayout;
  end;
  if PanelScript.Visible then
    EditorScript.SetFocus;
end;

procedure TItemEditorDialog.CollectDataIssues(AList: TStrings;
  var AHasError: Boolean);
var
  cls, rel, ext, cue, report, shortReport, planPath, unitName: string;
  i, idVal, idx, k, p: Integer;
  id64: Int64;
  d, d2: Double;
  vt: Integer;
  path, targetPath: string;
  sl: TStringList;
  seen: TStringList;
  hasBody: Boolean;

  procedure AddErr(const AMsg: string);
  begin
    AList.Add('【错误】' + AMsg);
    AHasError := True;
  end;

  procedure AddWarn(const AMsg: string);
  begin
    AList.Add('【提示】' + AMsg);
  end;

  function IsIdentifier(const S: string): Boolean;
  var
    j: Integer;
  begin
    Result := S <> '';
    if not Result then Exit;
    if not (S[1] in ['A'..'Z', 'a'..'z', '_']) then
    begin
      Result := False;
      Exit;
    end;
    for j := 2 to Length(S) do
      if not (S[j] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then
      begin
        Result := False;
        Break;
      end;
  end;

  function ResourceFileExists(const ARel: string): Boolean;
  begin
    Result := FileExists(IncludeTrailingPathDelimiter(string(FProjectDir)) +
      'resources' + PathDelim + ARel);
  end;

  function CueKnown(const ACue: string): Boolean;
  var
    j, ep: Integer;
    line, sname, starget: string;
  begin
    Result := False;
    if Trim(ACue) = '' then Exit(True);
    if (Pos('/', ACue) > 0) or (Pos('.', ACue) > 0) then
    begin
      Result := (FProject <> nil) and
        (FProject.ResourceNames.IndexOf(ACue) >= 0) and ResourceFileExists(ACue);
      Exit;
    end;
    if (FProject = nil) or (FProject.Audio = nil) then Exit(False);
    for j := 0 to FProject.Audio.Sounds.Count - 1 do
    begin
      line := string(FProject.Audio.Sounds[j]);
      ep := Pos('=', line);
      if ep <= 0 then Continue;
      sname := Trim(Copy(line, 1, ep - 1));
      if sname <> ACue then Continue;
      starget := Trim(Copy(line, ep + 1, MaxInt));
      if starget = '' then Exit(False);
      Result := (FProject.ResourceNames.IndexOf(starget) >= 0) and
        ResourceFileExists(starget);
      Exit;
    end;
  end;

  procedure CheckMediaLines(ALines: TStrings; const AWhat: string; AKind: Integer);
  var
    j: Integer;
    item, e: string;
    listSeen: TStringList;
  begin
    if ALines = nil then Exit;
    listSeen := TStringList.Create;
    try
      for j := 0 to ALines.Count - 1 do
      begin
        item := Trim(ALines[j]);
        if item = '' then Continue;
        if listSeen.IndexOf(item) >= 0 then
          AddWarn('重复添加了同一个' + AWhat + '：' + item)
        else
          listSeen.Add(item);
        if (FProject = nil) or (FProject.ResourceNames.IndexOf(item) < 0) then
          AddErr(AWhat + '资源未登记在资源列表：' + item)
        else if not ResourceFileExists(item) then
          AddErr(AWhat + '资源文件缺失：' + item);
        e := LowerCase(ExtractFileExt(item));
        case AKind of
          0:
            if not ((e = '.png') or (e = '.jpg') or (e = '.jpeg') or
              (e = '.bmp') or (e = '.gif') or (e = '.webp')) then
              AddErr(AWhat + '不是支持的图片格式：' + item);
          1:
            if not ((e = '.mp4') or (e = '.webm') or (e = '.mov') or
              (e = '.m4v')) then
              AddErr(AWhat + '不是支持的视频格式：' + item);
        end;
      end;
    finally
      listSeen.Free;
    end;
  end;

  procedure CheckScriptData(AKind: TZEditorScriptKind; const AUnit: string);
  var
    src: string;
    lineNo: Integer;
  begin
    if FScript = nil then Exit;
    src := EditorScript.Text;
    if ChkScriptActive.Checked and (Trim(src) = '') then
      AddWarn('脚本已启用，但脚本代码为空');
    if Trim(src) = '' then Exit;
    if not CheckPascalScriptSource(src, AKind, AUnit, FProjectUnits, report) then
    begin
      shortReport := StringReplace(report, #13#10, '；', [rfReplaceAll]);
      shortReport := StringReplace(shortReport, #10, '；', [rfReplaceAll]);
      if UTF8Length(shortReport) > 180 then
        shortReport := UTF8Copy(shortReport, 1, 179) + '…';
      lineNo := FirstDiagnosticLine(report);
      if lineNo > 0 then
        AddErr('脚本语法检查未通过（第 ' + IntToStr(lineNo) + ' 行）：' + shortReport)
      else
        AddErr('脚本语法检查未通过：' + shortReport);
    end;
  end;

  procedure CheckNumberText(const AText, AField: string; const AOld: Variant);
  var
    t: string;
    i64: Int64;
    dd: Double;
    tvt: Integer;
  begin
    t := Trim(AText);
    if t = '' then
    begin
      AddErr(AField + '不能为空');
      Exit;
    end;
    tvt := VarType(AOld) and varTypeMask;
    case tvt of
      varBoolean:
        if not (SameText(t, 'true') or SameText(t, 'false') or (t = '1') or (t = '0')) then
          AddErr(AField + '必须是 true / false（或 1 / 0）：' + AText);
      varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64:
        if not (TryStrToInt64(t, i64) or TryStrToFloat(t, dd)) then
          AddErr(AField + '不是有效数字：' + AText);
      varSingle, varDouble, varCurrency:
        if not (TryStrToFloat(t, dd) or TryStrToInt64(t, i64)) then
          AddErr(AField + '不是有效数字：' + AText);
    end;
  end;

begin
  AHasError := False;
  if FProject = nil then
  begin
    AddErr('工程尚未加载');
    Exit;
  end;
  if (FNode = nil) and (FTask = nil) and (FNumber = nil) and (FUnit = nil) then
  begin
    AddErr('当前没有绑定可检查的数据对象');
    Exit;
  end;
  seen := TStringList.Create;
  try
    case FKind of
      ikNode:
        begin
          if FNode = nil then Exit;
          cls := Trim(EffectiveItemClass);
          if cls = '' then cls := string(FNode.Cls);
          if not (SameText(cls, 'Root') or SameText(cls, 'Container') or
            SameText(cls, 'Base') or SameText(cls, '!Base') or
            SameText(cls, 'Interactive') or SameText(cls, 'InteractiveSub') or
            SameText(cls, 'InteractivePopupBack') or SameText(cls, 'Introduce')) then
            AddErr('未知的节点类型：' + cls);
          if not TryStrToInt(Trim(EdID.Text), idVal) then
            AddErr('节点编号必须是整数：' + EdID.Text)
          else if idVal < 0 then
            AddErr('节点编号不能为负数：' + EdID.Text);

          if SameText(cls, 'Root') then
          begin
            if Trim(FSelectedPath) = '' then
              AddErr('Root 尚未设置入口路径')
            else if FindNodeByPath(FProject, U8Text(FSelectedPath)) = nil then
              AddErr('入口路径不存在：' + FSelectedPath)
            else if not SameText(string(FindNodeByPath(FProject, U8Text(FSelectedPath)).Cls), 'Interactive') then
              AddWarn('入口节点不是 Interactive 类：' + string(FindNodeByPath(FProject, U8Text(FSelectedPath)).Cls));
          end
          else if SameText(cls, 'Interactive') then
          begin
            if not TryStrToInt(Trim(EdOriginIndex.Text), idVal) then
              AddErr('当前正文编号必须是整数：' + EdOriginIndex.Text)
            else if (idVal < -1) or ((idVal >= 0) and (idVal >= FOriginEntries.Count)) then
              AddErr('当前正文编号超出正文表范围：' + EdOriginIndex.Text);
            hasBody := Trim(MemoMain.Text) <> '';
            for i := 0 to FOriginEntries.Count - 1 do
              if Trim(TStrings(FOriginEntries[i]).Text) <> '' then
                hasBody := True;
            if (not hasBody) and (FNode.Children.Count = 0) then
              AddWarn('交互节点尚未填写正文，也没有子节点');
          end
          else if SameText(cls, 'InteractiveSub') then
          begin
            if Trim(FSelectedPath) = '' then
              AddErr('选项节点尚未设置跳转目标')
            else
            begin
              path := FSelectedPath;
              if FindNodeByPath(FProject, U8Text(path)) = nil then
                AddErr('跳转目标不存在：' + path);
            end;
            if not TryStrToInt(Trim(EdPlanIndex.Text), idVal) then
              AddErr('当前计划跳转编号必须是整数：' + EdPlanIndex.Text)
            else if (idVal < -1) or ((idVal >= 0) and (idVal >= FPlanPaths.Count)) then
              AddErr('当前计划跳转编号超出计划表范围：' + EdPlanIndex.Text);
            for i := 0 to FPlanPaths.Count - 1 do
            begin
              planPath := Trim(FPlanPaths[i]);
              if planPath = '' then
                AddErr('计划跳转表第 ' + IntToStr(i + 1) + ' 项为空')
              else if FindNodeByPath(FProject, U8Text(planPath)) = nil then
                AddErr('计划跳转表第 ' + IntToStr(i + 1) + ' 项目标不存在：' + planPath);
            end;
            if ChkUsedPlanJump.Checked and (FPlanPaths.Count = 0) then
              AddWarn('已启用计划跳转，但计划跳转表为空');
          end
          else if SameText(cls, 'Introduce') then
          begin
            if Trim(FSelectedPath) = '' then
              AddErr('引导节点尚未设置 Introduce 目标')
            else if FindNodeByPath(FProject, U8Text(FSelectedPath)) = nil then
              AddErr('引导目标不存在：' + FSelectedPath);
          end;

          CheckMediaLines(MemoImages.Lines, '图片', 0);
          CheckMediaLines(MemoVideos.Lines, '视频', 1);

          if Assigned(EdNodeBgm) and (Trim(EdNodeBgm.Text) <> '') then
            if not CueKnown(Trim(EdNodeBgm.Text)) then
              AddErr('背景音乐引用了未知或缺失的音频：' + EdNodeBgm.Text);
          if Assigned(EdNodeSound) and (Trim(EdNodeSound.Text) <> '') then
            if not CueKnown(Trim(EdNodeSound.Text)) then
              AddErr('触发音效引用了未知或缺失的音频：' + EdNodeSound.Text);

          if Assigned(CbNodeMenu) and (CbNodeMenu.ItemIndex > 0) and
            (CbNodeMenu.ItemIndex < FNodeMenuIDs.Count) then
            if FProject.FindMenu(U8Text(FNodeMenuIDs[CbNodeMenu.ItemIndex])) = nil then
              AddErr('自动子菜单不存在：' + FNodeMenuIDs[CbNodeMenu.ItemIndex]);
          if Assigned(CbNodeBattle) and (CbNodeBattle.ItemIndex > 0) and
            (CbNodeBattle.ItemIndex < FNodeBattleIDs.Count) then
            if FProject.FindBattle(U8Text(FNodeBattleIDs[CbNodeBattle.ItemIndex])) = nil then
              AddErr('进入战斗配置不存在：' + FNodeBattleIDs[CbNodeBattle.ItemIndex]);

          if FScript <> nil then
            CheckScriptData(eskLegacyFragment, 'ZEditorCheck');
        end;

      ikTask:
        begin
          if FTask = nil then Exit;
          cls := Trim(EffectiveItemClass);
          if cls = '' then cls := string(FTask.Cls);
          if not (SameText(cls, '!Base') or SameText(cls, 'Base') or
            SameText(cls, 'ClockTimeBase')) then
            AddErr('未知的任务类型：' + cls);
          if not TryStrToInt(Trim(EdID.Text), idVal) then
            AddErr('任务编号必须是整数：' + EdID.Text)
          else if idVal < 0 then
            AddErr('任务编号不能为负数：' + EdID.Text);
          if Trim(EdText.Text) = '' then
            AddWarn('任务名称尚未填写');
          if (Trim(EdSymbol.Text) <> '') and not IsIdentifier(Trim(EdSymbol.Text)) then
            AddWarn('任务标记建议使用 ASCII 标识符（如 T_Ch1）：' + EdSymbol.Text);
          if not TryStrToFloat(Trim(EdF1.Text), d) then
            AddErr('数值字段 1 不是有效数字：' + EdF1.Text)
          else if SameText(cls, 'ClockTimeBase') and (d <= 0) then
            AddErr('计时任务的触发周期必须大于 0：' + EdF1.Text);
          if not TryStrToFloat(Trim(EdF2.Text), d) then
            AddErr('数值字段 2 不是有效数字：' + EdF2.Text)
          else if d < 0 then
            AddErr('数值字段 2 不能为负数：' + EdF2.Text);
          if Trim(MemoMain.Text) = '' then
            AddWarn('任务文本尚未填写');
          if FScript <> nil then
            CheckScriptData(eskLegacyFragment, 'ZEditorCheck');
        end;

      ikNumber:
        begin
          if FNumber = nil then Exit;
          if Trim(EdSymbol.Text) = '' then
            AddErr('数值模块缺少符号名称 (symbolName)')
          else
          begin
            if not IsIdentifier(Trim(EdSymbol.Text)) then
              AddWarn('数值符号名建议使用 ASCII 标识符：' + EdSymbol.Text);
            for i := 0 to FProject.Numbers.Count - 1 do
            begin
              if FProject.Numbers[i] = FNumber then Continue;
              if SameText(string(TV2Number(FProject.Numbers[i]).SymbolName),
                Trim(EdSymbol.Text)) then
              begin
                AddErr('数值模块符号名重复：' + Trim(EdSymbol.Text));
                Break;
              end;
            end;
          end;
          if Trim(EdText.Text) = '' then
            AddWarn('数值模块尚未填写显示名称');
          CheckNumberText(EdF1.Text, '初始值', FNumber.Origin);
          CheckNumberText(EdF2.Text, '当前值', FNumber.Current);
          if not TryStrToFloat(Trim(StringReplace(EdNumberMin.Text, ',', '.', [rfReplaceAll])), d) then
            AddErr('数值范围下限不是有效数字：' + EdNumberMin.Text)
          else if not TryStrToFloat(Trim(StringReplace(EdNumberMax.Text, ',', '.', [rfReplaceAll])), d2) then
            AddErr('数值范围上限不是有效数字：' + EdNumberMax.Text)
          else if d2 <= d then
            AddWarn('数值范围上限应大于下限（当前 ' + EdNumberMin.Text + ' ~ ' + EdNumberMax.Text + '）');
          if (CbNumberDisplay.ItemIndex = 4) and
            (Trim(EdNumberImageOn.Text) = '') and (Trim(EdNumberImageOff.Text) = '') then
            AddWarn('自定义图片呈现模式尚未选择任何状态图片');
          if FScript <> nil then
            CheckScriptData(eskLegacyFragment, 'ZEditorCheck');
        end;

      ikScriptUnit:
        begin
          if FUnit = nil then Exit;
          unitName := Trim(EdText.Text);
          if unitName = '' then
            AddErr('脚本库单元缺少名称')
          else
          begin
            if not IsIdentifier(unitName) then
              AddErr('脚本库单元名称不是有效的 Pascal 标识符：' + unitName);
            for i := 0 to FProject.ScriptUnits.Count - 1 do
            begin
              if FProject.ScriptUnits[i] = FUnit then Continue;
              if SameText(string(TV2ScriptUnit(FProject.ScriptUnits[i]).Name), unitName) then
              begin
                AddErr('脚本库单元重名：' + unitName);
                Break;
              end;
            end;
          end;
          if Trim(EditorScript.Text) = '' then
            AddWarn('脚本库单元源码为空：' + unitName)
          else
          begin
            if unitName = '' then unitName := 'ZEditorCheck';
            cls := LowerCase(Trim(Copy(EditorScript.Text, 1, 5)));
            k := 0;
            while (k < Length(EditorScript.Text)) and
              (EditorScript.Text[k + 1] in [' ', #9, #10, #13]) do Inc(k);
            cls := LowerCase(Copy(EditorScript.Text, k + 1, 5));
            if (cls = 'unit ') or (cls = 'unit'#9) or (cls = 'unit'#10) or
              (cls = 'unit'#13) then
              CheckScriptData(eskPascalUnit, unitName)
            else
              CheckScriptData(eskLegacyLibrary, unitName);
          end;
        end;
    end;
  finally
    seen.Free;
  end;
end;

function TItemEditorDialog.ValidateCurrentData(AShowDialog: Boolean): Boolean;
var
  issues: TStringList;
  hasErr: Boolean;
  msg: string;
  i, maxLines: Integer;
begin
  issues := TStringList.Create;
  try
    hasErr := False;
    CollectDataIssues(issues, hasErr);
    Result := not hasErr;
    if issues.Count = 0 then
    begin
      // 点击“确定 / 应用”时静默通过，不弹任何提示；只有点击“数据检查”按钮才返回对话框。
      if AShowDialog then
      begin
        LblDialogStatus.Caption := '检查通过：当前对象字段、引用与脚本均未发现问题。';
        ShowModernMessage('检查通过',
          '当前对象的字段、引用与脚本均未发现问题，可以放心应用。', False);
      end;
      Exit;
    end;
    msg := '数据检查发现 ' + IntToStr(issues.Count) + ' 项问题：' + LineEnding + LineEnding;
    maxLines := issues.Count;
    if maxLines > 12 then maxLines := 12;
    for i := 0 to maxLines - 1 do
      msg := msg + issues[i] + LineEnding;
    if issues.Count > maxLines then
      msg := msg + '…… 还有 ' + IntToStr(issues.Count - maxLines) + ' 项未列出。' + LineEnding;
    if hasErr then
      msg := msg + LineEnding + '请先修正错误项。'
    else
      msg := msg + LineEnding + '以上为提示项，可继续编辑。';
    LblDialogStatus.Caption := '数据检查发现 ' + IntToStr(issues.Count) + ' 项问题。';
    if hasErr then
      ShowModernMessage('数据检查发现 ' + IntToStr(issues.Count) + ' 项问题', msg, True)
    else if AShowDialog then
      ShowModernMessage('数据检查提示（' + IntToStr(issues.Count) + ' 项）', msg, False);
  finally
    issues.Free;
  end;
end;

procedure TItemEditorDialog.BtnCheckDataClick(Sender: TObject);
begin
  ValidateCurrentData(True);
end;

procedure TItemEditorDialog.BtnMessageOkClick(Sender: TObject);
begin
  if Assigned(PnlMessageOverlay) then
    PnlMessageOverlay.Visible := False;
end;

procedure TItemEditorDialog.PnlMessageOverlayResize(Sender: TObject);
var
  l, t: Integer;
begin
  if (not Assigned(PnlMessageOverlay)) or (not Assigned(PnlMessageCard)) then Exit;
  l := (PnlMessageOverlay.ClientWidth - PnlMessageCard.Width) div 2;
  t := (PnlMessageOverlay.ClientHeight - PnlMessageCard.Height) div 2;
  if l < 0 then l := 0;
  if t < 0 then t := 0;
  PnlMessageCard.Left := l;
  PnlMessageCard.Top := t;
end;

procedure TItemEditorDialog.ShowModernMessage(const ATitle, AText: string; AError: Boolean);
begin
  if not Assigned(PnlMessageOverlay) then
  begin
    ShowMessage(AText);
    Exit;
  end;
  PnlMessageOverlay.Visible := False;
  if AError then
  begin
    PnlMessageHead.Color := $002D2DCC; { 错误：红色 }
    LblMessageBadge.Caption := '!';
  end
  else
  begin
    PnlMessageHead.Color := $003F8A15; { 通过：绿色 }
    LblMessageBadge.Caption := '✓';
  end;
  LblMessageTitle.Caption := ATitle;
  MemoMessageBody.Text := AText;
  PnlMessageOverlay.SetBounds(0, 0, ClientWidth, ClientHeight);
  PnlMessageOverlayResize(nil);
  PnlMessageOverlay.Visible := True;
  PnlMessageOverlay.BringToFront;
  if CanFocus then
    BtnMessageOk.SetFocus;
end;

procedure TItemEditorDialog.ResetRowEditor;
var
  i: Integer;
begin
  if FRowSlots <> nil then FRowSlots.Clear;
  if FRowSnapshots <> nil then
  begin
    for i := 0 to FRowSnapshots.Count - 1 do
      TObject(FRowSnapshots[i]).Free;
    FRowSnapshots.Clear;
  end;
  FRowParent := nil;
  FRowIndex := 0;
  FRowMode := 0;
  FRowOrigMode := 0;
  FRowLoading := False;
  if CbRowButtons <> nil then
    CbRowButtons.ItemIndex := -1;
end;

function TItemEditorDialog.FindParentNode(ANode: TV2Node): TV2Node;
function Walk(N: TV2Node): TV2Node;
var
  k: Integer;
  ch: TV2Node;
begin
  Result := nil;
  if N = nil then Exit;
  for k := 0 to N.Children.Count - 1 do
  begin
    ch := TV2Node(N.Children[k]);
    if ch = ANode then
      Exit(N);
    Result := Walk(ch);
    if Result <> nil then Exit;
  end;
end;
begin
  Result := nil;
  if (FProject = nil) or (ANode = nil) or (FProject.Root = nil) then Exit;
  Result := Walk(FProject.Root);
end;

procedure TItemEditorDialog.CollectRowSlots(AParent: TV2Node; AList: TList);
var
  k: Integer;
  ch: TV2Node;
begin
  AList.Clear;
  if AParent = nil then Exit;
  for k := 0 to AParent.Children.Count - 1 do
  begin
    ch := TV2Node(AParent.Children[k]);
    if SameText(string(ch.Cls), 'InteractiveSub') then
      AList.Add(ch);
  end;
end;

procedure TItemEditorDialog.RebuildRowSlots(AParent: TV2Node; ACurrent: TV2Node;
  ACols: Integer);
var
  all: TList;
  idx, rowStart, lastIdx, k: Integer;
begin
  FRowSlots.Clear;
  FRowIndex := 0;
  if (AParent = nil) or (ACurrent = nil) then Exit;
  if ACols < 1 then ACols := 1;
  if ACols > 3 then ACols := 3;
  all := TList.Create;
  try
    CollectRowSlots(AParent, all);
    idx := all.IndexOf(ACurrent);
    if idx < 0 then Exit;
    rowStart := (idx div ACols) * ACols;
    lastIdx := rowStart + ACols - 1;
    if lastIdx > all.Count - 1 then lastIdx := all.Count - 1;
    for k := rowStart to lastIdx do
      FRowSlots.Add(all[k]);
    FRowIndex := idx - rowStart;
  finally
    all.Free;
  end;
end;

function TItemEditorDialog.CaptureSnapshot(ANode: TV2Node): TRowSlotSnapshot;
begin
  Result := TRowSlotSnapshot.Create;
  if ANode = nil then Exit;
  Result.Text := ANode.Text;
  Result.Detail := ANode.Detail;
  Result.Jump := ANode.Jump;
  Result.Bgm := ANode.Bgm;
  Result.Sound := ANode.Sound;
  Result.Menu := ANode.Menu;
  Result.Battle := ANode.Battle;
  Result.Visible := ANode.Visible;
  Result.UsesPopupJump := ANode.UsesPopupJump;
  Result.UsedPlanJump := ANode.UsedPlanJump;
  Result.NoVisibleTimeCanShowEffect := ANode.NoVisibleTimeCanShowEffect;
  Result.LinkTaskProgress := ANode.LinkTaskProgress;
  Result.ActivePlanIndex := ANode.ActivePlanIndex;
  Result.Images.Assign(ANode.Images);
  Result.Videos.Assign(ANode.Videos);
  Result.PlanJumpTable.Assign(ANode.PlanJumpTable);
  if ANode.Script <> nil then
  begin
    Result.ScriptActive := ANode.Script.Active;
    Result.ScriptUsedSymbolName := ANode.Script.UsedSymbolName;
    Result.ScriptSymbolName := ANode.Script.SymbolName;
    Result.ScriptCode.Assign(ANode.Script.Code);
  end;
end;

procedure TItemEditorDialog.RestoreSnapshot(ANode: TV2Node; ASnap: TRowSlotSnapshot);
begin
  if (ANode = nil) or (ASnap = nil) then Exit;
  ANode.Text := ASnap.Text;
  ANode.Detail := ASnap.Detail;
  ANode.Jump := ASnap.Jump;
  ANode.Bgm := ASnap.Bgm;
  ANode.Sound := ASnap.Sound;
  ANode.Menu := ASnap.Menu;
  ANode.Battle := ASnap.Battle;
  ANode.Visible := ASnap.Visible;
  ANode.UsesPopupJump := ASnap.UsesPopupJump;
  ANode.UsedPlanJump := ASnap.UsedPlanJump;
  ANode.NoVisibleTimeCanShowEffect := ASnap.NoVisibleTimeCanShowEffect;
  ANode.LinkTaskProgress := ASnap.LinkTaskProgress;
  ANode.ActivePlanIndex := ASnap.ActivePlanIndex;
  ANode.Images.Assign(ASnap.Images);
  ANode.Videos.Assign(ASnap.Videos);
  ANode.PlanJumpTable.Assign(ASnap.PlanJumpTable);
  if ANode.Script <> nil then
  begin
    ANode.Script.Active := ASnap.ScriptActive;
    ANode.Script.UsedSymbolName := ASnap.ScriptUsedSymbolName;
    ANode.Script.SymbolName := ASnap.ScriptSymbolName;
    ANode.Script.Code.Assign(ASnap.ScriptCode);
  end;
end;

procedure TItemEditorDialog.RestoreRowOnCancel;
var
  i: Integer;
  all: TList;
begin
  if FRowParent = nil then Exit;
  FRowParent.ChoiceColumns := FRowOrigMode;
  all := TList.Create;
  try
    CollectRowSlots(FRowParent, all);
    for i := 0 to all.Count - 1 do
      if i < FRowSnapshots.Count then
        RestoreSnapshot(TV2Node(all[i]), TRowSlotSnapshot(FRowSnapshots[i]));
  finally
    all.Free;
  end;
end;

procedure TItemEditorDialog.UpdateSlotTabs;
var
  i: Integer;
  btn: TBitBtn;
  txt: string;
begin
  for i := 0 to 2 do
  begin
    case i of
      0: btn := BtnSlot1;
      1: btn := BtnSlot2;
    else
      btn := BtnSlot3;
    end;
    if btn = nil then Continue;
    if i < FRowSlots.Count then
    begin
      btn.Visible := True;
      btn.Enabled := True;
      txt := LclText(TV2Node(FRowSlots[i]).Text);
      if txt = '' then txt := '（空）';
      if UTF8Length(txt) > 7 then txt := UTF8Copy(txt, 1, 7) + '…';
      if i = FRowIndex then
        btn.Caption := '▶ 按钮 ' + IntToStr(i + 1) + ' · ' + txt
      else
        btn.Caption := '按钮 ' + IntToStr(i + 1) + ' · ' + txt;
      if i = FRowIndex then btn.Font.Style := [fsBold]
      else btn.Font.Style := [];
    end
    else
    begin
      btn.Visible := False;
      btn.Caption := '按钮 ' + IntToStr(i + 1);
      btn.Enabled := False;
      btn.Font.Style := [];
    end;
  end;
end;

procedure TItemEditorDialog.SaveCurrentSlotToNode;
var
  i: Integer;
begin
  if (FNode = nil) or (FKind <> ikNode) then Exit;
  if not SameText(EffectiveItemClass, 'InteractiveSub') then Exit;
  FNode.Text := U8Text(EdText.Text);
  FNode.Detail := U8Text(EdDetail.Text);
  FNode.Jump := U8Text(FSelectedPath);
  FNode.LinkTaskProgress := SelectedLinkTaskID;
  FNode.ActivePlanIndex := StrToIntDef(Trim(EdPlanIndex.Text), -1);
  FNode.Visible := ChkVisible.Checked;
  FNode.UsesPopupJump := ChkUsesPopupJump.Checked;
  FNode.UsedPlanJump := ChkUsedPlanJump.Checked;
  FNode.NoVisibleTimeCanShowEffect := ChkNoVisibleEffect.Checked;
  FNode.PlanJumpTable.Clear;
  for i := 0 to FPlanPaths.Count - 1 do
    FNode.PlanJumpTable.Add(U8Text(FPlanPaths[i]));
  FNode.Images.Clear;
  if MemoImages <> nil then
    for i := 0 to MemoImages.Lines.Count - 1 do
      if Trim(MemoImages.Lines[i]) <> '' then
        FNode.Images.Add(Trim(MemoImages.Lines[i]));
  FNode.Videos.Clear;
  if MemoVideos <> nil then
    for i := 0 to MemoVideos.Lines.Count - 1 do
      if Trim(MemoVideos.Lines[i]) <> '' then
        FNode.Videos.Add(Trim(MemoVideos.Lines[i]));
  if EdNodeBgm <> nil then FNode.Bgm := U8Text(Trim(EdNodeBgm.Text));
  if EdNodeSound <> nil then FNode.Sound := U8Text(Trim(EdNodeSound.Text));
  if CbNodeMenu <> nil then
  begin
    if (CbNodeMenu.ItemIndex > 0) and (CbNodeMenu.ItemIndex < FNodeMenuIDs.Count) then
      FNode.Menu := U8Text(FNodeMenuIDs[CbNodeMenu.ItemIndex])
    else
      FNode.Menu := '';
  end;
  if CbNodeBattle <> nil then
  begin
    if (CbNodeBattle.ItemIndex > 0) and (CbNodeBattle.ItemIndex < FNodeBattleIDs.Count) then
      FNode.Battle := U8Text(FNodeBattleIDs[CbNodeBattle.ItemIndex])
    else
      FNode.Battle := '';
  end;
  if FNode.Script <> nil then
  begin
    FNode.Script.Active := ChkScriptActive.Checked;
    if ScriptHasSymbolFields then
    begin
      if (ChkScriptUsedSymbol <> nil) and ChkScriptUsedSymbol.Checked then
      begin
        FNode.Script.SymbolName := U8Text(EdScriptSymbol.Text);
        FNode.Script.UsedSymbolName := True;
      end
      else
      begin
        FNode.Script.SymbolName := '';
        FNode.Script.UsedSymbolName := False;
      end;
    end;
    FNode.Script.Code.Assign(EditorScript.Lines);
  end;
end;

procedure TItemEditorDialog.LoadSlotNode(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= FRowSlots.Count) then Exit;
  SaveCurrentSlotToNode;
  FRowIndex := AIndex;
  FNode := TV2Node(FRowSlots[AIndex]);
  FScript := FNode.Script;
  FClassOverride := string(FNode.Cls);
  FSelectedPath := '';
  FRowLoading := True;
  TimerLint.Enabled := False;
  try
    FLoading := True;
    try
      if FIntelliSense <> nil then
        FIntelliSense.SetContext(ScriptContext, EffectiveItemClass);
      LoadNodeValues;
      LoadScriptFields;
      UpdateKindVisuals;
    finally
      FLoading := False;
    end;
    SetModified(True);
    UpdateSlotTabs;
    LblDialogMeta.Caption := '上下文节点 · ' + TypeClassLabel(string(FNode.Cls)) +
      ' · 按钮 ' + IntToStr(FRowIndex + 1) + '/' + IntToStr(FRowSlots.Count) + '；' + string(FNode.Cls);
    LblDialogStatus.Caption := '正在编辑按钮 ' + IntToStr(FRowIndex + 1) +
      '；切换标签会自动暂存到内存，点击“应用”写入项目。';
  finally
    FRowLoading := False;
  end;
end;

procedure TItemEditorDialog.SlotTabClick(Sender: TObject);
var
  idx: Integer;
begin
  if FRowLoading or (Sender = nil) or not (Sender is TControl) then Exit;
  idx := TControl(Sender).Tag;
  if (idx < 0) or (idx >= FRowSlots.Count) or (idx = FRowIndex) then Exit;
  LoadSlotNode(idx);
end;

procedure TItemEditorDialog.RowModeChange(Sender: TObject);
var
  newMode, cols: Integer;
begin
  if FRowLoading or (FRowParent = nil) or (FNode = nil) then Exit;
  if CbRowButtons.ItemIndex < 0 then Exit;
  SaveCurrentSlotToNode;
  newMode := CbRowButtons.ItemIndex;
  FRowMode := newMode;
  { 只改本章节的按钮布局模式，不自动新增或删除任何按钮。 }
  FRowParent.ChoiceColumns := newMode;
  cols := newMode;
  if cols <= 0 then
  begin
    cols := 1;
    if (FProject <> nil) and (FProject.Appearance <> nil) then
      cols := FProject.Appearance.ChoiceColumns;
  end;
  if cols < 1 then cols := 1;
  if cols > 3 then cols := 3;
  RebuildRowSlots(FRowParent, FNode, cols);
  FScript := FNode.Script;
  FRowLoading := True;
  try
    FLoading := True;
    try
      LoadNodeValues;
      LoadScriptFields;
      UpdateKindVisuals;
    finally
      FLoading := False;
    end;
    UpdateSlotTabs;
    SetModified(True);
    if cols > 1 then
      LblDialogStatus.Caption := '已切换为每行 ' + IntToStr(cols) +
        ' 个按钮；不自动增删按钮，各按钮按自身文字自动计算高度，点击“应用”生效。'
    else
      LblDialogStatus.Caption := '已切换为每行 1 个长按钮（默认模式）；点击“应用”生效。';
  finally
    FRowLoading := False;
  end;
end;

procedure TItemEditorDialog.InitRowEditor;
var
  all: TList;
  cols, idx, globalCols, k: Integer;
begin
  if (FProject = nil) or (FNode = nil) or (FRowSlots = nil) then Exit;
  if not SameText(EffectiveItemClass, 'InteractiveSub') then Exit;
  FRowParent := FindParentNode(FNode);
  if (FRowParent = nil) or not SameText(string(FRowParent.Cls), 'Interactive') then
  begin
    FRowParent := nil;
    Exit;
  end;
  FRowLoading := True;
  all := TList.Create;
  try
    CollectRowSlots(FRowParent, all);
    idx := all.IndexOf(FNode);
    if idx < 0 then Exit;
    FRowOrigMode := FRowParent.ChoiceColumns;
    if FRowOrigMode < 0 then FRowOrigMode := 0;
    if FRowOrigMode > 3 then FRowOrigMode := 3;
    globalCols := 1;
    if FProject.Appearance <> nil then globalCols := FProject.Appearance.ChoiceColumns;
    if globalCols < 1 then globalCols := 1;
    if globalCols > 3 then globalCols := 3;
    cols := FRowOrigMode;
    if cols <= 0 then cols := globalCols;
    if cols < 1 then cols := 1;
    if cols > 3 then cols := 3;
    FRowSlots.Clear;
    for k := 0 to FRowSnapshots.Count - 1 do
      TObject(FRowSnapshots[k]).Free;
    FRowSnapshots.Clear;
    { 为本章节全部按钮保存初始快照，切换模式或标签后取消也能完整恢复。 }
    for k := 0 to all.Count - 1 do
      FRowSnapshots.Add(CaptureSnapshot(TV2Node(all[k])));
    RebuildRowSlots(FRowParent, FNode, cols);
    CbRowButtons.Items.BeginUpdate;
    try
      CbRowButtons.Items.Clear;
      CbRowButtons.Items.Add('跟随全局默认（当前每行 ' + IntToStr(globalCols) + ' 个）');
      CbRowButtons.Items.Add('每行 1 个长按钮（默认模式）');
      CbRowButtons.Items.Add('每行 2 个按钮');
      CbRowButtons.Items.Add('每行 3 个按钮');
      CbRowButtons.ItemIndex := FRowOrigMode;
    finally
      CbRowButtons.Items.EndUpdate;
    end;
    FRowMode := FRowOrigMode;
    UpdateSlotTabs;
  finally
    all.Free;
    FRowLoading := False;
  end;
end;

function TItemEditorDialog.ApplyEdits: Boolean;
var
  cls: string;
  d: Double;
  i: Integer;
  anyRich: Boolean;
  sl: TStringList;
begin
  Result := False;
  try
    case FKind of
      ikNode:
        begin
          if FNode = nil then Exit(True);
          cls := EffectiveItemClass;
          if cls = '' then cls := string(FNode.Cls);
          FNode.Cls := U8Text(cls);
          FNode.ID := StrToIntDef(Trim(EdID.Text), FNode.ID);
          FNode.Expanded := ChkExpanded.Checked;
          FNode.Text := U8Text(EdText.Text);
          if SameText(cls, 'Root') then
            FNode.Entry := U8Text(FSelectedPath)
          else if SameText(cls, 'Interactive') then
          begin
            FNode.ActiveOriginTextIndex := StrToIntDef(Trim(EdOriginIndex.Text), -1);
            if (CbRichLine <> nil) and (CbRichLine.ItemIndex >= 0) then
              CommitRichRow(CbRichLine.ItemIndex);
            FNode.OriginText.Assign(MemoMain.Lines);
            FNode.OriginTextStyles.Clear;
            FNode.OriginTextIcons.Clear;
            EnsureRichRows;
            begin
              anyRich := False;
              for i := 0 to FRichStyles.Count - 1 do
                if ((Trim(FRichStyles[i]) <> '') and (Trim(FRichStyles[i]) <> 'normal')) or
                   (Trim(FRichIcons[i]) <> '') then
                begin
                  anyRich := True;
                  Break;
                end;
              if anyRich then
                for i := 0 to FRichStyles.Count - 1 do
                begin
                  FNode.OriginTextStyles.Add(U8Text(LowerCase(Trim(FRichStyles[i]))));
                  FNode.OriginTextIcons.Add(U8Text(Trim(FRichIcons[i])));
                end;
            end;
            FNode.VisibledTitle := ChkVisibledTitle.Checked;
            FNode.PrintTriggerInfo := ChkPrintTrigger.Checked;
            FNode.ClearOriginTextTable;
            for i := 0 to FOriginEntries.Count - 1 do
            begin
              sl := TStringList.Create;
              sl.Assign(TStrings(FOriginEntries[i]));
              FNode.OriginTextTable.Add(sl);
            end;
          end
          else if SameText(cls, 'InteractiveSub') then
          begin
            FNode.Detail := U8Text(EdDetail.Text);
            FNode.Jump := U8Text(FSelectedPath);
            FNode.LinkTaskProgress := SelectedLinkTaskID;
            FNode.ActivePlanIndex := StrToIntDef(Trim(EdPlanIndex.Text), -1);
            FNode.Visible := ChkVisible.Checked;
            FNode.UsesPopupJump := ChkUsesPopupJump.Checked;
            FNode.UsedPlanJump := ChkUsedPlanJump.Checked;
            FNode.NoVisibleTimeCanShowEffect := ChkNoVisibleEffect.Checked;
            FNode.PlanJumpTable.Clear;
            for i := 0 to FPlanPaths.Count - 1 do
              FNode.PlanJumpTable.Add(U8Text(FPlanPaths[i]));
          end
          else if IsPopupBackClass(cls) then
            FNode.Visible := ChkVisible.Checked
          else if SameText(cls, 'Introduce') then
            FNode.IntroduceNode := U8Text(FSelectedPath);
          if MemoImages <> nil then
          begin
            FNode.Images.Clear;
            for i := 0 to MemoImages.Lines.Count - 1 do
              if Trim(MemoImages.Lines[i]) <> '' then
                FNode.Images.Add(Trim(MemoImages.Lines[i]));
          end;
          if MemoVideos <> nil then
          begin
            FNode.Videos.Clear;
            for i := 0 to MemoVideos.Lines.Count - 1 do
              if Trim(MemoVideos.Lines[i]) <> '' then
                FNode.Videos.Add(Trim(MemoVideos.Lines[i]));
          end;
          if EdNodeBgm <> nil then
            FNode.Bgm := U8Text(Trim(EdNodeBgm.Text));
          if EdNodeSound <> nil then
            FNode.Sound := U8Text(Trim(EdNodeSound.Text));
          if CbNodeMenu <> nil then
          begin
            if (CbNodeMenu.ItemIndex > 0) and (CbNodeMenu.ItemIndex < FNodeMenuIDs.Count) then
              FNode.Menu := U8Text(FNodeMenuIDs[CbNodeMenu.ItemIndex])
            else
              FNode.Menu := '';
          end;
          if CbNodeBattle <> nil then
          begin
            if (CbNodeBattle.ItemIndex > 0) and (CbNodeBattle.ItemIndex < FNodeBattleIDs.Count) then
              FNode.Battle := U8Text(FNodeBattleIDs[CbNodeBattle.ItemIndex])
            else
              FNode.Battle := '';
          end;
          if FScript <> nil then
          begin
            FScript.Active := ChkScriptActive.Checked;
            if ScriptHasSymbolFields then
            begin
              if (ChkScriptUsedSymbol <> nil) and ChkScriptUsedSymbol.Checked then
              begin
                FScript.SymbolName := U8Text(EdScriptSymbol.Text);
                FScript.UsedSymbolName := True;
              end
              else
              begin
                FScript.SymbolName := '';
                FScript.UsedSymbolName := False;
              end;
            end;
            FScript.Code.Assign(EditorScript.Lines);
          end;
          if FRowSlots <> nil then
            UpdateSlotTabs;
          LblDialogMeta.Caption := '上下文节点 · ' + TypeClassLabel(cls) + '；' + cls;
          EdClass.Text := cls;
        end;
      ikTask:
        begin
          if FTask = nil then Exit(True);
          cls := EffectiveItemClass;
          if cls = '' then cls := string(FTask.Cls);
          FTask.Cls := U8Text(cls);
          FTask.ID := StrToIntDef(Trim(EdID.Text), FTask.ID);
          FTask.Name := U8Text(EdText.Text);
          FTask.Flag := U8Text(EdSymbol.Text);
          FTask.StateInformation := U8Text(EdDetail.Text);
          if TryStrToFloat(Trim(EdF1.Text), d) then FTask.TriggerCycle := d;
          if TryStrToFloat(Trim(EdF2.Text), d) then FTask.UsedTime := d;
          FTask.Visible := ChkVisible.Checked;
          FTask.Extracted := ChkTaskExtracted.Checked;
          FTask.Silence := ChkTaskSilence.Checked;
          FTask.StateOpened := ChkTaskOpened.Checked;
          FTask.StateFinished := ChkTaskFinished.Checked;
          FTask.EnabledTimer := ChkTaskTimer.Checked;
          FTask.Text := U8Text(MemoMain.Text);
          FTask.Description.Assign(MemoDetail.Lines);
          LblDialogMeta.Caption := '任务 · ' + cls;
          EdClass.Text := cls;
          if FScript <> nil then
          begin
            FScript.Active := ChkScriptActive.Checked;
            FScript.Code.Assign(EditorScript.Lines);
          end;
        end;
      ikNumber:
        begin
          if FNumber = nil then Exit(True);
          FNumber.Name := U8Text(EdText.Text);
          FNumber.SymbolName := U8Text(EdSymbol.Text);
          FNumber.Origin := VariantFromDialogText(EdF1.Text, FNumber.Origin);
          FNumber.Current := VariantFromDialogText(EdF2.Text, FNumber.Current);
          FNumber.Description := U8Text(MemoMain.Text);
          FNumber.DetailDescription := U8Text(MemoDetail.Text);
          case CbNumberDisplay.ItemIndex of
            1: FNumber.DisplayMode := 'progress';
            2: FNumber.DisplayMode := 'pie';
            3: FNumber.DisplayMode := 'toggle';
            4: FNumber.DisplayMode := 'image';
          else
            FNumber.DisplayMode := 'value';
          end;
          if TryStrToFloat(Trim(StringReplace(EdNumberMin.Text, ',', '.', [rfReplaceAll])), d) then
            FNumber.RangeMin := d;
          if TryStrToFloat(Trim(StringReplace(EdNumberMax.Text, ',', '.', [rfReplaceAll])), d) then
            FNumber.RangeMax := d;
          if FNumber.RangeMax <= FNumber.RangeMin then
            FNumber.RangeMax := FNumber.RangeMin + 100;
          FNumber.ImageOn := U8Text(EdNumberImageOn.Text);
          FNumber.ImageOff := U8Text(EdNumberImageOff.Text);
          if Trim(EdNumberOnText.Text) = '' then FNumber.OnText := '开'
          else FNumber.OnText := U8Text(EdNumberOnText.Text);
          if Trim(EdNumberOffText.Text) = '' then FNumber.OffText := '关'
          else FNumber.OffText := U8Text(EdNumberOffText.Text);
          if FScript <> nil then
          begin
            FScript.Active := ChkScriptActive.Checked;
            FScript.Code.Assign(EditorScript.Lines);
          end;
        end;
      ikScriptUnit:
        begin
          if FUnit = nil then Exit(True);
          FUnit.Name := U8Text(EdText.Text);
          FUnit.Source.Assign(EditorScript.Lines);
        end;
    end;
    SetModified(False);
    LblDialogStatus.Caption := '已应用到内存模型（尚未保存到磁盘）。';
    if Assigned(FOnChanged) then
      FOnChanged(Self);
    Result := True;
  except
    on E: Exception do
    begin
      LblDialogStatus.Caption := '应用失败：' + E.Message;
      ShowModernMessage('应用修改失败', E.Message, True);
      Result := False;
    end;
  end;
end;

procedure TItemEditorDialog.BtnApplyClick(Sender: TObject);
begin
  if ValidateCurrentData(False) then
    ApplyEdits;
end;

procedure TItemEditorDialog.BtnOKClick(Sender: TObject);
begin
  if not ValidateCurrentData(False) then
    Exit;
  if ApplyEdits then
    Close;
end;

procedure TItemEditorDialog.BtnCancelClick(Sender: TObject);
begin
  RestoreRowOnCancel;
  Close;
end;

procedure TItemEditorDialog.BtnExpandScriptClick(Sender: TObject);
begin
  if FScriptUnitMode or not FScriptSupported then Exit;
  FScriptExpanded := not FScriptExpanded;
  ApplyScriptPaneLayout;
  if FScriptExpanded then
    FocusScript;
end;

procedure TItemEditorDialog.BtnCompletionClick(Sender: TObject);
begin
  ShowScriptCompletion;
end;

procedure TItemEditorDialog.BtnCheckSyntaxClick(Sender: TObject);
begin
  CheckScriptSyntax(True);
end;

procedure TItemEditorDialog.BtnGoDeclClick(Sender: TObject);
begin
  HideHover;
  JumpToDeclarationAt(EditorScript.CaretY, EditorScript.CaretX, True);
end;

procedure TItemEditorDialog.BtnFindSymbolsClick(Sender: TObject);
begin
  HideHover;
  OpenSymbolSearch;
end;

procedure TItemEditorDialog.BtnPickImagesClick(Sender: TObject);
var
  sel: TStringList;
  i: Integer;
begin
  if FProject = nil then
  begin
    ShowMessage('请先打开或新建工程。');
    Exit;
  end;
  sel := TStringList.Create;
  try
    if MemoImages <> nil then
      for i := 0 to MemoImages.Lines.Count - 1 do
        if Trim(MemoImages.Lines[i]) <> '' then
          sel.Add(Trim(MemoImages.Lines[i]));
    if TResourcePickerDialog.PickResources(FProject, FProjectDir,
      '选择附加图片',
      '从当前工程资源中选择图片，确认后追加到下方列表；不需要的条目可在列表中选中后删除',
      rpkImage, True, sel) then
    begin
      for i := 0 to sel.Count - 1 do
        if (Trim(sel[i]) <> '') and (MemoImages.Lines.IndexOf(Trim(sel[i])) < 0) then
          MemoImages.Lines.Add(Trim(sel[i]));
      MarkPropertyChanged('已添加附加图片（当前 ' + IntToStr(MemoImages.Lines.Count) + ' 张）；点击“应用”写入模型。');
    end;
  finally
    sel.Free;
  end;
end;

function MemoLineAtCursor(AMemo: TMemo): Integer;
const
  EM_LINEFROMCHAR_ = $00C9;
begin
  Result := -1;
  if (AMemo = nil) or (not AMemo.HandleAllocated) then Exit;
  Result := Integer(SendMessage(AMemo.Handle, EM_LINEFROMCHAR_, WPARAM(-1), 0));
end;

procedure TItemEditorDialog.BtnDelImageClick(Sender: TObject);
var
  idx: Integer;
begin
  if MemoImages = nil then Exit;
  idx := MemoLineAtCursor(MemoImages);
  if (idx < 0) or (idx >= MemoImages.Lines.Count) then
  begin
    ShowMessage('请先在列表中点击选中要删除的图片条目。');
    Exit;
  end;
  MemoImages.Lines.Delete(idx);
  MarkPropertyChanged('已删除附加图片条目（剩余 ' + IntToStr(MemoImages.Lines.Count) + ' 张）；点击“应用”写入模型。');
end;

procedure TItemEditorDialog.BtnNumberImageOnClick(Sender: TObject);
var
  sel: TStringList;
begin
  if FProject = nil then Exit;
  sel := TStringList.Create;
  try
    if Trim(EdNumberImageOn.Text) <> '' then sel.Add(Trim(EdNumberImageOn.Text));
    if TResourcePickerDialog.PickResources(FProject, FProjectDir,
      '选择“开启 / 高值”状态图片',
      '自定义图片呈现模式下，数值处于开启或偏高状态时显示的图片',
      rpkImage, False, sel) and (sel.Count > 0) then
    begin
      EdNumberImageOn.Text := sel[0];
      MarkPropertyChanged('已选择开启状态图片；点击“应用”写入模型。');
    end;
  finally
    sel.Free;
  end;
end;

procedure TItemEditorDialog.BtnNumberImageOffClick(Sender: TObject);
var
  sel: TStringList;
begin
  if FProject = nil then Exit;
  sel := TStringList.Create;
  try
    if Trim(EdNumberImageOff.Text) <> '' then sel.Add(Trim(EdNumberImageOff.Text));
    if TResourcePickerDialog.PickResources(FProject, FProjectDir,
      '选择“关闭 / 低值”状态图片',
      '自定义图片呈现模式下，数值处于关闭或偏低状态时显示的图片',
      rpkImage, False, sel) and (sel.Count > 0) then
    begin
      EdNumberImageOff.Text := sel[0];
      MarkPropertyChanged('已选择关闭状态图片；点击“应用”写入模型。');
    end;
  finally
    sel.Free;
  end;
end;

procedure TItemEditorDialog.BtnPickVideosClick(Sender: TObject);
var
  sel: TStringList;
  i: Integer;
begin
  if FProject = nil then
  begin
    ShowMessage('请先打开或新建工程。');
    Exit;
  end;
  sel := TStringList.Create;
  try
    if MemoVideos <> nil then
      for i := 0 to MemoVideos.Lines.Count - 1 do
        if Trim(MemoVideos.Lines[i]) <> '' then
          sel.Add(Trim(MemoVideos.Lines[i]));
    if TResourcePickerDialog.PickResources(FProject, FProjectDir,
      '选择视频消息',
      '从当前工程资源中选择视频，确认后追加到下方列表；不需要的条目可在列表中选中后删除',
      rpkVideo, True, sel) then
    begin
      for i := 0 to sel.Count - 1 do
        if (Trim(sel[i]) <> '') and (MemoVideos.Lines.IndexOf(Trim(sel[i])) < 0) then
          MemoVideos.Lines.Add(Trim(sel[i]));
      MarkPropertyChanged('已添加视频消息（当前 ' + IntToStr(MemoVideos.Lines.Count) + ' 个）；点击“应用”写入模型。');
    end;
  finally
    sel.Free;
  end;
end;

procedure TItemEditorDialog.BtnDelVideoClick(Sender: TObject);
var
  idx: Integer;
begin
  if MemoVideos = nil then Exit;
  idx := MemoLineAtCursor(MemoVideos);
  if (idx < 0) or (idx >= MemoVideos.Lines.Count) then
  begin
    ShowMessage('请先在列表中点击选中要删除的视频条目。');
    Exit;
  end;
  MemoVideos.Lines.Delete(idx);
  MarkPropertyChanged('已删除视频消息条目（剩余 ' + IntToStr(MemoVideos.Lines.Count) + ' 个）；点击“应用”写入模型。');
end;

procedure TItemEditorDialog.CbRichLineChange(Sender: TObject);
begin
  if FRichLoading then Exit;
  if (CbRichLine <> nil) and (CbRichLine.ItemIndex >= 0) then
    LoadRichRow(CbRichLine.ItemIndex);
end;

procedure TItemEditorDialog.CbRichStyleChange(Sender: TObject);
begin
  if FRichLoading then Exit;
  if (CbRichLine <> nil) and (CbRichLine.ItemIndex >= 0) then
  begin
    CommitRichRow(CbRichLine.ItemIndex);
    MarkPropertyChanged('已设置第 ' + IntToStr(CbRichLine.ItemIndex + 1) +
      ' 行富卡片样式；点击“应用”写入模型。');
  end;
end;

procedure TItemEditorDialog.EdRichIconChange(Sender: TObject);
begin
  if FRichLoading then Exit;
  if (CbRichLine <> nil) and (CbRichLine.ItemIndex >= 0) then
  begin
    CommitRichRow(CbRichLine.ItemIndex);
    MarkPropertyChanged('已设置第 ' + IntToStr(CbRichLine.ItemIndex + 1) +
      ' 行富卡片图标；点击“应用”写入模型。');
  end;
end;

procedure TItemEditorDialog.BtnPickRichIconClick(Sender: TObject);
var
  sel: TStringList;
begin
  if FProject = nil then
  begin
    ShowMessage('请先打开或新建工程。');
    Exit;
  end;
  if (CbRichLine = nil) or (CbRichLine.ItemIndex < 0) then
  begin
    ShowMessage('请先在“配置行”中选择要设置图标的正文行。');
    Exit;
  end;
  sel := TStringList.Create;
  try
    if Trim(EdRichIcon.Text) <> '' then sel.Add(Trim(EdRichIcon.Text));
    if TResourcePickerDialog.PickResources(FProject, FProjectDir,
      '选择富卡片图标',
      '从当前工程图片资源中选择一张作为该行卡片的缩略图（左图右文；留空表示纯文字）',
      rpkImage, False, sel) then
      if sel.Count > 0 then
      begin
        EdRichIcon.Text := sel[0];
        CommitRichRow(CbRichLine.ItemIndex);
        MarkPropertyChanged('已选择富卡片图标：' + sel[0]);
      end;
  finally
    sel.Free;
  end;
end;

procedure TItemEditorDialog.BtnPickBgmClick(Sender: TObject);
var
  sel: TStringList;
begin
  if FProject = nil then
  begin
    ShowMessage('请先打开或新建工程。');
    Exit;
  end;
  sel := TStringList.Create;
  try
    if Trim(EdNodeBgm.Text) <> '' then
      sel.Add(Trim(EdNodeBgm.Text));
    if TResourcePickerDialog.PickResources(FProject, FProjectDir,
      '选择背景音乐 BGM',
      '从当前工程音频资源中选择进入本节点时循环播放的背景音乐',
      rpkAudio, False, sel) then
      if sel.Count > 0 then
      begin
        EdNodeBgm.Text := sel[0];
        MarkPropertyChanged('已选择背景音乐：' + sel[0]);
      end;
  finally
    sel.Free;
  end;
end;

procedure TItemEditorDialog.BtnPickSoundClick(Sender: TObject);
var
  sel: TStringList;
begin
  if FProject = nil then
  begin
    ShowMessage('请先打开或新建工程。');
    Exit;
  end;
  sel := TStringList.Create;
  try
    if Trim(EdNodeSound.Text) <> '' then
      sel.Add(Trim(EdNodeSound.Text));
    if TResourcePickerDialog.PickResources(FProject, FProjectDir,
      '选择触发音效 Sound',
      '选择进入本节点时播放一次的触发音效：可选音效别名（如 sword），也可选音频资源',
      rpkSound, False, sel) then
      if sel.Count > 0 then
      begin
        EdNodeSound.Text := sel[0];
        MarkPropertyChanged('已选择触发音效：' + sel[0]);
      end;
  finally
    sel.Free;
  end;
end;

procedure TItemEditorDialog.BtnScriptTemplateClick(Sender: TObject);
var
  tpl: string;
begin
  if FScriptUnitMode then
  begin
    if Trim(EditorScript.Text) <> '' then
      if MessageDlg('当前脚本库单元已有源码，确定用脚本库模板覆盖？',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    tpl := BuildScriptUnitTemplate(EdText.Text);
  end
  else
  begin
    if FScript = nil then
    begin
      ShowMessage('当前对象没有脚本字段。');
      Exit;
    end;
    if Trim(EditorScript.Text) <> '' then
      if MessageDlg('当前已有脚本，确定用模板覆盖现有内容？',
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;
    case FKind of
      ikNode: tpl := BuildNodeScriptTemplate(FNode, FProject);
      ikTask: tpl := BuildTaskScriptTemplate(FTask, FProject);
      ikNumber: tpl := BuildNumberScriptTemplate(FNumber, FProject);
    else
      tpl := '';
    end;
  end;
  if Trim(tpl) = '' then Exit;
  EditorScript.Text := tpl;
  EditorScript.TopLine := 1;
  MarkPropertyChanged('已生成脚本模板；请按注释补全逻辑后点击“应用”写入模型。');
  SetSyntaxStatus('语法状态：模板已生成，尚未检查', 0);
  ScheduleLint;
  FocusScript;
end;

procedure TItemEditorDialog.BtnRefLibraryClick(Sender: TObject);
var
  p: TPoint;
begin
  if FProjectUnits.Count = 0 then
  begin
    ShowMessage('当前工程还没有脚本库单元。' + #13#10 +
      '请先在主界面左侧切到“脚本库”页，新建一个公共脚本单元（例如 Common），再回到这里引用。');
    Exit;
  end;
  if FProjectUnits.Count = 1 then
  begin
    InsertLibraryUnit(FProjectUnits[0]);
    Exit;
  end;
  p := BtnRefLibrary.ClientToScreen(Point(0, BtnRefLibrary.Height));
  if FRefLibraryMenu <> nil then
    FRefLibraryMenu.Popup(p.X, p.Y);
end;

procedure TItemEditorDialog.RefLibraryUnitClick(Sender: TObject);
var
  idx: Integer;
begin
  if not (Sender is TMenuItem) then Exit;
  idx := TMenuItem(Sender).Tag;
  if (idx >= 0) and (idx < FProjectUnits.Count) then
    InsertLibraryUnit(FProjectUnits[idx]);
end;

procedure TItemEditorDialog.TimerHoverTimer(Sender: TObject);
begin
  FHoverTimer.Enabled := False;
  if FLoading or EditorScript.ReadOnly then Exit;
  if not EditorScript.Focused then Exit;
  ShowHoverAtPoint(FHoverX, FHoverY);
end;

procedure TItemEditorDialog.EditorScriptKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key in [VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN, VK_HOME, VK_END, VK_PRIOR,
    VK_NEXT, VK_ESCAPE, VK_RETURN, VK_BACK, VK_DELETE] then
    HideHover;
end;

procedure TItemEditorDialog.EditorScriptMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  pt: TPoint;
begin
  HideHover;
  if (Button = mbLeft) and (ssCtrl in Shift) then
  begin
    pt := EditorScript.PixelsToRowColumn(Point(X, Y));
    if (pt.Y >= 1) and (pt.Y <= EditorScript.Lines.Count) then
      JumpToDeclarationAt(pt.Y, pt.X, True);
  end;
end;

procedure TItemEditorDialog.EditorScriptMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
begin
  if FLoading or (ssCtrl in Shift) then
  begin
    HideHover;
    Exit;
  end;
  FHoverX := X;
  FHoverY := Y;
  if FHoverTimer <> nil then
  begin
    FHoverTimer.Enabled := False;
    FHoverTimer.Enabled := True;
  end;
end;

procedure TItemEditorDialog.EditorScriptMouseLeave(Sender: TObject);
begin
  HideHover;
end;

initialization
  RegisterClass(TSynEdit);
  RegisterClass(TSynFreePascalSyn);
end.