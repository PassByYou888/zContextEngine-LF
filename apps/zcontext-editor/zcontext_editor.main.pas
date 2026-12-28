unit zcontext_editor.main;

{ zContextEngine v2 desktop editor (Lazarus/FPC LCL).

  The visible layout lives in zcontext_editor.main.lfm and follows the legacy
  TextGame Context Editor form: Context / Task TreeViews with colour-coded
  nodes and jump hints, click-to-preview, double-click modal property/script
  editing, Number / Code House / Resource File lists, Module information,
  a bottom log pane and File/Compile menus. All model access goes through
  Z.ContextEngine.V2 and Z.ContextEditor.Core. }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, Forms, Controls, Graphics, Dialogs, StdCtrls,
  Math, Buttons, ComCtrls, ExtCtrls, Menus, LCLType, LCLIntf, MMSystem, ShellAPI,
  fpjson, LResources, LazUTF8, SynEdit, SynEditTypes, SynHighlighterPas,
  Z.ContextEngine.V2, Z.ContextEditor.Core, zcontext_editor.itemdialog,
  zcontext_editor.visuals, zcontext_editor.scriptcheck, zcontext_editor.controls,
  zcontext_editor.intellisense, zcontext_editor.quickjump, zcontext_editor.templates,
  zcontext_editor.gametemplates, zcontext_editor.templatelib,
  zcontext_editor.mediapreview;

