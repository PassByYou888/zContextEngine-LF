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
  Buttons, ComCtrls, ExtCtrls, Menus, LCLType, LResources, LazUTF8,
  Z.ContextEngine.V2, Z.ContextEditor.Core, zcontext_editor.itemdialog,
  zcontext_editor.visuals, zcontext_editor.scriptcheck, zcontext_editor.controls;

type
  TContextSel = class
  public
    Node: TV2Node;
  end;

  TTaskSel = class
  public
    Task: TV2Task;
  end;

  TMainForm = class(TForm)
    MainMenu: TMainMenu;
    ImagesTree: TImageList;
    ImagesTool: TImageList;
    PanelMenu: TPanel;
    BtnMenuFile: TZButton;
    BtnMenuScript: TZButton;
    BtnMenuBuild: TZButton;
    BtnMenuView: TZButton;
    BtnMenuHelp: TZButton;
    LblMenuHint: TLabel;
    PanelHeader: TPanel;
    PaintBrand: TPaintBox;
    LblBrand: TLabel;
    LblSubtitle: TLabel;
    PaintProjectMark: TPaintBox;
    LblProjectInfo: TLabel;
    ChipNodes: TZBadge;
    ChipTasks: TZBadge;
    ChipNumbers: TZBadge;
    ChipScripts: TZBadge;
    ChipResources: TZBadge;
    ChkDarkTheme: TZCheckBox;
    PanelQuickBar: TPanel;
    BtnQuickNew: TZButton;
    BtnQuickOpen: TZButton;
    BtnQuickSave: TZButton;
    BtnQuickValidate: TZButton;
    BtnQuickRun: TZButton;
    BtnQuickPack: TZButton;
    LblQuickHint: TLabel;
    MenuView: TMenuItem;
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
    BtnClearLog: TZButton;
    MemoLog: TZTextView;
    StatusBar: TZStatusBar;
    PanelTabs: TPanel;
    BtnTabContext: TZButton;
    BtnTabTask: TZButton;
    BtnTabNumber: TZButton;
    BtnTabCode: TZButton;
    BtnTabResource: TZButton;
    BtnTabModule: TZButton;
    HeaderNumbers: TZColumnHeader;
    HeaderCode: TZColumnHeader;
    HeaderResources: TZColumnHeader;
    MenuPopupPanel: TZMenuPanel;
    PageMain: TPageControl;
    TabContext: TTabSheet;
    BarContext: TPanel;
    BtnNewNode: TZButton;
    BtnPropNode: TZButton;
    BtnNodeUp: TZButton;
    BtnNodeDown: TZButton;
    BtnDeleteNode: TZButton;
    BtnExpandAll: TZButton;
    BtnCollapseAll: TZButton;
    BtnNodeScript: TZButton;
    PanelContextLeft: TPanel;
    PanelContextTreeHeader: TPanel;
    LblContextTreeHeader: TLabel;
    LegendContext: TPaintBox;
    TreeContext: TTreeView;
    ScrollOverlayContext: TZScrollOverlay;
    SplitterContext: TSplitter;
    PanelContextPreview: TPanel;
    PnlContextPreviewHead: TPanel;
    PnlContextBadge: TPanel;
    LblContextBadge: TLabel;
    LblContextPreview: TLabel;
    LblContextMeta: TLabel;
    LblContextStatus: TLabel;
    LblContextSummary: TLabel;
    MemoContextPreview: TZTextView;
    TabTask: TTabSheet;
    BarTask: TPanel;
    BtnNewTask: TZButton;
    BtnPropTask: TZButton;
    BtnTaskUp: TZButton;
    BtnTaskDown: TZButton;
    BtnDeleteTask: TZButton;
    BtnTaskScript: TZButton;
    PanelTaskLeft: TPanel;
    PanelTaskTreeHeader: TPanel;
    LblTaskTreeHeader: TLabel;
    LegendTask: TPaintBox;
    TreeTask: TTreeView;
    ScrollOverlayTask: TZScrollOverlay;
    SplitterTask: TSplitter;
    PanelTaskPreview: TPanel;
    PnlTaskPreviewHead: TPanel;
    PnlTaskBadge: TPanel;
    LblTaskBadge: TLabel;
    LblTaskPreview: TLabel;
    LblTaskMeta: TLabel;
    LblTaskStatus: TLabel;
    LblTaskSummary: TLabel;
    MemoTaskPreview: TZTextView;
    TabNumber: TTabSheet;
    BarNumber: TPanel;
    LblNumberFilter: TLabel;
    EdNumberFilter: TEdit;
    BtnNewNumber: TZButton;
    BtnPropNumber: TZButton;
    BtnDeleteNumber: TZButton;
    BtnNumberUp: TZButton;
    BtnNumberDown: TZButton;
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
    MemoNumberPreview: TZTextView;
    TabCodeHouse: TTabSheet;
    BarCode: TPanel;
    BtnNewCode: TZButton;
    BtnPropCode: TZButton;
    BtnDeleteCode: TZButton;
    BtnCodeScript: TZButton;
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
    MemoCodePreview: TZTextView;
    TabResource: TTabSheet;
    BarResource: TPanel;
    BtnAddResource: TZButton;
    BtnDeleteResource: TZButton;
    BtnRefreshResource: TZButton;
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
    MemoResourcePreview: TZTextView;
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
    ChkLicenseActivated: TZCheckBox;
    LblModLicenseTitle: TLabel;
    EdLicenseTitle: TEdit;
    LblModLicenseText: TLabel;
    MemoLicenseText: TMemo;
    PanelModuleRight: TPanel;
    LblModContentTitle: TLabel;
    BtnApplyModule: TZButton;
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
    procedure BtnTabModuleClick(Sender: TObject);    procedure FormDestroy(Sender: TObject);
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
    procedure ResourceListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure ModuleChanged(Sender: TObject);
    procedure BtnApplyModuleClick(Sender: TObject);
    procedure NewNodePopupPopup(Sender: TObject);
    procedure NewNodeClassClick(Sender: TObject);
    procedure TimerSmokeTimer(Sender: TObject);
    procedure ContextTreeCustomDraw(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure TaskTreeCustomDraw(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: Boolean);
  private
    FProject: TV2Project;
    FProjectDir: UTF8String;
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
    FProjectInfoFull: string;
    FProjectInfoCompact: string;

    procedure LayoutResponsive;
    procedure RefreshTabButtons;
    procedure ShowMenuItemAtButton(AItem: TMenuItem; AButton: TZButton);
    procedure ThemeCustomControls(AParent: TWinControl);
    procedure FitListColumns(AList: TListView; AMin1, AMin2, AMin3, AMin4, AGrowCol: Integer);
    procedure DrawZTreeItem(Sender: TCustomTreeView; Node: TTreeNode; var DefaultDraw: Boolean; AIsTask: Boolean);    procedure SetStatus(const s: string);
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
    procedure ItemDialogChanged(Sender: TObject);
    procedure SelectContextNode(N: TV2Node);
    procedure SelectTaskNode(T: TV2Task);
    procedure SelectNumberPtr(Num: TV2Number);
    procedure SelectCodeIndex(Idx: Integer);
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
  public
    SmokeDir: string;
    SmokeResultFile: string;
    SmokeSaveTest: Boolean;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

uses
  Process;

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

{ ============================== TMainForm ================================= }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  TimerSmoke.Enabled := False;
  FContextSels := TList.Create;
  FTaskSels := TList.Create;
  FNumberView := TList.Create;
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
  FApplyingTheme := True;
  FEditorAccent := ProjectAccentColor('', '', FEditorAccentName);
  FIconOk := LoadEditorIcons(ImagesTree);
  FIconToolOk := LoadToolIcons(ImagesTool);
  FApplyingTheme := False;
  TreeContext.OnCustomDrawItem := ContextTreeCustomDraw;
  TreeTask.OnCustomDrawItem := TaskTreeCustomDraw;
  if Assigned(HeaderNumbers) then HeaderNumbers.ListView := ListNumbers;
  if Assigned(HeaderCode) then HeaderCode.ListView := ListCode;
  if Assigned(HeaderResources) then HeaderResources.ListView := ListResources;
  TreeContext.ShowLines := False;
  TreeTask.ShowLines := False;
  TreeContext.ScrollBars := ssAutoVertical;
  TreeTask.ScrollBars := ssAutoVertical;
  if Assigned(ScrollOverlayContext) then ScrollOverlayContext.Target := TreeContext;
  if Assigned(ScrollOverlayTask) then ScrollOverlayTask.Target := TreeTask;
  PageMain.BorderSpacing.Top := 4;
  PageMain.OnChange := PageMainChanged;
  LoadModuleInfo;
  ApplyEditorTheme;
  OnResize := FormResize;
  OnDeactivate := FormDeactivate;
  LayoutResponsive;
  RefreshTabButtons;
  UpdateFormCaption;
  SetStatus('就绪');
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  ClearContextSels;
  ClearTaskSels;
  FNumberView.Clear;
  FContextSels.Free;
  FTaskSels.Free;
  FNumberView.Free;
  FProject.Free;
  FProject := nil;
end;

procedure TMainForm.FormDeactivate(Sender: TObject);
begin
  if Assigned(MenuPopupPanel) then MenuPopupPanel.CloseMenu;
end;

procedure TMainForm.FormResize(Sender: TObject);
begin
  if Assigned(MenuPopupPanel) then MenuPopupPanel.CloseMenu;
  LayoutResponsive;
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
  W, chipW, gap, right: Integer;
  infoW: Integer;
  baseInfo: string;
begin
  if not Assigned(PanelHeader) or not Assigned(ChipNodes) then Exit;
  W := PanelHeader.ClientWidth;
  if W <= 0 then Exit;
  if W < 1240 then
  begin
    chipW := 70;
    gap := 6;
  end
  else
  begin
    chipW := 86;
    gap := 8;
  end;
  right := W - 14;
  if Assigned(ChkDarkTheme) then
  begin
    ChkDarkTheme.Left := right - ChkDarkTheme.Width;
    right := ChkDarkTheme.Left - gap;
  end;
  ChipResources.Width := chipW;
  ChipResources.Left := right - chipW;
  right := ChipResources.Left - gap;
  ChipScripts.Width := chipW;
  ChipScripts.Left := right - chipW;
  right := ChipScripts.Left - gap;
  ChipNumbers.Width := chipW;
  ChipNumbers.Left := right - chipW;
  right := ChipNumbers.Left - gap;
  ChipTasks.Width := chipW;
  ChipTasks.Left := right - chipW;
  right := ChipTasks.Left - gap;
  ChipNodes.Width := chipW;
  ChipNodes.Left := right - chipW;
  if Assigned(LblProjectInfo) then
  begin
    LblProjectInfo.AutoSize := False;
    infoW := ChipNodes.Left - 12 - LblProjectInfo.Left;
    if infoW < 60 then infoW := 60;
    LblProjectInfo.Width := infoW;
    if W < 1240 then baseInfo := FProjectInfoCompact else baseInfo := FProjectInfoFull;
    if baseInfo = '' then baseInfo := LblProjectInfo.Hint;
    if baseInfo = '' then baseInfo := LblProjectInfo.Caption;
    LblProjectInfo.Caption := FitLabelText(LblProjectInfo.Canvas, baseInfo, infoW);
  end;
  if Assigned(LblQuickHint) and Assigned(PanelQuickBar) then
  begin
    LblQuickHint.AutoSize := False;
    LblQuickHint.Width := PanelQuickBar.ClientWidth - LblQuickHint.Left - 12;
    if LblQuickHint.Width < 0 then LblQuickHint.Width := 0;
    if LblQuickHint.Width < 680 then
      LblQuickHint.Caption := 'F7 检测语法 · Ctrl+空格 补全'
    else
      LblQuickHint.Caption := '快捷操作 · 双击树节点或列表项可打开属性 / 脚本弹窗 · F7 检测脚本语法 · Ctrl+空格 触发补全';
  end;
  if Assigned(LblMenuHint) then
  begin
    if W < 1240 then
      LblMenuHint.Caption := 'F9 运行 · F6 脚本'
    else
      LblMenuHint.Caption := 'F5 校验   ·   F9 运行   ·   F6 编辑脚本   ·   Ctrl+Space 补全';
  end;
  if Assigned(ListNumbers) then FitListColumns(ListNumbers, 125, 95, 90, 140, 3);
  if Assigned(ListCode) then FitListColumns(ListCode, 160, 115, 70, 0, 0);
  if Assigned(ListResources) then FitListColumns(ListResources, 190, 75, 150, 0, 2);
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  ApplyNativeTitleBarDark(Self, FEditorDark);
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
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FSmokeMode or not FHasProject or not FDirty then
    Exit;
  if MessageDlg('当前工程有未保存的修改，确定关闭？', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    CanClose := False;
end;

procedure TMainForm.SetStatus(const s: string);
begin
  FLastStatus := s;
  if Assigned(StatusBar) then
    StatusBar.SimpleText := s;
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
  if FApplyingTheme or (FEditorDark = AValue) then
  begin
    FApplyingTheme := True;
    try
      ChkDarkTheme.Checked := AValue;
    finally
      FApplyingTheme := False;
    end;
    Exit;
  end;
  FEditorDark := AValue;
  FApplyingTheme := True;
  try
    ChkDarkTheme.Checked := AValue;
  finally
    FApplyingTheme := False;
  end;
  ApplyEditorTheme;
  UpdateProjectVisuals;
  UpdateContextPreview;
  UpdateTaskPreview;
  UpdateNumberPreview;
  UpdateCodePreview;
  UpdateResourcePreview;
  SetStatus('已切换为' + BoolToStr(not FEditorDark, '浅色主题', '深色主题'));
end;

procedure TMainForm.ApplyEditorTheme;
var
  P: TEditorPalette;
  i: Integer;
  c: TControl;

  procedure ThemeLabel(L: TLabel; AColor: TColor);
  begin
    if Assigned(L) then
      L.Font.Color := AColor;
  end;

  procedure ThemeInput(AEdit: TEdit; ABg: TColor);
  begin
    if not Assigned(AEdit) then Exit;
    AEdit.Color := ABg;
    AEdit.Font.Color := P.Text;
  end;

begin
  if not Assigned(PanelHeader) then Exit;
  P := MakeEditorPalette(FEditorDark);
  Color := P.Bg;
  if Assigned(PanelMenu) then
    PanelMenu.Color := P.SurfaceAlt;
  ThemeLabel(LblMenuHint, P.TextMuted);
  PanelHeader.Color := P.Surface;
  PanelQuickBar.Color := P.SurfaceAlt;
  ThemeLabel(LblBrand, P.Text);
  ThemeLabel(LblSubtitle, P.TextMuted);
  ThemeLabel(LblProjectInfo, P.Text);
  ThemeLabel(LblQuickHint, P.TextMuted);
  ChkDarkTheme.DarkTheme := FEditorDark;
  ChkDarkTheme.Color := PanelHeader.Color;
  ChkDarkTheme.Font.Color := P.Text;
  ChipNodes.DarkTheme := FEditorDark;
  ChipTasks.DarkTheme := FEditorDark;
  ChipNumbers.DarkTheme := FEditorDark;
  ChipScripts.DarkTheme := FEditorDark;
  ChipResources.DarkTheme := FEditorDark;
  ChipNodes.Color := P.SurfaceAlt;
  ChipTasks.Color := P.SurfaceAlt;
  ChipNumbers.Color := P.SurfaceAlt;
  ChipScripts.Color := P.SurfaceAlt;
  ChipResources.Color := P.SurfaceAlt;
  ChipNodes.Font.Color := P.Text;
  ChipTasks.Font.Color := P.Text;
  ChipNumbers.Font.Color := P.Text;
  ChipScripts.Font.Color := P.Text;
  ChipResources.Font.Color := P.Text;

  if Assigned(PanelTabs) then PanelTabs.Color := P.Surface;
  RefreshTabButtons;

  BarContext.Color := P.Surface;
  BarTask.Color := P.Surface;
  BarNumber.Color := P.Surface;
  BarCode.Color := P.Surface;
  BarResource.Color := P.Surface;
  ThemeLabel(LblNumberFilter, P.TextMuted);
  ThemeInput(EdNumberFilter, P.SurfaceAlt);
  if Assigned(EdNumberFilter) then
  begin
    EdNumberFilter.BorderStyle := bsNone;
    EdNumberFilter.Height := 28;
  end;

  PanelContextLeft.Color := P.Surface;
  PanelContextTreeHeader.Color := P.SurfaceAlt;
  LegendContext.Color := P.SurfaceAlt;
  ThemeLabel(LblContextTreeHeader, P.Text);
  PanelContextPreview.Color := P.Bg;
  PnlContextPreviewHead.Color := P.Surface;
  ThemeLabel(LblContextPreview, P.Text);
  ThemeLabel(LblContextMeta, P.TextMuted);
  ThemeLabel(LblContextSummary, P.TextMuted);
  MemoContextPreview.DarkTheme := FEditorDark;
  MemoContextPreview.Color := P.Bg;
  MemoContextPreview.Font.Color := P.Text;

  PanelTaskLeft.Color := P.Surface;
  PanelTaskTreeHeader.Color := P.SurfaceAlt;
  LegendTask.Color := P.SurfaceAlt;
  ThemeLabel(LblTaskTreeHeader, P.Text);
  PanelTaskPreview.Color := P.Bg;
  PnlTaskPreviewHead.Color := P.Surface;
  ThemeLabel(LblTaskPreview, P.Text);
  ThemeLabel(LblTaskMeta, P.TextMuted);
  ThemeLabel(LblTaskSummary, P.TextMuted);
  MemoTaskPreview.DarkTheme := FEditorDark;
  MemoTaskPreview.Color := P.Bg;
  MemoTaskPreview.Font.Color := P.Text;

  PanelNumberLeft.Color := P.Surface;
  PanelNumberListHeader.Color := P.SurfaceAlt;
  LegendNumber.Color := P.SurfaceAlt;
  ThemeLabel(LblNumberListHeader, P.Text);
  PanelNumberPreview.Color := P.Bg;
  PnlNumberPreviewHead.Color := P.Surface;
  ThemeLabel(LblNumberPreview, P.Text);
  ThemeLabel(LblNumberMeta, P.TextMuted);
  ThemeLabel(LblNumberSummary, P.TextMuted);
  MemoNumberPreview.DarkTheme := FEditorDark;
  MemoNumberPreview.Color := P.Bg;
  MemoNumberPreview.Font.Color := P.Text;

  PanelCodeLeft.Color := P.Surface;
  PanelCodeListHeader.Color := P.SurfaceAlt;
  LegendCode.Color := P.SurfaceAlt;
  ThemeLabel(LblCodeListHeader, P.Text);
  PanelCodePreview.Color := P.Bg;
  PnlCodePreviewHead.Color := P.Surface;
  ThemeLabel(LblCodePreview, P.Text);
  ThemeLabel(LblCodeMeta, P.TextMuted);
  ThemeLabel(LblCodeSummary, P.TextMuted);
  MemoCodePreview.DarkTheme := FEditorDark;
  MemoCodePreview.Color := P.Bg;
  MemoCodePreview.Font.Color := P.Text;

  PanelResourceLeft.Color := P.Surface;
  PanelResourceListHeader.Color := P.SurfaceAlt;
  LegendResource.Color := P.SurfaceAlt;
  ThemeLabel(LblResourceListHeader, P.Text);
  PanelResourcePreview.Color := P.Bg;
  PnlResourcePreviewHead.Color := P.Surface;
  ThemeLabel(LblResourcePreview, P.Text);
  ThemeLabel(LblResourceMeta, P.TextMuted);
  ThemeLabel(LblResourceSummary, P.TextMuted);
  MemoResourcePreview.DarkTheme := FEditorDark;
  MemoResourcePreview.Color := P.Bg;
  MemoResourcePreview.Font.Color := P.Text;

  PanelModule.Color := P.Bg;
  PanelModuleLeft.Color := P.Surface;
  PanelModuleRight.Color := P.Surface;
  ThemeLabel(LblModGeneralTitle, P.Text);
  ThemeLabel(LblModContentTitle, P.Text);
  ThemeLabel(LblModTitle, P.TextMuted);
  ThemeLabel(LblModPrefix, P.TextMuted);
  ThemeLabel(LblModAuthor, P.TextMuted);
  ThemeLabel(LblModWeb, P.TextMuted);
  ThemeLabel(LblModWelcome, P.TextMuted);
  ThemeLabel(LblModLicenseTitle, P.TextMuted);
  ThemeLabel(LblModLicenseText, P.TextMuted);
  ChkLicenseActivated.DarkTheme := FEditorDark;
  ChkLicenseActivated.Color := PanelModuleLeft.Color;
  ChkLicenseActivated.Font.Color := P.Text;
  for i := 0 to PanelModuleLeft.ControlCount - 1 do
  begin
    c := PanelModuleLeft.Controls[i];
    if c is TEdit then
    begin
      TEdit(c).Color := P.SurfaceAlt;
      TEdit(c).Font.Color := P.Text;
    end;
  end;
  for i := 0 to PanelModuleRight.ControlCount - 1 do
  begin
    c := PanelModuleRight.Controls[i];
    if c is TEdit then
    begin
      TEdit(c).Color := P.SurfaceAlt;
      TEdit(c).Font.Color := P.Text;
    end
    else if c is TMemo then
    begin
      TMemo(c).Color := P.SurfaceAlt;
      TMemo(c).Font.Color := P.Text;
    end;
  end;

  LogPanel.Color := P.Surface;
  PanelLogHeader.Color := P.SurfaceAlt;
  ThemeLabel(LblLogTitle, P.Text);
  MemoLog.DarkTheme := FEditorDark;
  MemoLog.Color := P.Bg;
  MemoLog.Font.Color := P.Text;

  TreeContext.Color := P.Bg;
  TreeContext.Font.Color := P.Text;
  TreeTask.Color := P.Bg;
  TreeTask.Font.Color := P.Text;
  ListNumbers.Color := P.Bg;
  ListNumbers.Font.Color := P.Text;
  ListCode.Color := P.Bg;
  ListCode.Font.Color := P.Text;
  ListResources.Color := P.Bg;
  ListResources.Font.Color := P.Text;
  if Assigned(HeaderNumbers) then begin HeaderNumbers.DarkTheme := FEditorDark; HeaderNumbers.Invalidate; end;
  if Assigned(HeaderCode) then begin HeaderCode.DarkTheme := FEditorDark; HeaderCode.Invalidate; end;
  if Assigned(HeaderResources) then begin HeaderResources.DarkTheme := FEditorDark; HeaderResources.Invalidate; end;
  if Assigned(StatusBar) then
  begin
    StatusBar.DarkTheme := FEditorDark;
    StatusBar.Color := P.SurfaceAlt;
    StatusBar.Invalidate;
  end;
  if Assigned(SplitterContext) then SplitterContext.Color := P.Bg;
  if Assigned(SplitterTask) then SplitterTask.Color := P.Bg;
  if Assigned(SplitterNumber) then SplitterNumber.Color := P.Bg;
  if Assigned(SplitterCode) then SplitterCode.Color := P.Bg;
  if Assigned(SplitterResource) then SplitterResource.Color := P.Bg;
  ThemeCustomControls(Self);
  TreeContext.Invalidate;
  TreeTask.Invalidate;
  ListNumbers.Invalidate;
  ListCode.Invalidate;
  ListResources.Invalidate;

  if Assigned(PaintBrand) then PaintBrand.Invalidate;
  if Assigned(PaintProjectMark) then PaintProjectMark.Invalidate;
  if Assigned(LegendContext) then LegendContext.Invalidate;
  if Assigned(LegendTask) then LegendTask.Invalidate;
  if Assigned(LegendNumber) then LegendNumber.Invalidate;
  if Assigned(LegendCode) then LegendCode.Invalidate;
  if Assigned(LegendResource) then LegendResource.Invalidate;
  ApplyNativeTitleBarDark(Self, FEditorDark);
end;

procedure TMainForm.RefreshTabButtons;
var
  active: TTabSheet;
begin
  if not Assigned(PageMain) then Exit;
  active := PageMain.ActivePage;
  if Assigned(BtnTabContext) then BtnTabContext.Selected := active = TabContext;
  if Assigned(BtnTabTask) then BtnTabTask.Selected := active = TabTask;
  if Assigned(BtnTabNumber) then BtnTabNumber.Selected := active = TabNumber;
  if Assigned(BtnTabCode) then BtnTabCode.Selected := active = TabCodeHouse;
  if Assigned(BtnTabResource) then BtnTabResource.Selected := active = TabResource;
  if Assigned(BtnTabModule) then BtnTabModule.Selected := active = TabModule;
end;

procedure TMainForm.PageMainChanged(Sender: TObject);
begin
  RefreshTabButtons;
  if PageMain.ActivePage = TabContext then UpdateContextPreview
  else if PageMain.ActivePage = TabTask then UpdateTaskPreview
  else if PageMain.ActivePage = TabNumber then UpdateNumberPreview
  else if PageMain.ActivePage = TabCodeHouse then UpdateCodePreview
  else if PageMain.ActivePage = TabResource then UpdateResourcePreview;
end;

procedure TMainForm.ThemeCustomControls(AParent: TWinControl);
var
  i: Integer;
  c: TControl;
begin
  if not Assigned(AParent) then Exit;
  for i := 0 to AParent.ControlCount - 1 do
  begin
    c := AParent.Controls[i];
    if c is TZButton then
    begin
      TZButton(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end
    else if c is TZCheckBox then
    begin
      TZCheckBox(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end
    else if c is TZBadge then
    begin
      TZBadge(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end
    else if c is TZStatusBar then
    begin
      TZStatusBar(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end
    else if c is TZColumnHeader then
    begin
      TZColumnHeader(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end
    else if c is TZTextView then
    begin
      TZTextView(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end
    else if c is TZScrollOverlay then
    begin
      TZScrollOverlay(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end
    else if c is TZMenuPanel then
    begin
      TZMenuPanel(c).DarkTheme := FEditorDark;
      c.Invalidate;
    end;
    if c is TWinControl then
      ThemeCustomControls(TWinControl(c));
  end;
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
  tasks: Integer;
begin
  if not Assigned(LblProjectInfo) or not Assigned(ChipNodes) then Exit;
  if FHasProject and (FProject <> nil) then
  begin
    FEditorAccent := ProjectAccentColor(LclText(FProject.Title), string(FProjectDir), FEditorAccentName);
    FProjectInfoCompact := LclText(FProject.Title);
    if FProjectDir <> '' then
      FProjectInfoFull := '工程：' + LclText(FProject.Title) + '  ·  ' +
        ExtractFileName(ExcludeTrailingPathDelimiter(string(FProjectDir)))
    else
      FProjectInfoFull := '工程：' + LclText(FProject.Title) + '  ·  未保存';
    LblProjectInfo.Caption := FProjectInfoFull;
    ChipNodes.Caption := '节点 ' + IntToStr(CountNodesIn(FProject.Root));
    tasks := CountTasksIn(FProject.TaskRoot) - 1;
    if tasks < 0 then tasks := 0;
    ChipTasks.Caption := '任务 ' + IntToStr(tasks);
    ChipNumbers.Caption := '数值 ' + IntToStr(FProject.Numbers.Count);
    ChipScripts.Caption := '脚本 ' + IntToStr(FProject.ScriptUnits.Count);
    ChipResources.Caption := '资源 ' + IntToStr(FProject.ResourceNames.Count);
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
    PaintBrand.Canvas.Font.Height := -24;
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
  PaintProjectMark.Canvas.Brush.Color := PanelHeader.Color;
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

procedure TMainForm.ShowMenuItemAtButton(AItem: TMenuItem; AButton: TZButton);
begin
  if (AItem = nil) or (AButton = nil) or (MenuPopupPanel = nil) then Exit;
  MenuPopupPanel.DarkTheme := FEditorDark;
  MenuPopupPanel.ShowForMenu(AItem, AButton);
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
end;

procedure TMainForm.BtnTabTaskClick(Sender: TObject);
begin
  PageMain.ActivePage := TabTask;
  RefreshTabButtons;
  UpdateTaskPreview;
end;

procedure TMainForm.BtnTabNumberClick(Sender: TObject);
begin
  PageMain.ActivePage := TabNumber;
  RefreshTabButtons;
  UpdateNumberPreview;
end;

procedure TMainForm.BtnTabCodeClick(Sender: TObject);
begin
  PageMain.ActivePage := TabCodeHouse;
  RefreshTabButtons;
  UpdateCodePreview;
end;

procedure TMainForm.BtnTabResourceClick(Sender: TObject);
begin
  PageMain.ActivePage := TabResource;
  RefreshTabButtons;
  UpdateResourcePreview;
end;

procedure TMainForm.BtnTabModuleClick(Sender: TObject);
begin
  PageMain.ActivePage := TabModule;
  RefreshTabButtons;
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
    'Ctrl+N 新建工程 · Ctrl+O 打开工程 · Ctrl+S 保存' + LineEnding +
    'F5 校验工程 · F6 编辑当前对象脚本 · F9 运行预览' + LineEnding +
    '按 F7 或点击“检测语法”做脚本语法检测' + LineEnding +
    '脚本编辑器中输入“.”或按 Ctrl+空格触发补全；输入“(”显示参数签名提示。',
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
    if Assigned(MemoContextPreview) then MemoContextPreview.Lines.Clear;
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
var
  sl: TStringList;
  n: TV2Node;
  cls, badge: string;
  i: Integer;
  color: TColor;
begin
  if not Assigned(MemoContextPreview) then Exit;
  n := FContextNode;
  if (not FHasProject) or (FProject = nil) or (n = nil) then
  begin
    MemoContextPreview.Lines.Clear;
    PnlContextBadge.Color := MakeEditorPalette(FEditorDark).SurfaceAlt;
    LblContextBadge.Caption := '—';
    LblContextBadge.Font.Color := MakeEditorPalette(FEditorDark).TextMuted;
    LblContextPreview.Caption := '上下文节点预览';
    LblContextMeta.Caption := '未选中上下文节点';
    LblContextStatus.Caption := '';
    LblContextSummary.Caption := '在左侧树中选择节点；双击或点击“编辑属性”打开属性/脚本弹窗。';
    Exit;
  end;
  sl := TStringList.Create;
  try
    cls := string(n.Cls);
    badge := TypeClassBadge(cls);
    color := TypeClassColor(cls);
    PnlContextBadge.Color := color;
    LblContextBadge.Caption := badge;
    LblContextBadge.Font.Color := clWhite;
    LblContextPreview.Caption := '上下文节点预览';
    LblContextMeta.Caption := TypeClassLabel(cls) + '  ·  路径 ' + LclText(PathOfNodeIn(FProject, n)) +
      '  ·  ID ' + IntToStr(n.ID);
    LblContextStatus.Caption := cls;
    LblContextStatus.Font.Color := color;
    LblContextSummary.Caption := '显示文本：' + FirstLineOf(LclText(n.Text)) + '  ·  双击节点打开属性与脚本弹窗';
    sl.Add('路径: ' + string(PathOfNodeIn(FProject, n)));
    sl.Add('类 Class: ' + cls);
    sl.Add('ID: ' + IntToStr(n.ID));
    sl.Add('文本 Text: ' + LclText(n.Text));
    sl.Add('Expanded: ' + BoolToStr(n.Expanded, True));
    if SameText(cls, 'Root') then
      sl.Add('入口 Entry: ' + LclText(n.Entry))
    else if SameText(cls, 'Interactive') then
    begin
      sl.Add('标题可见 VisibledTitle: ' + BoolToStr(n.VisibledTitle, True));
      sl.Add('触发信息 PrintTriggerInfo: ' + BoolToStr(n.PrintTriggerInfo, True));
      sl.Add('可见文本索引 ActiveOriginTextIndex: ' + IntToStr(n.ActiveOriginTextIndex));
      sl.Add('');
      sl.Add('正文 OriginText:');
      for i := 0 to n.OriginText.Count - 1 do
        sl.Add('  ' + LclText(n.OriginText[i]));
    end
    else if SameText(cls, 'InteractiveSub') then
    begin
      sl.Add('详情 Detail: ' + LclText(n.Detail));
      sl.Add('跳转 Jump: ' + LclText(n.Jump));
      sl.Add('弹窗跳转 UsesPopupJump: ' + BoolToStr(n.UsesPopupJump, True));
      sl.Add('计划跳转 UsedPlanJump: ' + BoolToStr(n.UsedPlanJump, True));
      sl.Add('计划跳转索引 ActivePlanIndex: ' + IntToStr(n.ActivePlanIndex));
      sl.Add('可见 Visible: ' + BoolToStr(n.Visible, True));
      sl.Add('无可见时生效: ' + BoolToStr(n.NoVisibleTimeCanShowEffect, True));
      sl.Add('关联任务进度 ID: ' + IntToStr(n.LinkTaskProgress));
      if n.PlanJumpTable.Count > 0 then
      begin
        sl.Add('');
        sl.Add('计划跳转表 PlanJumpTable:');
        for i := 0 to n.PlanJumpTable.Count - 1 do
          sl.Add('  ' + LclText(n.PlanJumpTable[i]));
      end;
    end
    else if IsPopupBackClass(cls) then
      sl.Add('可见 Visible: ' + BoolToStr(n.Visible, True))
    else if SameText(cls, 'Introduce') then
      sl.Add('引导目标 introduceNode: ' + LclText(n.IntroduceNode));
    if n.Script <> nil then
    begin
      sl.Add('');
      sl.Add('脚本 Active=' + BoolToStr(n.Script.Active, True) +
        ' SymbolName=' + LclText(n.Script.SymbolName));
      for i := 0 to n.Script.Code.Count - 1 do
        sl.Add('  ' + LclText(n.Script.Code[i]));
    end;
    MemoContextPreview.Lines.Assign(sl);
  finally
    sl.Free;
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
    LblCodeSummary.Caption := '在左侧列表中选择脚本库单元；双击或点击“编辑脚本”打开代码编辑器。';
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
  LblCodeSummary.Caption := '双击列表项打开带语法高亮、补全、参数提示与语法检测的编辑器。';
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
begin
  if not Assigned(MemoResourcePreview) then Exit;
  P := MakeEditorPalette(FEditorDark);
  if (not FHasProject) or (FProject = nil) or (FResName = '') then
  begin
    MemoResourcePreview.Lines.Clear;
    PnlResourceBadge.Color := P.SurfaceAlt;
    LblResourceBadge.Caption := '—';
    LblResourceBadge.Font.Color := P.TextMuted;
    LblResourcePreview.Caption := '资源文件预览';
    LblResourceMeta.Caption := '未选中资源文件';
    LblResourceStatus.Caption := '';
    LblResourceSummary.Caption := '在左侧列表中选择资源文件；缺失资源会以红色标记提醒。';
    Exit;
  end;
  sl := TStringList.Create;
  try
    path := string(FProjectDir) + 'resources' + PathDelim + string(FResName);
    hasFile := FileExists(path);
    if hasFile then
    begin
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
    LblResourceSummary.Caption := '资源文件：' + LclText(FResName) + '  ·  名称变更后请刷新或重新添加资源引用';
    sl.Add('资源文件: ' + LclText(FResName));
    sl.Add('相对路径: resources/' + LclText(FResName));
    sl.Add('完整路径: ' + path);
    if not hasFile then
      sl.Add('状态: 缺失')
    else
    begin
      fs := TFileStream.Create(path, fmOpenRead or fmShareDenyWrite);
      try
        size := fs.Size;
        sl.Add('状态: 存在');
        sl.Add('大小: ' + IntToStr(size) + ' 字节');
        if IsTextResourceName(string(FResName)) and (size > 0) then
        begin
          sl.Add('');
          sl.Add('--- 文本预览 ---');
          if size > 65536 then
            n := 65536
          else
            n := Integer(size);
          SetLength(buf, n);
          fs.ReadBuffer(buf[1], n);
          sl.Add(buf);
        end;
      finally
        fs.Free;
      end;
    end;
    MemoResourcePreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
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
  tn: TTreeNode;
begin
  FContextNode := N;
  tn := FindContextItem(N);
  if tn <> nil then
  begin
    FLoadingTree := True;
    try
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
  tn: TTreeNode;
begin
  FTaskNode := T;
  tn := FindTaskItem(T);
  if tn <> nil then
  begin
    FLoadingTree := True;
    try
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
begin
  if not FHasProject then Exit;
  FDirty := True;
  UpdateFormCaption;
  if PageMain.ActivePage = TabContext then UpdateContextPreview
  else if PageMain.ActivePage = TabTask then UpdateTaskPreview
  else if PageMain.ActivePage = TabNumber then UpdateNumberPreview
  else if PageMain.ActivePage = TabCodeHouse then UpdateCodePreview;
end;

function TMainForm.OpenNodeDialog(AFocusScript: Boolean): Boolean;
var
  dlg: TItemEditorDialog;
  desc: string;
  n: TV2Node;
begin
  Result := False;
  if not FHasProject or (FContextNode = nil) then Exit;
  n := FContextNode;
  desc := '路径 ' + LclText(PathOfNodeIn(FProject, n)) + ' · ' + LclText(n.Cls);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.ExpandScriptOnOpen := AFocusScript;
    dlg.OnChanged := ItemDialogChanged;
    dlg.DarkTheme := FEditorDark;
    dlg.SetProjectContext(FProject);
    dlg.BindNode(n, desc);
    dlg.Caption := '节点属性编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  RebuildContextTree;
  SelectContextNode(n);
  UpdateContextPreview;
  UpdateFormCaption;
end;

function TMainForm.OpenTaskDialog(AFocusScript: Boolean): Boolean;
var
  dlg: TItemEditorDialog;
  desc: string;
  t: TV2Task;
begin
  Result := False;
  if not FHasProject or (FTaskNode = nil) or (FTaskNode = FProject.TaskRoot) then
  begin
    if not FHasProject or (FTaskNode = nil) then Exit;
  end;
  t := FTaskNode;
  desc := '路径 ' + LclText(PathOfTaskIn(FProject, t)) + ' · ' + LclText(t.Cls);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.ExpandScriptOnOpen := AFocusScript;
    dlg.OnChanged := ItemDialogChanged;
    dlg.DarkTheme := FEditorDark;
    dlg.SetProjectContext(FProject);
    dlg.BindTask(t, desc);
    dlg.Caption := '任务属性编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  RebuildTaskTree;
  SelectTaskNode(t);
  UpdateTaskPreview;
  UpdateFormCaption;
end;

function TMainForm.OpenNumberDialog(AFocusScript: Boolean): Boolean;
var
  dlg: TItemEditorDialog;
  desc: string;
  num: TV2Number;
begin
  Result := False;
  if not FHasProject or (FNumber = nil) then Exit;
  num := FNumber;
  desc := LclText(num.SymbolName);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.ExpandScriptOnOpen := AFocusScript;
    dlg.OnChanged := ItemDialogChanged;
    dlg.DarkTheme := FEditorDark;
    dlg.SetProjectContext(FProject);
    dlg.BindNumber(num, desc);
    dlg.Caption := '数值模块属性编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  FNumber := num;
  RebuildNumberList;
  UpdateNumberPreview;
  UpdateFormCaption;
end;

function TMainForm.OpenCodeDialog: Boolean;
var
  dlg: TItemEditorDialog;
  u: TV2ScriptUnit;
  desc: string;
begin
  Result := False;
  if not FHasProject or (FCodeIdx < 0) or (FCodeIdx >= FProject.ScriptUnits.Count) then Exit;
  u := TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]);
  desc := LclText(u.Name);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.OnChanged := ItemDialogChanged;
    dlg.DarkTheme := FEditorDark;
    dlg.SetProjectContext(FProject);
    dlg.BindScriptUnit(u, desc);
    dlg.Caption := '脚本库单元编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  RebuildCodeList;
  UpdateCodePreview;
  UpdateFormCaption;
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
      m.Enabled := allowed.IndexOf(m.Hint) >= 0;
    end;
  finally
    allowed.Free;
  end;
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
begin
  if not FHasProject or (FProject = nil) then Exit;
  AddScriptUnit(FProject);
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
  RebuildResourceList;
  UpdateResourcePreview;
  SetStatus('资源列表已刷新');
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
begin
  Result := False;
  if not FHasProject or (FProject = nil) then Exit;
  if FProjectDir = '' then
    Exit(SaveProjectAs);
  ApplyModuleInfo;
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
  what: string;
begin
  script := nil;
  what := '';
  if PageMain.ActivePage = TabContext then
  begin
    if FContextNode <> nil then
    begin
      script := FContextNode.Script;
      what := '节点 ' + LclText(PathOfNodeIn(FProject, FContextNode));
    end;
  end
  else if PageMain.ActivePage = TabTask then
  begin
    if FTaskNode <> nil then
    begin
      script := FTaskNode.Script;
      what := '任务 ' + LclText(PathOfTaskIn(FProject, FTaskNode));
    end;
  end
  else if PageMain.ActivePage = TabNumber then
  begin
    if FNumber <> nil then
    begin
      script := FNumber.Script;
      what := '数值 ' + LclText(FNumber.SymbolName);
    end;
  end;
  if script = nil then
  begin
    LogLine('当前页签没有可生成脚本模板的对象；请先在 Context / Task / Number 中选中对象。');
    SetStatus('请先选中节点、任务或数值模块');
    Exit;
  end;
  if script.Code.Count > 0 then
  begin
    LogLine('对象已有脚本代码，未覆盖：' + what);
    SetStatus('对象已有脚本代码，未覆盖');
    Exit;
  end;
  script.Code.Add('// Z.PascalScript 事件脚本模板');
  script.Code.Add('// 可在脚本库单元 Code House 中定义公共逻辑，再在此处调用');
  script.Code.Add('// 示例：Progress 回调中根据状态修改数值模块或输出提示');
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
  dlg: TItemEditorDialog;
  keepNode: TV2Node;
  num: TV2Number;
  t: TV2Task;
  p2: TV2Project;
  n2: TV2Node;
  v: TContextValidation;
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
              dlg.EditorScript.SetLines(tmpLines);
            finally
              tmpLines.Free;
            end;
            if not dlg.ApplyEdits then
              raise Exception.Create('script apply failed');
            if (keepNode.Script.Code.Count <> codeOrig.Count + 1) or
               (Trim(keepNode.Script.Code[keepNode.Script.Code.Count - 1]) <> '// smoke') then
              raise Exception.Create('script edit not applied');
            dlg.BindNode(keepNode, 'smoke');
            dlg.EditorScript.SetLines(codeOrig);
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