type
  TContextSel = class
  public
    Node: TV2Node;
  end;

  TTaskSel = class
  public
    Task: TV2Task;
  end;

  TExternalEditorEntry = record
    Exts: string;      { normalized lowercase, separated by ';' }
    Name: string;
    Command: string;
    Args: string;
  end;

  TMainForm = class(TForm)
    MainMenu: TMainMenu;
    ImagesTree: TImageList;
    ImagesTool: TImageList;
    PanelMenu: TPanel;
    BtnMenuFile: TBitBtn;
    BtnMenuScript: TBitBtn;
    BtnMenuBuild: TBitBtn;
    BtnMenuView: TBitBtn;
    BtnMenuHelp: TBitBtn;
    LblMenuHint: TLabel;
    PanelHeader: TPanel;
    PanelHeaderLine: TPanel;
    PaintBrand: TPaintBox;
    LblBrand: TLabel;
    LblSubtitle: TLabel;
    PaintProjectMark: TPaintBox;
    LblProjectInfo: TLabel;
    ChipNodes: TPanel;
    ChipTasks: TPanel;
    ChipNumbers: TPanel;
    ChipScripts: TPanel;
    ChipResources: TPanel;
    ChkDarkTheme: TCheckBox;
    PanelQuickBar: TPanel;
    BtnQuickNew: TBitBtn;
    BtnQuickOpen: TBitBtn;
    BtnQuickSave: TBitBtn;
    BtnQuickValidate: TBitBtn;
    BtnQuickRun: TBitBtn;
    BtnQuickPack: TBitBtn;
    LblQuickHint: TLabel;
    MenuView: TMenuItem;
    MenuItemViewQuickJump: TMenuItem;
    MenuItemViewQuickJumpSep: TMenuItem;
    MenuItemViewOutput: TMenuItem;
    MenuItemViewSep2: TMenuItem;
    MenuItemViewLight: TMenuItem;
    MenuItemViewDark: TMenuItem;
    MenuItemViewSep1: TMenuItem;
    MenuItemViewReset: TMenuItem;
    MenuHelp: TMenuItem;
    MenuItemHelpShortcuts: TMenuItem;
    MenuItemHelpAbout: TMenuItem;
    MenuEdit: TMenuItem;
    MenuItemEditCheckAll: TMenuItem;
    MenuFile: TMenuItem;
    MenuItemFileNew: TMenuItem;
    MenuItemFileOpen: TMenuItem;
    MenuItemFileSave: TMenuItem;
    MenuItemFileSaveAs: TMenuItem;
    MenuItemFileSep1: TMenuItem;
    MenuItemFileExit: TMenuItem;
    MenuCompile: TMenuItem;
    MenuItemCompileScript: TMenuItem;
    MenuItemCompileCheckAll: TMenuItem;
    MenuItemCompileCleanCache: TMenuItem;
    MenuItemCompileValidate: TMenuItem;
    MenuItemCompileSimulate: TMenuItem;
    MenuItemCompilePack: TMenuItem;
    MenuItemCompileGenerateScript: TMenuItem;
    MenuItemCompileMacroInfo: TMenuItem;
    MenuItemCompileSep1: TMenuItem;
    MenuItemCompileExportTrans: TMenuItem;
    MenuItemCompileImportTrans: TMenuItem;
    LogPanel: TPanel;
    PanelLogHeader: TPanel;
    LblLogTitle: TLabel;
    LblLogSummary: TLabel;
    BtnClearLog: TBitBtn;
    BtnToggleLog: TBitBtn;
    MemoLog: TMemo;
    StatusBar: TStatusBar;
    PanelTabs: TPanel;
    PanelTabLine: TPanel;
    PanelActivity: TPanel;
    PaintActivityLine: TPaintBox;
    BtnTabContext: TSpeedButton;
    BtnTabTask: TSpeedButton;
    BtnTabNumber: TSpeedButton;
    BtnTabCode: TSpeedButton;
    BtnTabResource: TSpeedButton;
    BtnTabModule: TSpeedButton;
    HeaderNumbers: TPanel;
    HeaderCode: TPanel;
    HeaderResources: TPanel;
    MenuPopupPanel: TPanel;
    PageMain: TPageControl;
    TabContext: TTabSheet;
    BarContext: TPanel;
    BtnNewNode: TBitBtn;
    BtnPropNode: TBitBtn;
    BtnNodeUp: TBitBtn;
    BtnNodeDown: TBitBtn;
    BtnDeleteNode: TBitBtn;
    BtnExpandAll: TBitBtn;
    BtnCollapseAll: TBitBtn;
    BtnNodeScript: TBitBtn;
    BtnCheckContext: TBitBtn;
    PanelContextLeft: TPanel;
    PanelContextTreeHeader: TPanel;
    LblContextTreeHeader: TLabel;
    LegendContext: TPaintBox;
    TreeContext: TTreeView;
    ScrollOverlayContext: TPanel;
    SplitterContext: TSplitter;
    PanelContextPreview: TPanel;
    PnlContextPreviewHead: TPanel;
    PnlContextBadge: TPanel;
    LblContextBadge: TLabel;
    LblContextPreview: TLabel;
    LblContextMeta: TLabel;
    LblContextStatus: TLabel;
    LblContextSummary: TLabel;
    PanelContextScript: TPanel;
    LblContextScriptHeader: TLabel;
    EditorContextScript: TSynEdit;
    SplitterContextPreview: TSplitter;
    ListContextPreview: TListView;
    TabTask: TTabSheet;
    BarTask: TPanel;
    BtnNewTask: TBitBtn;
    BtnPropTask: TBitBtn;
    BtnTaskUp: TBitBtn;
    BtnTaskDown: TBitBtn;
    BtnDeleteTask: TBitBtn;
    BtnTaskScript: TBitBtn;
    BtnCheckTask: TBitBtn;
    PanelTaskLeft: TPanel;
    PanelTaskTreeHeader: TPanel;
    LblTaskTreeHeader: TLabel;
    LegendTask: TPaintBox;
    TreeTask: TTreeView;
    ScrollOverlayTask: TPanel;
    SplitterTask: TSplitter;
    PanelTaskPreview: TPanel;
    PnlTaskPreviewHead: TPanel;
    PnlTaskBadge: TPanel;
    LblTaskBadge: TLabel;
    LblTaskPreview: TLabel;
    LblTaskMeta: TLabel;
    LblTaskStatus: TLabel;
    LblTaskSummary: TLabel;
    MemoTaskPreview: TMemo;
    TabNumber: TTabSheet;
    BarNumber: TPanel;
    LblNumberFilter: TLabel;
    EdNumberFilter: TEdit;
    BtnNewNumber: TBitBtn;
    BtnPropNumber: TBitBtn;
    BtnDeleteNumber: TBitBtn;
    BtnNumberUp: TBitBtn;
    BtnNumberDown: TBitBtn;
    BtnCheckNumber: TBitBtn;
    PanelNumberLeft: TPanel;
    PanelNumberListHeader: TPanel;
    LblNumberListHeader: TLabel;
    LegendNumber: TPaintBox;
    ListNumbers: TListView;
    SplitterNumber: TSplitter;
    PanelNumberPreview: TPanel;
    PnlNumberPreviewHead: TPanel;
    PnlNumberBadge: TPanel;
    LblNumberBadge: TLabel;
    LblNumberPreview: TLabel;
    LblNumberMeta: TLabel;
    LblNumberStatus: TLabel;
    LblNumberSummary: TLabel;
    MemoNumberPreview: TMemo;
    TabCodeHouse: TTabSheet;
    BarCode: TPanel;
    BtnNewCode: TBitBtn;
    BtnPropCode: TBitBtn;
    BtnDeleteCode: TBitBtn;
    BtnCodeScript: TBitBtn;
    BtnCheckCode: TBitBtn;
    PanelCodeLeft: TPanel;
    PanelCodeListHeader: TPanel;
    LblCodeListHeader: TLabel;
    LegendCode: TPaintBox;
    ListCode: TListView;
    SplitterCode: TSplitter;
    PanelCodePreview: TPanel;
    PnlCodePreviewHead: TPanel;
    PnlCodeBadge: TPanel;
    LblCodeBadge: TLabel;
    LblCodePreview: TLabel;
    LblCodeMeta: TLabel;
    LblCodeStatus: TLabel;
    LblCodeSummary: TLabel;
    MemoCodePreview: TMemo;
    TabResource: TTabSheet;
    BarResource: TPanel;
    BtnAddResource: TBitBtn;
    BtnDeleteResource: TBitBtn;
    BtnRefreshResource: TBitBtn;
    BtnCheckResource: TBitBtn;
    PanelResourceLeft: TPanel;
    PanelResourceListHeader: TPanel;
    LblResourceListHeader: TLabel;
    LegendResource: TPaintBox;
    ListResources: TListView;
    SplitterResource: TSplitter;
    PanelResourcePreview: TPanel;
    PnlResourcePreviewHead: TPanel;
    PnlResourceBadge: TPanel;
    LblResourceBadge: TLabel;
    LblResourcePreview: TLabel;
    LblResourceMeta: TLabel;
    LblResourceStatus: TLabel;
    LblResourceSummary: TLabel;
    MemoResourcePreview: TMemo;
    PanelResourceMedia: TPanel;
    PanelResourcePlayBar: TPanel;
    PaintResourceMedia: TPaintBox;
    LblResourceMediaHint: TLabel;
    BtnResourcePlay: TButton;
    BtnResourceStop: TButton;
    BtnResourceZoomOut: TButton;
    BtnResourceZoomIn: TButton;
    BtnResourceExternal: TButton;
    TrackBarResourceSeek: TTrackBar;
    LblResourceTime: TLabel;
    TimerResourceMedia: TTimer;
    TabModule: TTabSheet;
    PanelModule: TPanel;
    PanelModuleLeft: TPanel;
    LblModGeneralTitle: TLabel;
    LblModTitle: TLabel;
    EdTitle: TEdit;
    LblModPrefix: TLabel;
    EdPrefix: TEdit;
    LblModAuthor: TLabel;
    EdAuthor: TEdit;
    LblModWeb: TLabel;
    EdWeb: TEdit;
    LblModWelcome: TLabel;
    MemoWelcome: TMemo;
    ChkLicenseActivated: TCheckBox;
    LblModLicenseTitle: TLabel;
    EdLicenseTitle: TEdit;
    LblModLicenseText: TLabel;
    MemoLicenseText: TMemo;
    PanelModuleRight: TPanel;
    LblModContentTitle: TLabel;
    BtnApplyModule: TBitBtn;
    BtnOpenExtras: TBitBtn;
    BtnOpenTemplates: TBitBtn;
    MenuTemplate: TMenuItem;
    MenuItemTemplateLib: TMenuItem;
    MenuItemTemplateBattle: TMenuItem;
    MenuItemTemplateMini: TMenuItem;
    MenuItemTemplateInteract: TMenuItem;
    SelectProjectDialog: TSelectDirectoryDialog;
    SavePackDialog: TSaveDialog;
    OpenResDialog: TOpenDialog;
    ContextNodePopup: TPopupMenu;
    PMContextNew: TMenuItem;
    PMContextProp: TMenuItem;
    PMContextUp: TMenuItem;
    PMContextDown: TMenuItem;
    PMContextDelete: TMenuItem;
    PMContextExpand: TMenuItem;
    PMContextCollapse: TMenuItem;
    TaskPopup: TPopupMenu;
    PMTaskNew: TMenuItem;
    PMTaskProp: TMenuItem;
    PMTaskUp: TMenuItem;
    PMTaskDown: TMenuItem;
    PMTaskDelete: TMenuItem;
    NewNodePopup: TPopupMenu;
    PMNewInteractive: TMenuItem;
    PMNewInteractiveSub: TMenuItem;
    PMNewPopupBack: TMenuItem;
    PMNewIntroduce: TMenuItem;
    PMNewContainer: TMenuItem;
    TimerSmoke: TTimer;

    procedure FormCreate(Sender: TObject);
    procedure BtnMenuFileClick(Sender: TObject);
    procedure BtnMenuScriptClick(Sender: TObject);
    procedure BtnMenuBuildClick(Sender: TObject);
    procedure BtnMenuViewClick(Sender: TObject);
    procedure BtnMenuHelpClick(Sender: TObject);
    procedure PageMainChanged(Sender: TObject);
    procedure BtnTabContextClick(Sender: TObject);
    procedure BtnTabTaskClick(Sender: TObject);
    procedure BtnTabNumberClick(Sender: TObject);
    procedure BtnTabCodeClick(Sender: TObject);
    procedure BtnTabResourceClick(Sender: TObject);
    procedure BtnTabModuleClick(Sender: TObject);
    procedure BtnOpenExtrasClick(Sender: TObject);
    procedure BtnOpenTemplatesClick(Sender: TObject);
    procedure MenuItemTemplateLibClick(Sender: TObject);
    procedure MenuItemTemplateBattleClick(Sender: TObject);
    procedure MenuItemTemplateMiniClick(Sender: TObject);
    procedure MenuItemTemplateInteractClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure BrandMarkPaint(Sender: TObject);
    procedure ProjectMarkPaint(Sender: TObject);
    procedure LegendContextPaint(Sender: TObject);
    procedure LegendTaskPaint(Sender: TObject);
    procedure LegendNumberPaint(Sender: TObject);
    procedure LegendCodePaint(Sender: TObject);
    procedure LegendResourcePaint(Sender: TObject);
    procedure ChkDarkThemeChange(Sender: TObject);
    procedure BtnClearLogClick(Sender: TObject);
    procedure BtnToggleLogClick(Sender: TObject);
    procedure ActivityLinePaint(Sender: TObject);
    procedure MenuItemViewQuickJumpClick(Sender: TObject);
    procedure MenuItemViewOutputClick(Sender: TObject);
    procedure MenuItemViewLightClick(Sender: TObject);
    procedure MenuItemViewDarkClick(Sender: TObject);
    procedure MenuItemViewResetClick(Sender: TObject);
    procedure MenuItemHelpShortcutsClick(Sender: TObject);
    procedure MenuItemHelpAboutClick(Sender: TObject);
    procedure MenuItemCompileCheckAllClick(Sender: TObject);
    procedure MenuItemFileNewClick(Sender: TObject);
    procedure MenuItemFileOpenClick(Sender: TObject);
    procedure MenuItemFileSaveClick(Sender: TObject);
    procedure MenuItemFileSaveAsClick(Sender: TObject);
    procedure MenuItemFileExitClick(Sender: TObject);
    procedure MenuItemCompileScriptClick(Sender: TObject);
    procedure MenuItemCompileCleanCacheClick(Sender: TObject);
    procedure MenuItemCompileValidateClick(Sender: TObject);
    procedure MenuItemCompileSimulateClick(Sender: TObject);
    procedure MenuItemCompilePackClick(Sender: TObject);
    procedure MenuItemCompileGenerateScriptClick(Sender: TObject);
    procedure MenuItemCompileMacroInfoClick(Sender: TObject);
    procedure MenuItemCompileExportTransClick(Sender: TObject);
    procedure MenuItemCompileImportTransClick(Sender: TObject);
    procedure BtnNewNodeClick(Sender: TObject);
    procedure BtnPropNodeClick(Sender: TObject);
    procedure BtnNodeUpClick(Sender: TObject);
    procedure BtnNodeDownClick(Sender: TObject);
    procedure BtnDeleteNodeClick(Sender: TObject);
    procedure BtnExpandAllClick(Sender: TObject);
    procedure BtnCollapseAllClick(Sender: TObject);
    procedure BtnNodeScriptClick(Sender: TObject);
    procedure ContextTreeSelectionChanged(Sender: TObject);
    procedure ContextTreeDblClick(Sender: TObject);
    procedure ContextPopupPopup(Sender: TObject);
    procedure PMContextNewClick(Sender: TObject);
    procedure PMContextPropClick(Sender: TObject);
    procedure PMContextUpClick(Sender: TObject);
    procedure PMContextDownClick(Sender: TObject);
    procedure PMContextDeleteClick(Sender: TObject);
    procedure PMContextExpandClick(Sender: TObject);
    procedure PMContextCollapseClick(Sender: TObject);
    procedure BtnNewTaskClick(Sender: TObject);
    procedure BtnPropTaskClick(Sender: TObject);
    procedure BtnTaskUpClick(Sender: TObject);
    procedure BtnTaskDownClick(Sender: TObject);
    procedure BtnDeleteTaskClick(Sender: TObject);
    procedure BtnTaskScriptClick(Sender: TObject);
    procedure TaskTreeSelectionChanged(Sender: TObject);
    procedure TaskTreeDblClick(Sender: TObject);
    procedure TaskPopupPopup(Sender: TObject);
    procedure PMTaskNewClick(Sender: TObject);
    procedure PMTaskPropClick(Sender: TObject);
    procedure PMTaskUpClick(Sender: TObject);
    procedure PMTaskDownClick(Sender: TObject);
    procedure PMTaskDeleteClick(Sender: TObject);
    procedure NumberFilterChanged(Sender: TObject);
    procedure BtnNewNumberClick(Sender: TObject);
    procedure BtnPropNumberClick(Sender: TObject);
    procedure BtnDeleteNumberClick(Sender: TObject);
    procedure BtnNumberUpClick(Sender: TObject);
    procedure BtnNumberDownClick(Sender: TObject);
    procedure NumberSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure NumberListDblClick(Sender: TObject);
    procedure BtnNewCodeClick(Sender: TObject);
    procedure BtnPropCodeClick(Sender: TObject);
    procedure BtnDeleteCodeClick(Sender: TObject);
    procedure BtnCodeScriptClick(Sender: TObject);
    procedure CodeListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure CodeListDblClick(Sender: TObject);
    procedure BtnAddResourceClick(Sender: TObject);
    procedure BtnDeleteResourceClick(Sender: TObject);
    procedure BtnRefreshResourceClick(Sender: TObject);
    procedure BtnResourcePlayClick(Sender: TObject);
    procedure BtnResourceStopClick(Sender: TObject);
    procedure BtnResourceZoomInClick(Sender: TObject);
    procedure BtnResourceZoomOutClick(Sender: TObject);
    procedure BtnResourceExternalClick(Sender: TObject);
    procedure ResourceMediaPaint(Sender: TObject);
    procedure ResourceMediaMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure ResourceMediaMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: Integer);
    procedure ResourceMediaMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure ResourceMediaMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure ResourceSeekChange(Sender: TObject);
    procedure TimerResourceMediaTimer(Sender: TObject);
    procedure ResourceListDblClick(Sender: TObject);
    procedure BtnCheckPageDataClick(Sender: TObject);
    procedure ResourceListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure ModuleChanged(Sender: TObject);
    procedure BtnApplyModuleClick(Sender: TObject);
    procedure NewNodePopupPopup(Sender: TObject);
    procedure NewNodeClassClick(Sender: TObject);
    procedure ContextNodePopupPopup(Sender: TObject);
    procedure AttachContextNewSubmenu;
    procedure TimerSmokeTimer(Sender: TObject);
    procedure ContextTreeCustomDraw(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure TaskTreeCustomDraw(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: Boolean);
  private
    FProject: TV2Project;
    FProjectDir: UTF8String;
    FLastTemplateNode: TV2Node;
    FHasProject: Boolean;
    FDirty: Boolean;
    FSmokeMode: Boolean;
    FLoadingTree: Boolean;
    FLoadingLists: Boolean;
    FLoadingModule: Boolean;
    FContextNode: TV2Node;
    FTaskNode: TV2Task;
    FNumber: TV2Number;
    FCodeIdx: Integer;
    FResName: UTF8String;
    FResPreviewPath: string;
    FResMedia: TContextMediaPreview;
    FResZoom: Double;
    FResPanX: Integer;
    FResPanY: Integer;
    FResDragging: Boolean;
    FResDragStartX: Integer;
    FResDragStartY: Integer;
    FResPanStartX: Integer;
    FResPanStartY: Integer;
    FResSeekUpdating: Boolean;
    FResExternalIndex: Integer;
    FResHintText: string;
    FResHintColor: TColor;
    FExternalEditors: array of TExternalEditorEntry;
    FContextSels: TList;
    FTaskSels: TList;
    FNumberView: TList;
    FLastStatus: string;
    FEditorDark: Boolean;
    FApplyingTheme: Boolean;
    FEditorAccent: TColor;
    FEditorAccentName: string;
    FIconOk: Boolean;
    FIconToolOk: Boolean;
    FLogExpanded: Boolean;
    FPreviewHighlighter: TSynFreePascalSyn;
    FItemEditors: TList;
    FProjectInfoFull: string;
    FProjectInfoCompact: string;

    procedure LayoutResponsive;
    procedure LoadExternalEditors;
    function FindExternalEditorIndex(const AName: string): Integer;
    function LaunchExternalEditor(AIndex: Integer): Boolean;
    procedure StopResourceMedia;
    procedure LayoutResourcePlayBar;
    procedure UpdateResourcePlayBar;
    procedure FitResourceImage;
    procedure SetupWorkspaceChrome;
    procedure StyleActionButton(AButton: TBitBtn; const ACaption: string; AWidth: Integer);
    procedure PlaceActionButton(AButton: TBitBtn; var AX: Integer; AWidth: Integer);
    procedure RefreshTabButtons;
    procedure UpdateStatusPanels;
    procedure ShowMenuItemAtButton(AItem: TMenuItem; AButton: TBitBtn);
    procedure ThemeCustomControls(AParent: TWinControl);
    procedure FitListColumns(AList: TListView; AMin1, AMin2, AMin3, AMin4, AGrowCol: Integer);
    procedure DrawZTreeItem(Sender: TCustomTreeView; Node: TTreeNode; var DefaultDraw: Boolean; AIsTask: Boolean);
    procedure SetStatus(const s: string);
    procedure RefreshSelectionStatus;
    procedure SetEditorDark(AValue: Boolean);
    procedure ApplyEditorTheme;
    procedure UpdateProjectVisuals;
    procedure LogLine(const s: string);
    procedure UpdateFormCaption;
    procedure ClearContextSels;
    procedure ClearTaskSels;
    procedure ClearProjectState;
    procedure LoadModuleInfo;
    procedure ApplyModuleInfo;
    procedure UpdateContextPreview;
    procedure UpdateTaskPreview;
    procedure UpdateNumberPreview;
    procedure UpdateCodePreview;
    procedure UpdateResourcePreview;
    procedure RebuildContextTree;
    procedure AddContextTree(ParentItem: TTreeNode; N: TV2Node; Depth: Integer);
    procedure RebuildTaskTree;
    procedure AddTaskTree(ParentItem: TTreeNode; T: TV2Task; Depth: Integer);
    procedure RebuildNumberList;
    procedure RebuildCodeList;
    procedure RebuildResourceList;
    procedure RebuildAll;
    function FindContextItem(N: TV2Node): TTreeNode;
    function FindTaskItem(T: TV2Task): TTreeNode;
    function ContextCaption(N: TV2Node): string;
    function TaskCaption(T: TV2Task): string;
    function OpenNodeDialog(AFocusScript: Boolean): Boolean;
    function OpenTaskDialog(AFocusScript: Boolean): Boolean;
    function OpenNumberDialog(AFocusScript: Boolean): Boolean;
    function OpenCodeDialog: Boolean;
    function CloseAllItemEditors: Boolean;
    procedure ItemEditorClosed(Sender: TObject; var Action: TCloseAction);
    procedure ItemDialogChanged(Sender: TObject);
    procedure SelectContextNode(N: TV2Node);
    procedure SelectTaskNode(T: TV2Task);
    procedure SelectNumberPtr(Num: TV2Number);
    procedure SelectCodeIndex(Idx: Integer);
    procedure AddQuickContextItems(AList: TList; N: TV2Node);
    procedure AddQuickTaskItems(AList: TList; T: TV2Task);
    procedure ShowQuickJump;
    procedure JumpToQuickItem(AItem: TQuickJumpItem);
    function ConfirmDiscard: Boolean;
    function ConfirmAction(const Msg: string): Boolean;
    function SaveProject: Boolean;
    function SaveProjectAs: Boolean;
    function LoadProjectDir(const Dir: string; Quiet: Boolean): Boolean;
    function RunValidationToLog: Boolean;
    procedure LaunchRunner;
    function AllowedNodeClasses(Parent: TV2Node; L: TStringList): Boolean;
    function FindNodePlacement(Target: TV2Node; out Parent: TV2Node; out Index: Integer): Boolean;
    function FindTaskPlacement(Target: TV2Task; out Parent: TV2Task; out Index: Integer): Boolean;
    procedure MoveContextNode(Delta: Integer);
    procedure MoveTaskNode(Delta: Integer);
    procedure ExpandContextSubtree(AExpand: Boolean);
    procedure GenerateScriptTemplateForCurrent;
    procedure RunSmoke;
    procedure OpenTemplateLibrary(AKind: Integer);
    procedure QueueOpenTemplate(Data: PtrInt);
    procedure HandleTemplateInsert(Sender: TObject; AKind, AIndex: Integer;
      const AEntryScenePath, AReturnPath: string; AAddEntry: Boolean;
      out AMessage: string);
  public
    SmokeDir: string;
    SmokeResultFile: string;
    SmokeSaveTest: Boolean;
    AutoOpenTemplateKind: Integer;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

uses
  Process, zcontext_editor.extdialog;

function LclCat(const a, b: string): string;
begin
  SetLength(Result, Length(a) + Length(b));
  if Length(a) > 0 then
    Move(a[1], Result[1], Length(a));
  if Length(b) > 0 then
    Move(b[1], Result[Length(a) + 1], Length(b));
end;

function PathOfNodeIn(P: TV2Project; Target: TV2Node): UTF8String;
var
  found: UTF8String;

  procedure Walk(N: TV2Node; const ParentPath: UTF8String);
  var
    path: UTF8String;
    i: Integer;
  begin
    if found <> '' then
      Exit;
    path := NodePathOf(ParentPath, N.ID);
    if N = Target then
    begin
      found := path;
      Exit;
    end;
    for i := 0 to N.Children.Count - 1 do
      Walk(TV2Node(N.Children[i]), path);
  end;

begin
  found := '';
  if (P <> nil) and (P.Root <> nil) and (Target <> nil) then
    Walk(P.Root, '');
  Result := found;
end;

function PathOfTaskIn(P: TV2Project; Target: TV2Task): UTF8String;
var
  found: UTF8String;

  procedure Walk(T: TV2Task; const ParentPath: UTF8String);
  var
    path: UTF8String;
    i: Integer;
  begin
    if found <> '' then
      Exit;
    path := NodePathOf(ParentPath, T.ID);
    if T = Target then
    begin
      found := path;
      Exit;
    end;
    for i := 0 to T.Children.Count - 1 do
      Walk(TV2Task(T.Children[i]), path);
  end;

begin
  found := '';
  if (P <> nil) and (P.TaskRoot <> nil) and (Target <> nil) then
    Walk(P.TaskRoot, '');
  Result := found;
end;

function FindFirstInteractive(P: TV2Project): TV2Node;
var
  found: TV2Node;

  procedure Walk(N: TV2Node);
  var
    i: Integer;
  begin
    if (found <> nil) or (N = nil) then
      Exit;
    if SameText(string(N.Cls), 'Interactive') then
    begin
      found := N;
      Exit;
    end;
    for i := 0 to N.Children.Count - 1 do
      Walk(TV2Node(N.Children[i]));
  end;

begin
  found := nil;
  if (P <> nil) and (P.Root <> nil) then
    Walk(P.Root);
  Result := found;
end;

function CountNodesIn(N: TV2Node): Integer;
var
  i: Integer;
begin
  Result := 0;
  if N = nil then
    Exit;
  Inc(Result);
  for i := 0 to N.Children.Count - 1 do
    Inc(Result, CountNodesIn(TV2Node(N.Children[i])));
end;

function CountTasksIn(T: TV2Task): Integer;
var
  i: Integer;
begin
  Result := 0;
  if T = nil then
    Exit;
  Inc(Result);
  for i := 0 to T.Children.Count - 1 do
    Inc(Result, CountTasksIn(TV2Task(T.Children[i])));
end;

function FirstLineOf(const s: string): string;
var
  p: Integer;
begin
  Result := s;
  p := Pos(#13, Result);
  if p > 0 then Result := Copy(Result, 1, p - 1);
  p := Pos(#10, Result);
  if p > 0 then Result := Copy(Result, 1, p - 1);
  if Length(Result) > 80 then
    Result := Copy(Result, 1, 80) + '…';
end;

function IsTextResourceName(const Name: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(Name));
  Result := (e = '.txt') or (e = '.md') or (e = '.json') or (e = '.pas') or
    (e = '.ini') or (e = '.cfg') or (e = '.xml') or (e = '.csv') or
    (e = '.yaml') or (e = '.yml') or (e = '.log') or (e = '.js') or
    (e = '.html') or (e = '.htm') or (e = '.css');
end;

function IsImageResourceName(const Name: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(Name));
  Result := (e = '.png') or (e = '.jpg') or (e = '.jpeg') or (e = '.bmp') or
    (e = '.gif') or (e = '.webp') or (e = '.ico') or (e = '.tif') or (e = '.tiff');
end;

function IsAudioResourceName(const Name: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(Name));
  Result := (e = '.wav') or (e = '.mp3') or (e = '.ogg') or (e = '.flac') or
    (e = '.m4a') or (e = '.wma') or (e = '.aac');
end;

function IsVideoResourceName(const Name: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(Name));
  Result := (e = '.mp4') or (e = '.webm') or (e = '.avi') or (e = '.mov') or
    (e = '.mkv') or (e = '.wmv') or (e = '.m4v');
end;

{ ============================== TMainForm ================================= }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  TimerSmoke.Enabled := False;
  FContextSels := TList.Create;
  FTaskSels := TList.Create;
  FNumberView := TList.Create;
  FItemEditors := TList.Create;
  FResMedia := TContextMediaPreview.Create;
  FResExternalIndex := -1;
  FResZoom := 1.0;
  FResPanX := 0;
  FResPanY := 0;
  FResDragging := False;
  FResSeekUpdating := False;
  if Assigned(TimerResourceMedia) then TimerResourceMedia.Enabled := False;
  FProject := nil;
  FProjectDir := '';
  FHasProject := False;
  FDirty := False;
  FSmokeMode := False;
  FLoadingTree := False;
  FLoadingLists := False;
  FLoadingModule := False;
  FContextNode := nil;
  FTaskNode := nil;
  FNumber := nil;
  FCodeIdx := -1;
  FResName := '';
  FLastStatus := '就绪';
  FEditorDark := False;
  FApplyingTheme := False;
  FEditorAccent := ProjectAccentColor('', '', FEditorAccentName);
  FIconOk := LoadEditorIcons(ImagesTree);
  FIconToolOk := LoadToolIcons(ImagesTool);

  SetupWorkspaceChrome;

  { 上下文页：左侧原生 TreeView；右侧为字段检查器与 SynEdit 脚本预览。 }
  TreeContext.BorderStyle := bsNone;
  TreeTask.BorderStyle := bsNone;
  TreeContext.ShowLines := True;
  TreeTask.ShowLines := True;
  TreeContext.ShowButtons := True;
  TreeTask.ShowButtons := True;
  TreeContext.ScrollBars := ssAutoBoth;
  TreeTask.ScrollBars := ssAutoBoth;
  TreeContext.Top := PanelContextTreeHeader.Top + PanelContextTreeHeader.Height;
  TreeContext.Height := PanelContextLeft.ClientHeight - TreeContext.Top;
  TreeTask.Top := PanelTaskTreeHeader.Top + PanelTaskTreeHeader.Height;
  TreeTask.Height := PanelTaskLeft.ClientHeight - TreeTask.Top;

  ListNumbers.BorderStyle := bsNone;
  ListNumbers.ShowColumnHeaders := True;
  ListNumbers.Top := PanelNumberListHeader.Top + PanelNumberListHeader.Height;
  ListNumbers.Height := PanelNumberLeft.ClientHeight - ListNumbers.Top;
  ListCode.BorderStyle := bsNone;
  ListCode.ShowColumnHeaders := True;
  ListCode.Top := PanelCodeListHeader.Top + PanelCodeListHeader.Height;
  ListCode.Height := PanelCodeLeft.ClientHeight - ListCode.Top;
  ListResources.BorderStyle := bsNone;
  ListResources.ShowColumnHeaders := True;
  ListResources.Top := PanelResourceListHeader.Top + PanelResourceListHeader.Height;
  ListResources.Height := PanelResourceLeft.ClientHeight - ListResources.Top;

  FPreviewHighlighter := TSynFreePascalSyn.Create(Self);
  ConfigureDelphiPascalHighlighter(FPreviewHighlighter);
  if Assigned(EditorContextScript) then
  begin
    EditorContextScript.Highlighter := FPreviewHighlighter;
    EditorContextScript.Gutter.Visible := True;
    EditorContextScript.Gutter.AutoSize := True;
    EditorContextScript.Options := EditorContextScript.Options + [eoTabsToSpaces];
    EditorContextScript.TabWidth := 2;
  end;

  PageMain.OnChange := PageMainChanged;
  LoadModuleInfo;
  ApplyEditorTheme;
  AttachContextNewSubmenu;
  OnResize := FormResize;
  LayoutResponsive;
  RefreshTabButtons;
  UpdateFormCaption;
  LoadExternalEditors;
  SetStatus('就绪');
end;
procedure TMainForm.StyleActionButton(AButton: TBitBtn; const ACaption: string; AWidth: Integer);
begin
  if not Assigned(AButton) then Exit;
  AButton.Caption := ACaption;
  AButton.Width := AWidth;
  AButton.Height := 32;
  AButton.Top := 6;
  AButton.Layout := blGlyphLeft;
  AButton.Margin := 4;
  AButton.Spacing := 3;
  AButton.Font.Height := -13;
  AButton.ParentFont := False;
end;

procedure TMainForm.PlaceActionButton(AButton: TBitBtn; var AX: Integer; AWidth: Integer);
begin
  if not Assigned(AButton) then Exit;
  AButton.Left := AX;
  Inc(AX, AWidth + 4);
end;

procedure TMainForm.SetupWorkspaceChrome;
var
  X: Integer;
begin
  { IDE 外壳：品牌标题栏 + 右侧构建操作；第二行是当前工程标签条；
    左侧是活动工作区导航；底部是输出面板与分段状态栏。 }
  Menu := MainMenu;
  MenuPopupPanel.Visible := False;
  PanelMenu.Visible := False;
  ChkDarkTheme.Visible := False;
  PanelTabs.Visible := True;
  PanelActivity.Visible := True;
  PanelHeaderLine.Visible := True;
  PanelTabLine.Visible := True;
  PageMain.ShowTabs := False;
  PageMain.Images := ImagesTool;
  TabContext.ImageIndex := 6;
  TabTask.ImageIndex := 14;
  TabNumber.ImageIndex := 15;
  TabCodeHouse.ImageIndex := 13;
  TabResource.ImageIndex := 17;

  PanelHeader.Height := 54;
  PanelHeader.Color := clWhite;
  PaintBrand.Visible := True;
  PaintBrand.Left := 14; PaintBrand.Top := 10;
  PaintBrand.Width := 34; PaintBrand.Height := 34;
  LblBrand.Visible := True;
  LblBrand.Caption := 'Z Context Studio';
  LblBrand.Left := 58; LblBrand.Top := 6;
  LblBrand.Font.Height := -18;
  LblBrand.Font.Style := [fsBold];
  LblSubtitle.Visible := True;
  LblSubtitle.Caption := '对话引擎编辑器  ·  数据 + PascalScript';
  LblSubtitle.Left := 59; LblSubtitle.Top := 30;
  LblSubtitle.Font.Height := -12;
  LblSubtitle.Font.Color := RGBColor(100, 116, 139);

  ChipNodes.Visible := False;
  ChipTasks.Visible := False;
  ChipNumbers.Visible := False;
  ChipScripts.Visible := False;
  ChipResources.Visible := False;
  if Assigned(LblQuickHint) then
  begin
    LblQuickHint.Visible := False;
    LblQuickHint.Parent := PanelTabs;
  end;

  PanelQuickBar.Align := alRight;
  PanelQuickBar.Width := 512;
  PanelQuickBar.Height := 54;
  PanelQuickBar.Color := clWhite;

  { 工程标签条：模拟 IDE 的当前文档标签，显示识别色与工程路径。 }
  PanelTabs.Height := 38;
  PanelTabs.Align := alTop;
  PanelTabs.Color := clWhite;
  PaintProjectMark.Parent := PanelTabs;
  PaintProjectMark.Visible := True;
  PaintProjectMark.Left := 14; PaintProjectMark.Top := 10;
  PaintProjectMark.Width := 18; PaintProjectMark.Height := 18;
  LblProjectInfo.Parent := PanelTabs;
  LblProjectInfo.Visible := True;
  LblProjectInfo.Left := 38; LblProjectInfo.Top := 8;
  LblProjectInfo.Height := 22;
  LblProjectInfo.AutoSize := False;
  LblProjectInfo.Font.Height := -14;
  LblProjectInfo.Font.Style := [];
  LblProjectInfo.Font.Color := RGBColor(30, 41, 59);
  LblProjectInfo.Transparent := True;
  if Assigned(LblQuickHint) then
  begin
    LblQuickHint.Visible := True;
    LblQuickHint.AutoSize := False;
    LblQuickHint.Height := 20;
    LblQuickHint.Top := 9;
    LblQuickHint.Caption := 'Ctrl+P 跳转  ·  F5 校验  ·  F6 脚本  ·  F9 运行  ·  Ctrl+Space 补全';
    LblQuickHint.Font.Height := -12;
    LblQuickHint.Font.Color := RGBColor(100, 116, 139);
    LblQuickHint.Alignment := taRightJustify;
    LblQuickHint.Anchors := [akTop, akRight];
  end;
  if Assigned(LblMenuHint) then
    LblMenuHint.Visible := False;

  { 左侧活动工作区导航。 }
  PanelActivity.Width := 72;
  PanelActivity.Color := RGBColor(248, 250, 253);
  PaintActivityLine.Visible := True;
  PaintActivityLine.Width := 4;
  BtnTabContext.Flat := True; BtnTabTask.Flat := True; BtnTabNumber.Flat := True;
  BtnTabCode.Flat := True; BtnTabResource.Flat := True; BtnTabModule.Flat := True;
  BtnTabContext.GroupIndex := 1; BtnTabTask.GroupIndex := 1; BtnTabNumber.GroupIndex := 1;
  BtnTabCode.GroupIndex := 1; BtnTabResource.GroupIndex := 1; BtnTabModule.GroupIndex := 1;
  BtnTabContext.Images := ImagesTool; BtnTabContext.ImageIndex := 6;
  BtnTabTask.Images := ImagesTool; BtnTabTask.ImageIndex := 14;
  BtnTabNumber.Images := ImagesTool; BtnTabNumber.ImageIndex := 15;
  BtnTabCode.Images := ImagesTool; BtnTabCode.ImageIndex := 13;
  BtnTabResource.Images := ImagesTool; BtnTabResource.ImageIndex := 17;
  BtnTabModule.Images := ImagesTool; BtnTabModule.ImageIndex := 19;

  { 页内工具栏：图标 + 文字动作，和主操作按钮保持相同语义。 }
  X := 10;
  StyleActionButton(BtnNewNode, '新建节点', 104);
  StyleActionButton(BtnPropNode, '属性', 80);
  StyleActionButton(BtnNodeScript, '脚本', 88);
  PlaceActionButton(BtnNewNode, X, 104);
  PlaceActionButton(BtnPropNode, X, 80);
  PlaceActionButton(BtnNodeScript, X, 88);
  Inc(X, 8);
  StyleActionButton(BtnNodeUp, '上移', 80);
  PlaceActionButton(BtnNodeUp, X, 80);
  StyleActionButton(BtnNodeDown, '下移', 80);
  PlaceActionButton(BtnNodeDown, X, 80);
  StyleActionButton(BtnDeleteNode, '删除', 80);
  PlaceActionButton(BtnDeleteNode, X, 80);
  Inc(X, 8);
  StyleActionButton(BtnExpandAll, '展开', 80);
  PlaceActionButton(BtnExpandAll, X, 80);
  StyleActionButton(BtnCollapseAll, '折叠', 80);
  PlaceActionButton(BtnCollapseAll, X, 80);
  Inc(X, 8);
  StyleActionButton(BtnCheckContext, '数据检查', 104);
  PlaceActionButton(BtnCheckContext, X, 104);

  X := 10;
  StyleActionButton(BtnNewTask, '新建任务', 104);
  StyleActionButton(BtnPropTask, '属性', 80);
  StyleActionButton(BtnTaskScript, '脚本', 88);
  StyleActionButton(BtnTaskUp, '上移', 80);
  StyleActionButton(BtnTaskDown, '下移', 80);
  StyleActionButton(BtnDeleteTask, '删除', 80);
  PlaceActionButton(BtnNewTask, X, 104);
  PlaceActionButton(BtnPropTask, X, 80);
  PlaceActionButton(BtnTaskScript, X, 88);
  Inc(X, 8);
  PlaceActionButton(BtnTaskUp, X, 80);
  PlaceActionButton(BtnTaskDown, X, 80);
  PlaceActionButton(BtnDeleteTask, X, 80);
  Inc(X, 8);
  StyleActionButton(BtnCheckTask, '数据检查', 104);
  PlaceActionButton(BtnCheckTask, X, 104);

  X := 10;
  StyleActionButton(BtnNewNumber, '新建数值', 104);
  StyleActionButton(BtnPropNumber, '属性', 80);
  StyleActionButton(BtnDeleteNumber, '删除', 80);
  StyleActionButton(BtnNumberUp, '上移', 80);
  StyleActionButton(BtnNumberDown, '下移', 80);
  PlaceActionButton(BtnNewNumber, X, 104);
  PlaceActionButton(BtnPropNumber, X, 80);
  Inc(X, 8);
  PlaceActionButton(BtnDeleteNumber, X, 80);
  PlaceActionButton(BtnNumberUp, X, 80);
  PlaceActionButton(BtnNumberDown, X, 80);
  Inc(X, 8);
  StyleActionButton(BtnCheckNumber, '数据检查', 104);
  PlaceActionButton(BtnCheckNumber, X, 104);
  LblNumberFilter.Caption := '筛选';
  LblNumberFilter.Font.Height := -13;
  LblNumberFilter.Font.Color := RGBColor(100, 116, 139);
  LblNumberFilter.Top := 12;
  LblNumberFilter.Anchors := [akTop, akRight];
  EdNumberFilter.Top := 7;
  EdNumberFilter.Height := 28;
  EdNumberFilter.Width := 190;
  EdNumberFilter.Font.Height := -13;
  EdNumberFilter.Anchors := [akTop, akRight];

  X := 10;
  StyleActionButton(BtnNewCode, '新建单元', 104);
  StyleActionButton(BtnPropCode, '属性', 80);
  StyleActionButton(BtnCodeScript, '脚本', 88);
  StyleActionButton(BtnDeleteCode, '删除', 80);
  PlaceActionButton(BtnNewCode, X, 104);
  PlaceActionButton(BtnPropCode, X, 80);
  PlaceActionButton(BtnCodeScript, X, 88);
  Inc(X, 8);
  PlaceActionButton(BtnDeleteCode, X, 80);
  Inc(X, 8);
  StyleActionButton(BtnCheckCode, '数据检查', 104);
  PlaceActionButton(BtnCheckCode, X, 104);

  X := 10;
  StyleActionButton(BtnAddResource, '添加资源', 104);
  StyleActionButton(BtnDeleteResource, '移除资源', 104);
  StyleActionButton(BtnRefreshResource, '刷新', 80);
  PlaceActionButton(BtnAddResource, X, 104);
  PlaceActionButton(BtnDeleteResource, X, 104);
  PlaceActionButton(BtnRefreshResource, X, 80);
  Inc(X, 8);
  StyleActionButton(BtnCheckResource, '数据检查', 104);
  PlaceActionButton(BtnCheckResource, X, 104);

  { 图例、旧徽章与覆盖层不再占用主工作区。 }
  LegendContext.Visible := False;
  LegendTask.Visible := False;
  LegendNumber.Visible := False;
  LegendCode.Visible := False;
  LegendResource.Visible := False;
  ScrollOverlayContext.Visible := False;
  ScrollOverlayTask.Visible := False;
  HeaderNumbers.Visible := False;
  HeaderCode.Visible := False;
  HeaderResources.Visible := False;
  PnlContextBadge.Visible := False;

  { 检查器头部显示类型色块。 }
  PnlTaskBadge.Visible := True;
  PnlTaskBadge.Left := 14; PnlTaskBadge.Top := 10;
  PnlTaskBadge.Width := 38; PnlTaskBadge.Height := 38;
  LblTaskBadge.AutoSize := False; LblTaskBadge.Align := alClient;
  LblTaskBadge.Alignment := taCenter; LblTaskBadge.Layout := tlCenter;
  LblTaskBadge.Font.Height := -17;
  PnlNumberBadge.Visible := True;
  PnlNumberBadge.Left := 14; PnlNumberBadge.Top := 10;
  PnlNumberBadge.Width := 38; PnlNumberBadge.Height := 38;
  LblNumberBadge.AutoSize := False; LblNumberBadge.Align := alClient;
  LblNumberBadge.Alignment := taCenter; LblNumberBadge.Layout := tlCenter;
  LblNumberBadge.Font.Height := -17;
  PnlCodeBadge.Visible := True;
  PnlCodeBadge.Left := 14; PnlCodeBadge.Top := 10;
  PnlCodeBadge.Width := 38; PnlCodeBadge.Height := 38;
  LblCodeBadge.AutoSize := False; LblCodeBadge.Align := alClient;
  LblCodeBadge.Alignment := taCenter; LblCodeBadge.Layout := tlCenter;
  LblCodeBadge.Font.Height := -17;
  PnlResourceBadge.Visible := True;
  PnlResourceBadge.Left := 14; PnlResourceBadge.Top := 10;
  PnlResourceBadge.Width := 38; PnlResourceBadge.Height := 38;
  LblResourceBadge.AutoSize := False; LblResourceBadge.Align := alClient;
  LblResourceBadge.Alignment := taCenter; LblResourceBadge.Layout := tlCenter;
  LblResourceBadge.Font.Height := -17;

  { 预览标题与元信息的层级。 }
  LblContextPreview.Top := 8; LblContextPreview.Font.Height := -18;
  LblContextPreview.Font.Style := [fsBold];
  LblContextMeta.Top := 32; LblContextMeta.Font.Height := -13;
  LblContextStatus.Top := 10; LblContextStatus.Font.Height := -13;
  LblContextSummary.Top := 55; LblContextSummary.Font.Height := -12;
  LblContextScriptHeader.Font.Height := -12;
  LblContextScriptHeader.Font.Style := [fsBold];
  LblContextScriptHeader.AutoSize := True;
  LblTaskPreview.Left := 64; LblTaskPreview.Top := 8; LblTaskPreview.Font.Height := -18;
  LblTaskPreview.Font.Style := [fsBold];
  LblTaskMeta.Left := 64; LblTaskMeta.Top := 32; LblTaskMeta.Font.Height := -13;
  LblTaskStatus.Top := 10; LblTaskStatus.Font.Height := -13;
  LblTaskSummary.Top := 55; LblTaskSummary.Font.Height := -12;
  LblNumberPreview.Left := 64; LblNumberPreview.Top := 8; LblNumberPreview.Font.Height := -18;
  LblNumberPreview.Font.Style := [fsBold];
  LblNumberMeta.Left := 64; LblNumberMeta.Top := 32; LblNumberMeta.Font.Height := -13;
  LblNumberStatus.Top := 10; LblNumberStatus.Font.Height := -13;
  LblNumberSummary.Top := 55; LblNumberSummary.Font.Height := -12;
  LblCodePreview.Left := 64; LblCodePreview.Top := 8; LblCodePreview.Font.Height := -18;
  LblCodePreview.Font.Style := [fsBold];
  LblCodeMeta.Left := 64; LblCodeMeta.Top := 32; LblCodeMeta.Font.Height := -13;
  LblCodeStatus.Top := 10; LblCodeStatus.Font.Height := -13;
  LblCodeSummary.Top := 55; LblCodeSummary.Font.Height := -12;
  LblResourcePreview.Left := 64; LblResourcePreview.Top := 8; LblResourcePreview.Font.Height := -18;
  LblResourcePreview.Font.Style := [fsBold];
  LblResourceMeta.Left := 64; LblResourceMeta.Top := 32; LblResourceMeta.Font.Height := -13;
  LblResourceStatus.Top := 10; LblResourceStatus.Font.Height := -13;
  LblResourceSummary.Top := 55; LblResourceSummary.Font.Height := -12;

  { 输出面板与预览区层级：避免右上字段列表遮住下方脚本预览标题。 }
  PanelContextScript.BringToFront;
  if Assigned(SplitterContextPreview) then
    SplitterContextPreview.BringToFront;

  { 底部输出面板与可折叠状态。 }
  FLogExpanded := True;
  LogPanel.Height := 148;
  PanelLogHeader.Height := 34;
  MemoLog.Visible := True;
  BtnToggleLog.Caption := '收起面板';
  LblLogTitle.Caption := '输出';
  LblLogSummary.Caption := '就绪';
  LblLogSummary.Anchors := [akLeft, akTop];
  LblLogSummary.AutoSize := False;
  LblLogSummary.Width := 900;
  LblLogSummary.Height := 20;
  LblLogSummary.Font.Height := -12;
  BtnClearLog.Font.Height := -12;
  BtnToggleLog.Font.Height := -12;
  MemoLog.Font.Height := -15;
  BtnApplyModule.Width := 172;
  BtnApplyModule.Height := 32;
  BtnApplyModule.Top := 478;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  if Assigned(TimerResourceMedia) then TimerResourceMedia.Enabled := False;
  if FResMedia <> nil then
  begin
    FResMedia.Reset;
    FreeAndNil(FResMedia);
  end;
  CloseAllItemEditors;
  ClearContextSels;
  ClearTaskSels;
  FNumberView.Clear;
  FItemEditors.Free;
  FContextSels.Free;
  FTaskSels.Free;
  FNumberView.Free;
  FProject.Free;
  FProject := nil;
end;

procedure TMainForm.FormDeactivate(Sender: TObject);
begin
  { 原生菜单由系统处理失焦。 }
end;

procedure TMainForm.FormResize(Sender: TObject);
begin
  LayoutResponsive;
  if Assigned(PanelResourcePlayBar) and PanelResourcePlayBar.Visible then
    LayoutResourcePlayBar;
end;

function FitLabelText(ACanvas: TCanvas; const AText: string; AMaxWidth: Integer): string;
var
  chars, ellipsisW: Integer;
  s: string;
begin
  Result := AText;
  if (ACanvas = nil) or (AText = '') or (AMaxWidth <= 0) then Exit;
  if ACanvas.TextWidth(Result) <= AMaxWidth then Exit;
  ellipsisW := ACanvas.TextWidth('…');
  chars := UTF8Length(AText);
  while chars > 1 do
  begin
    s := UTF8Copy(AText, 1, chars);
    if ACanvas.TextWidth(s) + ellipsisW <= AMaxWidth then
      Exit(s + '…');
    Dec(chars);
  end;
  Result := UTF8Copy(AText, 1, 1) + '…';
end;

procedure TMainForm.LayoutResponsive;
var
  W, infoW, x, bw: Integer;
  baseInfo: string;
  compactQuick: Boolean;

  procedure PutQuick(AButton: TBitBtn; AWidth: Integer; AWithCaption: Boolean);
  begin
    if not Assigned(AButton) then Exit;
    Dec(x, AWidth);
    AButton.Left := x;
    AButton.Top := 11;
    AButton.Width := AWidth;
    AButton.Height := 32;
    AButton.Font.Height := -13;
    AButton.ParentFont := False;
    if AWithCaption then
    begin
      AButton.Layout := blGlyphLeft;
      AButton.Margin := 4;
      AButton.Spacing := 3;
    end
    else
    begin
      AButton.Layout := blGlyphLeft;
      AButton.Margin := 9;
      AButton.Spacing := 0;
    end;
    Dec(x, 4);
  end;

begin
  if not Assigned(PanelHeader) then Exit;
  W := ClientWidth;
  if W <= 0 then Exit;
  compactQuick := W < 1120;
  if Assigned(PanelQuickBar) then
  begin
    if compactQuick then PanelQuickBar.Width := 250
    else PanelQuickBar.Width := 512;
    x := PanelQuickBar.Width - 8;
    if compactQuick then bw := 34 else bw := 0;
    if compactQuick then
    begin
      BtnQuickNew.Caption := ''; BtnQuickOpen.Caption := ''; BtnQuickSave.Caption := '';
      BtnQuickValidate.Caption := ''; BtnQuickRun.Caption := ''; BtnQuickPack.Caption := '';
      PutQuick(BtnQuickPack, bw, False);
      PutQuick(BtnQuickRun, bw, False);
      PutQuick(BtnQuickValidate, bw, False);
      Inc(x, -6);
      PutQuick(BtnQuickSave, bw, False);
      PutQuick(BtnQuickOpen, bw, False);
      PutQuick(BtnQuickNew, bw, False);
    end
    else
    begin
      BtnQuickNew.Caption := '新建'; BtnQuickOpen.Caption := '打开'; BtnQuickSave.Caption := '保存';
      BtnQuickValidate.Caption := '校验'; BtnQuickRun.Caption := '运行'; BtnQuickPack.Caption := '打包';
      PutQuick(BtnQuickPack, 78, True);
      PutQuick(BtnQuickRun, 86, True);
      PutQuick(BtnQuickValidate, 78, True);
      Inc(x, -8);
      PutQuick(BtnQuickSave, 78, True);
      PutQuick(BtnQuickOpen, 78, True);
      PutQuick(BtnQuickNew, 78, True);
    end;
    BtnQuickRun.Font.Style := [fsBold];
  end;

  if Assigned(LblQuickHint) and LblQuickHint.Visible then
  begin
    if W < 1160 then
      LblQuickHint.Caption := 'Ctrl+P 跳转  ·  F9 运行'
    else
      LblQuickHint.Caption := 'Ctrl+P 跳转  ·  F5 校验  ·  F6 脚本  ·  F9 运行  ·  Ctrl+Space 补全';
    LblQuickHint.AutoSize := False;
    LblQuickHint.Width := LblQuickHint.Canvas.TextWidth(LblQuickHint.Caption) + 12;
    if LblQuickHint.Width < 150 then LblQuickHint.Width := 150;
    LblQuickHint.Left := PanelTabs.ClientWidth - LblQuickHint.Width - 14;
    LblQuickHint.Top := 9;
  end;

  if Assigned(LblProjectInfo) then
  begin
    LblProjectInfo.AutoSize := False;
    infoW := PanelTabs.ClientWidth - LblProjectInfo.Left - 18;
    if Assigned(LblQuickHint) and LblQuickHint.Visible then
      Dec(infoW, LblQuickHint.Width + 16);
    if infoW < 80 then infoW := 80;
    LblProjectInfo.Width := infoW;
    if W < 1040 then baseInfo := FProjectInfoCompact else baseInfo := FProjectInfoFull;
    if baseInfo = '' then baseInfo := LblProjectInfo.Hint;
    if baseInfo = '' then baseInfo := LblProjectInfo.Caption;
    LblProjectInfo.Caption := FitLabelText(LblProjectInfo.Canvas, baseInfo, infoW);
    LblProjectInfo.Hint := baseInfo;
  end;

  if Assigned(EdNumberFilter) then
  begin
    EdNumberFilter.Left := BarNumber.ClientWidth - EdNumberFilter.Width - 12;
    if Assigned(LblNumberFilter) then
    begin
      LblNumberFilter.AutoSize := False;
      LblNumberFilter.Width := 46;
      LblNumberFilter.Left := EdNumberFilter.Left - 52;
      LblNumberFilter.Top := 13;
    end;
  end;
  if Assigned(ListNumbers) then FitListColumns(ListNumbers, 125, 95, 90, 140, 3);
  if Assigned(ListCode) then FitListColumns(ListCode, 160, 115, 70, 0, 0);
  if Assigned(ListResources) then FitListColumns(ListResources, 190, 75, 150, 0, 2);
  UpdateStatusPanels;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  if SmokeDir <> '' then
  begin
    TimerSmoke.Enabled := True;
    Exit;
  end;
  if (ParamCount >= 1) and (Copy(ParamStr(1), 1, 2) <> '--') then
  begin
    LoadProjectDir(ParamStr(1), False);
  end;
  Visible := True;
  LayoutResponsive;
  if AutoOpenTemplateKind > 0 then
    Application.QueueAsyncCall(QueueOpenTemplate, 0);
end;

procedure TMainForm.QueueOpenTemplate(Data: PtrInt);
var
  K: Integer;
begin
  K := AutoOpenTemplateKind;
  if K <= 0 then Exit;
  AutoOpenTemplateKind := 0;
  OpenTemplateLibrary(K - 1);
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FSmokeMode or not FHasProject or not FDirty then
  begin
    if not FSmokeMode then
      if not CloseAllItemEditors then
        CanClose := False;
    Exit;
  end;
  if MessageDlg('当前工程有未保存的修改，确定关闭？', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    CanClose := False
  else if not CloseAllItemEditors then
    CanClose := False;
end;
procedure TMainForm.SetStatus(const s: string);
begin
  FLastStatus := s;
  if not Assigned(StatusBar) then Exit;
  if StatusBar.Panels.Count > 0 then
    StatusBar.Panels[0].Text := s
  else
    StatusBar.SimpleText := s;
end;

procedure TMainForm.RefreshSelectionStatus;
begin
  if not FHasProject or (FProject = nil) or not Assigned(PageMain) then
  begin
    SetStatus('就绪');
    Exit;
  end;
  if PageMain.ActivePage = TabContext then
  begin
    if FContextNode <> nil then
      SetStatus('选中 Context 节点：' + LclText(PathOfNodeIn(FProject, FContextNode)))
    else
      SetStatus('上下文结构：未选中节点');
  end
  else if PageMain.ActivePage = TabTask then
  begin
    if FTaskNode <> nil then
      SetStatus('选中 Task：' + LclText(PathOfTaskIn(FProject, FTaskNode)))
    else
      SetStatus('任务树：未选中任务');
  end
  else if PageMain.ActivePage = TabNumber then
  begin
    if FNumber <> nil then
      SetStatus('选中数值模块：' + LclText(FNumber.SymbolName))
    else
      SetStatus('数值模块列表：未选中模块');
  end
  else if PageMain.ActivePage = TabCodeHouse then
  begin
    if (FCodeIdx >= 0) and (FCodeIdx < FProject.ScriptUnits.Count) then
      SetStatus('选中脚本库单元：' + LclText(TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]).Name))
    else
      SetStatus('脚本库：未选中单元');
  end
  else if PageMain.ActivePage = TabResource then
  begin
    if FResName <> '' then
      SetStatus('选中资源文件：' + LclText(FResName))
    else
      SetStatus('资源文件列表：未选中资源');
  end
  else
    SetStatus('模块信息与全局设置');
end;

procedure TMainForm.UpdateStatusPanels;
var
  W, p0, statsW, midW, hintW, taskCount: Integer;
  stats: string;
begin
  if not Assigned(StatusBar) then Exit;
  while StatusBar.Panels.Count < 4 do
    StatusBar.Panels.Add;
  while StatusBar.Panels.Count > 4 do
    StatusBar.Panels.Delete(StatusBar.Panels.Count - 1);
  StatusBar.SimplePanel := False;
  StatusBar.SimpleText := '';
  W := StatusBar.ClientWidth;
  stats := '节点 0  ·  任务 0  ·  数值 0  ·  脚本 0  ·  资源 0';
  if FHasProject and Assigned(FProject) then
  begin
    taskCount := CountTasksIn(FProject.TaskRoot) - 1;
    if taskCount < 0 then taskCount := 0;
    stats := '节点 ' + IntToStr(CountNodesIn(FProject.Root)) +
      '  ·  任务 ' + IntToStr(taskCount) +
      '  ·  数值 ' + IntToStr(FProject.Numbers.Count) +
      '  ·  脚本 ' + IntToStr(FProject.ScriptUnits.Count) +
      '  ·  资源 ' + IntToStr(FProject.ResourceNames.Count);
  end;
  statsW := 386;
  midW := 190;
  hintW := 246;
  if W >= 1120 then
  begin
    p0 := W - statsW - midW - hintW;
    StatusBar.Panels[0].Text := FLastStatus;
    StatusBar.Panels[0].Width := p0;
    StatusBar.Panels[1].Width := statsW;
    StatusBar.Panels[1].Text := stats;
    StatusBar.Panels[2].Width := midW;
    StatusBar.Panels[2].Text := 'v2 数据  ·  PascalScript';
    StatusBar.Panels[3].Width := hintW;
    StatusBar.Panels[3].Text := 'Ctrl+P 跳转  ·  F5 校验  ·  F9 运行';
  end
  else if W >= 900 then
  begin
    p0 := W - statsW - hintW;
    StatusBar.Panels[0].Text := FLastStatus;
    StatusBar.Panels[0].Width := p0;
    StatusBar.Panels[1].Width := statsW;
    StatusBar.Panels[1].Text := stats;
    StatusBar.Panels[2].Width := 0;
    StatusBar.Panels[2].Text := '';
    StatusBar.Panels[3].Width := hintW;
    StatusBar.Panels[3].Text := 'Ctrl+P 跳转  ·  F9 运行';
  end
  else
  begin
    p0 := W - 300;
    if p0 < 100 then p0 := 100;
    StatusBar.Panels[0].Text := FLastStatus;
    StatusBar.Panels[0].Width := p0;
    StatusBar.Panels[1].Width := 300;
    StatusBar.Panels[1].Text := stats;
    StatusBar.Panels[2].Width := 0;
    StatusBar.Panels[2].Text := '';
    StatusBar.Panels[3].Width := 0;
    StatusBar.Panels[3].Text := '';
  end;
end;

procedure TMainForm.LogLine(const s: string);
begin
  if Assigned(MemoLog) then
  begin
    MemoLog.Lines.Add(FormatDateTime('[hh:nn:ss] ', Now) + s);
  end;
end;

procedure TMainForm.SetEditorDark(AValue: Boolean);
begin
  { 已统一为 Windows 原生单主题，不再切换浅色/深色主题。 }
  FEditorDark := False;
end;

procedure TMainForm.ApplyEditorTheme;
var
  P: TEditorPalette;
  clAppBg, clSurface, clAlt, clBorder, clMuted: TColor;

  procedure StyleListHeader(APanel: TPanel; ALabel: TLabel);
  begin
    if Assigned(APanel) then APanel.Color := clAlt;
    if Assigned(ALabel) then
    begin
      ALabel.Font.Height := -14;
      ALabel.Font.Style := [fsBold];
      ALabel.Font.Color := P.Text;
      ALabel.Top := 7;
    end;
  end;

  procedure StylePreviewHead(APanel: TPanel);
  begin
    if Assigned(APanel) then APanel.Color := clSurface;
  end;

begin
  if not Assigned(PanelHeader) then Exit;
  P := MakeEditorPalette(False);
  clAppBg := RGBColor(240, 243, 248);
  clSurface := clWhite;
  clAlt := RGBColor(247, 249, 252);
  clBorder := RGBColor(222, 228, 237);
  clMuted := RGBColor(100, 116, 139);
  Color := clAppBg;
  PanelHeader.Color := clSurface;
  PanelQuickBar.Color := clSurface;
  PanelTabs.Color := clSurface;
  PanelActivity.Color := clAlt;
  PanelHeaderLine.Color := clBorder;
  PanelTabLine.Color := clBorder;
  LogPanel.Color := clAppBg;
  PanelLogHeader.Color := clAlt;
  MemoLog.Color := clSurface;
  MemoLog.Font.Color := RGBColor(30, 41, 59);
  MemoLog.WordWrap := True;
  MemoLog.ScrollBars := ssVertical;
  if Assigned(LblBrand) then LblBrand.Font.Color := P.Text;
  if Assigned(LblSubtitle) then LblSubtitle.Font.Color := clMuted;
  if Assigned(LblProjectInfo) then LblProjectInfo.Font.Color := P.Text;
  if Assigned(LblQuickHint) then LblQuickHint.Font.Color := clMuted;
  if Assigned(LblLogTitle) then LblLogTitle.Font.Color := P.Text;
  if Assigned(LblLogSummary) then LblLogSummary.Font.Color := clMuted;

  { 页面与面板。 }
  TabContext.Color := clAppBg; TabTask.Color := clAppBg;
  TabNumber.Color := clAppBg; TabCodeHouse.Color := clAppBg;
  TabResource.Color := clAppBg; TabModule.Color := clAppBg;
  BarContext.Color := clSurface; BarTask.Color := clSurface;
  BarNumber.Color := clSurface; BarCode.Color := clSurface;
  BarResource.Color := clSurface;
  PanelContextLeft.Color := clSurface; PanelContextPreview.Color := clSurface;
  PanelTaskLeft.Color := clSurface; PanelTaskPreview.Color := clSurface;
  PanelNumberLeft.Color := clSurface; PanelNumberPreview.Color := clSurface;
  PanelCodeLeft.Color := clSurface; PanelCodePreview.Color := clSurface;
  PanelResourceLeft.Color := clSurface; PanelResourcePreview.Color := clSurface;
  PanelModule.Color := clAppBg;
  PanelModuleLeft.Color := clSurface;
  PanelModuleRight.Color := clAlt;
  PanelContextScript.Color := clAlt;
  PnlContextPreviewHead.Color := clSurface;
  PnlTaskPreviewHead.Color := clSurface;
  PnlNumberPreviewHead.Color := clSurface;
  PnlCodePreviewHead.Color := clSurface;
  PnlResourcePreviewHead.Color := clSurface;
  StyleListHeader(PanelContextTreeHeader, LblContextTreeHeader);
  StyleListHeader(PanelTaskTreeHeader, LblTaskTreeHeader);
  StyleListHeader(PanelNumberListHeader, LblNumberListHeader);
  StyleListHeader(PanelCodeListHeader, LblCodeListHeader);
  StyleListHeader(PanelResourceListHeader, LblResourceListHeader);
  StylePreviewHead(PnlContextPreviewHead);
  StylePreviewHead(PnlTaskPreviewHead);
  StylePreviewHead(PnlNumberPreviewHead);
  StylePreviewHead(PnlCodePreviewHead);
  StylePreviewHead(PnlResourcePreviewHead);
  if Assigned(SplitterContext) then SplitterContext.Color := clBorder;
  if Assigned(SplitterTask) then SplitterTask.Color := clBorder;
  if Assigned(SplitterNumber) then SplitterNumber.Color := clBorder;
  if Assigned(SplitterCode) then SplitterCode.Color := clBorder;
  if Assigned(SplitterResource) then SplitterResource.Color := clBorder;

  TreeContext.Color := clSurface;
  TreeContext.Font.Color := P.Text;
  TreeTask.Color := clSurface;
  TreeTask.Font.Color := P.Text;
  ListNumbers.Color := clSurface;
  ListNumbers.Font.Color := P.Text;
  ListCode.Color := clSurface;
  ListCode.Font.Color := P.Text;
  ListResources.Color := clSurface;
  ListResources.Font.Color := P.Text;
  MemoTaskPreview.Color := clSurface;
  MemoTaskPreview.Font.Color := P.Text;
  MemoTaskPreview.WordWrap := False;
  MemoTaskPreview.ScrollBars := ssAutoBoth;
  MemoNumberPreview.Color := clSurface;
  MemoNumberPreview.Font.Color := P.Text;
  MemoNumberPreview.WordWrap := False;
  MemoNumberPreview.ScrollBars := ssAutoBoth;
  MemoCodePreview.Color := clSurface;
  MemoCodePreview.Font.Color := P.Text;
  MemoCodePreview.WordWrap := False;
  MemoCodePreview.ScrollBars := ssAutoBoth;
  MemoResourcePreview.Color := clSurface;
  MemoResourcePreview.Font.Color := P.Text;
  MemoResourcePreview.WordWrap := False;
  MemoResourcePreview.ScrollBars := ssAutoBoth;
  if Assigned(EditorContextScript) then
  begin
    EditorContextScript.Color := clSurface;
    EditorContextScript.Font.Color := P.Text;
    EditorContextScript.ReadOnly := True;
    EditorContextScript.BorderStyle := bsNone;
  end;
  if Assigned(ListContextPreview) then
  begin
    ListContextPreview.Color := clSurface;
    ListContextPreview.Font.Color := P.Text;
    ListContextPreview.BorderStyle := bsNone;
  end;
  if Assigned(LblContextPreview) then LblContextPreview.Font.Color := P.Text;
  if Assigned(LblContextMeta) then LblContextMeta.Font.Color := clMuted;
  if Assigned(LblContextSummary) then LblContextSummary.Font.Color := clMuted;
  if Assigned(LblContextScriptHeader) then LblContextScriptHeader.Font.Color := clMuted;
  if Assigned(LblTaskPreview) then LblTaskPreview.Font.Color := P.Text;
  if Assigned(LblTaskMeta) then LblTaskMeta.Font.Color := clMuted;
  if Assigned(LblTaskSummary) then LblTaskSummary.Font.Color := clMuted;
  if Assigned(LblNumberPreview) then LblNumberPreview.Font.Color := P.Text;
  if Assigned(LblNumberMeta) then LblNumberMeta.Font.Color := clMuted;
  if Assigned(LblNumberSummary) then LblNumberSummary.Font.Color := clMuted;
  if Assigned(LblCodePreview) then LblCodePreview.Font.Color := P.Text;
  if Assigned(LblCodeMeta) then LblCodeMeta.Font.Color := clMuted;
  if Assigned(LblCodeSummary) then LblCodeSummary.Font.Color := clMuted;
  if Assigned(LblResourcePreview) then LblResourcePreview.Font.Color := P.Text;
  if Assigned(LblResourceMeta) then LblResourceMeta.Font.Color := clMuted;
  if Assigned(LblResourceSummary) then LblResourceSummary.Font.Color := clMuted;
  if Assigned(LblModGeneralTitle) then LblModGeneralTitle.Font.Color := P.Text;
  if Assigned(LblModContentTitle) then LblModContentTitle.Font.Color := P.Text;
  if Assigned(EdTitle) then begin EdTitle.Color := clSurface; EdTitle.Font.Color := P.Text; end;
  if Assigned(EdPrefix) then begin EdPrefix.Color := clSurface; EdPrefix.Font.Color := P.Text; end;
  if Assigned(EdAuthor) then begin EdAuthor.Color := clSurface; EdAuthor.Font.Color := P.Text; end;
  if Assigned(EdWeb) then begin EdWeb.Color := clSurface; EdWeb.Font.Color := P.Text; end;
  if Assigned(EdLicenseTitle) then begin EdLicenseTitle.Color := clSurface; EdLicenseTitle.Font.Color := P.Text; end;
  if Assigned(MemoWelcome) then begin MemoWelcome.Color := clSurface; MemoWelcome.Font.Color := P.Text; end;
  if Assigned(MemoLicenseText) then begin MemoLicenseText.Color := clSurface; MemoLicenseText.Font.Color := P.Text; end;

  UpdateStatusPanels;
  if Assigned(StatusBar) then
  begin
    StatusBar.Font.Height := -12;
    if StatusBar.Panels.Count > 0 then
      StatusBar.Panels[0].Text := FLastStatus;
  end;
end;

procedure TMainForm.RefreshTabButtons;
var
  active: TSpeedButton;
begin
  if not Assigned(PageMain) then Exit;
  BtnTabContext.Down := PageMain.ActivePage = TabContext;
  BtnTabTask.Down := PageMain.ActivePage = TabTask;
  BtnTabNumber.Down := PageMain.ActivePage = TabNumber;
  BtnTabCode.Down := PageMain.ActivePage = TabCodeHouse;
  BtnTabResource.Down := PageMain.ActivePage = TabResource;
  BtnTabModule.Down := PageMain.ActivePage = TabModule;
  BtnTabContext.Font.Style := [];
  BtnTabTask.Font.Style := [];
  BtnTabNumber.Font.Style := [];
  BtnTabCode.Font.Style := [];
  BtnTabResource.Font.Style := [];
  BtnTabModule.Font.Style := [];
  active := BtnTabContext;
  if PageMain.ActivePage = TabTask then active := BtnTabTask
  else if PageMain.ActivePage = TabNumber then active := BtnTabNumber
  else if PageMain.ActivePage = TabCodeHouse then active := BtnTabCode
  else if PageMain.ActivePage = TabResource then active := BtnTabResource
  else if PageMain.ActivePage = TabModule then active := BtnTabModule;
  active.Font.Style := [fsBold];
  if Assigned(PaintActivityLine) then
  begin
    PaintActivityLine.Top := active.Top + 8;
    PaintActivityLine.Height := active.Height - 16;
    PaintActivityLine.Invalidate;
  end;
end;

procedure TMainForm.PageMainChanged(Sender: TObject);
begin
  RefreshTabButtons;
  if PageMain.ActivePage = TabContext then UpdateContextPreview
  else if PageMain.ActivePage = TabTask then UpdateTaskPreview
  else if PageMain.ActivePage = TabNumber then UpdateNumberPreview
  else if PageMain.ActivePage = TabCodeHouse then UpdateCodePreview
  else if PageMain.ActivePage = TabResource then UpdateResourcePreview;
  RefreshSelectionStatus;
end;

procedure TMainForm.ActivityLinePaint(Sender: TObject);
var
  P: TEditorPalette;
begin
  if not Assigned(PaintActivityLine) then Exit;
  P := MakeEditorPalette(False);
  PaintActivityLine.Canvas.Brush.Color := PanelActivity.Color;
  PaintActivityLine.Canvas.FillRect(PaintActivityLine.ClientRect);
  P := MakeEditorPalette(False);
  DrawRoundedBox(PaintActivityLine.Canvas,
    Rect(0, 0, PaintActivityLine.Width, PaintActivityLine.Height),
    2, P.Accent, P.Accent);
end;

procedure TMainForm.BtnToggleLogClick(Sender: TObject);
begin
  FLogExpanded := not FLogExpanded;
  MemoLog.Visible := FLogExpanded;
  if FLogExpanded then
  begin
    LogPanel.Height := 148;
    BtnToggleLog.Caption := '收起面板';
  end
  else
  begin
    LogPanel.Height := PanelLogHeader.Height;
    BtnToggleLog.Caption := '展开面板';
  end;
end;

procedure TMainForm.MenuItemViewOutputClick(Sender: TObject);
begin
  BtnToggleLogClick(Sender);
end;

procedure TMainForm.ThemeCustomControls(AParent: TWinControl);
begin
  { 原生控件由 Windows 主题绘制，不再统一改色。 }
end;
procedure TMainForm.FitListColumns(AList: TListView; AMin1, AMin2, AMin3, AMin4, AGrowCol: Integer);
var
  avail, used, i: Integer;
begin
  if (AList = nil) or (AList.Columns.Count = 0) then Exit;
  avail := AList.ClientWidth - 2;
  if avail < 120 then avail := 120;
  used := 0;
  for i := 0 to AList.Columns.Count - 1 do
  begin
    case i of
      0: AList.Columns[i].Width := AMin1;
      1: AList.Columns[i].Width := AMin2;
      2: AList.Columns[i].Width := AMin3;
      3: AList.Columns[i].Width := AMin4;
    else
      AList.Columns[i].Width := 80;
    end;
    Inc(used, AList.Columns[i].Width);
  end;
  if (AGrowCol >= 0) and (AGrowCol < AList.Columns.Count) and (avail > used) then
    AList.Columns[AGrowCol].Width := AList.Columns[AGrowCol].Width + (avail - used);
  if Assigned(HeaderNumbers) then HeaderNumbers.Invalidate;
  if Assigned(HeaderCode) then HeaderCode.Invalidate;
  if Assigned(HeaderResources) then HeaderResources.Invalidate;
end;

procedure TMainForm.UpdateProjectVisuals;
var
  tasks, nodes: Integer;
begin
  if not Assigned(LblProjectInfo) or not Assigned(ChipNodes) then Exit;
  if FHasProject and (FProject <> nil) then
  begin
    FEditorAccent := ProjectAccentColor(LclText(FProject.Title), string(FProjectDir), FEditorAccentName);
    if FProjectDir <> '' then
      FProjectInfoFull := '工程：' + LclText(FProject.Title) + '  ·  ' +
        ExtractFileName(ExcludeTrailingPathDelimiter(string(FProjectDir)))
    else
      FProjectInfoFull := '工程：' + LclText(FProject.Title) + '  ·  未保存';
    if FDirty then FProjectInfoFull := FProjectInfoFull + '  ·  ● 未保存';
    FProjectInfoCompact := LclText(FProject.Title);
    if FDirty then FProjectInfoCompact := FProjectInfoCompact + '  ●';
    LblProjectInfo.Caption := FProjectInfoFull;
    ChipNodes.Caption := '节点 ' + IntToStr(CountNodesIn(FProject.Root));
    tasks := CountTasksIn(FProject.TaskRoot) - 1;
    if tasks < 0 then tasks := 0;
    ChipTasks.Caption := '任务 ' + IntToStr(tasks);
    ChipNumbers.Caption := '数值 ' + IntToStr(FProject.Numbers.Count);
    ChipScripts.Caption := '脚本 ' + IntToStr(FProject.ScriptUnits.Count);
    ChipResources.Caption := '资源 ' + IntToStr(FProject.ResourceNames.Count);
    nodes := CountNodesIn(FProject.Root);
    if Assigned(LblContextTreeHeader) then
      LblContextTreeHeader.Caption := '上下文结构  ·  ' + IntToStr(nodes) + ' 个节点';
    if Assigned(LblTaskTreeHeader) then
      LblTaskTreeHeader.Caption := '任务树  ·  ' + IntToStr(tasks) + ' 个任务';
    if Assigned(LblNumberListHeader) then
      LblNumberListHeader.Caption := '数值模块列表  ·  ' + IntToStr(FProject.Numbers.Count);
    if Assigned(LblCodeListHeader) then
      LblCodeListHeader.Caption := '脚本库单元  ·  ' + IntToStr(FProject.ScriptUnits.Count);
    if Assigned(LblResourceListHeader) then
      LblResourceListHeader.Caption := '资源文件列表  ·  ' + IntToStr(FProject.ResourceNames.Count);
  end
  else
  begin
    FEditorAccent := MakeEditorPalette(FEditorDark).Accent;
    FProjectInfoFull := '未打开工程  ·  新建或打开对话工程开始编辑';
    FProjectInfoCompact := '未打开工程';
    LblProjectInfo.Caption := FProjectInfoFull;
    ChipNodes.Caption := '节点 0';
    ChipTasks.Caption := '任务 0';
    ChipNumbers.Caption := '数值 0';
    ChipScripts.Caption := '脚本 0';
    ChipResources.Caption := '资源 0';
    if Assigned(LblContextTreeHeader) then LblContextTreeHeader.Caption := '上下文结构';
    if Assigned(LblTaskTreeHeader) then LblTaskTreeHeader.Caption := '任务树';
    if Assigned(LblNumberListHeader) then LblNumberListHeader.Caption := '数值模块列表';
    if Assigned(LblCodeListHeader) then LblCodeListHeader.Caption := '脚本库单元';
    if Assigned(LblResourceListHeader) then LblResourceListHeader.Caption := '资源文件列表';
  end;
  if Assigned(LblProjectInfo) then
    LblProjectInfo.Hint := LblProjectInfo.Caption;
  LayoutResponsive;
  if Assigned(PaintProjectMark) then
    PaintProjectMark.Invalidate;
  if Assigned(PaintBrand) then
    PaintBrand.Invalidate;
end;

procedure TMainForm.BrandMarkPaint(Sender: TObject);
var
  P: TEditorPalette;
  r: TRect;
  oldFont: TFont;
begin
  P := MakeEditorPalette(FEditorDark);
  PaintBrand.Canvas.Brush.Style := bsSolid;
  PaintBrand.Canvas.Brush.Color := PanelHeader.Color;
  PaintBrand.Canvas.FillRect(PaintBrand.ClientRect);
  r := Rect(2, 2, PaintBrand.Width - 2, PaintBrand.Height - 2);
  DrawRoundedBox(PaintBrand.Canvas, r, 9, FEditorAccent, FEditorAccent);
  oldFont := TFont.Create;
  try
    oldFont.Assign(PaintBrand.Canvas.Font);
    PaintBrand.Canvas.Font.Name := 'Microsoft YaHei UI';
    PaintBrand.Canvas.Font.Height := -18;
    PaintBrand.Canvas.Font.Style := [fsBold];
    PaintBrand.Canvas.Font.Color := clWhite;
    PaintBrand.Canvas.Brush.Style := bsClear;
    PaintBrand.Canvas.TextOut((PaintBrand.Width - PaintBrand.Canvas.TextWidth('Z')) div 2,
      (PaintBrand.Height - PaintBrand.Canvas.TextHeight('Z')) div 2, 'Z');
    PaintBrand.Canvas.Font.Assign(oldFont);
  finally
    oldFont.Free;
  end;
end;

procedure TMainForm.ProjectMarkPaint(Sender: TObject);
var
  P: TEditorPalette;
  c: TColor;
begin
  if not Assigned(PaintProjectMark) then Exit;
  P := MakeEditorPalette(FEditorDark);
  if Assigned(PanelTabs) then
    PaintProjectMark.Canvas.Brush.Color := PanelTabs.Color
  else
    PaintProjectMark.Canvas.Brush.Color := clWhite;
  PaintProjectMark.Canvas.FillRect(PaintProjectMark.ClientRect);
  if FHasProject and (FProject <> nil) then
    c := FEditorAccent
  else
    c := P.Border;
  DrawRoundedBox(PaintProjectMark.Canvas,
    Rect(2, 2, PaintProjectMark.Width - 2, PaintProjectMark.Height - 2), 4, c, c);
end;

procedure TMainForm.LegendContextPaint(Sender: TObject);
begin
  DrawLegend(LegendContext.Canvas, LegendContext.ClientRect, 0, MakeEditorPalette(FEditorDark));
end;

procedure TMainForm.LegendTaskPaint(Sender: TObject);
begin
  DrawLegend(LegendTask.Canvas, LegendTask.ClientRect, 1, MakeEditorPalette(FEditorDark));
end;

procedure TMainForm.LegendNumberPaint(Sender: TObject);
begin
  DrawLegend(LegendNumber.Canvas, LegendNumber.ClientRect, 2, MakeEditorPalette(FEditorDark));
end;

procedure TMainForm.LegendCodePaint(Sender: TObject);
begin
  DrawLegend(LegendCode.Canvas, LegendCode.ClientRect, 3, MakeEditorPalette(FEditorDark));
end;

procedure TMainForm.LegendResourcePaint(Sender: TObject);
begin
  DrawLegend(LegendResource.Canvas, LegendResource.ClientRect, 4, MakeEditorPalette(FEditorDark));
end;

procedure TMainForm.ChkDarkThemeChange(Sender: TObject);
begin
  if FApplyingTheme then Exit;
  SetEditorDark(ChkDarkTheme.Checked);
end;

procedure TMainForm.BtnClearLogClick(Sender: TObject);
begin
  MemoLog.Lines.Clear;
  SetStatus('输出日志已清空');
end;

procedure TMainForm.ShowMenuItemAtButton(AItem: TMenuItem; AButton: TBitBtn);
begin
  { 已改用原生 TMainMenu 菜单栏，自绘菜单按钮默认隐藏。 }
end;

procedure TMainForm.BtnMenuFileClick(Sender: TObject);
begin
  ShowMenuItemAtButton(MenuFile, BtnMenuFile);
end;

procedure TMainForm.BtnMenuScriptClick(Sender: TObject);
begin
  ShowMenuItemAtButton(MenuEdit, BtnMenuScript);
end;

procedure TMainForm.BtnMenuBuildClick(Sender: TObject);
begin
  ShowMenuItemAtButton(MenuCompile, BtnMenuBuild);
end;

procedure TMainForm.BtnMenuViewClick(Sender: TObject);
begin
  ShowMenuItemAtButton(MenuView, BtnMenuView);
end;

procedure TMainForm.BtnMenuHelpClick(Sender: TObject);
begin
  ShowMenuItemAtButton(MenuHelp, BtnMenuHelp);
end;

procedure TMainForm.BtnTabContextClick(Sender: TObject);
begin
  PageMain.ActivePage := TabContext;
  RefreshTabButtons;
  UpdateContextPreview;
  RefreshSelectionStatus;
end;

procedure TMainForm.BtnTabTaskClick(Sender: TObject);
begin
  PageMain.ActivePage := TabTask;
  RefreshTabButtons;
  UpdateTaskPreview;
  RefreshSelectionStatus;
end;

procedure TMainForm.BtnTabNumberClick(Sender: TObject);
begin
  PageMain.ActivePage := TabNumber;
  RefreshTabButtons;
  UpdateNumberPreview;
  RefreshSelectionStatus;
end;

procedure TMainForm.BtnTabCodeClick(Sender: TObject);
begin
  PageMain.ActivePage := TabCodeHouse;
  RefreshTabButtons;
  UpdateCodePreview;
  RefreshSelectionStatus;
end;

procedure TMainForm.BtnTabResourceClick(Sender: TObject);
begin
  PageMain.ActivePage := TabResource;
  RefreshTabButtons;
  UpdateResourcePreview;
  RefreshSelectionStatus;
end;

procedure TMainForm.BtnTabModuleClick(Sender: TObject);
begin
  PageMain.ActivePage := TabModule;
  RefreshTabButtons;
  RefreshSelectionStatus;
end;

procedure TMainForm.MenuItemViewLightClick(Sender: TObject);
begin
  SetEditorDark(False);
end;

procedure TMainForm.MenuItemViewDarkClick(Sender: TObject);
begin
  SetEditorDark(True);
end;

procedure TMainForm.MenuItemViewResetClick(Sender: TObject);
begin
  UpdateProjectVisuals;
  LogLine('已按工程标题重新计算项目识别色：' + FEditorAccentName);
  SetStatus('项目识别色：' + FEditorAccentName);
end;

procedure TMainForm.MenuItemHelpShortcutsClick(Sender: TObject);
begin
  MessageDlg('常用快捷键与脚本提示：' + LineEnding +
    'Ctrl+N 新建工程 · Ctrl+O 打开工程 · Ctrl+S 保存 · Ctrl+P 快速跳转' + LineEnding +
    '快速跳转可按名称、路径、类型、符号名或正文关键字筛选节点、任务、数值、脚本库和资源' + LineEnding +
    'F5 校验工程 · F6 编辑当前对象脚本 · F9 运行预览' + LineEnding +
    '按 F7 或点击“语法检查”做脚本语法检测，错误行会自动定位光标' + LineEnding +
    '脚本编辑器中输入“.”或按 Ctrl+空格触发补全；属性/脚本窗口可同时打开多个互相参照。',
    mtInformation, [mbOK], 0);
end;

procedure TMainForm.MenuItemHelpAboutClick(Sender: TObject);
begin
  MessageDlg('Z Context 对话引擎编辑器' + LineEnding +
    'Z.PascalScript 脚本宿主 · 游戏级文本对话开发工具' + LineEnding +
    '保留旧 TextGame 的 TreeView + 六页签 + 模态属性/脚本弹窗体系，' + LineEnding +
    '并升级为中文视觉界面、语法高亮、成员补全、参数提示、语法检测与深浅主题。',
    mtInformation, [mbOK], 0);
end;

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = 0 then Exit;
  if ssCtrl in Shift then
  begin
    case Key of
      Ord('N'): begin MenuItemFileNewClick(Sender); Key := 0; end;
      Ord('O'): begin MenuItemFileOpenClick(Sender); Key := 0; end;
      Ord('S'): begin MenuItemFileSaveClick(Sender); Key := 0; end;
      Ord('P'): begin ShowQuickJump; Key := 0; end;
    end;
    Exit;
  end;
  case Key of
    VK_F5: begin MenuItemCompileValidateClick(Sender); Key := 0; end;
    VK_F6: begin MenuItemCompileScriptClick(Sender); Key := 0; end;
    VK_F9: begin LaunchRunner; Key := 0; end;
  end;
end;

procedure TMainForm.UpdateFormCaption;
var
  s: string;
begin
  if FHasProject and (FProject <> nil) then
  begin
    s := 'Z Context 对话引擎编辑器 - ' + LclText(FProject.Title);
    if FProjectDir <> '' then
      s := s + ' [' + ExtractFileName(ExcludeTrailingPathDelimiter(string(FProjectDir))) + ']';
    if FDirty then
      s := s + ' *';
  end
  else
    s := 'Z Context 对话引擎编辑器';
  Caption := s;
  if Assigned(LblProjectInfo) then
    UpdateProjectVisuals;
end;

procedure TMainForm.ClearContextSels;
var
  i: Integer;
begin
  if FContextSels <> nil then
  begin
    for i := 0 to FContextSels.Count - 1 do
      TObject(FContextSels[i]).Free;
    FContextSels.Clear;
  end;
end;

procedure TMainForm.ClearTaskSels;
var
  i: Integer;
begin
  if FTaskSels <> nil then
  begin
    for i := 0 to FTaskSels.Count - 1 do
      TObject(FTaskSels[i]).Free;
    FTaskSels.Clear;
  end;
end;

procedure TMainForm.LoadModuleInfo;
begin
  if not Assigned(EdTitle) then
    Exit;
  FLoadingModule := True;
  try
    if FHasProject and (FProject <> nil) then
    begin
      EdTitle.Text := LclText(FProject.Title);
      EdPrefix.Text := LclText(FProject.StateFilePrefix);
      EdAuthor.Text := LclText(FProject.Author);
      EdWeb.Text := LclText(FProject.Web);
      MemoWelcome.Lines.Assign(FProject.Welcome);
      ChkLicenseActivated.Checked := FProject.LicenseActivated;
      EdLicenseTitle.Text := LclText(FProject.LicenseTitle);
      MemoLicenseText.Lines.Assign(FProject.LicenseText);
    end
    else
    begin
      EdTitle.Text := '';
      EdPrefix.Text := '';
      EdAuthor.Text := '';
      EdWeb.Text := '';
      MemoWelcome.Lines.Clear;
      ChkLicenseActivated.Checked := False;
      EdLicenseTitle.Text := '';
      MemoLicenseText.Lines.Clear;
    end;
  finally
    FLoadingModule := False;
  end;
end;

procedure TMainForm.ApplyModuleInfo;
begin
  if FLoadingModule or not FHasProject or (FProject = nil) or not Assigned(EdTitle) then
    Exit;
  FProject.Title := U8Text(EdTitle.Text);
  FProject.StateFilePrefix := U8Text(EdPrefix.Text);
  FProject.Author := U8Text(EdAuthor.Text);
  FProject.Web := U8Text(EdWeb.Text);
  FProject.Welcome.Assign(MemoWelcome.Lines);
  FProject.LicenseActivated := ChkLicenseActivated.Checked;
  FProject.LicenseTitle := U8Text(EdLicenseTitle.Text);
  FProject.LicenseText.Assign(MemoLicenseText.Lines);
end;

procedure TMainForm.ClearProjectState;
begin
  FHasProject := False;
  FDirty := False;
  FContextNode := nil;
  FTaskNode := nil;
  FNumber := nil;
  FCodeIdx := -1;
  FResName := '';
  FLoadingTree := True;
  try
    if Assigned(TreeContext) then
      TreeContext.Items.Clear;
    if Assigned(TreeTask) then
      TreeTask.Items.Clear;
    ClearContextSels;
    ClearTaskSels;
    if Assigned(FNumberView) then
      FNumberView.Clear;
    if Assigned(ListNumbers) then
      ListNumbers.Items.Clear;
    if Assigned(ListCode) then
      ListCode.Items.Clear;
    if Assigned(ListResources) then
      ListResources.Items.Clear;
    if Assigned(ListContextPreview) then ListContextPreview.Items.Clear;
    if Assigned(EditorContextScript) then EditorContextScript.Lines.Clear;
    if Assigned(MemoTaskPreview) then MemoTaskPreview.Lines.Clear;
    if Assigned(MemoNumberPreview) then MemoNumberPreview.Lines.Clear;
    if Assigned(MemoCodePreview) then MemoCodePreview.Lines.Clear;
    if Assigned(MemoResourcePreview) then MemoResourcePreview.Lines.Clear;
  finally
    FLoadingTree := False;
  end;
  FProject.Free;
  FProject := nil;
  FProjectDir := '';
  LoadModuleInfo;
  UpdateFormCaption;
end;

{ ============================== previews ================================= }

procedure TMainForm.UpdateContextPreview;

  procedure AddRow(const AField, AValue: string);
  var
    li: TListItem;
  begin
    li := ListContextPreview.Items.Add;
    li.Caption := AField;
    li.SubItems.Add(AValue);
  end;

var
  n: TV2Node;
  cls: string;
  i: Integer;
begin
  if not Assigned(ListContextPreview) then Exit;
  ListContextPreview.Items.BeginUpdate;
  try
    ListContextPreview.Items.Clear;
    if Assigned(EditorContextScript) then
      EditorContextScript.Lines.Clear;
    n := FContextNode;
    if (not FHasProject) or (FProject = nil) or (n = nil) then
    begin
      LblContextPreview.Caption := '上下文节点预览';
      LblContextMeta.Caption := '未选中上下文节点';
      LblContextStatus.Caption := '';
      LblContextSummary.Caption := '在左侧树中选择节点；右侧上方显示结构字段，下方显示该节点脚本。双击或右键可打开非模态属性/脚本窗口。';
      if Assigned(LblContextScriptHeader) then
        LblContextScriptHeader.Caption := '节点脚本（只读预览）';
      Exit;
    end;
    cls := string(n.Cls);
    LblContextPreview.Caption := '上下文节点预览';
    LblContextMeta.Caption := TypeClassLabel(cls) + '  ·  路径 ' + LclText(PathOfNodeIn(FProject, n)) +
      '  ·  ID ' + IntToStr(n.ID);
    LblContextStatus.Caption := cls;
    LblContextStatus.Font.Color := clNavy;
    LblContextSummary.Caption := '显示文本：' + FirstLineOf(LclText(n.Text)) + '  ·  双击节点打开非模态属性与脚本窗口，可多开参照。';
    AddRow('路径', string(PathOfNodeIn(FProject, n)));
    AddRow('类型 Class', cls);
    AddRow('ID', IntToStr(n.ID));
    AddRow('文本 Text', LclText(n.Text));
    AddRow('Expanded', BoolToStr(n.Expanded, True));
    if SameText(cls, 'Root') then
      AddRow('入口 Entry', LclText(n.Entry))
    else if SameText(cls, 'Interactive') then
    begin
      AddRow('标题可见 VisibledTitle', BoolToStr(n.VisibledTitle, True));
      AddRow('触发信息 PrintTriggerInfo', BoolToStr(n.PrintTriggerInfo, True));
      AddRow('可见文本索引 ActiveOriginTextIndex', IntToStr(n.ActiveOriginTextIndex));
      for i := 0 to n.OriginText.Count - 1 do
        AddRow('正文 OriginText[' + IntToStr(i + 1) + ']', LclText(n.OriginText[i]));
    end
    else if SameText(cls, 'InteractiveSub') then
    begin
      AddRow('详情 Detail', LclText(n.Detail));
      AddRow('跳转 Jump', LclText(n.Jump));
      AddRow('弹窗跳转 UsesPopupJump', BoolToStr(n.UsesPopupJump, True));
      AddRow('计划跳转 UsedPlanJump', BoolToStr(n.UsedPlanJump, True));
      AddRow('计划跳转索引 ActivePlanIndex', IntToStr(n.ActivePlanIndex));
      AddRow('可见 Visible', BoolToStr(n.Visible, True));
      AddRow('无可见时生效', BoolToStr(n.NoVisibleTimeCanShowEffect, True));
      AddRow('关联任务进度 ID', IntToStr(n.LinkTaskProgress));
      for i := 0 to n.PlanJumpTable.Count - 1 do
        AddRow('计划跳转表 PlanJumpTable[' + IntToStr(i + 1) + ']', LclText(n.PlanJumpTable[i]));
    end
    else if IsPopupBackClass(cls) then
      AddRow('可见 Visible', BoolToStr(n.Visible, True))
    else if SameText(cls, 'Introduce') then
      AddRow('引导目标 introduceNode', LclText(n.IntroduceNode));
    if n.Script <> nil then
    begin
      AddRow('脚本 Active', BoolToStr(n.Script.Active, True));
      AddRow('脚本 SymbolName', LclText(n.Script.SymbolName));
      if Assigned(EditorContextScript) then
        EditorContextScript.Lines.Assign(n.Script.Code);
      if Assigned(LblContextScriptHeader) then
      begin
        if Trim(LclText(n.Script.SymbolName)) <> '' then
          LblContextScriptHeader.Caption := '节点脚本（只读预览） · ' + LclText(n.Script.SymbolName)
        else if (n.Script.Code.Count > 0) and (Trim(string(n.Script.Code.Text)) <> '') then
          LblContextScriptHeader.Caption := '节点脚本（只读预览）'
        else
          LblContextScriptHeader.Caption := '节点脚本（只读预览） · 该节点无脚本内容';
      end;
    end
    else if Assigned(LblContextScriptHeader) then
      LblContextScriptHeader.Caption := '节点脚本（只读预览） · 该节点没有脚本';
  finally
    ListContextPreview.Items.EndUpdate;
  end;
end;
procedure TMainForm.UpdateTaskPreview;
var
  sl: TStringList;
  t: TV2Task;
  i: Integer;
  isClock: Boolean;
  badge: string;
  color: TColor;
begin
  if not Assigned(MemoTaskPreview) then Exit;
  t := FTaskNode;
  if (not FHasProject) or (FProject = nil) or (t = nil) then
  begin
    MemoTaskPreview.Lines.Clear;
    PnlTaskBadge.Color := MakeEditorPalette(FEditorDark).SurfaceAlt;
    LblTaskBadge.Caption := '—';
    LblTaskBadge.Font.Color := MakeEditorPalette(FEditorDark).TextMuted;
    LblTaskPreview.Caption := '任务预览';
    LblTaskMeta.Caption := '未选中任务';
    LblTaskStatus.Caption := '';
    LblTaskSummary.Caption := '在左侧任务树中选择任务；双击或点击“编辑属性”打开弹窗。';
    Exit;
  end;
  sl := TStringList.Create;
  try
    isClock := Pos('CLOCK', UpperCase(string(t.Cls))) > 0;
    if isClock then
    begin
      badge := '时';
      color := RGBColor(37, 99, 235);
    end
    else
    begin
      badge := '任';
      color := RGBColor(13, 148, 136);
    end;
    PnlTaskBadge.Color := color;
    LblTaskBadge.Caption := badge;
    LblTaskBadge.Font.Color := clWhite;
    LblTaskPreview.Caption := '任务预览';
    LblTaskMeta.Caption := LclText(t.Cls) + '  ·  路径 ' + LclText(PathOfTaskIn(FProject, t)) +
      '  ·  ID ' + IntToStr(t.ID);
    LblTaskStatus.Caption := BoolToStr(t.EnabledTimer, '计时已启用', '计时未启用');
    LblTaskStatus.Font.Color := color;
    LblTaskSummary.Caption := '任务名称：' + FirstLineOf(LclText(t.Name)) +
      '  ·  双击任务打开属性与脚本弹窗';
    sl.Add('路径: ' + string(PathOfTaskIn(FProject, t)));
    sl.Add('类 Class: ' + LclText(t.Cls));
    sl.Add('ID: ' + IntToStr(t.ID));
    sl.Add('名称 Name: ' + LclText(t.Name));
    sl.Add('标记 Flag: ' + LclText(t.Flag));
    sl.Add('状态信息 StateInformation: ' + LclText(t.StateInformation));
    sl.Add('Visible=' + BoolToStr(t.Visible, True) +
      ' Extracted=' + BoolToStr(t.Extracted, True) +
      ' Silence=' + BoolToStr(t.Silence, True));
    sl.Add('StateOpened=' + BoolToStr(t.StateOpened, True) +
      ' StateFinished=' + BoolToStr(t.StateFinished, True) +
      ' EnabledTimer=' + BoolToStr(t.EnabledTimer, True));
    sl.Add('TriggerCycle=' + FloatToStr(t.TriggerCycle) +
      ' UsedTime=' + FloatToStr(t.UsedTime));
    sl.Add('');
    sl.Add('任务文本 Text:');
    sl.Add(LclText(t.Text));
    sl.Add('');
    sl.Add('描述 Description:');
    for i := 0 to t.Description.Count - 1 do
      sl.Add('  ' + LclText(t.Description[i]));
    if t.Script <> nil then
    begin
      sl.Add('');
      sl.Add('脚本 Active=' + BoolToStr(t.Script.Active, True) +
        ' SymbolName=' + LclText(t.Script.SymbolName));
      for i := 0 to t.Script.Code.Count - 1 do
        sl.Add('  ' + LclText(t.Script.Code[i]));
    end;
    MemoTaskPreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.UpdateNumberPreview;
var
  sl: TStringList;
  n: TV2Number;
  i: Integer;
  P: TEditorPalette;
begin
  if not Assigned(MemoNumberPreview) then Exit;
  sl := TStringList.Create;
  try
    P := MakeEditorPalette(FEditorDark);
    n := FNumber;
    if (not FHasProject) or (FProject = nil) or (n = nil) then
    begin
      MemoNumberPreview.Lines.Clear;
      PnlNumberBadge.Color := P.SurfaceAlt;
      LblNumberBadge.Caption := '—';
      LblNumberBadge.Font.Color := P.TextMuted;
      LblNumberPreview.Caption := '数值模块预览';
      LblNumberMeta.Caption := '未选中数值模块';
      LblNumberStatus.Caption := '';
      LblNumberSummary.Caption := '在左侧列表中选择数值模块；双击或点击“编辑属性”打开弹窗。';
      Exit;
    end;
    PnlNumberBadge.Color := RGBColor(234, 88, 12);
    LblNumberBadge.Caption := '数';
    LblNumberBadge.Font.Color := clWhite;
    LblNumberPreview.Caption := '数值模块预览';
    LblNumberMeta.Caption := '符号 ' + LclText(n.SymbolName) +
      '  ·  初值 ' + VarToStr(n.Origin) + ' → 当前 ' + VarToStr(n.Current);
    if (n.Script <> nil) and n.Script.Active then
    begin
      LblNumberStatus.Caption := '脚本启用';
      LblNumberStatus.Font.Color := P.Success;
    end
    else
    begin
      LblNumberStatus.Caption := '脚本未启用';
      LblNumberStatus.Font.Color := P.TextMuted;
    end;
    LblNumberSummary.Caption := '显示名称：' + FirstLineOf(LclText(n.Name)) +
      '  ·  双击列表项打开属性与脚本弹窗';
    sl.Add('符号名 SymbolName: ' + LclText(n.SymbolName));
    sl.Add('显示名称 Name: ' + LclText(n.Name));
    sl.Add('初值 Origin: ' + VarToStr(n.Origin));
    sl.Add('当前值 Current: ' + VarToStr(n.Current));
    sl.Add('');
    sl.Add('说明 Description:');
    sl.Add(LclText(n.Description));
    sl.Add('');
    sl.Add('详细说明 DetailDescription:');
    sl.Add(LclText(n.DetailDescription));
    if n.Script <> nil then
    begin
      sl.Add('');
      sl.Add('脚本 Active=' + BoolToStr(n.Script.Active, True) +
        ' SymbolName=' + LclText(n.Script.SymbolName));
      for i := 0 to n.Script.Code.Count - 1 do
        sl.Add('  ' + LclText(n.Script.Code[i]));
    end;
    MemoNumberPreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.UpdateCodePreview;
var
  sl: TStringList;
  u: TV2ScriptUnit;
  i: Integer;
  P: TEditorPalette;
begin
  if not Assigned(MemoCodePreview) then Exit;
  P := MakeEditorPalette(FEditorDark);
  if (not FHasProject) or (FProject = nil) or (FCodeIdx < 0) or
     (FCodeIdx >= FProject.ScriptUnits.Count) then
  begin
    MemoCodePreview.Lines.Clear;
    PnlCodeBadge.Color := P.SurfaceAlt;
    LblCodeBadge.Caption := '—';
    LblCodeBadge.Font.Color := P.TextMuted;
    LblCodePreview.Caption := '脚本库单元预览';
    LblCodeMeta.Caption := '未选中脚本库单元';
    LblCodeStatus.Caption := '';
    LblCodeSummary.Caption := '脚本库 = 项目公共 PascalScript 单元，供节点 / 任务 / 数值脚本通过 uses 引用并调用其中函数。在左侧选择或新建脚本库单元；双击打开代码编辑器。';
    Exit;
  end;
  u := TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]);
  PnlCodeBadge.Color := RGBColor(79, 70, 229);
  LblCodeBadge.Caption := '码';
  LblCodeBadge.Font.Color := clWhite;
  LblCodePreview.Caption := '脚本库单元预览';
  LblCodeMeta.Caption := '单元名称：' + LclText(u.Name) + '  ·  ' + IntToStr(u.Source.Count) + ' 行源码';
  LblCodeStatus.Caption := 'PascalScript';
  LblCodeStatus.Font.Color := P.Info;
  LblCodeSummary.Caption := '脚本库 = 公共脚本单元，可被节点 / 任务 / 数值脚本引用并共享函数；双击列表项打开编辑器。';
  sl := TStringList.Create;
  try
    sl.Add('// 脚本库单元：' + LclText(u.Name) + '（Z.PascalScript）');
    sl.Add('');
    for i := 0 to u.Source.Count - 1 do
      sl.Add(LclText(u.Source[i]));
    MemoCodePreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

function FormatMediaTime(ASeconds: Double): string;
var
  total: Integer;
  h, m, s: Integer;
begin
  if ASeconds < 0 then ASeconds := 0;
  total := Round(ASeconds);
  h := total div 3600;
  m := (total mod 3600) div 60;
  s := total mod 60;
  if h > 0 then
    Result := Format('%d:%.2d:%.2d', [h, m, s])
  else
    Result := Format('%.2d:%.2d', [m, s]);
end;

function NormalizeExtList(const AText: string): string;
var
  i: Integer;
  tok, cur, done: string;

  procedure Flush;
  var
    e: string;
    rest: string;
  begin
    e := LowerCase(Trim(cur));
    cur := '';
    if e = '' then Exit;
    while Pos(',', e) > 0 do
    begin
      rest := Copy(e, Pos(',', e) + 1, MaxInt);
      e := Copy(e, 1, Pos(',', e) - 1);
      if (e <> '') and (e[1] <> '.') then e := '.' + e;
      if (done = '') then done := e else done := done + ';' + e;
      e := rest;
    end;
    if e = '' then Exit;
    if e[1] <> '.' then e := '.' + e;
    if Pos(';' + e + ';', ';' + done + ';') > 0 then Exit;
    if done = '' then done := e else done := done + ';' + e;
  end;

begin
  done := '';
  cur := '';
  for i := 1 to Length(AText) do
  begin
    if AText[i] in [';', '|', ' ', #9, #13, #10] then
      Flush
    else
      cur := cur + AText[i];
  end;
  Flush;
  Result := done;
end;

function JsonText(obj: TJSONObject; const AKey, ADefault: string): string;
var
  d: TJSONData;
begin
  Result := ADefault;
  if obj = nil then Exit;
  d := obj.Find(AKey);
  if d <> nil then
    Result := d.AsString;
end;

function JsonExtText(obj: TJSONObject): string;
var
  d: TJSONData;
  i: Integer;
begin
  Result := '';
  if obj = nil then Exit;
  d := obj.Find('ext');
  if d = nil then
    d := obj.Find('extensions');
  if d = nil then Exit;
  if d is TJSONArray then
  begin
    for i := 0 to TJSONArray(d).Count - 1 do
    begin
      if Result <> '' then Result := Result + ';';
      Result := Result + TJSONArray(d).Items[i].AsString;
    end;
  end
  else
    Result := d.AsString;
end;

procedure TMainForm.LoadExternalEditors;
var
  data, ed: TJSONData;
  item: TJSONObject;
  arr: TJSONArray;
  i: Integer;
  exts, nm, cmd, args: string;

  procedure AddConfigFile(const APath: string);
  var
    j: Integer;
    fs: TFileStream;
  begin
    if not FileExists(APath) then Exit;
    data := nil;
    try
      try
        data := nil;
        if not FileExists(APath) then Exit;
        fs := TFileStream.Create(APath, fmOpenRead or fmShareDenyNone);
        try
          data := GetJSON(fs);
        finally
          fs.Free;
        end;
        if (data = nil) or (not (data is TJSONObject)) then Exit;
        ed := TJSONObject(data).Find('editors');
        if not (ed is TJSONArray) then Exit;
        arr := TJSONArray(ed);
        for j := 0 to arr.Count - 1 do
        begin
          if not (arr.Items[j] is TJSONObject) then Continue;
          item := TJSONObject(arr.Items[j]);
          exts := NormalizeExtList(JsonExtText(item));
          nm := Trim(JsonText(item, 'name', ''));
          cmd := Trim(JsonText(item, 'command', ''));
          args := JsonText(item, 'args', '');
          if (exts = '') or (cmd = '') then Continue;
          if nm = '' then nm := ExtractFileName(cmd);
          SetLength(FExternalEditors, Length(FExternalEditors) + 1);
          FExternalEditors[High(FExternalEditors)].Exts := exts;
          FExternalEditors[High(FExternalEditors)].Name := nm;
          FExternalEditors[High(FExternalEditors)].Command := cmd;
          FExternalEditors[High(FExternalEditors)].Args := args;
        end;
      except
        on E: Exception do
          LogLine('外部编辑器配置解析失败：' + APath + ' — ' + E.Message);
      end;
    finally
      data.Free;
    end;
  end;

begin
  SetLength(FExternalEditors, 0);
  AddConfigFile(IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'editors.json');
  if FHasProject and (FProjectDir <> '') then
    AddConfigFile(ExcludeTrailingPathDelimiter(string(FProjectDir)) + PathDelim + 'editors.json');
end;

function TMainForm.FindExternalEditorIndex(const AName: string): Integer;
var
  i: Integer;
  ext, list: string;
begin
  Result := -1;
  ext := LowerCase(ExtractFileExt(AName));
  if ext = '' then Exit;
  for i := High(FExternalEditors) downto 0 do
  begin
    list := ';' + FExternalEditors[i].Exts + ';';
    if Pos(';' + ext + ';', list) > 0 then
      Exit(i);
  end;
end;

function TMainForm.LaunchExternalEditor(AIndex: Integer): Boolean;
var
  args, cmd: string;
  r: NativeUInt;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= Length(FExternalEditors)) then Exit;
  if (FResPreviewPath = '') or (not FileExists(FResPreviewPath)) then
  begin
    SetStatus('资源文件不存在，无法打开外部编辑器');
    Exit;
  end;
  cmd := FExternalEditors[AIndex].Command;
  args := FExternalEditors[AIndex].Args;
  if Trim(args) = '' then args := '"{file}"';
  args := StringReplace(args, '{file}', FResPreviewPath, [rfReplaceAll]);
  args := StringReplace(args, '%1', FResPreviewPath, [rfReplaceAll]);
  r := ShellExecuteW(0, 'open', PWideChar(WideString(cmd)),
    PWideChar(WideString(args)), nil, SW_SHOWNORMAL);
  Result := r > 32;
  if Result then
  begin
    LblResourceStatus.Caption := '已用外部编辑器打开：' + FExternalEditors[AIndex].Name;
    LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).Success;
    LogLine('外部编辑器：' + FExternalEditors[AIndex].Name + ' → ' + FResPreviewPath);
  end
  else
  begin
    LblResourceStatus.Caption := '无法启动外部编辑器：' + FExternalEditors[AIndex].Name;
    LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).Danger;
  end;
end;

procedure TMainForm.StopResourceMedia;
begin
  if Assigned(TimerResourceMedia) then TimerResourceMedia.Enabled := False;
  if FResMedia <> nil then FResMedia.Reset;
  FResDragging := False;
  FResZoom := 1.0;
  FResPanX := 0;
  FResPanY := 0;
  FResSeekUpdating := True;
  if Assigned(TrackBarResourceSeek) then TrackBarResourceSeek.Position := 0;
  FResSeekUpdating := False;
end;

procedure TMainForm.LayoutResourcePlayBar;
var
  W, xStop, xTrack, xTime, trackW, extW: Integer;
begin
  if not Assigned(PanelResourcePlayBar) then Exit;
  W := PanelResourcePlayBar.ClientWidth;
  if W < 360 then W := 360;
  extW := 132;
  if W < 620 then extW := 104;
  if Assigned(BtnResourceExternal) then
  begin
    BtnResourceExternal.Width := extW;
    BtnResourceExternal.Left := W - extW - 12;
    BtnResourceExternal.Top := 9;
    BtnResourceExternal.Height := 36;
  end;
  if (FResMedia <> nil) and (FResMedia.Kind = cmkImage) then
  begin
    if Assigned(BtnResourceZoomOut) then begin BtnResourceZoomOut.Left := 12; BtnResourceZoomOut.Top := 9; BtnResourceZoomOut.Width := 44; BtnResourceZoomOut.Height := 36; end;
    if Assigned(BtnResourcePlay) then begin BtnResourcePlay.Left := 62; BtnResourcePlay.Top := 9; BtnResourcePlay.Width := 104; BtnResourcePlay.Height := 36; end;
    if Assigned(BtnResourceStop) then begin BtnResourceStop.Left := 172; BtnResourceStop.Top := 9; BtnResourceStop.Width := 64; BtnResourceStop.Height := 36; end;
    if Assigned(BtnResourceZoomIn) then begin BtnResourceZoomIn.Left := 242; BtnResourceZoomIn.Top := 9; BtnResourceZoomIn.Width := 44; BtnResourceZoomIn.Height := 36; end;
    if Assigned(LblResourceTime) then begin LblResourceTime.Left := 298; LblResourceTime.Top := 17; LblResourceTime.Width := 86; end;
    Exit;
  end;
  if Assigned(BtnResourcePlay) then begin BtnResourcePlay.Left := 12; BtnResourcePlay.Top := 9; BtnResourcePlay.Width := 122; BtnResourcePlay.Height := 36; end;
  if Assigned(BtnResourceStop) then begin BtnResourceStop.Left := 140; BtnResourceStop.Top := 9; BtnResourceStop.Width := 92; BtnResourceStop.Height := 36; end;
  xStop := 140;
  xTrack := 140 + 92 + 10;
  xTime := BtnResourceExternal.Left - 8 - 118;
  if Assigned(LblResourceTime) then
  begin
    LblResourceTime.Left := xTime;
    LblResourceTime.Top := 17;
    LblResourceTime.Width := 118;
  end;
  trackW := xTime - 10 - xTrack;
  if trackW < 60 then trackW := 60;
  if Assigned(TrackBarResourceSeek) then
  begin
    TrackBarResourceSeek.Left := xTrack;
    TrackBarResourceSeek.Top := 10;
    TrackBarResourceSeek.Width := trackW;
    TrackBarResourceSeek.Height := 34;
  end;
end;

procedure TMainForm.UpdateResourcePlayBar;
var
  playCaption: string;
  dur, pos: Double;
  frac, pct: Integer;
  cw, ch: Integer;
  fitScale: Double;
begin
  if (FResMedia = nil) or not Assigned(PanelResourcePlayBar) then Exit;
  if FResMedia.Kind = cmkImage then
  begin
    if Assigned(BtnResourcePlay) then begin BtnResourcePlay.Visible := True; BtnResourcePlay.Enabled := True; BtnResourcePlay.Caption := '适应窗口'; end;
    if Assigned(BtnResourceStop) then begin BtnResourceStop.Visible := True; BtnResourceStop.Caption := '1:1'; end;
    if Assigned(BtnResourceZoomOut) then BtnResourceZoomOut.Visible := True;
    if Assigned(BtnResourceZoomIn) then BtnResourceZoomIn.Visible := True;
    if Assigned(TrackBarResourceSeek) then TrackBarResourceSeek.Visible := False;
    if Assigned(LblResourceTime) then
    begin
      LblResourceTime.Visible := True;
      cw := 1; ch := 1;
      if Assigned(PaintResourceMedia) then
      begin
        cw := PaintResourceMedia.ClientWidth;
        ch := PaintResourceMedia.ClientHeight;
        if cw < 1 then cw := 1;
        if ch < 1 then ch := 1;
      end;
      fitScale := 1.0;
      if (FResMedia.Image.Width > 0) and (FResMedia.Image.Height > 0) then
      begin
        fitScale := cw / FResMedia.Image.Width;
        if ch / FResMedia.Image.Height < fitScale then fitScale := ch / FResMedia.Image.Height;
        pct := Round(fitScale * FResZoom * 100);
        LblResourceTime.Caption := '缩放 ' + IntToStr(pct) + '%';
      end
      else
        LblResourceTime.Caption := '';
    end;
    if Assigned(BtnResourceExternal) then
      BtnResourceExternal.Caption := '外部打开';
    Exit;
  end;
  if Assigned(BtnResourceZoomOut) then BtnResourceZoomOut.Visible := False;
  if Assigned(BtnResourceZoomIn) then BtnResourceZoomIn.Visible := False;
  if (FResMedia.Kind = cmkAudio) or (FResMedia.Kind = cmkVideo) then
  begin
    dur := FResMedia.DurationSeconds;
    pos := FResMedia.PositionSeconds;
    if pos < 0 then pos := 0;
    if pos > dur then pos := dur;
    if Assigned(BtnResourcePlay) then
    begin
      BtnResourcePlay.Visible := True;
      BtnResourcePlay.Enabled := FResMedia.PlaybackAvailable;
      if FResMedia.IsPlaying then
        playCaption := '⏸ 暂停'
      else if (dur > 0) and (pos >= dur - 0.05) then
        playCaption := '▶ 重播'
      else
        playCaption := '▶ 播放';
      BtnResourcePlay.Caption := playCaption;
    end;
    if Assigned(BtnResourceStop) then
    begin
      BtnResourceStop.Visible := True;
      BtnResourceStop.Caption := '■ 停止';
    end;
    if Assigned(TrackBarResourceSeek) then
    begin
      TrackBarResourceSeek.Visible := True;
      if dur > 0 then frac := Round(pos / dur * 1000) else frac := 0;
      if frac < 0 then frac := 0;
      if frac > 1000 then frac := 1000;
      FResSeekUpdating := True;
      TrackBarResourceSeek.Position := frac;
      FResSeekUpdating := False;
    end;
    if Assigned(LblResourceTime) then
    begin
      LblResourceTime.Visible := True;
      LblResourceTime.Caption := FormatMediaTime(pos) + ' / ' + FormatMediaTime(dur);
    end;
    if Assigned(BtnResourceExternal) then
      BtnResourceExternal.Caption := '外部打开';
  end;
end;

procedure TMainForm.FitResourceImage;
begin
  FResZoom := 1.0;
  FResPanX := 0;
  FResPanY := 0;
  FResDragging := False;
  if Assigned(PaintResourceMedia) then PaintResourceMedia.Invalidate;
  UpdateResourcePlayBar;
end;

procedure TMainForm.UpdateResourcePreview;
var
  sl: TStringList;
  path: string;
  fs: TFileStream;
  size: Int64;
  buf: string;
  n: Integer;
  P: TEditorPalette;
  hasFile: Boolean;
  ext, errText, summary, hintText: string;
  ok: Boolean;
  idx: Integer;
  clStage: TColor;

  procedure PrepareMediaSurface;
  begin
    PanelResourceMedia.Visible := True;
    PanelResourceMedia.Align := alClient;
    PanelResourceMedia.Color := clStage;
    PanelResourcePlayBar.Parent := PanelResourceMedia;
    PanelResourcePlayBar.Align := alBottom;
    PanelResourcePlayBar.Height := 54;
    PanelResourcePlayBar.Visible := True;
    PanelResourcePlayBar.Color := P.SurfaceAlt;
    MemoResourcePreview.Visible := False;
    MemoResourcePreview.Lines.Clear;
  end;

  procedure ShowMediaHint(const AText: string; AIsError: Boolean);
  begin
    PrepareMediaSurface;
    PaintResourceMedia.Visible := False;
    LblResourceMediaHint.Left := 0;
    LblResourceMediaHint.Top := 0;
    LblResourceMediaHint.Align := alClient;
    LblResourceMediaHint.Visible := True;
    LblResourceMediaHint.WordWrap := True;
    LblResourceMediaHint.Font.Height := -15;
    if AIsError then
      LblResourceMediaHint.Font.Color := RGBColor(252, 165, 165)
    else
      LblResourceMediaHint.Font.Color := RGBColor(203, 213, 225);
    LblResourceMediaHint.Caption := AText;
    if Assigned(BtnResourcePlay) then BtnResourcePlay.Visible := False;
    if Assigned(BtnResourceStop) then BtnResourceStop.Visible := False;
    if Assigned(TrackBarResourceSeek) then TrackBarResourceSeek.Visible := False;
    if Assigned(LblResourceTime) then LblResourceTime.Visible := False;
    if Assigned(BtnResourceZoomOut) then BtnResourceZoomOut.Visible := False;
    if Assigned(BtnResourceZoomIn) then BtnResourceZoomIn.Visible := False;
    if Assigned(BtnResourceExternal) then
    begin
      BtnResourceExternal.Visible := True;
      BtnResourceExternal.Left := PanelResourcePlayBar.ClientWidth - BtnResourceExternal.Width - 12;
      BtnResourceExternal.Top := 9;
    end;
  end;

begin
  if not Assigned(MemoResourcePreview) then Exit;
  P := MakeEditorPalette(FEditorDark);
  StopResourceMedia;
  clStage := RGBColor(15, 23, 42);
  FResPreviewPath := '';
  FResExternalIndex := -1;
  if Assigned(PanelResourceMedia) then PanelResourceMedia.Visible := False;
  if Assigned(PaintResourceMedia) then
  begin
    PaintResourceMedia.Visible := False;
    PaintResourceMedia.Tag := 0;
  end;
  if Assigned(LblResourceMediaHint) then LblResourceMediaHint.Visible := False;
  if Assigned(PanelResourcePlayBar) then PanelResourcePlayBar.Visible := False;
  if Assigned(MemoResourcePreview) then
  begin
    MemoResourcePreview.Visible := True;
    MemoResourcePreview.Lines.Clear;
  end;
  if (not FHasProject) or (FProject = nil) or (FResName = '') then
  begin
    PnlResourceBadge.Color := P.SurfaceAlt;
    LblResourceBadge.Caption := '—';
    LblResourceBadge.Font.Color := P.TextMuted;
    LblResourcePreview.Caption := '资源文件预览';
    LblResourceMeta.Caption := '未选中资源文件';
    LblResourceStatus.Caption := '';
    LblResourceSummary.Caption := '在左侧列表中选择资源：图片/音频/视频实时预览，文本直接查看内容，其他特殊数据可接入外部编辑器。';
    Exit;
  end;
  sl := TStringList.Create;
  try
    path := string(FProjectDir) + 'resources' + PathDelim + string(FResName);
    hasFile := FileExists(path);
    ext := LowerCase(ExtractFileExt(string(FResName)));
    if hasFile then
    begin
      FResPreviewPath := path;
      FResExternalIndex := FindExternalEditorIndex(string(FResName));
      PnlResourceBadge.Color := RGBColor(14, 116, 144);
      LblResourceBadge.Caption := '资';
      LblResourceStatus.Caption := '资源存在';
      LblResourceStatus.Font.Color := P.Success;
    end
    else
    begin
      PnlResourceBadge.Color := P.Danger;
      LblResourceBadge.Caption := '缺';
      LblResourceStatus.Caption := '资源缺失';
      LblResourceStatus.Font.Color := P.Danger;
    end;
    LblResourceBadge.Font.Color := clWhite;
    LblResourcePreview.Caption := '资源文件预览';
    LblResourceMeta.Caption := 'resources/' + LclText(FResName);

    if not hasFile then
    begin
      MemoResourcePreview.Visible := True;
      MemoResourcePreview.Lines.Clear;
      MemoResourcePreview.Lines.Add('资源文件缺失：resources/' + LclText(FResName));
      MemoResourcePreview.Lines.Add('');
      MemoResourcePreview.Lines.Add('请确认文件位于工程的 resources 目录中，或通过“添加资源”重新引入。');
      LblResourceSummary.Caption := '缺失资源 · 请检查 resources/' + LclText(FResName) + ' 是否存在';
      Exit;
    end;

    try
      fs := TFileStream.Create(path, fmOpenRead or fmShareDenyWrite);
      try
        size := fs.Size;
      finally
        fs.Free;
      end;
    except
      size := 0;
    end;

    if IsImageResourceName(string(FResName)) then
    begin
      ok := FResMedia.OpenImage(path, errText);
      if not ok then
      begin
        LblResourceStatus.Caption := '图片无法解码';
        LblResourceStatus.Font.Color := P.Danger;
        LblResourceSummary.Caption := '图片资源 · ' + IntToStr(size) + ' 字节';
        hintText := '图片无法预览' + LineEnding + errText + LineEnding + LineEnding +
          '可点击右下角“外部打开”使用其他图片工具查看。';
        ShowMediaHint(hintText, True);
        Exit;
      end;
      PrepareMediaSurface;
      PaintResourceMedia.Visible := True;
      LblResourceMediaHint.Visible := False;
      FResZoom := 1.0;
      FResPanX := 0;
      FResPanY := 0;
      LblResourceStatus.Caption := '图片预览';
      LblResourceStatus.Font.Color := P.Success;
      LblResourceSummary.Caption := '图片资源 · ' + IntToStr(FResMedia.Image.Width) + '×' +
        IntToStr(FResMedia.Image.Height) + ' · 滚轮缩放，按住拖动平移 · ' +
        IntToStr(size) + ' 字节';
      LayoutResourcePlayBar;
      UpdateResourcePlayBar;
      PaintResourceMedia.Invalidate;
      LogLine('资源预览：图片 ' + LclText(FResName));
      Exit;
    end;

    if IsAudioResourceName(string(FResName)) then
    begin
      ok := FResMedia.OpenAudio(path, errText);
      if not ok then
      begin
        LblResourceStatus.Caption := '音频无法预览';
        LblResourceStatus.Font.Color := P.Danger;
        LblResourceSummary.Caption := '音频资源 · ' + IntToStr(size) + ' 字节';
        hintText := '音频无法在当前内嵌播放器中解码（' + ext + '）' + LineEnding + errText +
          LineEnding + LineEnding + '可点击右下角“外部打开”交给系统或已配置的音频工具。';
        ShowMediaHint(hintText, True);
        Exit;
      end;
      PrepareMediaSurface;
      PaintResourceMedia.Visible := True;
      LblResourceMediaHint.Visible := False;
      TimerResourceMedia.Enabled := True;
      if FResMedia.PlaybackAvailable then
      begin
        LblResourceStatus.Caption := '音频预览';
        LblResourceStatus.Font.Color := P.Success;
        summary := '音频资源 · ' + FormatMediaTime(FResMedia.DurationSeconds);
        if FResMedia.WaveInfoText <> '' then
          summary := summary + ' · ' + FResMedia.WaveInfoText;
        summary := summary + ' · 点击播放试听，点击波形或拖动进度条定位';
      end
      else
      begin
        LblResourceStatus.Caption := '音频预览（无音频输出设备）';
        LblResourceStatus.Font.Color := P.Warning;
        summary := '音频资源 · ' + FormatMediaTime(FResMedia.DurationSeconds);
        if FResMedia.WaveInfoText <> '' then
          summary := summary + ' · ' + FResMedia.WaveInfoText;
        summary := summary + ' · 当前环境无音频输出设备，仅预览波形；可点击“外部打开”用外部工具试听';
      end;
      LblResourceSummary.Caption := summary;
      LayoutResourcePlayBar;
      UpdateResourcePlayBar;
      PaintResourceMedia.Invalidate;
      LogLine('资源预览：音频 ' + LclText(FResName));
      Exit;
    end;

    if IsVideoResourceName(string(FResName)) then
    begin
      ok := FResMedia.OpenVideo(path, errText);
      if not ok then
      begin
        LblResourceStatus.Caption := '视频无法预览';
        LblResourceStatus.Font.Color := P.Danger;
        LblResourceSummary.Caption := '视频资源 · ' + IntToStr(size) + ' 字节';
        hintText := '视频无法用 MediaKit 原生解码（' + ext + '）' + LineEnding + errText +
          LineEnding + LineEnding + '当前内嵌播放器支持 MP4 / MKV（H.264 / H.265）。' +
          LineEnding + '可点击右下角“外部打开”使用系统播放器或已配置的外部编辑器。';
        ShowMediaHint(hintText, True);
        Exit;
      end;
      PrepareMediaSurface;
      PaintResourceMedia.Visible := True;
      LblResourceMediaHint.Visible := False;
      TimerResourceMedia.Enabled := True;
      LblResourceStatus.Caption := '视频预览';
      LblResourceStatus.Font.Color := P.Success;
      LblResourceSummary.Caption := '视频资源 · ' + FResMedia.BackendLabel + ' · ' +
        FormatMediaTime(FResMedia.DurationSeconds) + ' · 点击播放/暂停，拖动进度条定位';
      LayoutResourcePlayBar;
      UpdateResourcePlayBar;
      PaintResourceMedia.Invalidate;
      LogLine('资源预览：视频 ' + LclText(FResName));
      Exit;
    end;

    if IsTextResourceName(string(FResName)) then
    begin
      MemoResourcePreview.Visible := True;
      MemoResourcePreview.Lines.Clear;
      try
        if size > 262144 then
          n := 262144
        else
          n := Integer(size);
        if n > 0 then
        begin
          fs := TFileStream.Create(path, fmOpenRead or fmShareDenyWrite);
          try
            SetLength(buf, n);
            fs.ReadBuffer(buf[1], n);
          finally
            fs.Free;
          end;
          sl.Text := buf;
          MemoResourcePreview.Lines.Assign(sl);
          if size > 262144 then
          begin
            MemoResourcePreview.Lines.Add('');
            MemoResourcePreview.Lines.Add('…… 文件较大，仅显示前 256 KB 内容 ……');
          end;
        end;
      except
        on E: Exception do
        begin
          MemoResourcePreview.Lines.Clear;
          MemoResourcePreview.Lines.Add('文本读取失败：' + E.Message);
        end;
      end;
      LblResourceStatus.Caption := '文本内容';
      LblResourceStatus.Font.Color := P.Success;
      LblResourceSummary.Caption := '文本资源 · 直接查看文件内容 · ' + IntToStr(size) + ' 字节';
      Exit;
    end;

    // Special / unknown data: use a user-configured external editor if present.
    LblResourceStatus.Caption := '特殊数据';
    if FResExternalIndex >= 0 then
    begin
      LblResourceStatus.Font.Color := P.Success;
      LblResourceSummary.Caption := '特殊数据资源 · 已匹配外部编辑器：' +
        FExternalEditors[FResExternalIndex].Name + ' · ' + IntToStr(size) + ' 字节';
      hintText := '特殊数据文件（' + ext + '）' + LineEnding +
        '已配置专用编辑器：' + FExternalEditors[FResExternalIndex].Name + LineEnding + LineEnding +
        '点击右下角“用外部编辑器打开”，或双击左侧资源列表启动。';
      ShowMediaHint(hintText, False);
      if Assigned(BtnResourceExternal) then
        BtnResourceExternal.Caption := '用外部编辑器打开';
      PanelResourcePlayBar.Visible := True;
      LayoutResourcePlayBar;
    end
    else
    begin
      LblResourceStatus.Font.Color := P.Warning;
      LblResourceSummary.Caption := '特殊数据资源 · 尚未配置专用编辑器 · ' + IntToStr(size) + ' 字节';
      hintText := '特殊数据文件（' + ext + '）' + LineEnding +
        '当前没有内置查看器，也尚未配置专用外部编辑器。' + LineEnding + LineEnding +
        '可在工程根目录或编辑器同目录创建 editors.json 注册：' + LineEnding +
        '{ "editors": [ { "ext": "' + ext + '", "name": "我的编辑器", ' +
        '"command": "Path\\Editor.exe", "args": "\"{file}\"" } ] }' + LineEnding +
        '点击右下角“外部打开”也可尝试交给系统默认程序。';
      ShowMediaHint(hintText, False);
      if Assigned(BtnResourceExternal) then
        BtnResourceExternal.Caption := '外部打开';
      PanelResourcePlayBar.Visible := True;
      LayoutResourcePlayBar;
    end;
    LogLine('资源预览：特殊数据 ' + LclText(FResName));
  finally
    sl.Free;
  end;
end;

procedure TMainForm.BtnResourcePlayClick(Sender: TObject);
var
  errText: string;
begin
  if FResMedia = nil then Exit;
  if FResMedia.Kind = cmkImage then
  begin
    FitResourceImage;
    Exit;
  end;
  if (FResMedia.Kind = cmkAudio) or (FResMedia.Kind = cmkVideo) then
  begin
    if FResMedia.IsPlaying then
    begin
      FResMedia.Pause;
      LblResourceStatus.Caption := '已暂停';
      LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).TextMuted;
    end
    else if FResMedia.Play(errText) then
    begin
      LblResourceStatus.Caption := '正在播放…';
      LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).Success;
      TimerResourceMedia.Enabled := True;
    end
    else
    begin
      LblResourceStatus.Caption := '播放失败：' + errText;
      LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).Danger;
    end;
    UpdateResourcePlayBar;
    PaintResourceMedia.Invalidate;
    Exit;
  end;
  if FResPreviewPath <> '' then
    BtnResourceExternalClick(Sender);
end;

procedure TMainForm.BtnResourceStopClick(Sender: TObject);
var
  cw, ch: Integer;
  fitScale: Double;
begin
  if FResMedia = nil then Exit;
  if FResMedia.Kind = cmkImage then
  begin
    cw := PaintResourceMedia.ClientWidth;
    ch := PaintResourceMedia.ClientHeight;
    fitScale := 1.0;
    if (FResMedia.Image.Width > 0) and (FResMedia.Image.Height > 0) and (cw > 0) and (ch > 0) then
    begin
      fitScale := cw / FResMedia.Image.Width;
      if ch / FResMedia.Image.Height < fitScale then fitScale := ch / FResMedia.Image.Height;
      if fitScale > 0 then
        FResZoom := 1.0 / fitScale;
    end;
    FResPanX := 0;
    FResPanY := 0;
    if Assigned(PaintResourceMedia) then PaintResourceMedia.Invalidate;
    UpdateResourcePlayBar;
    Exit;
  end;
  FResMedia.Stop;
  UpdateResourcePlayBar;
  if Assigned(PaintResourceMedia) then PaintResourceMedia.Invalidate;
  if LblResourceStatus <> nil then
  begin
    LblResourceStatus.Caption := '已停止播放';
    LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).TextMuted;
  end;
end;

procedure TMainForm.BtnResourceZoomInClick(Sender: TObject);
begin
  if (FResMedia = nil) or (FResMedia.Kind <> cmkImage) then Exit;
  FResZoom := FResZoom * 1.25;
  if FResZoom > 16 then FResZoom := 16;
  PaintResourceMedia.Invalidate;
  UpdateResourcePlayBar;
end;

procedure TMainForm.BtnResourceZoomOutClick(Sender: TObject);
begin
  if (FResMedia = nil) or (FResMedia.Kind <> cmkImage) then Exit;
  FResZoom := FResZoom / 1.25;
  if FResZoom < 0.2 then FResZoom := 0.2;
  if FResZoom < 1.0 then
  begin
    FResPanX := 0;
    FResPanY := 0;
  end;
  PaintResourceMedia.Invalidate;
  UpdateResourcePlayBar;
end;

procedure TMainForm.BtnResourceExternalClick(Sender: TObject);
begin
  if FResPreviewPath = '' then
  begin
    if LblResourceStatus <> nil then
      LblResourceStatus.Caption := '没有可打开的资源文件';
    Exit;
  end;
  if not FileExists(FResPreviewPath) then
  begin
    if LblResourceStatus <> nil then
    begin
      LblResourceStatus.Caption := '资源文件不存在';
      LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).Danger;
    end;
    Exit;
  end;
  if FResExternalIndex >= 0 then
  begin
    if LaunchExternalEditor(FResExternalIndex) then
      UpdateResourcePlayBar;
    Exit;
  end;
  if OpenDocument(FResPreviewPath) then
  begin
    LblResourceStatus.Caption := '已用系统默认程序打开';
    LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).Success;
  end
  else
  begin
    LblResourceStatus.Caption := '无法调用系统默认程序';
    LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).Danger;
  end;
end;

procedure TMainForm.ResourceMediaPaint(Sender: TObject);
var
  C: TCanvas;
  W, H, i, barCount, bw, gap, x, y, centerY, halfH, playedBars: Integer;
  P: TEditorPalette;
  fitScale, scale, frac: Double;
  dw, dh, left, top: Integer;
  r, dst: TRect;
  peak, amp: Single;
  s: string;
begin
  if (not Assigned(PaintResourceMedia)) or (FResMedia = nil) then Exit;
  C := PaintResourceMedia.Canvas;
  P := MakeEditorPalette(FEditorDark);
  W := PaintResourceMedia.ClientWidth;
  H := PaintResourceMedia.ClientHeight;
  if (W <= 0) or (H <= 0) then Exit;

  if FResMedia.Kind = cmkImage then
  begin
    C.Brush.Color := RGBColor(15, 23, 42);
    C.FillRect(0, 0, W, H);
    if (FResMedia.Image.Width <= 0) or (FResMedia.Image.Height <= 0) then Exit;
    fitScale := W / FResMedia.Image.Width;
    if H / FResMedia.Image.Height < fitScale then fitScale := H / FResMedia.Image.Height;
    scale := fitScale * FResZoom;
    dw := Max(1, Round(FResMedia.Image.Width * scale));
    dh := Max(1, Round(FResMedia.Image.Height * scale));
    left := (W - dw) div 2 + FResPanX;
    top := (H - dh) div 2 + FResPanY;
    if not FResDragging and (dw > W) then
    begin
      if left > 0 then left := 0;
      if left + dw < W then left := W - dw;
    end;
    if not FResDragging and (dh > H) then
    begin
      if top > 0 then top := 0;
      if top + dh < H then top := H - dh;
    end;
    r := Rect(left, top, left + dw, top + dh);
    C.StretchDraw(r, FResMedia.Image.Graphic);
    // 细边线让图片边界在深色舞台上更清晰。
    C.Pen.Color := RGBColor(51, 65, 85);
    C.Pen.Style := psSolid;
    C.Brush.Style := bsClear;
    C.Rectangle(r);
    C.Brush.Style := bsSolid;
    Exit;
  end;

  if FResMedia.Kind = cmkAudio then
  begin
    C.Brush.Color := RGBColor(15, 23, 42);
    C.FillRect(0, 0, W, H);
    // 顶部信息区
    C.Brush.Style := bsSolid;
    C.Brush.Color := RGBColor(30, 58, 95);
    C.Pen.Style := psClear;
    C.Ellipse(24, 22, 68, 66);
    C.Pen.Style := psSolid;
    C.Font.Color := RGBColor(125, 211, 252);
    C.Font.Height := -28;
    C.Font.Style := [fsBold];
    C.TextOut(38, 27, '♪');
    C.Font.Style := [];
    C.Font.Height := -18;
    C.Font.Color := RGBColor(241, 245, 249);
    s := LclText(FResName);
    if Length(s) > 46 then s := Copy(s, 1, 45) + '…';
    C.TextOut(82, 24, s);
    s := UpperCase(StringReplace(ExtractFileExt(string(FResName)), '.', '', [])) +
      '  ·  ' + FormatMediaTime(FResMedia.DurationSeconds);
    if FResMedia.WaveInfoText <> '' then
      s := s + '  ·  ' + FResMedia.WaveInfoText;
    C.Font.Height := -13;
    C.Font.Color := RGBColor(148, 163, 184);
    C.TextOut(83, 49, s);
    if FResMedia.IsPlaying then
    begin
      C.Font.Color := RGBColor(52, 211, 153);
      C.Font.Height := -13;
      C.TextOut(Max(83, W - 120), 49, '● 播放中');
    end
    else if not FResMedia.PlaybackAvailable then
    begin
      C.Font.Color := RGBColor(251, 191, 36);
      C.Font.Height := -13;
      s := '无音频输出设备 · 仅波形预览';
      C.TextOut(Max(83, W - C.TextWidth(s) - 24), 49, s);
    end;

    // 波形区
    centerY := H div 2 + 22;
    halfH := Max(28, Min(70, (H - 160) div 2));
    if halfH < 24 then halfH := 24;
    C.Pen.Style := psSolid;
    C.Pen.Color := RGBColor(30, 41, 59);
    C.Line(32, centerY, W - 32, centerY);
    barCount := FResMedia.WavePeakCount;
    if barCount <= 0 then barCount := 72;
    frac := 0;
    if FResMedia.DurationSeconds > 0 then
      frac := FResMedia.PositionSeconds / FResMedia.DurationSeconds;
    if frac < 0 then frac := 0;
    if frac > 1 then frac := 1;
    playedBars := Round(frac * barCount);
    gap := 2;
    bw := (W - 64) div barCount - gap;
    if bw < 2 then
    begin
      gap := 1;
      bw := (W - 64) div barCount - gap;
      if bw < 1 then bw := 1;
    end;
    for i := 0 to barCount - 1 do
    begin
      if FResMedia.WavePeakCount > 0 then
        peak := FResMedia.WavePeak(i)
      else
      begin
        // 无 PCM 峰值的压缩音频：用稳定的等化器条带示意。
        peak := 0.18 + 0.55 * Abs(Sin(i * 0.37 + 0.4)) * Abs(Cos(i * 0.11 + 0.2));
      end;
      if peak < 0.04 then peak := 0.04;
      amp := peak * halfH;
      x := 32 + i * (bw + gap);
      if i < playedBars then
        C.Brush.Color := RGBColor(56, 189, 248)
      else
        C.Brush.Color := RGBColor(71, 85, 105);
      C.FillRect(x, centerY - Round(amp), x + bw, centerY + Round(amp));
    end;
    // 播放游标
    x := 32 + Round(frac * (W - 64));
    C.Pen.Color := RGBColor(248, 250, 252);
    C.Pen.Width := 1;
    C.Line(x, centerY - halfH - 8, x, centerY + halfH + 8);
    C.Font.Color := RGBColor(148, 163, 184);
    C.Font.Height := -12;
    C.TextOut(32, H - 30, '点击波形或拖动下方进度条定位');
    Exit;
  end;

  if FResMedia.Kind = cmkVideo then
  begin
    C.Brush.Color := clBlack;
    C.FillRect(0, 0, W, H);
    if FResMedia.FrameValid and (FResMedia.FrameBitmap.Width > 0) and
       (FResMedia.FrameBitmap.Height > 0) then
    begin
      r := Rect(0, 0, W, H);
      if Int64(W) * FResMedia.FrameBitmap.Height > Int64(H) * FResMedia.FrameBitmap.Width then
      begin
        dst.Left := (W - (H * FResMedia.FrameBitmap.Width div FResMedia.FrameBitmap.Height)) div 2;
        dst.Top := 0;
        dst.Right := dst.Left + (H * FResMedia.FrameBitmap.Width div FResMedia.FrameBitmap.Height);
        dst.Bottom := H;
      end
      else
      begin
        dst.Left := 0;
        dst.Top := (H - (W * FResMedia.FrameBitmap.Height div FResMedia.FrameBitmap.Width)) div 2;
        dst.Right := W;
        dst.Bottom := dst.Top + (W * FResMedia.FrameBitmap.Height div FResMedia.FrameBitmap.Width);
      end;
      C.StretchDraw(dst, FResMedia.FrameBitmap);
    end
    else
    begin
      C.Font.Color := RGBColor(148, 163, 184);
      C.Font.Height := -16;
      s := '点击“播放”开始 ' + FResMedia.BackendLabel + ' 预览';
      C.TextOut((W - C.TextWidth(s)) div 2, H div 2 - 10, s);
    end;
    // 角落提示
    C.Font.Color := RGBColor(148, 163, 184);
    C.Font.Height := -12;
    s := FResMedia.BackendLabel + '  ·  点击画面播放/暂停';
    if C.TextWidth(s) < W - 24 then
      C.TextOut(12, H - 24, s);
    Exit;
  end;
end;

procedure TMainForm.ResourceMediaMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  frac: Double;
begin
  if (FResMedia = nil) or (Button <> mbLeft) then Exit;
  if FResMedia.Kind = cmkImage then
  begin
    FResDragging := True;
    FResDragStartX := X;
    FResDragStartY := Y;
    FResPanStartX := FResPanX;
    FResPanStartY := FResPanY;
  end
  else if FResMedia.Kind = cmkVideo then
  begin
    BtnResourcePlayClick(nil);
  end
  else if FResMedia.Kind = cmkAudio then
  begin
    if PaintResourceMedia.ClientWidth > 64 then
    begin
      frac := (X - 32) / (PaintResourceMedia.ClientWidth - 64);
      if frac < 0 then frac := 0;
      if frac > 1 then frac := 1;
      FResMedia.SeekFraction(frac);
      UpdateResourcePlayBar;
      PaintResourceMedia.Invalidate;
    end;
  end;
end;

procedure TMainForm.ResourceMediaMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Integer);
begin
  if (FResMedia = nil) or (FResMedia.Kind <> cmkImage) or (not FResDragging) then Exit;
  FResPanX := FResPanStartX + (X - FResDragStartX);
  FResPanY := FResPanStartY + (Y - FResDragStartY);
  PaintResourceMedia.Invalidate;
end;

procedure TMainForm.ResourceMediaMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
    FResDragging := False;
end;

procedure TMainForm.ResourceMediaMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
begin
  if (FResMedia = nil) or (FResMedia.Kind <> cmkImage) then Exit;
  if WheelDelta > 0 then
    FResZoom := FResZoom * 1.15
  else
    FResZoom := FResZoom / 1.15;
  if FResZoom > 16 then FResZoom := 16;
  if FResZoom < 0.2 then FResZoom := 0.2;
  if FResZoom <= 1.0 then
  begin
    FResPanX := 0;
    FResPanY := 0;
  end;
  PaintResourceMedia.Invalidate;
  UpdateResourcePlayBar;
  Handled := True;
end;

procedure TMainForm.ResourceSeekChange(Sender: TObject);
begin
  if FResSeekUpdating or (FResMedia = nil) or not Assigned(TrackBarResourceSeek) then Exit;
  if (FResMedia.Kind <> cmkAudio) and (FResMedia.Kind <> cmkVideo) then Exit;
  FResMedia.SeekFraction(TrackBarResourceSeek.Position / 1000.0);
  UpdateResourcePlayBar;
  if Assigned(PaintResourceMedia) then PaintResourceMedia.Invalidate;
end;

procedure TMainForm.TimerResourceMediaTimer(Sender: TObject);
var
  wasPlaying: Boolean;
begin
  if FResMedia = nil then
  begin
    if Assigned(TimerResourceMedia) then TimerResourceMedia.Enabled := False;
    Exit;
  end;
  if (FResMedia.Kind <> cmkAudio) and (FResMedia.Kind <> cmkVideo) then Exit;
  wasPlaying := FResMedia.IsPlaying;
  FResMedia.Update;
  if wasPlaying and (not FResMedia.IsPlaying) and Assigned(LblResourceStatus) and
     (LblResourceStatus.Caption = '正在播放…') then
  begin
    LblResourceStatus.Caption := '播放结束';
    LblResourceStatus.Font.Color := MakeEditorPalette(FEditorDark).TextMuted;
  end;
  UpdateResourcePlayBar;
  if Assigned(PaintResourceMedia) then PaintResourceMedia.Invalidate;
end;

procedure TMainForm.ResourceListDblClick(Sender: TObject);
begin
  if FResName = '' then Exit;
  if FResExternalIndex >= 0 then
  begin
    LaunchExternalEditor(FResExternalIndex);
    Exit;
  end;
  if (FResMedia <> nil) and ((FResMedia.Kind = cmkAudio) or (FResMedia.Kind = cmkVideo)) then
  begin
    BtnResourcePlayClick(nil);
    Exit;
  end;
  if (FResMedia <> nil) and (FResMedia.Kind = cmkNone) and (FResPreviewPath <> '') and
     FileExists(FResPreviewPath) then
    BtnResourceExternalClick(nil);
end;

function TMainForm.ContextCaption(N: TV2Node): string;
var
  cls, t: string;
  target: TV2Node;
begin
  cls := string(N.Cls);
  Result := '(' + cls + ') ' + LclText(N.Text);
  if SameText(cls, 'InteractiveSub') then
  begin
    if N.Detail <> '' then
      Result := Result + ' [' + LclText(N.Detail) + ']';
    if N.Jump <> '' then
    begin
      target := FindNodeByPath(FProject, N.Jump);
      if target <> nil then
        t := LclText(target.Text)
      else
        t := LclText(N.Jump);
      if Length(t) > 30 then
        t := Copy(t, 1, 30) + '…';
      if N.UsesPopupJump then
        Result := Result + ' <popup jump ' + t + '>'
      else if N.UsedPlanJump then
        Result := Result + ' <jump plan table: index = ' + IntToStr(N.ActivePlanIndex) + '>'
      else
        Result := Result + ' <jump ' + t + '>';
    end;
  end
  else if SameText(cls, 'Introduce') and (N.IntroduceNode <> '') then
  begin
    target := FindNodeByPath(FProject, N.IntroduceNode);
    if target <> nil then
      t := LclText(target.Text)
    else
      t := LclText(N.IntroduceNode);
    if Length(t) > 30 then
      t := Copy(t, 1, 30) + '…';
    Result := Result + '  -= Introduce ' + t + ' =-';
  end;
end;

function TMainForm.TaskCaption(T: TV2Task): string;
begin
  Result := '(' + LclText(T.Cls) + ') ' + LclText(T.Name);
end;

procedure TMainForm.AddContextTree(ParentItem: TTreeNode; N: TV2Node; Depth: Integer);
var
  sel: TContextSel;
  tn: TTreeNode;
  i: Integer;
begin
  sel := TContextSel.Create;
  sel.Node := N;
  FContextSels.Add(sel);
  if ParentItem = nil then
    tn := TreeContext.Items.AddObject(nil, ContextCaption(N), sel)
  else
    tn := TreeContext.Items.AddChildObject(ParentItem, ContextCaption(N), sel);
  tn.ImageIndex := TypeClassIcon(string(N.Cls));
  tn.SelectedIndex := tn.ImageIndex;
  for i := 0 to N.Children.Count - 1 do
    AddContextTree(tn, TV2Node(N.Children[i]), Depth + 1);
  if (Depth = 0) or N.Expanded then
    tn.Expand(False);
end;

function TMainForm.FindContextItem(N: TV2Node): TTreeNode;
var
  i: Integer;
begin
  Result := nil;
  if N = nil then Exit;
  for i := 0 to TreeContext.Items.Count - 1 do
    if (TreeContext.Items[i].Data <> nil) and
       (TContextSel(TreeContext.Items[i].Data).Node = N) then
      Exit(TreeContext.Items[i]);
end;

procedure TMainForm.RebuildContextTree;
var
  tn: TTreeNode;
begin
  FLoadingTree := True;
  try
    TreeContext.Items.BeginUpdate;
    try
      TreeContext.Items.Clear;
      ClearContextSels;
      if FHasProject and (FProject <> nil) and (FProject.Root <> nil) then
        AddContextTree(nil, FProject.Root, 0);
      tn := FindContextItem(FContextNode);
      if (tn = nil) and FHasProject and (FProject <> nil) then
        tn := FindContextItem(FProject.Root);
      if tn <> nil then
      begin
        TreeContext.Selected := tn;
        FContextNode := TContextSel(tn.Data).Node;
        tn.MakeVisible;
      end
      else
        FContextNode := nil;
    finally
      TreeContext.Items.EndUpdate;
    end;
  finally
    FLoadingTree := False;
  end;
  UpdateContextPreview;
end;

procedure TMainForm.AddTaskTree(ParentItem: TTreeNode; T: TV2Task; Depth: Integer);
var
  sel: TTaskSel;
  tn: TTreeNode;
  i: Integer;
begin
  sel := TTaskSel.Create;
  sel.Task := T;
  FTaskSels.Add(sel);
  if ParentItem = nil then
    tn := TreeTask.Items.AddObject(nil, TaskCaption(T), sel)
  else
    tn := TreeTask.Items.AddChildObject(ParentItem, TaskCaption(T), sel);
  tn.ImageIndex := TaskIcon(Pos('CLOCK', UpperCase(LclText(T.Cls))) > 0);
  tn.SelectedIndex := tn.ImageIndex;
  for i := 0 to T.Children.Count - 1 do
    AddTaskTree(tn, TV2Task(T.Children[i]), Depth + 1);
  if Depth = 0 then
    tn.Expand(False);
end;

function TMainForm.FindTaskItem(T: TV2Task): TTreeNode;
var
  i: Integer;
begin
  Result := nil;
  if T = nil then Exit;
  for i := 0 to TreeTask.Items.Count - 1 do
    if (TreeTask.Items[i].Data <> nil) and
       (TTaskSel(TreeTask.Items[i].Data).Task = T) then
      Exit(TreeTask.Items[i]);
end;

procedure TMainForm.RebuildTaskTree;
var
  tn: TTreeNode;
begin
  FLoadingTree := True;
  try
    TreeTask.Items.BeginUpdate;
    try
      TreeTask.Items.Clear;
      ClearTaskSels;
      if FHasProject and (FProject <> nil) and (FProject.TaskRoot <> nil) then
        AddTaskTree(nil, FProject.TaskRoot, 0);
      tn := FindTaskItem(FTaskNode);
      if (tn = nil) and FHasProject and (FProject <> nil) then
        tn := FindTaskItem(FProject.TaskRoot);
      if tn <> nil then
      begin
        TreeTask.Selected := tn;
        FTaskNode := TTaskSel(tn.Data).Task;
        tn.MakeVisible;
      end
      else
        FTaskNode := nil;
    finally
      TreeTask.Items.EndUpdate;
    end;
  finally
    FLoadingTree := False;
  end;
  UpdateTaskPreview;
end;

procedure TMainForm.DrawZTreeItem(Sender: TCustomTreeView; Node: TTreeNode;
  var DefaultDraw: Boolean; AIsTask: Boolean);
var
  P: TEditorPalette;
  n: TV2Node;
  t: TV2Task;
  cls: string;
  txtColor: TColor;
  fstyle: TFontStyles;
  row, expRect, selRect: TRect;
  cx, cy, ix, iy, tx, ty: Integer;
  isSel: Boolean;
begin
  DefaultDraw := False;
  if (Sender = nil) or (Node = nil) then Exit;
  P := MakeEditorPalette(FEditorDark);
  txtColor := P.Text;
  fstyle := [];
  cls := '';
  if not AIsTask then
  begin
    if (Node.Data <> nil) and (TObject(Node.Data) is TContextSel) then
    begin
      n := TContextSel(Node.Data).Node;
      if n <> nil then
      begin
        cls := string(n.Cls);
        if SameText(cls, 'Root') then
        begin
          txtColor := TypeClassColorEx(cls, FEditorDark);
          fstyle := [fsBold];
        end
        else if SameText(cls, 'Interactive') then
        begin
          txtColor := TypeClassColorEx(cls, FEditorDark);
          fstyle := [fsBold];
        end
        else if SameText(cls, 'InteractiveSub') then
        begin
          if n.UsesPopupJump then
          begin
            txtColor := P.Danger;
            fstyle := [fsBold];
          end
          else if n.UsedPlanJump then
          begin
            txtColor := P.Info;
            fstyle := [fsBold];
          end
          else
            txtColor := TypeClassColorEx(cls, FEditorDark);
        end
        else if SameText(cls, 'Container') then
        begin
          txtColor := TypeClassColorEx(cls, FEditorDark);
          fstyle := [fsBold];
        end
        else if SameText(cls, 'Introduce') then
        begin
          txtColor := TypeClassColorEx(cls, FEditorDark);
          fstyle := [fsItalic];
        end
        else
          txtColor := TypeClassColorEx(cls, FEditorDark);
      end;
    end;
  end
  else if (Node.Data <> nil) and (TObject(Node.Data) is TTaskSel) then
  begin
    t := TTaskSel(Node.Data).Task;
    if t <> nil then
    begin
      cls := LclText(t.Cls);
      if SameText(cls, '!Base') then
      begin
        txtColor := TaskAccentColor(False, FEditorDark);
        fstyle := [fsBold];
      end
      else if Pos('CLOCK', UpperCase(cls)) > 0 then
        txtColor := TaskAccentColor(True, FEditorDark);
    end;
  end;

  Sender.Canvas.Brush.Style := bsSolid;
  Sender.Canvas.Brush.Color := P.Bg;
  row := Node.DisplayRect(False);
  Sender.Canvas.FillRect(row);

  isSel := Node.Selected or Node.MultiSelected;
  if isSel then
  begin
    selRect := Rect(row.Left + 4, row.Top + 1, row.Right - 4, row.Bottom - 1);
    if selRect.Right > Sender.ClientWidth - 4 then
      selRect.Right := Sender.ClientWidth - 4;
    if selRect.Right > selRect.Left + 4 then
      DrawRoundedBox(Sender.Canvas, selRect, 6, P.AccentSoft, P.AccentSoft);
  end;

  if Node.HasChildren then
  begin
    expRect := Node.DisplayExpandSignRect;
    if (expRect.Right > expRect.Left) and (expRect.Bottom > expRect.Top) then
    begin
      cx := (expRect.Left + expRect.Right) div 2;
      cy := (expRect.Top + expRect.Bottom) div 2;
      Sender.Canvas.Pen.Style := psSolid;
      Sender.Canvas.Pen.Width := 1;
      Sender.Canvas.Pen.Color := P.TextMuted;
      if Node.Expanded then
      begin
        Sender.Canvas.MoveTo(cx - 4, cy - 2);
        Sender.Canvas.LineTo(cx, cy + 2);
        Sender.Canvas.LineTo(cx + 4, cy - 2);
      end
      else
      begin
        Sender.Canvas.MoveTo(cx - 2, cy - 4);
        Sender.Canvas.LineTo(cx + 2, cy);
        Sender.Canvas.LineTo(cx - 2, cy + 4);
      end;
    end;
  end;

  if (Sender.Images <> nil) and (Node.ImageIndex >= 0) and
     (Node.ImageIndex < Sender.Images.Count) then
  begin
    ix := Node.DisplayIconLeft;
    iy := row.Top + (row.Height - Sender.Images.Height) div 2;
    Sender.Images.Draw(Sender.Canvas, ix, iy, Node.ImageIndex);
  end;

  Sender.Canvas.Font.Assign(Sender.Font);
  Sender.Canvas.Font.Style := fstyle;
  Sender.Canvas.Font.Color := txtColor;
  Sender.Canvas.Brush.Style := bsClear;
  tx := Node.DisplayTextLeft;
  ty := row.Top + (row.Height - Sender.Canvas.TextHeight(Node.Text)) div 2;
  if tx < 0 then tx := 0;
  Sender.Canvas.TextOut(tx, ty, Node.Text);
end;

procedure TMainForm.ContextTreeCustomDraw(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  DrawZTreeItem(Sender, Node, DefaultDraw, False);
end;

procedure TMainForm.TaskTreeCustomDraw(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  DrawZTreeItem(Sender, Node, DefaultDraw, True);
end;

{ ============================== list building ============================= }

procedure TMainForm.RebuildNumberList;
var
  i, idx: Integer;
  n: TV2Number;
  item: TListItem;
  filter: string;
  hay: string;
  scriptTag: string;
begin
  if not Assigned(ListNumbers) then Exit;
  FLoadingLists := True;
  try
    ListNumbers.Items.BeginUpdate;
    try
      ListNumbers.Items.Clear;
      FNumberView.Clear;
      if FHasProject and (FProject <> nil) then
      begin
        filter := LowerCase(Trim(EdNumberFilter.Text));
        for i := 0 to FProject.Numbers.Count - 1 do
        begin
          n := TV2Number(FProject.Numbers[i]);
          hay := LowerCase(LclText(n.Name) + ' ' + LclText(n.SymbolName) + ' ' +
            LclText(n.Description));
          if (filter <> '') and (Pos(filter, hay) = 0) then
            Continue;
          item := ListNumbers.Items.Add;
          item.ImageIndex := EditorIconNumber;
          item.Caption := LclText(n.Name);
          item.SubItems.Add(LclText(n.SymbolName));
          if n.Script <> nil then
          begin
            if n.Script.Active then
              scriptTag := 'Active'
            else
              scriptTag := '-';
            if Trim(LclText(n.Script.SymbolName)) <> '' then
              scriptTag := scriptTag + ' / ' + Trim(LclText(n.Script.SymbolName));
          end
          else
            scriptTag := '-';
          item.SubItems.Add(scriptTag);
          item.SubItems.Add(FirstLineOf(LclText(n.Description)));
          FNumberView.Add(n);
        end;
      end;
      idx := -1;
      if FNumber <> nil then
        for i := 0 to FNumberView.Count - 1 do
          if FNumberView[i] = FNumber then
          begin
            idx := i;
            Break;
          end;
      if idx >= 0 then
      begin
        ListNumbers.ItemIndex := idx;
        ListNumbers.Items[idx].Selected := True;
      end
      else
        FNumber := nil;
    finally
      ListNumbers.Items.EndUpdate;
    end;
  finally
    FLoadingLists := False;
  end;
  UpdateNumberPreview;
end;

procedure TMainForm.RebuildCodeList;
var
  i, idx: Integer;
  u: TV2ScriptUnit;
  item: TListItem;
begin
  if not Assigned(ListCode) then Exit;
  FLoadingLists := True;
  try
    ListCode.Items.BeginUpdate;
    try
      ListCode.Items.Clear;
      if FHasProject and (FProject <> nil) then
      begin
        for i := 0 to FProject.ScriptUnits.Count - 1 do
        begin
          u := TV2ScriptUnit(FProject.ScriptUnits[i]);
          item := ListCode.Items.Add;
          item.ImageIndex := EditorIconScript;
          item.Caption := LclText(u.Name);
          item.SubItems.Add('Z.PascalScript');
          item.SubItems.Add(IntToStr(u.Source.Count));
        end;
      end;
      if (FCodeIdx >= 0) and (FCodeIdx < ListCode.Items.Count) then
      begin
        ListCode.ItemIndex := FCodeIdx;
        ListCode.Items[FCodeIdx].Selected := True;
      end
      else
        FCodeIdx := -1;
    finally
      ListCode.Items.EndUpdate;
    end;
  finally
    FLoadingLists := False;
  end;
  UpdateCodePreview;
end;

procedure TMainForm.RebuildResourceList;
var
  i, idx: Integer;
  item: TListItem;
  path: string;
  rn: string;
begin
  if not Assigned(ListResources) then Exit;
  FLoadingLists := True;
  try
    ListResources.Items.BeginUpdate;
    try
      ListResources.Items.Clear;
      idx := -1;
      if FHasProject and (FProject <> nil) then
      begin
        for i := 0 to FProject.ResourceNames.Count - 1 do
        begin
          rn := LclText(UTF8String(FProject.ResourceNames[i]));
          path := string(FProjectDir) + 'resources' + PathDelim + rn;
          item := ListResources.Items.Add;
          item.Caption := rn;
          if FileExists(path) then
          begin
            item.ImageIndex := EditorIconResource;
            item.SubItems.Add('存在');
          end
          else
          begin
            item.ImageIndex := EditorIconWarning;
            item.SubItems.Add('缺失');
          end;
          item.SubItems.Add('resources/' + rn);
          if (Length(FResName) > 0) and SameText(string(FResName), rn) then
            idx := i;
        end;
      end;
      if idx >= 0 then
      begin
        ListResources.ItemIndex := idx;
        ListResources.Items[idx].Selected := True;
      end
      else if FResName <> '' then
      begin
        FResName := '';
      end;
    finally
      ListResources.Items.EndUpdate;
    end;
  finally
    FLoadingLists := False;
  end;
  UpdateResourcePreview;
end;

procedure TMainForm.RebuildAll;
begin
  RebuildContextTree;
  RebuildTaskTree;
  RebuildNumberList;
  RebuildCodeList;
  RebuildResourceList;
  UpdateContextPreview;
  UpdateTaskPreview;
  UpdateNumberPreview;
  UpdateCodePreview;
  UpdateResourcePreview;
  UpdateFormCaption;
end;

{ ============================== selections =============================== }

procedure TMainForm.SelectContextNode(N: TV2Node);
var
  tn, parentNode: TTreeNode;
begin
  FContextNode := N;
  tn := FindContextItem(N);
  if tn <> nil then
  begin
    FLoadingTree := True;
    try
      parentNode := tn.Parent;
      while parentNode <> nil do
      begin
        parentNode.Expand(False);
        parentNode := parentNode.Parent;
      end;
      TreeContext.Selected := tn;
      tn.MakeVisible;
    finally
      FLoadingTree := False;
    end;
  end;
  UpdateContextPreview;
end;

procedure TMainForm.SelectTaskNode(T: TV2Task);
var
  tn, parentNode: TTreeNode;
begin
  FTaskNode := T;
  tn := FindTaskItem(T);
  if tn <> nil then
  begin
    FLoadingTree := True;
    try
      parentNode := tn.Parent;
      while parentNode <> nil do
      begin
        parentNode.Expand(False);
        parentNode := parentNode.Parent;
      end;
      TreeTask.Selected := tn;
      tn.MakeVisible;
    finally
      FLoadingTree := False;
    end;
  end;
  UpdateTaskPreview;
end;

procedure TMainForm.SelectNumberPtr(Num: TV2Number);
begin
  FNumber := Num;
  RebuildNumberList;
end;

procedure TMainForm.SelectCodeIndex(Idx: Integer);
begin
  FCodeIdx := Idx;
  RebuildCodeList;
end;

function QuickSearchLines(ALines: TStrings; AMaxLines: Integer): string;
var
  i, n: Integer;
begin
  Result := '';
  if ALines = nil then
    Exit;
  n := ALines.Count;
  if (AMaxLines > 0) and (n > AMaxLines) then
    n := AMaxLines;
  for i := 0 to n - 1 do
  begin
    if i > 0 then
      Result := Result + ' ';
    Result := Result + LclText(ALines[i]);
  end;
end;

procedure TMainForm.AddQuickContextItems(AList: TList; N: TV2Node);
var
  item: TQuickJumpItem;
  i: Integer;
  extra, scriptTag: string;
begin
  if N = nil then
    Exit;
  item := TQuickJumpItem.Create;
  item.Kind := qjContext;
  item.Ref := N;
  item.KindLabel := '上下文';
  item.Title := FirstLineOf(ContextCaption(N));
  if Trim(item.Title) = '' then
    item.Title := '(' + LclText(N.Cls) + ')';
  scriptTag := '';
  if (N.Script <> nil) and (N.Script.Active or (N.Script.Code.Count > 0)) then
    scriptTag := ' · 脚本 ' + IntToStr(N.Script.Code.Count) + ' 行';
  item.Detail := '路径 ' + LclText(PathOfNodeIn(FProject, N)) +
    ' · 子节点 ' + IntToStr(N.Children.Count) + scriptTag;
  extra := LclText(N.Cls) + ' ' + LclText(N.Text) + ' ' + LclText(N.Detail) +
    ' ' + LclText(N.Jump) + ' ' + LclText(N.IntroduceNode);
  if N.OriginText <> nil then
    extra := extra + ' ' + QuickSearchLines(N.OriginText, 24);
  if (N.Script <> nil) and (N.Script.Code <> nil) then
    extra := extra + ' ' + QuickSearchLines(N.Script.Code, 40);
  item.Extra := extra;
  AList.Add(item);
  for i := 0 to N.Children.Count - 1 do
    AddQuickContextItems(AList, TV2Node(N.Children[i]));
end;

procedure TMainForm.AddQuickTaskItems(AList: TList; T: TV2Task);
var
  item: TQuickJumpItem;
  i: Integer;
  extra, scriptTag: string;
begin
  if T = nil then
    Exit;
  item := TQuickJumpItem.Create;
  item.Kind := qjTask;
  item.Ref := T;
  item.KindLabel := '任务';
  item.Title := FirstLineOf(TaskCaption(T));
  if Trim(item.Title) = '' then
    item.Title := '(' + LclText(T.Cls) + ')';
  scriptTag := '';
  if (T.Script <> nil) and (T.Script.Active or (T.Script.Code.Count > 0)) then
    scriptTag := ' · 脚本 ' + IntToStr(T.Script.Code.Count) + ' 行';
  item.Detail := '路径 ' + LclText(PathOfTaskIn(FProject, T)) +
    ' · 子任务 ' + IntToStr(T.Children.Count) + scriptTag;
  extra := LclText(T.Cls) + ' ' + LclText(T.Name) + ' ' + LclText(T.Flag) +
    ' ' + LclText(T.StateInformation) + ' ' + LclText(T.Text);
  if T.Description <> nil then
    extra := extra + ' ' + QuickSearchLines(T.Description, 12);
  if (T.Script <> nil) and (T.Script.Code <> nil) then
    extra := extra + ' ' + QuickSearchLines(T.Script.Code, 40);
  item.Extra := extra;
  AList.Add(item);
  for i := 0 to T.Children.Count - 1 do
    AddQuickTaskItems(AList, TV2Task(T.Children[i]));
end;

procedure TMainForm.ShowQuickJump;
var
  items: TList;
  i: Integer;
  item: TQuickJumpItem;
  chosen: TQuickJumpItem;
  n: TV2Number;
  u: TV2ScriptUnit;
  rn: string;
  rpath: string;
  scriptTag: string;
  textLines: string;
begin
  if (not FHasProject) or (FProject = nil) then
  begin
    SetStatus('尚未打开工程，无法快速跳转');
    Exit;
  end;
  items := TList.Create;
  try
    if FProject.Root <> nil then
      AddQuickContextItems(items, FProject.Root);
    if FProject.TaskRoot <> nil then
      AddQuickTaskItems(items, FProject.TaskRoot);

    for i := 0 to FProject.Numbers.Count - 1 do
    begin
      n := TV2Number(FProject.Numbers[i]);
      item := TQuickJumpItem.Create;
      item.Kind := qjNumber;
      item.Ref := n;
      item.KindLabel := '数值';
      item.Title := FirstLineOf(LclText(n.SymbolName));
      if Trim(item.Title) = '' then
        item.Title := FirstLineOf(LclText(n.Name));
      if Trim(item.Title) = '' then
        item.Title := '(未命名数值)';
      if Trim(LclText(n.Name)) <> '' then
        item.Title := item.Title + '  ·  ' + FirstLineOf(LclText(n.Name));
      scriptTag := '';
      if (n.Script <> nil) and (n.Script.Active or (n.Script.Code.Count > 0)) then
        scriptTag := ' · 脚本 ' + IntToStr(n.Script.Code.Count) + ' 行';
      item.Detail := '初值 ' + VarToStr(n.Origin) + ' → 当前 ' +
        VarToStr(n.Current) + scriptTag;
      textLines := LclText(n.SymbolName) + ' ' + LclText(n.Name) + ' ' +
        LclText(n.Description) + ' ' + LclText(n.DetailDescription);
      if (n.Script <> nil) and (n.Script.Code <> nil) then
        textLines := textLines + ' ' + QuickSearchLines(n.Script.Code, 40);
      item.Extra := textLines;
      items.Add(item);
    end;

    for i := 0 to FProject.ScriptUnits.Count - 1 do
    begin
      u := TV2ScriptUnit(FProject.ScriptUnits[i]);
      item := TQuickJumpItem.Create;
      item.Kind := qjCode;
      item.Ref := u;
      item.Aux := i;
      item.KindLabel := '脚本库';
      item.Title := FirstLineOf(LclText(u.Name));
      if Trim(item.Title) = '' then
        item.Title := '脚本库单元 ' + IntToStr(i + 1);
      item.Detail := 'Z.PascalScript  ·  ' + IntToStr(u.Source.Count) + ' 行源码';
      item.Extra := QuickSearchLines(u.Source, 200);
      items.Add(item);
    end;

    for i := 0 to FProject.ResourceNames.Count - 1 do
    begin
      rn := LclText(UTF8String(FProject.ResourceNames[i]));
      item := TQuickJumpItem.Create;
      item.Kind := qjResource;
      item.Key := rn;
      item.KindLabel := '资源';
      item.Title := rn;
      rpath := string(FProjectDir) + 'resources' + PathDelim + rn;
      if FileExists(rpath) then
        item.Detail := 'resources/' + rn + '  ·  存在'
      else
        item.Detail := 'resources/' + rn + '  ·  缺失';
      item.Extra := rn + ' 资源文件 resources';
      items.Add(item);
    end;

    chosen := TQuickJumpDialog.Choose(Self, items, '');
    if chosen <> nil then
      JumpToQuickItem(chosen);
  finally
    for i := 0 to items.Count - 1 do
      TObject(items[i]).Free;
    items.Free;
  end;
end;

procedure TMainForm.JumpToQuickItem(AItem: TQuickJumpItem);
var
  n: TV2Node;
  t: TV2Task;
  num: TV2Number;
begin
  if (AItem = nil) or (not FHasProject) or (FProject = nil) then
    Exit;
  case AItem.Kind of
    qjContext:
      begin
        n := TV2Node(AItem.Ref);
        if n = nil then
          Exit;
        PageMain.ActivePage := TabContext;
        SelectContextNode(n);
        SetStatus('已跳转：上下文节点  ' + LclText(PathOfNodeIn(FProject, n)));
      end;
    qjTask:
      begin
        t := TV2Task(AItem.Ref);
        if t = nil then
          Exit;
        PageMain.ActivePage := TabTask;
        SelectTaskNode(t);
        SetStatus('已跳转：任务  ' + LclText(PathOfTaskIn(FProject, t)));
      end;
    qjNumber:
      begin
        num := TV2Number(AItem.Ref);
        if num = nil then
          Exit;
        PageMain.ActivePage := TabNumber;
        if Assigned(EdNumberFilter) and (EdNumberFilter.Text <> '') then
          EdNumberFilter.Text := '';
        SelectNumberPtr(num);
        SetStatus('已跳转：数值模块  ' + LclText(num.SymbolName));
      end;
    qjCode:
      begin
        if (AItem.Aux < 0) or (AItem.Aux >= FProject.ScriptUnits.Count) then
          Exit;
        PageMain.ActivePage := TabCodeHouse;
        SelectCodeIndex(AItem.Aux);
        SetStatus('已跳转：脚本库单元  ' + AItem.Title);
      end;
    qjResource:
      begin
        if AItem.Key = '' then
          Exit;
        PageMain.ActivePage := TabResource;
        FResName := AItem.Key;
        RebuildResourceList;
        SetStatus('已跳转：资源文件  ' + AItem.Key);
      end;
  end;
end;

procedure TMainForm.MenuItemViewQuickJumpClick(Sender: TObject);
begin
  ShowQuickJump;
end;

procedure TMainForm.ContextTreeSelectionChanged(Sender: TObject);
begin
  if FLoadingTree or not FHasProject then Exit;
  if (TreeContext.Selected <> nil) and (TreeContext.Selected.Data <> nil) then
  begin
    FContextNode := TContextSel(TreeContext.Selected.Data).Node;
    UpdateContextPreview;
    if FContextNode <> nil then
      SetStatus('选中 Context 节点：' + LclText(PathOfNodeIn(FProject, FContextNode)));
  end;
end;

procedure TMainForm.ContextTreeDblClick(Sender: TObject);
begin
  if not FHasProject or (FContextNode = nil) then Exit;
  OpenNodeDialog(False);
end;

procedure TMainForm.TaskTreeSelectionChanged(Sender: TObject);
begin
  if FLoadingTree or not FHasProject then Exit;
  if (TreeTask.Selected <> nil) and (TreeTask.Selected.Data <> nil) then
  begin
    FTaskNode := TTaskSel(TreeTask.Selected.Data).Task;
    UpdateTaskPreview;
    if FTaskNode <> nil then
      SetStatus('选中 Task：' + LclText(PathOfTaskIn(FProject, FTaskNode)));
  end;
end;

procedure TMainForm.TaskTreeDblClick(Sender: TObject);
begin
  if not FHasProject or (FTaskNode = nil) then Exit;
  OpenTaskDialog(False);
end;

procedure TMainForm.NumberSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if FLoadingLists or not FHasProject then Exit;
  if Selected and (Item <> nil) and (Item.Index >= 0) and (Item.Index < FNumberView.Count) then
  begin
    FNumber := TV2Number(FNumberView[Item.Index]);
    UpdateNumberPreview;
    if FNumber <> nil then
      SetStatus('选中数值模块：' + LclText(FNumber.SymbolName));
  end;
end;

procedure TMainForm.NumberListDblClick(Sender: TObject);
begin
  if not FHasProject or (FNumber = nil) then Exit;
  OpenNumberDialog(False);
end;

procedure TMainForm.CodeListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if FLoadingLists or not FHasProject then Exit;
  if Selected and (Item <> nil) then
  begin
    FCodeIdx := Item.Index;
    UpdateCodePreview;
    if (FCodeIdx >= 0) and (FCodeIdx < FProject.ScriptUnits.Count) then
      SetStatus('选中脚本库单元：' + LclText(TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]).Name));
  end;
end;

procedure TMainForm.CodeListDblClick(Sender: TObject);
begin
  if not FHasProject or (FCodeIdx < 0) then Exit;
  OpenCodeDialog;
end;

procedure TMainForm.ResourceListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if FLoadingLists or not FHasProject then Exit;
  if Selected and (Item <> nil) and (Item.Index >= 0) and
     (Item.Index < FProject.ResourceNames.Count) then
  begin
    FResName := UTF8String(FProject.ResourceNames[Item.Index]);
    UpdateResourcePreview;
    SetStatus('选中资源文件：' + LclText(FResName));
  end;
end;

{ ============================== modal editors ============================= }

procedure TMainForm.ItemDialogChanged(Sender: TObject);
var
  dlg: TItemEditorDialog;
begin
  if not FHasProject then Exit;
  FDirty := True;
  UpdateFormCaption;
  dlg := nil;
  if Sender is TItemEditorDialog then
    dlg := TItemEditorDialog(Sender);
  if dlg <> nil then
  begin
    case dlg.Kind of
      ikNode:
        begin
          RebuildContextTree;
          SelectContextNode(FContextNode);
        end;
      ikTask:
        begin
          RebuildTaskTree;
          SelectTaskNode(FTaskNode);
        end;
      ikNumber:
        RebuildNumberList;
      ikScriptUnit:
        RebuildCodeList;
    end;
  end;
  if PageMain.ActivePage = TabContext then UpdateContextPreview
  else if PageMain.ActivePage = TabTask then UpdateTaskPreview
  else if PageMain.ActivePage = TabNumber then UpdateNumberPreview
  else if PageMain.ActivePage = TabCodeHouse then UpdateCodePreview
  else if PageMain.ActivePage = TabResource then UpdateResourcePreview;
  SetStatus('已应用编辑；窗口保持打开，可继续参照其他节点。');
end;

procedure TMainForm.ItemEditorClosed(Sender: TObject; var Action: TCloseAction);
begin
  if Assigned(FItemEditors) then
    FItemEditors.Remove(Sender);
  Action := caFree;
end;

function TMainForm.CloseAllItemEditors: Boolean;
var
  dlg: TItemEditorDialog;
begin
  Result := True;
  if not Assigned(FItemEditors) then Exit;
  while FItemEditors.Count > 0 do
  begin
    dlg := TItemEditorDialog(FItemEditors[FItemEditors.Count - 1]);
    if dlg = nil then
    begin
      FItemEditors.Delete(FItemEditors.Count - 1);
      Continue;
    end;
    dlg.Close;
    if FItemEditors.IndexOf(dlg) >= 0 then
    begin
      Result := False;
      Exit;
    end;
  end;
end;

function TMainForm.OpenNodeDialog(AFocusScript: Boolean): Boolean;
var
  dlg, ex: TItemEditorDialog;
  desc: string;
  n: TV2Node;
  i: Integer;
begin
  Result := False;
  if not FHasProject or (FContextNode = nil) then Exit;
  n := FContextNode;
  for i := 0 to FItemEditors.Count - 1 do
  begin
    ex := TItemEditorDialog(FItemEditors[i]);
    if (ex.Kind = ikNode) and (ex.Node = n) then
    begin
      ex.Show;
      ex.BringToFront;
      if AFocusScript then ex.FocusScript;
      Result := True;
      Exit;
    end;
  end;
  desc := '路径 ' + LclText(PathOfNodeIn(FProject, n)) + ' · ' + LclText(n.Cls);
  dlg := TItemEditorDialog.Create(Self);
  dlg.OnChanged := ItemDialogChanged;
  dlg.SetProjectContext(FProject, string(FProjectDir));
  dlg.BindNode(n, desc);
  dlg.Caption := '节点属性编辑器 - ' + desc;
  dlg.Left := Left + 48 + (FItemEditors.Count mod 8) * 26;
  dlg.Top := Top + 48 + (FItemEditors.Count mod 8) * 24;
  FItemEditors.Add(dlg);
  dlg.OnClose := ItemEditorClosed;
  dlg.Show;
  if AFocusScript then dlg.FocusScript;
  Result := True;
end;

function TMainForm.OpenTaskDialog(AFocusScript: Boolean): Boolean;
var
  dlg, ex: TItemEditorDialog;
  desc: string;
  t: TV2Task;
  i: Integer;
begin
  Result := False;
  if not FHasProject or (FTaskNode = nil) then Exit;
  t := FTaskNode;
  for i := 0 to FItemEditors.Count - 1 do
  begin
    ex := TItemEditorDialog(FItemEditors[i]);
    if (ex.Kind = ikTask) and (ex.Task = t) then
    begin
      ex.Show;
      ex.BringToFront;
      if AFocusScript then ex.FocusScript;
      Result := True;
      Exit;
    end;
  end;
  desc := '路径 ' + LclText(PathOfTaskIn(FProject, t)) + ' · ' + LclText(t.Cls);
  dlg := TItemEditorDialog.Create(Self);
  dlg.OnChanged := ItemDialogChanged;
  dlg.SetProjectContext(FProject, string(FProjectDir));
  dlg.BindTask(t, desc);
  dlg.Caption := '任务属性编辑器 - ' + desc;
  dlg.Left := Left + 48 + (FItemEditors.Count mod 8) * 26;
  dlg.Top := Top + 48 + (FItemEditors.Count mod 8) * 24;
  FItemEditors.Add(dlg);
  dlg.OnClose := ItemEditorClosed;
  dlg.Show;
  if AFocusScript then dlg.FocusScript;
  Result := True;
end;

function TMainForm.OpenNumberDialog(AFocusScript: Boolean): Boolean;
var
  dlg, ex: TItemEditorDialog;
  desc: string;
  num: TV2Number;
  i: Integer;
begin
  Result := False;
  if not FHasProject or (FNumber = nil) then Exit;
  num := FNumber;
  for i := 0 to FItemEditors.Count - 1 do
  begin
    ex := TItemEditorDialog(FItemEditors[i]);
    if (ex.Kind = ikNumber) and (ex.Number = num) then
    begin
      ex.Show;
      ex.BringToFront;
      if AFocusScript then ex.FocusScript;
      Result := True;
      Exit;
    end;
  end;
  desc := LclText(num.SymbolName);
  dlg := TItemEditorDialog.Create(Self);
  dlg.OnChanged := ItemDialogChanged;
  dlg.SetProjectContext(FProject, string(FProjectDir));
  dlg.BindNumber(num, desc);
  dlg.Caption := '数值模块属性编辑器 - ' + desc;
  dlg.Left := Left + 48 + (FItemEditors.Count mod 8) * 26;
  dlg.Top := Top + 48 + (FItemEditors.Count mod 8) * 24;
  FItemEditors.Add(dlg);
  dlg.OnClose := ItemEditorClosed;
  dlg.Show;
  if AFocusScript then dlg.FocusScript;
  Result := True;
end;

function TMainForm.OpenCodeDialog: Boolean;
var
  dlg, ex: TItemEditorDialog;
  u: TV2ScriptUnit;
  desc: string;
  i: Integer;
begin
  Result := False;
  if not FHasProject or (FCodeIdx < 0) or (FCodeIdx >= FProject.ScriptUnits.Count) then Exit;
  u := TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]);
  for i := 0 to FItemEditors.Count - 1 do
  begin
    ex := TItemEditorDialog(FItemEditors[i]);
    if (ex.Kind = ikScriptUnit) and (ex.ScriptUnit = u) then
    begin
      ex.Show;
      ex.BringToFront;
      ex.FocusScript;
      Result := True;
      Exit;
    end;
  end;
  desc := LclText(u.Name);
  dlg := TItemEditorDialog.Create(Self);
  dlg.OnChanged := ItemDialogChanged;
  dlg.SetProjectContext(FProject, string(FProjectDir));
  dlg.BindScriptUnit(u, desc);
  dlg.Caption := '脚本库单元编辑器 - ' + desc;
  dlg.Left := Left + 48 + (FItemEditors.Count mod 8) * 26;
  dlg.Top := Top + 48 + (FItemEditors.Count mod 8) * 24;
  FItemEditors.Add(dlg);
  dlg.OnClose := ItemEditorClosed;
  dlg.Show;
  dlg.FocusScript;
  Result := True;
end;
{ ============================== node actions ============================= }

function TMainForm.AllowedNodeClasses(Parent: TV2Node; L: TStringList): Boolean;
var
  cls: string;
begin
  L.Clear;
  if Parent = nil then
  begin
    L.Add('Interactive');
    Exit(True);
  end;
  cls := string(Parent.Cls);
  if SameText(cls, 'Root') or SameText(cls, 'Container') or
     SameText(cls, 'InteractiveSub') then
    L.Add('Interactive')
  else if SameText(cls, 'Interactive') then
  begin
    L.Add('InteractiveSub');
    L.Add('InteractivePopupBack');
    L.Add('Introduce');
    L.Add('Container');
  end
  else if SameText(cls, 'Introduce') then
    L.Add('Interactive')
  else
    L.Add('InteractiveSub');
  Result := L.Count > 0;
end;

procedure TMainForm.BtnNewNodeClick(Sender: TObject);
begin
  if not FHasProject or (FProject = nil) then Exit;
  if FContextNode = nil then FContextNode := FProject.Root;
  NewNodePopup.Popup(Mouse.CursorPos.X, Mouse.CursorPos.Y);
end;

procedure TMainForm.NewNodePopupPopup(Sender: TObject);
var
  allowed: TStringList;
  i: Integer;
  m: TMenuItem;
begin
  allowed := TStringList.Create;
  try
    AllowedNodeClasses(FContextNode, allowed);
    for i := 0 to NewNodePopup.Items.Count - 1 do
    begin
      m := NewNodePopup.Items[i];
      if m.Hint <> '' then
        m.Enabled := allowed.IndexOf(m.Hint) >= 0;
    end;
    if PMContextNew <> nil then
      for i := 0 to PMContextNew.Count - 1 do
      begin
        m := PMContextNew.Items[i];
        if m.Hint <> '' then
          m.Enabled := allowed.IndexOf(m.Hint) >= 0;
      end;
  finally
    allowed.Free;
  end;
end;

procedure TMainForm.AttachContextNewSubmenu;
var
  i: Integer;
  src, mi: TMenuItem;
begin
  if (PMContextNew = nil) or (NewNodePopup = nil) then Exit;
  { 右键菜单“新建子节点”直接展开级联子菜单，不再二次弹窗。 }
  PMContextNew.OnClick := nil;
  PMContextNew.Clear;
  for i := 0 to NewNodePopup.Items.Count - 1 do
  begin
    src := NewNodePopup.Items[i];
    mi := TMenuItem.Create(PMContextNew);
    mi.Caption := src.Caption;
    mi.Hint := src.Hint;
    mi.OnClick := NewNodeClassClick;
    mi.Tag := src.Tag;
    PMContextNew.Add(mi);
  end;
  NewNodePopup.OnPopup := NewNodePopupPopup;
  ContextNodePopup.OnPopup := ContextNodePopupPopup;
end;

procedure TMainForm.ContextNodePopupPopup(Sender: TObject);
begin
  NewNodePopupPopup(Sender);
end;

procedure TMainForm.NewNodeClassClick(Sender: TObject);
var
  cls: string;
  parent, newNode: TV2Node;
  allowed: TStringList;
begin
  if not (Sender is TMenuItem) then Exit;
  cls := TMenuItem(Sender).Hint;
  if cls = '' then Exit;
  if not FHasProject or (FProject = nil) then Exit;
  parent := FContextNode;
  if parent = nil then parent := FProject.Root;
  allowed := TStringList.Create;
  try
    AllowedNodeClasses(parent, allowed);
    if allowed.IndexOf(cls) < 0 then
    begin
      SetStatus('当前节点下不允许添加 ' + cls);
      Exit;
    end;
  finally
    allowed.Free;
  end;
  newNode := parent.AddChild(U8Text(cls), NextChildNodeID(parent));
  newNode.Text := U8Text('新' + cls);
  newNode.Expanded := SameText(cls, 'Interactive') or SameText(cls, 'Container');
  newNode.Visible := True;
  newNode.LinkTaskProgress := -1;
  newNode.ActiveOriginTextIndex := -1;
  newNode.ActivePlanIndex := -1;
  if SameText(cls, 'Interactive') then
    newNode.OriginText.Add(U8Text('在这里输入章节正文。'));
  FDirty := True;
  FContextNode := newNode;
  RebuildContextTree;
  UpdateContextPreview;
  UpdateFormCaption;
  LogLine('已新建 ' + cls + ' 节点，路径 ' + LclText(PathOfNodeIn(FProject, newNode)) + '；双击可编辑属性与脚本。');
  SetStatus('已新建节点：' + cls);
end;

procedure TMainForm.PMContextNewClick(Sender: TObject);
begin
  BtnNewNodeClick(Sender);
end;

procedure TMainForm.PMContextPropClick(Sender: TObject);
begin
  OpenNodeDialog(False);
end;

procedure TMainForm.PMContextUpClick(Sender: TObject);
begin
  MoveContextNode(-1);
end;

procedure TMainForm.PMContextDownClick(Sender: TObject);
begin
  MoveContextNode(1);
end;

procedure TMainForm.PMContextDeleteClick(Sender: TObject);
begin
  BtnDeleteNodeClick(Sender);
end;

procedure TMainForm.BtnPropNodeClick(Sender: TObject);
begin
  OpenNodeDialog(False);
end;

procedure TMainForm.BtnNodeScriptClick(Sender: TObject);
begin
  OpenNodeDialog(True);
end;

function TMainForm.FindNodePlacement(Target: TV2Node; out Parent: TV2Node;
  out Index: Integer): Boolean;
var
  found: Boolean;

  procedure Walk(N: TV2Node);
  var
    i: Integer;
    child: TV2Node;
  begin
    if found or (N = nil) then Exit;
    for i := 0 to N.Children.Count - 1 do
    begin
      child := TV2Node(N.Children[i]);
      if child = Target then
      begin
        Parent := N;
        Index := i;
        found := True;
        Exit;
      end;
      Walk(child);
      if found then Exit;
    end;
  end;

begin
  Parent := nil;
  Index := -1;
  found := False;
  if (FProject <> nil) and (FProject.Root <> nil) and (Target <> nil) and
     (Target <> FProject.Root) then
    Walk(FProject.Root);
  Result := found;
end;

procedure TMainForm.MoveContextNode(Delta: Integer);
var
  parent: TV2Node;
  idx, j: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FContextNode = nil) then Exit;
  if FContextNode = FProject.Root then
  begin
    SetStatus('根节点不可移动');
    Exit;
  end;
  if not FindNodePlacement(FContextNode, parent, idx) then Exit;
  j := idx + Delta;
  if (j < 0) or (j >= parent.Children.Count) then Exit;
  tmp := parent.Children[idx];
  parent.Children[idx] := parent.Children[j];
  parent.Children[j] := tmp;
  FDirty := True;
  RebuildContextTree;
  UpdateFormCaption;
  SetStatus('已移动节点：' + LclText(PathOfNodeIn(FProject, FContextNode)));
end;

procedure TMainForm.BtnNodeUpClick(Sender: TObject);
begin
  MoveContextNode(-1);
end;

procedure TMainForm.BtnNodeDownClick(Sender: TObject);
begin
  MoveContextNode(1);
end;

procedure TMainForm.BtnDeleteNodeClick(Sender: TObject);
var
  target: TV2Node;
  msg: string;
begin
  if not FHasProject or (FProject = nil) or (FContextNode = nil) then Exit;
  target := FContextNode;
  if target = FProject.Root then
  begin
    SetStatus('根节点不可删除');
    Exit;
  end;
  msg := '确定删除节点及其全部子节点吗？' + LineEnding + ContextCaption(target);
  if not ConfirmAction(msg) then Exit;
  if not CloseAllItemEditors then Exit;
  if RemoveNode(FProject, target) then
  begin
    FDirty := True;
    FContextNode := FProject.Root;
    RebuildContextTree;
    UpdateFormCaption;
    LogLine('已删除节点：' + LclText(target.Text));
    SetStatus('已删除节点');
  end;
end;

procedure TMainForm.BtnExpandAllClick(Sender: TObject);
begin
  ExpandContextSubtree(True);
end;

procedure TMainForm.BtnCollapseAllClick(Sender: TObject);
begin
  ExpandContextSubtree(False);
end;

procedure TMainForm.ExpandContextSubtree(AExpand: Boolean);
var
  i: Integer;
begin
  if not FHasProject then Exit;
  if AExpand then
    TreeContext.FullExpand
  else
    TreeContext.FullCollapse;
  if FProject <> nil then
  begin
    for i := 0 to FContextSels.Count - 1 do
      if TContextSel(FContextSels[i]).Node <> nil then
        TContextSel(FContextSels[i]).Node.Expanded := AExpand;
    FDirty := True;
    UpdateFormCaption;
  end;
end;

procedure TMainForm.ContextPopupPopup(Sender: TObject);
var
  n: TV2Node;
  allowed: TStringList;
begin
  if not FHasProject or (FContextNode = nil) then
  begin
    PMContextNew.Enabled := False;
    PMContextProp.Enabled := False;
    PMContextUp.Enabled := False;
    PMContextDown.Enabled := False;
    PMContextDelete.Enabled := False;
    PMContextExpand.Enabled := False;
    PMContextCollapse.Enabled := False;
    Exit;
  end;
  n := FContextNode;
  allowed := TStringList.Create;
  try
    PMContextNew.Enabled := AllowedNodeClasses(n, allowed);
  finally
    allowed.Free;
  end;
  PMContextProp.Enabled := True;
  PMContextUp.Enabled := n <> FProject.Root;
  PMContextDown.Enabled := n <> FProject.Root;
  PMContextDelete.Enabled := n <> FProject.Root;
  PMContextExpand.Enabled := n.Children.Count > 0;
  PMContextCollapse.Enabled := n.Children.Count > 0;
end;

procedure TMainForm.PMContextExpandClick(Sender: TObject);
begin
  if (TreeContext.Selected <> nil) then
    TreeContext.Selected.Expand(True);
  if FContextNode <> nil then
  begin
    FContextNode.Expanded := True;
    FDirty := True;
    UpdateFormCaption;
  end;
end;

procedure TMainForm.PMContextCollapseClick(Sender: TObject);
begin
  if (TreeContext.Selected <> nil) then
    TreeContext.Selected.Collapse(False);
  if FContextNode <> nil then
  begin
    FContextNode.Expanded := False;
    FDirty := True;
    UpdateFormCaption;
  end;
end;

{ ============================== task actions ============================= }

procedure TMainForm.BtnNewTaskClick(Sender: TObject);
var
  parent, newTask: TV2Task;
begin
  if not FHasProject or (FProject = nil) or (FProject.TaskRoot = nil) then Exit;
  if (FTaskNode <> nil) and (FTaskNode <> FProject.TaskRoot) then
    parent := FTaskNode
  else
    parent := FProject.TaskRoot;
  newTask := AddChildTask(parent);
  if newTask = nil then Exit;
  FDirty := True;
  FTaskNode := newTask;
  RebuildTaskTree;
  UpdateTaskPreview;
  UpdateFormCaption;
  LogLine('已新建任务：' + LclText(newTask.Name));
  SetStatus('已添加任务：' + LclText(newTask.Name));
end;

procedure TMainForm.BtnPropTaskClick(Sender: TObject);
begin
  OpenTaskDialog(False);
end;

procedure TMainForm.BtnTaskScriptClick(Sender: TObject);
begin
  OpenTaskDialog(True);
end;

function TMainForm.FindTaskPlacement(Target: TV2Task; out Parent: TV2Task;
  out Index: Integer): Boolean;
var
  found: Boolean;

  procedure Walk(T: TV2Task);
  var
    i: Integer;
    child: TV2Task;
  begin
    if found or (T = nil) then Exit;
    for i := 0 to T.Children.Count - 1 do
    begin
      child := TV2Task(T.Children[i]);
      if child = Target then
      begin
        Parent := T;
        Index := i;
        found := True;
        Exit;
      end;
      Walk(child);
      if found then Exit;
    end;
  end;

begin
  Parent := nil;
  Index := -1;
  found := False;
  if (FProject <> nil) and (FProject.TaskRoot <> nil) and (Target <> nil) and
     (Target <> FProject.TaskRoot) then
    Walk(FProject.TaskRoot);
  Result := found;
end;

procedure TMainForm.MoveTaskNode(Delta: Integer);
var
  parent: TV2Task;
  idx, j: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FTaskNode = nil) then Exit;
  if FTaskNode = FProject.TaskRoot then
  begin
    SetStatus('任务根节点不可移动');
    Exit;
  end;
  if not FindTaskPlacement(FTaskNode, parent, idx) then Exit;
  j := idx + Delta;
  if (j < 0) or (j >= parent.Children.Count) then Exit;
  tmp := parent.Children[idx];
  parent.Children[idx] := parent.Children[j];
  parent.Children[j] := tmp;
  FDirty := True;
  RebuildTaskTree;
  UpdateFormCaption;
  SetStatus('已移动任务：' + LclText(FTaskNode.Name));
end;

procedure TMainForm.BtnTaskUpClick(Sender: TObject);
begin
  MoveTaskNode(-1);
end;

procedure TMainForm.BtnTaskDownClick(Sender: TObject);
begin
  MoveTaskNode(1);
end;

procedure TMainForm.BtnDeleteTaskClick(Sender: TObject);
var
  target: TV2Task;
  msg: string;
begin
  if not FHasProject or (FProject = nil) or (FTaskNode = nil) then Exit;
  target := FTaskNode;
  if target = FProject.TaskRoot then
  begin
    SetStatus('任务根节点不可删除');
    Exit;
  end;
  msg := '确定删除任务及其全部子任务吗？' + LineEnding + TaskCaption(target);
  if not ConfirmAction(msg) then Exit;
  if not CloseAllItemEditors then Exit;
  if RemoveTask(FProject, target) then
  begin
    FDirty := True;
    FTaskNode := FProject.TaskRoot;
    RebuildTaskTree;
    UpdateFormCaption;
    LogLine('已删除任务：' + LclText(target.Name));
    SetStatus('已删除任务');
  end;
end;

procedure TMainForm.TaskPopupPopup(Sender: TObject);
var
  t: TV2Task;
begin
  if not FHasProject or (FTaskNode = nil) then
  begin
    PMTaskNew.Enabled := False;
    PMTaskProp.Enabled := False;
    PMTaskUp.Enabled := False;
    PMTaskDown.Enabled := False;
    PMTaskDelete.Enabled := False;
    Exit;
  end;
  t := FTaskNode;
  PMTaskNew.Enabled := True;
  PMTaskProp.Enabled := True;
  PMTaskUp.Enabled := t <> FProject.TaskRoot;
  PMTaskDown.Enabled := t <> FProject.TaskRoot;
  PMTaskDelete.Enabled := t <> FProject.TaskRoot;
end;

procedure TMainForm.PMTaskNewClick(Sender: TObject);
begin
  BtnNewTaskClick(Sender);
end;

procedure TMainForm.PMTaskPropClick(Sender: TObject);
begin
  OpenTaskDialog(False);
end;

procedure TMainForm.PMTaskUpClick(Sender: TObject);
begin
  MoveTaskNode(-1);
end;

procedure TMainForm.PMTaskDownClick(Sender: TObject);
begin
  MoveTaskNode(1);
end;

procedure TMainForm.PMTaskDeleteClick(Sender: TObject);
begin
  BtnDeleteTaskClick(Sender);
end;

{ ============================== number actions =========================== }

procedure TMainForm.NumberFilterChanged(Sender: TObject);
begin
  if FHasProject then
    RebuildNumberList;
end;

procedure TMainForm.BtnNewNumberClick(Sender: TObject);
var
  num: TV2Number;
begin
  if not FHasProject or (FProject = nil) then Exit;
  num := AddNumber(FProject);
  if num = nil then Exit;
  FDirty := True;
  if EdNumberFilter.Text <> '' then
  begin
    FLoadingLists := True;
    try
      EdNumberFilter.Text := '';
    finally
      FLoadingLists := False;
    end;
  end;
  FNumber := num;
  RebuildNumberList;
  UpdateNumberPreview;
  UpdateFormCaption;
  LogLine('已添加数值模块：' + LclText(num.SymbolName));
  SetStatus('已添加数值模块：' + LclText(num.SymbolName));
end;

procedure TMainForm.BtnPropNumberClick(Sender: TObject);
begin
  OpenNumberDialog(False);
end;

procedure TMainForm.BtnDeleteNumberClick(Sender: TObject);
var
  target: TV2Number;
  msg: string;
begin
  if not FHasProject or (FProject = nil) or (FNumber = nil) then Exit;
  target := FNumber;
  msg := '确定删除数值模块吗？' + LineEnding + LclText(target.SymbolName);
  if not ConfirmAction(msg) then Exit;
  if not CloseAllItemEditors then Exit;
  if RemoveNumber(FProject, target) then
  begin
    FDirty := True;
    FNumber := nil;
    RebuildNumberList;
    UpdateNumberPreview;
    UpdateFormCaption;
    LogLine('已删除数值模块：' + LclText(target.SymbolName));
    SetStatus('已删除数值模块');
  end;
end;

procedure TMainForm.BtnNumberUpClick(Sender: TObject);
var
  i: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FNumber = nil) then Exit;
  i := FProject.Numbers.IndexOf(FNumber);
  if i <= 0 then Exit;
  tmp := FProject.Numbers[i - 1];
  FProject.Numbers[i - 1] := FProject.Numbers[i];
  FProject.Numbers[i] := tmp;
  FDirty := True;
  RebuildNumberList;
  UpdateFormCaption;
  SetStatus('已上移数值模块：' + LclText(FNumber.SymbolName));
end;

procedure TMainForm.BtnNumberDownClick(Sender: TObject);
var
  i: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FNumber = nil) then Exit;
  i := FProject.Numbers.IndexOf(FNumber);
  if (i < 0) or (i >= FProject.Numbers.Count - 1) then Exit;
  tmp := FProject.Numbers[i + 1];
  FProject.Numbers[i + 1] := FProject.Numbers[i];
  FProject.Numbers[i] := tmp;
  FDirty := True;
  RebuildNumberList;
  UpdateFormCaption;
  SetStatus('已下移数值模块：' + LclText(FNumber.SymbolName));
end;

{ ============================== code house =============================== }

procedure TMainForm.BtnNewCodeClick(Sender: TObject);
var
  idx: Integer;
  u: TV2ScriptUnit;
begin
  if not FHasProject or (FProject = nil) then Exit;
  u := AddScriptUnit(FProject);
  if u <> nil then
    u.Source.Text := BuildScriptUnitTemplate(string(u.Name));
  idx := FProject.ScriptUnits.Count - 1;
  if idx < 0 then Exit;
  FDirty := True;
  FCodeIdx := idx;
  RebuildCodeList;
  UpdateCodePreview;
  UpdateFormCaption;
  LogLine('已添加脚本库单元：' + LclText(TV2ScriptUnit(FProject.ScriptUnits[idx]).Name));
  SetStatus('已添加脚本库单元');
end;

procedure TMainForm.BtnPropCodeClick(Sender: TObject);
begin
  OpenCodeDialog;
end;

procedure TMainForm.BtnCodeScriptClick(Sender: TObject);
begin
  OpenCodeDialog;
end;

procedure TMainForm.BtnDeleteCodeClick(Sender: TObject);
var
  nm: string;
begin
  if not FHasProject or (FCodeIdx < 0) or (FCodeIdx >= FProject.ScriptUnits.Count) then Exit;
  if not ConfirmAction('确定删除该脚本库单元吗？') then Exit;
  if not CloseAllItemEditors then Exit;
  nm := LclText(TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]).Name);
  if RemoveScriptUnit(FProject, FCodeIdx) then
  begin
    FDirty := True;
    FCodeIdx := -1;
    RebuildCodeList;
    UpdateCodePreview;
    UpdateFormCaption;
    LogLine('已删除脚本库单元：' + nm);
    SetStatus('已删除脚本库单元');
  end;
end;

{ ============================== resource file ============================ }

procedure TMainForm.BtnAddResourceClick(Sender: TObject);
var
  res: UTF8String;
begin
  if not FHasProject or (FProject = nil) then Exit;
  if FProjectDir <> '' then
    OpenResDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  if not OpenResDialog.Execute then Exit;
  if not AddResourceFile(FProject, FProjectDir, U8Text(OpenResDialog.FileName), res) then
  begin
    ShowMessage('添加资源失败，请检查源文件和目录写入权限。');
    Exit;
  end;
  FDirty := True;
  FResName := res;
  RebuildResourceList;
  UpdateResourcePreview;
  UpdateFormCaption;
  LogLine('已添加资源：' + LclText(res));
  SetStatus('已添加资源：' + LclText(res));
end;

procedure TMainForm.BtnDeleteResourceClick(Sender: TObject);
var
  i: Integer;
  nm: string;
begin
  if not FHasProject or (FProject = nil) or (FResName = '') then Exit;
  if not ConfirmAction('确定从工程引用中移除该资源吗？（不会删除 resources 目录中的文件）') then Exit;
  nm := LclText(FResName);
  for i := 0 to FProject.ResourceNames.Count - 1 do
    if SameText(string(FProject.ResourceNames[i]), string(FResName)) then
    begin
      FProject.ResourceNames.Delete(i);
      Break;
    end;
  FDirty := True;
  FResName := '';
  RebuildResourceList;
  UpdateResourcePreview;
  UpdateFormCaption;
  LogLine('已从工程引用中移除资源：' + nm);
  SetStatus('已移除资源引用：' + nm);
end;

procedure TMainForm.BtnRefreshResourceClick(Sender: TObject);
begin
  LoadExternalEditors;
  RebuildResourceList;
  UpdateResourcePreview;
  SetStatus('资源列表已刷新');
end;

procedure TMainForm.BtnCheckPageDataClick(Sender: TObject);
var
  v: TContextValidation;
  issues, resSeen, units: TStringList;
  i, idx, maxLines, errCount: Integer;
  title, msg, line, token, sym, unitName, rel, resDir, rpt, src, head: string;
  path: UTF8String;
  u: TV2ScriptUnit;
  hasErr, pageOk: Boolean;

  function Mentioned(const ALine, AToken: string): Boolean;
  var
    p, startPos, afterPos: Integer;
    c: Char;
  begin
    Result := False;
    if AToken = '' then Exit;
    startPos := 1;
    while startPos <= Length(ALine) do
    begin
      p := Pos(AToken, Copy(ALine, startPos, MaxInt));
      if p = 0 then Exit;
      afterPos := startPos + p - 1 + Length(AToken);
      if afterPos > Length(ALine) then Exit(True);
      c := ALine[afterPos];
      if not (c in ['0'..'9', ':']) then Exit(True);
      startPos := startPos + p;
    end;
  end;

  procedure AddIssue(const AText: string; AIsError: Boolean);
  begin
    if issues.IndexOf(AText) >= 0 then Exit;
    issues.Add(AText);
    if AIsError then Inc(errCount);
  end;

  procedure AddFromValidation(const AText: string; AIsError: Boolean);
  begin
    if AIsError then
      AddIssue('[错误] ' + AText, True)
    else
      AddIssue('[提示] ' + AText, False);
  end;

  procedure CheckEmbeddedScript(const ALabel: string; AScript: TV2Script);
  var
    code, report: string;
  begin
    if AScript = nil then Exit;
    code := string(AScript.Code.Text);
    if Trim(code) = '' then Exit;
    if not CheckPascalScriptSource(code, eskLegacyFragment, 'ZEditorCheck', units, report) then
    begin
      report := StringReplace(StringReplace(report, #13#10, '；', [rfReplaceAll]),
        #10, '；', [rfReplaceAll]);
      if Length(report) > 180 then
        report := Copy(report, 1, 179) + '…';
      AddIssue('[错误] ' + ALabel + '脚本语法检查未通过：' + report, True);
    end;
  end;

begin
  if (not FHasProject) or (FProject = nil) then
  begin
    ShowMessage('请先打开一个工程，再执行数据检查。');
    Exit;
  end;
  ApplyModuleInfo;
  issues := TStringList.Create;
  resSeen := TStringList.Create;
  units := TStringList.Create;
  v := nil;
  try
    for i := 0 to FProject.ScriptUnits.Count - 1 do
      if Trim(string(TV2ScriptUnit(FProject.ScriptUnits[i]).Name)) <> '' then
        units.Add(string(TV2ScriptUnit(FProject.ScriptUnits[i]).Name));
    hasErr := False;
    errCount := 0;
    title := '数据检查';
    resDir := string(FProjectDir) + 'resources' + PathDelim;
    v := ValidateProject(FProject, FProjectDir + U8Text('resources'));

    if PageMain.ActivePage = TabContext then
    begin
      title := '上下文节点数据检查';
      if FContextNode = nil then
        AddIssue('[提示] 请先在左侧上下文树中选择一个节点。', False)
      else
      begin
        token := string(PathOfNodeIn(FProject, FContextNode));
        for i := 0 to v.Errors.Count - 1 do
          if Mentioned(string(v.Errors[i]), token) then
            AddFromValidation(string(v.Errors[i]), True);
        for i := 0 to v.Warnings.Count - 1 do
          if Mentioned(string(v.Warnings[i]), token) then
            AddFromValidation(string(v.Warnings[i]), False);
        CheckEmbeddedScript('节点 ' + token + ' 的', FContextNode.Script);
      end;
    end
    else if PageMain.ActivePage = TabTask then
    begin
      title := '任务数据检查';
      if FTaskNode = nil then
        AddIssue('[提示] 请先在左侧任务树中选择一个任务。', False)
      else
      begin
        path := PathOfTaskIn(FProject, FTaskNode);
        token := string(path);
        for i := 0 to v.Errors.Count - 1 do
          if Mentioned(string(v.Errors[i]), token) then
            AddFromValidation(string(v.Errors[i]), True);
        for i := 0 to v.Warnings.Count - 1 do
          if Mentioned(string(v.Warnings[i]), token) then
            AddFromValidation(string(v.Warnings[i]), False);
        CheckEmbeddedScript('任务 ' + token + ' 的', FTaskNode.Script);
      end;
    end
    else if PageMain.ActivePage = TabNumber then
    begin
      title := '数值模块数据检查';
      if FNumber = nil then
        AddIssue('[提示] 请先在左侧数值列表中选择一个数值模块。', False)
      else
      begin
        idx := FProject.Numbers.IndexOf(FNumber);
        sym := Trim(string(FNumber.SymbolName));
        if sym = '' then
          token := '#' + IntToStr(idx + 1)
        else
          token := sym;
        for i := 0 to v.Errors.Count - 1 do
        begin
          line := string(v.Errors[i]);
          if (Pos('数值模块', line) > 0) and Mentioned(line, token) then
            AddFromValidation(line, True);
        end;
        for i := 0 to v.Warnings.Count - 1 do
        begin
          line := string(v.Warnings[i]);
          if (Pos('数值模块', line) > 0) and Mentioned(line, token) then
            AddFromValidation(line, False);
        end;
        if sym = '' then
          AddIssue('[错误] 数值模块缺少符号名称 (symbolName)。', True);
        CheckEmbeddedScript('数值模块 ' + token + ' 的', FNumber.Script);
      end;
    end
    else if PageMain.ActivePage = TabCodeHouse then
    begin
      title := '脚本库单元数据检查';
      if (FCodeIdx < 0) or (FCodeIdx >= FProject.ScriptUnits.Count) then
        AddIssue('[提示] 请先在左侧脚本库列表中选择一个单元。', False)
      else
      begin
        u := TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]);
        unitName := Trim(string(u.Name));
        token := unitName;
        for i := 0 to v.Errors.Count - 1 do
        begin
          line := string(v.Errors[i]);
          if (Pos('脚本库', line) > 0) and
             ((token = '') or Mentioned(line, token)) then
            AddFromValidation(line, True);
        end;
        for i := 0 to v.Warnings.Count - 1 do
        begin
          line := string(v.Warnings[i]);
          if (Pos('脚本库', line) > 0) and
             ((token = '') or Mentioned(line, token)) then
            AddFromValidation(line, False);
        end;
        src := string(u.Source.Text);
        if Trim(src) <> '' then
        begin
          head := LowerCase(Trim(Copy(StringReplace(src, #13#10, #10, [rfReplaceAll]), 1, 5)));
          if (head = 'unit ') or (head = 'unit'#10) or (head = 'unit'#9) or
            (head = 'unit'#13) then
            pageOk := CheckPascalScriptSource(src, eskPascalUnit, unitName, units, rpt)
          else
            pageOk := CheckPascalScriptSource(src, eskLegacyLibrary, unitName, units, rpt);
          if not pageOk then
          begin
            rpt := StringReplace(StringReplace(rpt, #13#10, '；', [rfReplaceAll]),
              #10, '；', [rfReplaceAll]);
            AddIssue('[错误] 脚本语法检查未通过：' + rpt, True);
          end;
        end;
      end;
    end
    else if PageMain.ActivePage = TabResource then
    begin
      title := '资源数据检查';
      if FProject.ResourceNames.Count = 0 then
        AddIssue('[提示] 当前工程还没有登记任何资源。', False);
      for i := 0 to FProject.ResourceNames.Count - 1 do
      begin
        rel := Trim(FProject.ResourceNames[i]);
        if rel = '' then
        begin
          AddIssue('[错误] 资源列表第 ' + IntToStr(i + 1) + ' 项为空。', True);
          Continue;
        end;
        if resSeen.IndexOf(rel) >= 0 then
          AddIssue('[错误] 资源列表存在重复条目：' + rel, True)
        else
          resSeen.Add(rel);
        if not FileExists(resDir + rel) then
          AddIssue('[错误] 资源文件缺失：' + rel + '（应位于 resources/' + rel + '）', True);
      end;
      for i := 0 to v.Errors.Count - 1 do
      begin
        line := string(v.Errors[i]);
        if Pos('音频', line) > 0 then
          AddFromValidation(line, True);
      end;
      for i := 0 to v.Warnings.Count - 1 do
      begin
        line := string(v.Warnings[i]);
        if Pos('音频', line) > 0 then
          AddFromValidation(line, False);
      end;
      if FResName <> '' then
        if resSeen.IndexOf(string(FResName)) < 0 then
          AddIssue('[错误] 当前选中的资源未登记在资源列表：' + string(FResName), True);
    end
    else
    begin
      title := '工程数据检查';
      for i := 0 to v.Errors.Count - 1 do
        AddFromValidation(string(v.Errors[i]), True);
      for i := 0 to v.Warnings.Count - 1 do
        AddFromValidation(string(v.Warnings[i]), False);
    end;

    hasErr := errCount > 0;
    if issues.Count = 0 then
    begin
      msg := title + '通过：未发现数据正确性问题。';
      ShowMessage(msg);
      SetStatus(title + '通过');
      LogLine('【' + title + '】通过：未发现数据正确性问题。');
      Exit;
    end;

    msg := title + '发现 ' + IntToStr(issues.Count) + ' 项问题' +
      '（错误 ' + IntToStr(errCount) + ' 项）：' + LineEnding + LineEnding;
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
    ShowMessage(msg);
    SetStatus(title + '：发现 ' + IntToStr(issues.Count) + ' 项问题');
    LogLine('【' + title + '】发现 ' + IntToStr(issues.Count) + ' 项问题（错误 ' +
      IntToStr(errCount) + ' 项）：');
    for i := 0 to issues.Count - 1 do
      LogLine('  ' + issues[i]);
  finally
    v.Free;
    units.Free;
    resSeen.Free;
    issues.Free;
  end;
end;

{ ============================== module info ============================== }

procedure TMainForm.ModuleChanged(Sender: TObject);
begin
  if FLoadingModule or not FHasProject then Exit;
  FDirty := True;
  UpdateFormCaption;
end;

procedure TMainForm.BtnApplyModuleClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  ApplyModuleInfo;
  FDirty := True;
  UpdateFormCaption;
  LogLine('模块信息已应用到内存模型（尚未保存到磁盘）。');
  SetStatus('模块信息已应用');
end;

procedure TMainForm.BtnOpenExtrasClick(Sender: TObject);
var
  dlg: TProjectExtDialog;
begin
  if (not FHasProject) or (FProject = nil) then
  begin
    SetStatus('请先打开工程，再编辑扩展配置');
    Exit;
  end;
  ApplyModuleInfo;
  dlg := TProjectExtDialog.Create(Self);
  try
    dlg.BindProject(FProject, FProjectDir);
    if dlg.ShowModal = mrOk then
    begin
      FDirty := True;
      UpdateFormCaption;
      UpdateProjectVisuals;
      LoadModuleInfo;
      LogLine('工程扩展配置已应用（音频/界面皮肤/子菜单/战斗/点击历史；尚未保存到磁盘）。');
      SetStatus('工程扩展配置已应用');
    end;
  finally
    dlg.Free;
  end;
end;

procedure TMainForm.BtnOpenTemplatesClick(Sender: TObject);
begin
  OpenTemplateLibrary(TemplateKindBattle);
end;

procedure TMainForm.MenuItemTemplateLibClick(Sender: TObject);
begin
  OpenTemplateLibrary(TemplateKindBattle);
end;

procedure TMainForm.MenuItemTemplateBattleClick(Sender: TObject);
begin
  OpenTemplateLibrary(TemplateKindBattle);
end;

procedure TMainForm.MenuItemTemplateMiniClick(Sender: TObject);
begin
  OpenTemplateLibrary(TemplateKindMiniGame);
end;

procedure TMainForm.MenuItemTemplateInteractClick(Sender: TObject);
begin
  OpenTemplateLibrary(TemplateKindInteraction);
end;

function ContextNodeFullPath(P: TV2Project; Target: TV2Node): string;
var
  found: string;

  function Walk(N: TV2Node; const Prefix: string): Boolean;
  var
    i: Integer;
    child: TV2Node;
    cp: string;
  begin
    if N = Target then
    begin
      found := Prefix;
      Exit(True);
    end;
    for i := 0 to N.Children.Count - 1 do
    begin
      child := TV2Node(N.Children[i]);
      cp := Prefix + ':' + IntToStr(child.ID);
      if Walk(child, cp) then Exit(True);
    end;
    Result := False;
  end;

begin
  Result := '';
  if (P = nil) or (P.Root = nil) or (Target = nil) then Exit;
  found := '';
  if Walk(P.Root, IntToStr(P.Root.ID)) then
    Result := found;
end;

function TopScenePathOf(P: TV2Project; const APath: string): string;
var
  p2: Integer;
begin
  Result := APath;
  if (P = nil) or (P.Root = nil) or (APath = '') then Exit;
  if APath = IntToStr(P.Root.ID) then
  begin
    if P.Root.Children.Count > 0 then
      Result := IntToStr(P.Root.ID) + ':' + IntToStr(TV2Node(P.Root.Children[0]).ID)
    else
      Result := '';
    Exit;
  end;
  p2 := Pos(':', Copy(APath, 3, MaxInt));
  if p2 > 0 then
    Result := Copy(APath, 1, p2 + 1);
end;

procedure TMainForm.HandleTemplateInsert(Sender: TObject; AKind, AIndex: Integer;
  const AEntryScenePath, AReturnPath: string; AAddEntry: Boolean;
  out AMessage: string);
var
  node: TV2Node;
  info: string;
  ok: Boolean;
begin
  node := nil;
  info := '';
  if (not FHasProject) or (FProject = nil) then
  begin
    AMessage := '请先打开或新建工程，再插入模板。';
    Exit;
  end;
  if AKind = TemplateKindBattle then
    ok := InsertBattleTemplateEx(FProject, AIndex, AEntryScenePath, AReturnPath, '', AAddEntry, node, info)
  else if AKind = TemplateKindMiniGame then
    ok := InsertMiniGameTemplateEx(FProject, AIndex, AEntryScenePath, AReturnPath, '', AAddEntry, node, info)
  else
    ok := InsertInteractionTemplateEx(FProject, AIndex, AEntryScenePath, AReturnPath, '', AAddEntry, node, info);
  if ok then
  begin
    FLastTemplateNode := node;
    FDirty := True;
    UpdateFormCaption;
    LogLine(info);
    SetStatus(info);
  end;
  AMessage := info;
end;

procedure TMainForm.OpenTemplateLibrary(AKind: Integer);
var
  dlg: TGameTemplateDialog;
  curPath: string;
begin
  if (not FHasProject) or (FProject = nil) then
  begin
    ShowMessage('请先在“文件”菜单中新建或打开一个工程，再使用模板库。');
    Exit;
  end;
  curPath := '';
  if FContextNode <> nil then
    curPath := TopScenePathOf(FProject, ContextNodeFullPath(FProject, FContextNode));
  if curPath = '' then
    curPath := TopScenePathOf(FProject, IntToStr(FProject.Root.ID));
  try
    try
      dlg := TGameTemplateDialog.Create(Self);
    except
      on E: Exception do
      begin
        LogLine('打开模板库失败：' + E.ClassName + ': ' + E.Message);
        ShowMessage('打开模板库失败：' + E.ClassName + ': ' + E.Message);
        Exit;
      end;
    end;
    try
      dlg.BindProject(FProject, curPath);
      dlg.OnInsertTemplate := HandleTemplateInsert;
      dlg.SelectKind(AKind);
      dlg.ShowModal;
    finally
      dlg.Free;
      dlg := nil;
    end;
  except
    on E: Exception do
    begin
      LogLine('模板库异常：' + E.ClassName + ': ' + E.Message);
      ShowMessage('模板库异常：' + E.ClassName + ': ' + E.Message);
    end;
  end;
  if FLastTemplateNode <> nil then
  begin
    RebuildAll;
    PageMain.ActivePage := TabContext;
    SelectContextNode(FLastTemplateNode);
    FLastTemplateNode := nil;
  end;
end;

{ ============================== validation =============================== }

function TMainForm.RunValidationToLog: Boolean;
var
  v: TContextValidation;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then Exit;
  ApplyModuleInfo;
  v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
  try
    MemoLog.Lines.Clear;
    v.SaveToLines(MemoLog.Lines);
    Result := v.Ok;
    if not FLogExpanded then
    begin
      FLogExpanded := True;
      MemoLog.Visible := True;
      LogPanel.Height := 148;
      BtnToggleLog.Caption := '收起面板';
    end;
    if Assigned(LblLogSummary) then
    begin
      LblLogSummary.Caption := '诊断结果  ·  ' + LclText(v.Summary);
      if Result then
        LblLogSummary.Font.Color := MakeEditorPalette(False).Success
      else
        LblLogSummary.Font.Color := MakeEditorPalette(False).Danger;
    end;
    if Result then
    begin
      LogLine('验证通过：' + LclText(v.Summary));
      SetStatus('验证通过：' + LclText(v.Summary));
    end
    else
    begin
      LogLine('验证未通过：' + LclText(v.Summary));
      SetStatus('验证未通过：' + LclText(v.Summary));
    end;
  finally
    v.Free;
  end;
end;

{ ============================== file actions ============================= }

function TMainForm.ConfirmDiscard: Boolean;
begin
  if not FSmokeMode then
    if not CloseAllItemEditors then Exit(False);
  if (not FDirty) or FSmokeMode then Exit(True);
  Result := MessageDlg('当前工程有未保存的修改，确定放弃？', mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TMainForm.ConfirmAction(const Msg: string): Boolean;
begin
  if FSmokeMode then Exit(True);
  Result := MessageDlg(Msg, mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TMainForm.SaveProject: Boolean;
var
  saveNode: TV2Node;
  saveTask: TV2Task;
  saveNum: TV2Number;
  saveCode: Integer;
  saveRes: UTF8String;
  v: TContextValidation;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then Exit;
  if FProjectDir = '' then
    Exit(SaveProjectAs);
  ApplyModuleInfo;
  if not FSmokeMode then
  begin
    v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
    try
      if not v.Ok then
        if MessageDlg('数据检查发现 ' + IntToStr(v.Errors.Count) + ' 项错误：' +
          LineEnding + string(v.Errors[0]) + LineEnding + LineEnding +
          '是否仍要保存当前工程？', mtWarning, [mbYes, mbNo], 0) <> mrYes then
          Exit;
    finally
      v.Free;
    end;
  end;
  if not SaveProjectToDir(FProject, FProjectDir) then
  begin
    ShowMessage('保存 project.json 失败，请检查目录写入权限。');
    Exit;
  end;
  saveNode := FContextNode;
  saveTask := FTaskNode;
  saveNum := FNumber;
  saveCode := FCodeIdx;
  saveRes := FResName;
  FDirty := False;
  RebuildAll;
  FContextNode := saveNode;
  FTaskNode := saveTask;
  FNumber := saveNum;
  FCodeIdx := saveCode;
  FResName := saveRes;
  if not FLoadingTree then
  begin
    SelectContextNode(saveNode);
    SelectTaskNode(saveTask);
    RebuildNumberList;
    RebuildCodeList;
    RebuildResourceList;
  end;
  UpdateFormCaption;
  LogLine('已保存 project.json：' + string(FProjectDir));
  SetStatus('已保存 project.json');
  Result := True;
end;

function TMainForm.SaveProjectAs: Boolean;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then Exit;
  if FProjectDir <> '' then
    SelectProjectDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  SelectProjectDialog.Title := '选择保存工程目录（project.json 将写入该目录）';
  if not SelectProjectDialog.Execute then Exit;
  FProjectDir := U8Text(IncludeTrailingPathDelimiter(SelectProjectDialog.FileName));
  Result := SaveProject;
end;

function TMainForm.LoadProjectDir(const Dir: string; Quiet: Boolean): Boolean;
var
  d: string;
  p: TV2Project;
begin
  Result := False;
  if not Quiet and not ConfirmDiscard then Exit;
  if Quiet and not CloseAllItemEditors then Exit;
  ClearProjectState;
  d := IncludeTrailingPathDelimiter(Dir);
  try
    p := TV2Project.Create;
    try
      p.LoadJsonFile(U8Text(d) + U8Text('project.json'));
    except
      on E: Exception do
      begin
        p.Free;
        UpdateFormCaption;
        if not Quiet then
          ShowMessage('打开工程失败：' + E.Message);
        Exit;
      end;
    end;
    FProject := p;
    FProjectDir := U8Text(d);
    FHasProject := True;
    FDirty := False;
    FLoadingTree := True;
    FLoadingLists := True;
    try
      FContextNode := FindFirstInteractive(FProject);
      if FContextNode = nil then
        FContextNode := FProject.Root;
      FTaskNode := FProject.TaskRoot;
      FNumber := nil;
      FCodeIdx := -1;
      FResName := '';
    finally
      FLoadingTree := False;
      FLoadingLists := False;
    end;
    LoadModuleInfo;
    LoadExternalEditors;
    RebuildAll;
    SelectContextNode(FContextNode);
    RebuildTaskTree;
    SelectTaskNode(FTaskNode);
    RebuildNumberList;
    RebuildCodeList;
    RebuildResourceList;
    LogLine('已加载 v2 工程：' + LclText(FProject.Title) + '（节点 ' +
      IntToStr(CountNodesIn(FProject.Root)) + '，任务 ' +
      IntToStr(CountTasksIn(FProject.TaskRoot) - 1) + '）');
    SetStatus('已加载 v2 工程：' + LclText(FProject.Title));
    UpdateFormCaption;
    Result := True;
  except
    on E: Exception do
    begin
      ClearProjectState;
      if not Quiet then
        ShowMessage('打开工程失败：' + E.Message);
      Result := False;
    end;
  end;
end;

procedure TMainForm.MenuItemFileNewClick(Sender: TObject);
var
  ch: TV2Node;
begin
  if not ConfirmDiscard then Exit;
  ClearProjectState;
  FProject := TV2Project.Create;
  FProject.Title := U8Text('新对话工程');
  FProject.Root.Expanded := True;
  ch := FProject.Root.AddChild('Interactive', 1);
  ch.Text := U8Text('序章');
  ch.Expanded := True;
  ch.OriginText.Add(U8Text('新对话从这里开始。'));
  FProject.Root.Entry := U8Text('0:1');
  FProjectDir := '';
  FHasProject := True;
  FDirty := True;
  FContextNode := ch;
  FTaskNode := FProject.TaskRoot;
  FNumber := nil;
  FCodeIdx := -1;
  FResName := '';
  LoadModuleInfo;
  RebuildAll;
  SelectContextNode(ch);
  RebuildTaskTree;
  SelectTaskNode(FTaskNode);
  LogLine('已新建空白对话工程，请使用 File > 另存为 选择目录保存。');
  SetStatus('已新建对话工程（未保存）');
  UpdateFormCaption;
end;

procedure TMainForm.MenuItemFileOpenClick(Sender: TObject);
begin
  if SelectProjectDialog.Execute then
    LoadProjectDir(SelectProjectDialog.FileName, False);
end;

procedure TMainForm.MenuItemFileSaveClick(Sender: TObject);
begin
  SaveProject;
end;

procedure TMainForm.MenuItemFileSaveAsClick(Sender: TObject);
begin
  SaveProjectAs;
end;

procedure TMainForm.MenuItemFileExitClick(Sender: TObject);
begin
  Close;
end;

{ ============================== compile menu ============================= }

procedure TMainForm.MenuItemCompileScriptClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  if PageMain.ActivePage = TabContext then
  begin
    if FContextNode <> nil then OpenNodeDialog(True);
  end
  else if PageMain.ActivePage = TabTask then
  begin
    if FTaskNode <> nil then OpenTaskDialog(True);
  end
  else if PageMain.ActivePage = TabNumber then
  begin
    if FNumber <> nil then OpenNumberDialog(True);
  end
  else if PageMain.ActivePage = TabCodeHouse then
    OpenCodeDialog
  else
    SetStatus('请先切换到有脚本的对象页签（Context / Task / Number / Code House）');
end;

procedure TMainForm.MenuItemCompileCleanCacheClick(Sender: TObject);
begin
  LogLine('当前引擎使用 Z.PascalScript 即时编译，不再产生旧版磁盘字节码缓存；无需清理缓存目录。');
  SetStatus('无磁盘字节码缓存需要清理');
end;

procedure TMainForm.MenuItemCompileValidateClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  ApplyModuleInfo;
  RunValidationToLog;
end;

procedure TMainForm.LaunchRunner;
var
  runner: string;
  proc: TProcess;
begin
  if not FHasProject then Exit;
  ApplyModuleInfo;
  if FDirty or (FProjectDir = '') then
  begin
    if not SaveProject then Exit;
  end;
  runner := ExtractFilePath(ParamStr(0)) + 'zcontext_runner.exe';
  if not FileExists(runner) then
  begin
    LogLine('未找到运行器：' + runner);
    ShowMessage('未找到运行器：' + runner + LineEnding + '请先构建 zcontext_runner。');
    Exit;
  end;
  try
    proc := TProcess.Create(nil);
    try
      proc.Executable := runner;
      proc.Parameters.Add(ExcludeTrailingPathDelimiter(string(FProjectDir)));
      proc.Options := [poNoConsole];
      proc.Execute;
    finally
      proc.Free;
    end;
    LogLine('已启动运行预览：' + runner + ' ' + string(FProjectDir));
    SetStatus('已启动运行预览');
  except
    on E: Exception do
    begin
      LogLine('启动运行预览失败：' + E.Message);
      ShowMessage('启动运行预览失败：' + E.Message);
    end;
  end;
end;

procedure TMainForm.MenuItemCompileSimulateClick(Sender: TObject);
begin
  LaunchRunner;
end;

procedure TMainForm.MenuItemCompilePackClick(Sender: TObject);
var
  outFile: UTF8String;
begin
  if not FHasProject or (FProject = nil) then Exit;
  ApplyModuleInfo;
  if not RunValidationToLog then
  begin
    ShowMessage('验证未通过，请先修复错误后再打包。');
    Exit;
  end;
  if FProjectDir <> '' then
    SavePackDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  if FProject.StateFilePrefix <> '' then
    SavePackDialog.FileName := string(FProject.StateFilePrefix) + '.ctxpkg'
  else
    SavePackDialog.FileName := 'game.ctxpkg';
  if not SavePackDialog.Execute then Exit;
  outFile := U8Text(SavePackDialog.FileName);
  if PackProjectToFile(FProject, FProjectDir, outFile) then
  begin
    LogLine('已打包：' + SavePackDialog.FileName);
    SetStatus('已打包：' + SavePackDialog.FileName);
  end
  else
  begin
    LogLine('打包失败：请检查资源目录和输出路径。');
    ShowMessage('打包失败，请检查资源目录和输出路径。');
  end;
end;

procedure TMainForm.GenerateScriptTemplateForCurrent;
var
  script: TV2Script;
  what, tpl, c: string;
begin
  script := nil;
  what := '';
  tpl := '';
  if PageMain.ActivePage = TabContext then
  begin
    if FContextNode <> nil then
    begin
      script := FContextNode.Script;
      what := '节点 ' + LclText(PathOfNodeIn(FProject, FContextNode));
      c := LowerCase(Trim(string(FContextNode.Cls)));
      if (c = 'base') or (c = '!base') or (c = 'container') or (c = 'introduce') then
      begin
        LogLine('该节点类型（' + string(FContextNode.Cls) + '）不支持脚本模板；请选择章节、选项或弹窗返回节点。');
        SetStatus('该节点类型不支持脚本');
        Exit;
      end;
      tpl := BuildNodeScriptTemplate(FContextNode, FProject);
    end;
  end
  else if PageMain.ActivePage = TabTask then
  begin
    if FTaskNode <> nil then
    begin
      script := FTaskNode.Script;
      what := '任务 ' + LclText(PathOfTaskIn(FProject, FTaskNode));
      tpl := BuildTaskScriptTemplate(FTaskNode, FProject);
    end;
  end
  else if PageMain.ActivePage = TabNumber then
  begin
    if FNumber <> nil then
    begin
      script := FNumber.Script;
      what := '数值 ' + LclText(FNumber.SymbolName);
      tpl := BuildNumberScriptTemplate(FNumber, FProject);
    end;
  end;
  if script = nil then
  begin
    LogLine('当前页签没有可生成脚本模板的对象；请先在 Context / Task / Number 中选中对象。');
    SetStatus('请先选中节点、任务或数值模块');
    Exit;
  end;
  if Trim(tpl) = '' then Exit;
  if script.Code.Count > 0 then
  begin
    if MessageDlg('“' + what + '”已有脚本代码，确定用脚本模板覆盖？',
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
  end;
  script.Code.Text := tpl;
  script.Active := True;
  FDirty := True;
  if PageMain.ActivePage = TabContext then UpdateContextPreview
  else if PageMain.ActivePage = TabTask then UpdateTaskPreview
  else UpdateNumberPreview;
  UpdateFormCaption;
  LogLine('已为 ' + what + ' 生成脚本模板。');
  SetStatus('已生成脚本模板');
end;

procedure TMainForm.MenuItemCompileGenerateScriptClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  GenerateScriptTemplateForCurrent;
end;

procedure TMainForm.MenuItemCompileMacroInfoClick(Sender: TObject);
var
  v: TContextValidation;
  msg: string;
begin
  if not FHasProject or (FProject = nil) then Exit;
  ApplyModuleInfo;
  v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
  try
    msg := 'Title=' + LclText(FProject.Title) +
      ' | Author=' + LclText(FProject.Author) +
      ' | Web=' + LclText(FProject.Web) +
      ' | Nodes=' + IntToStr(CountNodesIn(FProject.Root)) +
      ' | Tasks=' + IntToStr(CountTasksIn(FProject.TaskRoot) - 1) +
      ' | Numbers=' + IntToStr(FProject.Numbers.Count) +
      ' | ScriptUnits=' + IntToStr(FProject.ScriptUnits.Count) +
      ' | Resources=' + IntToStr(FProject.ResourceNames.Count) +
      ' | ' + LclText(v.Summary);
    LogLine('模块 / 宏信息：' + msg);
  finally
    v.Free;
  end;
  SetStatus('已输出模块 / 宏信息到日志');
end;

procedure TMainForm.MenuItemCompileCheckAllClick(Sender: TObject);
var
  units, errors: TStringList;
  checkedCount: Integer;

  function CheckOne(const AName, ACode: string; AKind: TZEditorScriptKind): Boolean;
  var
    rpt: string;
  begin
    Result := True;
    if Trim(ACode) = '' then Exit;
    Inc(checkedCount);
    if not CheckPascalScriptSource(ACode, AKind, AName, units, rpt) then
    begin
      errors.Add(AName + '：' + StringReplace(StringReplace(rpt, #13#10, '；', [rfReplaceAll]),
        #10, '；', [rfReplaceAll]));
      Result := False;
    end;
  end;

  procedure CheckScript(const AName: string; AScript: TV2Script);
  begin
    if (AScript <> nil) and (AScript.Code.Count > 0) then
      CheckOne(AName, string(AScript.Code.Text), eskLegacyFragment);
  end;

  procedure WalkNodes(N: TV2Node);
  var
    i: Integer;
  begin
    if N = nil then Exit;
    CheckScript('节点 ' + string(PathOfNodeIn(FProject, N)) + ' 脚本', N.Script);
    for i := 0 to N.Children.Count - 1 do
      WalkNodes(TV2Node(N.Children[i]));
  end;

  procedure WalkTasks(T: TV2Task);
  var
    i: Integer;
  begin
    if T = nil then Exit;
    if T.Children.Count > 0 then
      CheckScript('任务 ' + LclText(T.Name) + ' 脚本', T.Script);
    for i := 0 to T.Children.Count - 1 do
      WalkTasks(TV2Task(T.Children[i]));
  end;

var
  i: Integer;
  u: TV2ScriptUnit;
  num: TV2Number;
  src, head: string;
begin
  if not FHasProject or (FProject = nil) then Exit;
  ApplyModuleInfo;
  units := TStringList.Create;
  errors := TStringList.Create;
  checkedCount := 0;
  try
    for i := 0 to FProject.ScriptUnits.Count - 1 do
    begin
      u := TV2ScriptUnit(FProject.ScriptUnits[i]);
      if Trim(string(u.Name)) <> '' then
        units.Add(string(u.Name));
    end;
    MemoLog.Lines.Clear;
    WalkNodes(FProject.Root);
    WalkTasks(FProject.TaskRoot);
    for i := 0 to FProject.Numbers.Count - 1 do
    begin
      num := TV2Number(FProject.Numbers[i]);
      CheckScript('数值 ' + LclText(num.SymbolName) + ' 脚本', num.Script);
    end;
    for i := 0 to FProject.ScriptUnits.Count - 1 do
    begin
      u := TV2ScriptUnit(FProject.ScriptUnits[i]);
      src := string(u.Source.Text);
      if Trim(src) = '' then Continue;
      head := Trim(Copy(StringReplace(src, #13#10, #10, [rfReplaceAll]), 1, 5));
      if SameText(Copy(head, 1, 5), 'unit ') or SameText(head, 'unit'#10) then
        CheckOne('脚本库 ' + LclText(u.Name), src, eskPascalUnit)
      else
        CheckOne('脚本库 ' + LclText(u.Name), src, eskLegacyLibrary);
    end;
    if errors.Count = 0 then
    begin
      LogLine('全工程脚本语法检查通过：共检查 ' + IntToStr(checkedCount) + ' 段脚本。');
      SetStatus('脚本语法检查通过：' + IntToStr(checkedCount) + ' 段');
    end
    else
    begin
      for i := 0 to errors.Count - 1 do
        MemoLog.Lines.Add(errors[i]);
      LogLine('全工程脚本语法检查未通过：' + IntToStr(errors.Count) + ' 处问题，已检查 ' +
        IntToStr(checkedCount) + ' 段。');
      SetStatus('脚本语法检查未通过：' + IntToStr(errors.Count) + ' 处问题');
    end;
  finally
    units.Free;
    errors.Free;
  end;
end;

procedure TMainForm.MenuItemCompileExportTransClick(Sender: TObject);
begin
  LogLine('导出翻译源功能在当前版本尚未启用，入口保留在 Compile 菜单。');
  SetStatus('导出翻译源尚未启用');
end;

procedure TMainForm.MenuItemCompileImportTransClick(Sender: TObject);
begin
  LogLine('导入翻译源功能在当前版本尚未启用，入口保留在 Compile 菜单。');
  SetStatus('导入翻译源尚未启用');
end;

{ ================================ smoke ================================== }

procedure TMainForm.RunSmoke;
var
  res, origLines, codeOrig, tmpLines: TStringList;
  msg, origText, origOrigin, nodePath, origNumName, origNumSym, smokeTmp: string;
  origBgm, origSound, origMenu, origBattle, err: string;
  origAudioJson, origMenusJson, origBattlesJson: UTF8String;
  origImages, origVideos: TStringList;
  dlg: TItemEditorDialog;
  ext: TProjectExtDialog;
  origMenuCount, origBattleCount: Integer;
  keepNode: TV2Node;
  num: TV2Number;
  t: TV2Task;
  p2: TV2Project;
  n2: TV2Node;
  v: TContextValidation;
  isx: TEditorIntelliSense;
  decl: TEditorDeclaration;
  sr: TEditorSymbolSearchResult;
  sample: string;
  i, hitLine: Integer;
  hitFound: Boolean;
begin
  FSmokeMode := True;
  res := TStringList.Create;
  msg := '';
  try
    try
      if not LoadProjectDir(SmokeDir, True) then
        raise Exception.Create('load failed');
      if TreeContext.Items.Count < 1 then
        raise Exception.Create('tree not populated');
      if FContextNode = nil then
        raise Exception.Create('default selection is nil');
      keepNode := FContextNode;

      { TreeView/modal node property roundtrip. }
      dlg := TItemEditorDialog.Create(nil);
      try
        dlg.BindNode(keepNode, 'smoke');
        origText := dlg.EdText.Text;
        dlg.EdText.Text := origText + ' *';
        if not dlg.ApplyEdits then
          raise Exception.Create('apply failed');
        if keepNode.Text <> U8Text(origText + ' *') then
          raise Exception.Create('edited text not applied');
        dlg.EdText.Text := origText;
        if not dlg.ApplyEdits then
          raise Exception.Create('restore apply failed');
        if keepNode.Text <> U8Text(origText) then
          raise Exception.Create('edited text not restored');

        { Script code editing roundtrip on the selected node. }
        if keepNode.Script <> nil then
        begin
          codeOrig := TStringList.Create;
          try
            codeOrig.Assign(keepNode.Script.Code);
            dlg.BindNode(keepNode, 'smoke');
            tmpLines := TStringList.Create;
            try
              tmpLines.Assign(codeOrig);
              tmpLines.Add('// smoke');
              dlg.EditorScript.Lines.Assign(tmpLines);
            finally
              tmpLines.Free;
            end;
            if not dlg.ApplyEdits then
              raise Exception.Create('script apply failed');
            if (keepNode.Script.Code.Count <> codeOrig.Count + 1) or
               (Trim(keepNode.Script.Code[keepNode.Script.Code.Count - 1]) <> '// smoke') then
              raise Exception.Create('script edit not applied');
            dlg.BindNode(keepNode, 'smoke');
            dlg.EditorScript.Lines.Assign(codeOrig);
            if not dlg.ApplyEdits then
              raise Exception.Create('script restore apply failed');
            if keepNode.Script.Code.Count <> codeOrig.Count then
              raise Exception.Create('script edit not restored');
          finally
            codeOrig.Free;
          end;
        end;
      finally
        dlg.Free;
      end;

      { Node rich fields roundtrip: images/videos/bgm/sound/menu/battle. }
      origImages := TStringList.Create;
      origVideos := TStringList.Create;
      try
        origImages.Assign(keepNode.Images);
        origVideos.Assign(keepNode.Videos);
        origBgm := string(keepNode.Bgm);
        origSound := string(keepNode.Sound);
        origMenu := string(keepNode.Menu);
        origBattle := string(keepNode.Battle);
        dlg := TItemEditorDialog.Create(nil);
        try
          dlg.BindNode(keepNode, 'smoke-ext');
          dlg.MemoImages.Text := 'probe/a.png' + #10 + 'probe/b.png';
          dlg.MemoVideos.Text := 'probe/movie.mp4';
          dlg.EdNodeBgm.Text := 'probe/bgm';
          dlg.EdNodeSound.Text := 'probe/sfx';
          if dlg.CbNodeMenu.Items.Count > 1 then
            dlg.CbNodeMenu.ItemIndex := 1
          else
            dlg.CbNodeMenu.ItemIndex := 0;
          if dlg.CbNodeBattle.Items.Count > 1 then
            dlg.CbNodeBattle.ItemIndex := 1
          else
            dlg.CbNodeBattle.ItemIndex := 0;
          if not dlg.ApplyEdits then
            raise Exception.Create('node ext apply failed');
          if (keepNode.Images.Count <> 2) or (string(keepNode.Images[1]) <> 'probe/b.png') then
            raise Exception.Create('node ext images not applied');
          if (keepNode.Videos.Count <> 1) or (string(keepNode.Videos[0]) <> 'probe/movie.mp4') then
            raise Exception.Create('node ext videos not applied');
          if keepNode.Bgm <> U8Text('probe/bgm') then
            raise Exception.Create('node ext bgm not applied');
          if keepNode.Sound <> U8Text('probe/sfx') then
            raise Exception.Create('node ext sound not applied');
          if dlg.CbNodeMenu.ItemIndex > 0 then
            if keepNode.Menu <> U8Text(dlg.CbNodeMenu.Items[dlg.CbNodeMenu.ItemIndex]) then
              raise Exception.Create('node ext menu not applied');
          if dlg.CbNodeBattle.ItemIndex > 0 then
            if keepNode.Battle <> U8Text(dlg.CbNodeBattle.Items[dlg.CbNodeBattle.ItemIndex]) then
              raise Exception.Create('node ext battle not applied');
          dlg.BindNode(keepNode, 'smoke-ext-restore');
          dlg.MemoImages.Lines.Assign(origImages);
          dlg.MemoVideos.Lines.Assign(origVideos);
          dlg.EdNodeBgm.Text := LclText(UTF8String(origBgm));
          dlg.EdNodeSound.Text := LclText(UTF8String(origSound));
          dlg.CbNodeMenu.ItemIndex := dlg.CbNodeMenu.Items.IndexOf(LclText(UTF8String(origMenu)));
          if dlg.CbNodeMenu.ItemIndex < 0 then dlg.CbNodeMenu.ItemIndex := 0;
          dlg.CbNodeBattle.ItemIndex := dlg.CbNodeBattle.Items.IndexOf(LclText(UTF8String(origBattle)));
          if dlg.CbNodeBattle.ItemIndex < 0 then dlg.CbNodeBattle.ItemIndex := 0;
          if not dlg.ApplyEdits then
            raise Exception.Create('node ext restore apply failed');
          if (keepNode.Images.Count <> origImages.Count) or
             (keepNode.Videos.Count <> origVideos.Count) or
             (string(keepNode.Bgm) <> origBgm) or
             (string(keepNode.Sound) <> origSound) or
             (string(keepNode.Menu) <> origMenu) or
             (string(keepNode.Battle) <> origBattle) then
            raise Exception.Create('node ext restore mismatch');
        finally
          dlg.Free;
        end;
      finally
        origImages.Free;
        origVideos.Free;
      end;

      { Project extras dialog: bind -> modify audio -> apply -> restore. }
      origAudioJson := UTF8String(ProjectExtrasToJsonText(FProject, 'audio'));
      origMenusJson := UTF8String(ProjectExtrasToJsonText(FProject, 'menus'));
      origBattlesJson := UTF8String(ProjectExtrasToJsonText(FProject, 'battles'));
      origMenuCount := FProject.Menus.Count;
      origBattleCount := FProject.Battles.Count;
      ext := TProjectExtDialog.Create(nil);
      try
        ext.BindProject(FProject, FProjectDir);
        ext.EdAudioBgm.Text := 'probe/theme.wav';
        ext.EdAudioClick.Text := 'probe/click.wav';
        ext.MemoAudioSounds.Lines.Clear;
        ext.MemoAudioSounds.Lines.Add('probe=probe/sound.wav');
        ext.BtnApplyClick(nil);
        if ext.ModalResult <> mrOk then
          raise Exception.Create('project extras apply not ok');
        if FProject.Audio.Bgm <> U8Text('probe/theme.wav') then
          raise Exception.Create('project extras audio bgm not applied');
        if FProject.Audio.Click <> U8Text('probe/click.wav') then
          raise Exception.Create('project extras audio click not applied');
        if (FProject.Audio.Sounds.Count <> 1) or (FProject.Audio.Sounds[0] <> 'probe=probe/sound.wav') then
          raise Exception.Create('project extras audio sounds not applied');
        if (FProject.Menus.Count <> origMenuCount) or (FProject.Battles.Count <> origBattleCount) then
          raise Exception.Create('project extras menus/battles changed on apply');
      finally
        ext.Free;
      end;
      err := '';
      ApplyProjectExtrasFromJsonText(FProject, 'audio', origAudioJson, err);
      if err <> '' then raise Exception.Create('project extras audio restore failed: ' + err);
      err := '';
      ApplyProjectExtrasFromJsonText(FProject, 'menus', origMenusJson, err);
      if err <> '' then raise Exception.Create('project extras menus restore failed: ' + err);
      err := '';
      ApplyProjectExtrasFromJsonText(FProject, 'battles', origBattlesJson, err);
      if err <> '' then raise Exception.Create('project extras battles restore failed: ' + err);
      if (FProject.Menus.Count <> origMenuCount) or (FProject.Battles.Count <> origBattleCount) then
        raise Exception.Create('project extras restore count mismatch');

      { Script IntelliSense declaration lookup / symbol search / UI jump smoke. }
      sample :=
        'unit ZCtxSmokeIS;' + #10 +
        'interface' + #10 +
        'uses System;' + #10 +
        'type' + #10 +
        '  TCounter = class' + #10 +
        '  public' + #10 +
        '    function Add(A, B: Integer): Integer;' + #10 +
        '  end;' + #10 +
        'var' + #10 +
        '  GCount: Integer;' + #10 +
        'implementation' + #10 +
        'function TCounter.Add(A, B: Integer): Integer;' + #10 +
        'begin' + #10 +
        '  Result := A + B;' + #10 +
        'end;' + #10 +
        'procedure Demo;' + #10 +
        'var' + #10 +
        '  C: TCounter;' + #10 +
        '  X: Integer;' + #10 +
        'begin' + #10 +
        '  X := C.Add(1, 2);' + #10 +
        '  GCount := X;' + #10 +
        'end;' + #10 +
        'end.';
      isx := TEditorIntelliSense.Create;
      try
        decl := isx.QueryDeclaration(sample, 21, 11);
        if (not decl.Found) or (not decl.Jumpable) or
           (Pos('TCounter.Add', decl.QualifiedName) = 0) or
           ((decl.Line <> 7) and (decl.Line <> 12)) then
          raise Exception.Create('intellisense declaration Add failed');
        decl := isx.QueryDeclaration(sample, 22, 3);
        if (not decl.Found) or (not decl.Jumpable) or (decl.Line <> 10) then
          raise Exception.Create('intellisense declaration GCount failed');
        decl := isx.QueryDeclaration(sample, 22, 13);
        if (not decl.Found) or (not decl.Jumpable) or (decl.Line <> 19) then
          raise Exception.Create('intellisense declaration local X failed');
        sr := isx.QuerySymbols(sample, 'Add', 50);
        try
          hitFound := False;
          for i := 0 to High(sr.Items) do
            if (Pos('TCounter.Add', sr.Items[i].QualifiedName) > 0) and sr.Items[i].Jumpable then
              hitFound := True;
          if not hitFound then
            raise Exception.Create('intellisense symbol search Add failed');
        finally
          sr.Free;
        end;
        sr := isx.QuerySymbols(sample, 'GCount', 50);
        try
          if (Length(sr.Items) = 0) or (sr.Items[0].Line <> 10) then
            raise Exception.Create('intellisense symbol search GCount failed');
        finally
          sr.Free;
        end;
      finally
        isx.Free;
      end;

      { Real dialog code path: bound SynEdit + F12/声明 button jump + Alt+Left back. }
      dlg := TItemEditorDialog.Create(nil);
      try
        dlg.SetProjectContext(FProject, string(FProjectDir));
        dlg.BindNode(keepNode, 'smoke-nav');
        dlg.EditorScript.Lines.Text := sample;
        dlg.Show;
        Application.ProcessMessages;
        dlg.EditorScript.SetFocus;
        dlg.EditorScript.CaretY := 21;
        dlg.EditorScript.CaretX := 11;
        dlg.BtnGoDeclClick(nil);
        hitLine := dlg.EditorScript.CaretY;
        if (hitLine <> 7) and (hitLine <> 12) then
          raise Exception.CreateFmt('editor jump to declaration failed: line=%d', [hitLine]);
        dlg.Hide;
      finally
        dlg.Free;
      end;

      { Number property roundtrip. }
      if FProject.Numbers.Count > 0 then
      begin
        num := TV2Number(FProject.Numbers[0]);
        dlg := TItemEditorDialog.Create(nil);
        try
          dlg.BindNumber(num, 'smoke');
          origNumSym := dlg.EdSymbol.Text;
          origNumName := dlg.EdText.Text;
          if origNumSym = '' then
            raise Exception.Create('number symbol not populated');
          dlg.EdText.Text := origNumName + '测';
          if not dlg.ApplyEdits then
            raise Exception.Create('number apply failed');
          if num.Name <> U8Text(origNumName + '测') then
            raise Exception.Create('number edit not applied');
          dlg.BindNumber(num, 'smoke');
          dlg.EdText.Text := origNumName;
          if not dlg.ApplyEdits then
            raise Exception.Create('number restore failed');
          if num.Name <> U8Text(origNumName) then
            raise Exception.Create('number restore mismatch');
        finally
          dlg.Free;
        end;
      end;

      { Task property loading. }
      if (FProject.TaskRoot <> nil) and (FProject.TaskRoot.Children.Count > 0) then
      begin
        t := TV2Task(FProject.TaskRoot.Children[0]);
        dlg := TItemEditorDialog.Create(nil);
        try
          dlg.BindTask(t, 'smoke');
          if dlg.EdClass.Text <> LclText(t.Cls) then
            raise Exception.Create('task class not populated');
        finally
          dlg.Free;
        end;
      end;

      { Module information is loaded into the legacy tab controls. }
      if EdTitle.Text <> LclText(FProject.Title) then
        raise Exception.Create('project title not populated');

      { Optional GUI save + reload UTF-8 roundtrip (run only on a temp copy). }
      if SmokeSaveTest then
      begin
        smokeTmp := IncludeTrailingPathDelimiter(GetTempDir) + 'zctx_editor_smoke_save';
        ForceDirectories(ExcludeTrailingPathDelimiter(smokeTmp));
        smokeTmp := IncludeTrailingPathDelimiter(smokeTmp);
        if not SameText(string(keepNode.Cls), 'Interactive') then
        begin
          keepNode := FindFirstInteractive(FProject);
          if keepNode = nil then
            raise Exception.Create('save-test no Interactive node');
        end;
        nodePath := string(PathOfNodeIn(FProject, keepNode));
        origText := LclText(keepNode.Text);
        origLines := TStringList.Create;
        try
          origLines.Assign(keepNode.OriginText);
          dlg := TItemEditorDialog.Create(nil);
          try
            dlg.BindNode(keepNode, 'smoke-save');
            dlg.EdText.Text := origText + '·测';
            dlg.MemoMain.Lines.Add('，中文校验');
            if not dlg.ApplyEdits then
              raise Exception.Create('save-test apply failed');
          finally
            dlg.Free;
          end;
          if not SaveProjectToDir(FProject, U8Text(smokeTmp)) then
            raise Exception.Create('save-test save failed');
          p2 := TV2Project.Create;
          try
            p2.LoadJsonFile(U8Text(smokeTmp) + U8Text('project.json'));
            n2 := FindNodeByPath(p2, U8Text(nodePath));
            if n2 = nil then
              raise Exception.Create('save-test reload node missing');
            if n2.Text <> U8Text(origText + '·测') then
              raise Exception.Create('save-test utf8 title mismatch');
            if Pos(U8Text('，中文校验'), string(n2.OriginText.Text)) = 0 then
              raise Exception.Create('save-test utf8 memo mismatch');
            if (n2.Images.Count <> keepNode.Images.Count) or
               (n2.Videos.Count <> keepNode.Videos.Count) or
               (n2.Bgm <> keepNode.Bgm) or (n2.Sound <> keepNode.Sound) or
               (n2.Menu <> keepNode.Menu) or (n2.Battle <> keepNode.Battle) then
              raise Exception.Create('save-test node rich fields mismatch');
            if (p2.Audio.Bgm <> FProject.Audio.Bgm) or
               (p2.Audio.Sounds.Count <> FProject.Audio.Sounds.Count) or
               (p2.Menus.Count <> origMenuCount) or
               (p2.Battles.Count <> origBattleCount) then
              raise Exception.Create('save-test project extras mismatch');
          finally
            p2.Free;
          end;
          dlg := TItemEditorDialog.Create(nil);
          try
            dlg.BindNode(keepNode, 'smoke-restore');
            dlg.EdText.Text := origText;
            dlg.MemoMain.Lines.Assign(origLines);
            if not dlg.ApplyEdits then
              raise Exception.Create('save-test restore apply failed');
          finally
            dlg.Free;
          end;
          if not SaveProjectToDir(FProject, U8Text(smokeTmp)) then
            raise Exception.Create('save-test restore save failed');
          p2 := TV2Project.Create;
          try
            p2.LoadJsonFile(U8Text(smokeTmp) + U8Text('project.json'));
            n2 := FindNodeByPath(p2, U8Text(nodePath));
            if (n2 = nil) or (n2.Text <> U8Text(origText)) then
              raise Exception.Create('save-test restore mismatch');
          finally
            p2.Free;
          end;
        finally
          origLines.Free;
        end;
      end;

      v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
      try
        MemoLog.Lines.Clear;
        v.SaveToLines(MemoLog.Lines);
        if not v.Ok then
          raise Exception.Create('validation failed: ' + v.Errors[0]);
        msg := 'RESULT: PASS project=' + ExtractFileName(ExcludeTrailingPathDelimiter(SmokeDir));
        msg := msg + ' tree=' + IntToStr(TreeContext.Items.Count);
        msg := msg + ' summary=' + LclText(v.Summary);
      finally
        v.Free;
      end;
    except
      on E: Exception do
        msg := 'RESULT: FAIL error=' + E.Message;
    end;
  finally
    res.Add(msg);
    if SmokeResultFile <> '' then
      res.SaveToFile(SmokeResultFile);
    res.Free;
  end;
end;

procedure TMainForm.TimerSmokeTimer(Sender: TObject);
begin
  TimerSmoke.Enabled := False;
  try
    RunSmoke;
  finally
    Close;
  end;
end;

initialization
  {$I zcontext_editor.icons.lrs}
{$I zcontext_editor.uiicons.lrs}
end.
