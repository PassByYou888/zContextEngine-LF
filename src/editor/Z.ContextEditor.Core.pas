unit Z.ContextEditor.Core;

{ Headless project-editing operations and structural validation for the
  zContextEngine v2 editor. Kept free of LCL so the same rules can be reused
  by the desktop editor, CLI and MCP layers. }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants,
  Z.Core, Z.MemoryStream,
  Z.ContextEngine.V2;

type
  TContextValidation = class
  public
    Errors: TStringList;
    Warnings: TStringList;
    constructor Create;
    destructor Destroy; override;
    function Ok: Boolean;
    function Summary: UTF8String;
    procedure SaveToLines(L: TStrings);
  end;

function U8Text(const s: string): UTF8String;
function LclText(const u: UTF8String): string;

function NodePathOf(const ParentPath: UTF8String; ID: Integer): UTF8String;
function FindNodeByPath(P: TV2Project; const Path: UTF8String): TV2Node;
function FindTaskByName(P: TV2Project; const TaskName: UTF8String): TV2Task;

function ValidateProject(P: TV2Project; const ResourcesDir: UTF8String = ''): TContextValidation;

function NextChildNodeID(Parent: TV2Node): Integer;
function NewChildNodeClass(Parent: TV2Node): UTF8String;
function AddChildNode(Parent: TV2Node): TV2Node;
function RemoveNode(P: TV2Project; Target: TV2Node): Boolean;

function NextChildTaskID(Parent: TV2Task): Integer;
function AddChildTask(Parent: TV2Task): TV2Task;
function RemoveTask(P: TV2Project; Target: TV2Task): Boolean;

function UniqueNumberSymbol(P: TV2Project; const Base: UTF8String): UTF8String;
function AddNumber(P: TV2Project): TV2Number;
function RemoveNumber(P: TV2Project; Num: TV2Number): Boolean;

function UniqueScriptUnitName(P: TV2Project; const Base: UTF8String): UTF8String;
function AddScriptUnit(P: TV2Project): TV2ScriptUnit;
function RemoveScriptUnit(P: TV2Project; Index: Integer): Boolean;

function AddResourceFile(P: TV2Project; const ProjectDir, SrcFile: UTF8String;
  out ResName: UTF8String): Boolean;
function ProjectDirFromFile(const FileName: UTF8String): UTF8String;
function SaveProjectToDir(P: TV2Project; const Dir: UTF8String): Boolean;
function PackProjectToFile(P: TV2Project; const Dir, OutFile: UTF8String): Boolean;

implementation

constructor TContextValidation.Create;
begin
  inherited Create;
  Errors := TStringList.Create;
  Warnings := TStringList.Create;
end;

destructor TContextValidation.Destroy;
begin
  Errors.Free;
  Warnings.Free;
  inherited Destroy;
end;

function TContextValidation.Ok: Boolean;
begin
  Result := Errors.Count = 0;
end;

function TContextValidation.Summary: UTF8String;
begin
  Result := UTF8String(Format('错误 %d 项，提示 %d 项', [Errors.Count, Warnings.Count]));
end;

procedure TContextValidation.SaveToLines(L: TStrings);
var
  i: Integer;
begin
  for i := 0 to Errors.Count - 1 do
    L.Add(LclText(U8Text('[错误] ') + UTF8String(Errors[i])));
  for i := 0 to Warnings.Count - 1 do
    L.Add(LclText(U8Text('[提示] ') + UTF8String(Warnings[i])));
  if (Errors.Count = 0) and (Warnings.Count = 0) then
    L.Add(LclText(U8Text('校验通过：未发现结构问题。')));
end;

function U8Text(const s: string): UTF8String;
begin
  { LCL and raw model code treat string bytes as UTF-8 already; copy bytes
    without RTL code-page conversion. }
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

function LclText(const u: UTF8String): string;
begin
  SetLength(Result, Length(u));
  if Length(u) > 0 then
    Move(u[1], Result[1], Length(u));
end;

function NodePathOf(const ParentPath: UTF8String; ID: Integer): UTF8String;
begin
  if ParentPath = '' then
    Result := UTF8String(IntToStr(ID))
  else
    Result := ParentPath + ':' + UTF8String(IntToStr(ID));
end;

function FindNodeByPath(P: TV2Project; const Path: UTF8String): TV2Node;
var
  parts: TStringList;
  cur: TV2Node;
  i, targetID: Integer;
  found: TV2Node;

  function FindChild(Parent: TV2Node; ID: Integer): TV2Node;
  var
    k: Integer;
  begin
    Result := nil;
    for k := 0 to Parent.Children.Count - 1 do
      if TV2Node(Parent.Children[k]).ID = ID then
      begin
        Result := TV2Node(Parent.Children[k]);
        Exit;
      end;
  end;

begin
  Result := nil;
  if (P = nil) or (P.Root = nil) or (Path = '') then
    Exit;
  parts := TStringList.Create;
  try
    parts.Delimiter := ':';
    parts.StrictDelimiter := True;
    parts.DelimitedText := string(Path);
    if parts.Count = 0 then
      Exit;
    targetID := StrToIntDef(parts[0], -999999);
    if (targetID <> P.Root.ID) then
      Exit;
    cur := P.Root;
    for i := 1 to parts.Count - 1 do
    begin
      targetID := StrToIntDef(parts[i], -999999);
      found := FindChild(cur, targetID);
      if found = nil then
        Exit;
      cur := found;
    end;
    Result := cur;
  finally
    parts.Free;
  end;
end;

function FindTaskByName(P: TV2Project; const TaskName: UTF8String): TV2Task;
var
  found: TV2Task;

  procedure Walk(T: TV2Task);
  var
    i: Integer;
  begin
    if found <> nil then
      Exit;
    if SameText(string(T.Name), string(TaskName)) then
    begin
      found := T;
      Exit;
    end;
    for i := 0 to T.Children.Count - 1 do
      Walk(TV2Task(T.Children[i]));
  end;

begin
  found := nil;
  if (P <> nil) and (P.TaskRoot <> nil) then
    Walk(P.TaskRoot);
  Result := found;
end;

function ValidateProject(P: TV2Project; const ResourcesDir: UTF8String): TContextValidation;
var
  pathMap: TStringList;
  dupCheck: TStringList;
  numSymbols: TStringList;
  unitNames: TStringList;

  procedure Err(const Msg: UTF8String);
  begin
    Result.Errors.Add(string(Msg));
  end;

  procedure Warn(const Msg: UTF8String);
  begin
    Result.Warnings.Add(string(Msg));
  end;

  function KnownNodeClass(const C: UTF8String): Boolean;
  begin
    Result :=
      SameText(string(C), 'Root') or
      SameText(string(C), 'Interactive') or
      SameText(string(C), 'InteractiveSub') or
      SameText(string(C), 'InteractivePopupBack') or
      SameText(string(C), 'Introduce') or
      SameText(string(C), 'Container');
  end;

  procedure CheckScript(S: TV2Script; const Owner: UTF8String);
  begin
    if S = nil then
      Exit;
    if S.Active and (S.Code.Count = 0) then
      Warn(Owner + U8Text('：脚本已启用但代码为空'));
  end;

  function ResourceListed(const Rel: UTF8String): Boolean;
  begin
    Result := P.ResourceNames.IndexOf(string(Rel)) >= 0;
  end;

  procedure CheckResourceRef(const Rel: UTF8String; const Owner: UTF8String;
    const What: string);
  begin
    if Trim(string(Rel)) = '' then
      Exit;
    if not ResourceListed(Rel) then
      Err(Owner + U8Text(' 的') + U8Text(What) + U8Text('资源未登记在资源列表：') + Rel);
  end;

  function AudioCueKnown(const Cue: UTF8String): Boolean;
  var
    k: Integer;
    line: UTF8String;
    eqPos: Integer;
  begin
    Result := False;
    if Cue = '' then
      Exit(True);
    if (Pos('/', string(Cue)) > 0) or (Pos('.', string(Cue)) > 0) then
      Exit(ResourceListed(Cue));
    if P.Audio = nil then
      Exit(False);
    for k := 0 to P.Audio.Sounds.Count - 1 do
    begin
      line := UTF8String(P.Audio.Sounds[k]);
      eqPos := Pos('=', line);
      if (eqPos > 0) and (Copy(line, 1, eqPos - 1) = Cue) then
        Exit(True);
    end;
  end;

  procedure CheckAudioCue(const Cue: UTF8String; const Owner: UTF8String;
    const What: string);
  begin
    if Trim(string(Cue)) = '' then
      Exit;
    if not AudioCueKnown(Cue) then
      Err(Owner + U8Text(' 的') + U8Text(What) + U8Text('引用了未知音频：') + Cue);
  end;

  procedure CheckNodeExtras(N: TV2Node; const Path: UTF8String);
  var
    i: Integer;
    owner: UTF8String;
  begin
    owner := U8Text('节点 ') + Path;
    for i := 0 to N.Images.Count - 1 do
      CheckResourceRef(U8Text(N.Images[i]), owner, '图片');
    for i := 0 to N.Videos.Count - 1 do
      CheckResourceRef(U8Text(N.Videos[i]), owner, '视频');
    CheckAudioCue(N.Bgm, owner, '背景音乐');
    CheckAudioCue(N.Sound, owner, '音效');
    if (N.Menu <> '') and (P.FindMenu(N.Menu) = nil) then
      Err(owner + U8Text(' 引用了不存在的子菜单：') + N.Menu);
    if (N.Battle <> '') and (P.FindBattle(N.Battle) = nil) then
      Err(owner + U8Text(' 引用了不存在的战斗：') + N.Battle);
  end;

  procedure CheckProjectExtras;
  var
    i, k: Integer;
    m: TV2MenuDef;
    b: TV2BattleDef;
    it: TV2MenuItem;
    seen: TStringList;
    owner: UTF8String;
    act: string;
    errText: string;
  begin
    seen := TStringList.Create;
    try
      { audio }
      if P.Audio <> nil then
      begin
        CheckResourceRef(P.Audio.Bgm, U8Text('项目音频'), '默认背景音乐');
        CheckResourceRef(P.Audio.Click, U8Text('项目音频'), '按钮音效');
        for i := 0 to P.Audio.Sounds.Count - 1 do
        begin
          k := Pos('=', P.Audio.Sounds[i]);
          if k <= 0 then
            Err(U8Text('项目音频 sounds 条目缺少 = 分隔：') + UTF8String(P.Audio.Sounds[i]))
          else
            CheckResourceRef(U8Text(Copy(P.Audio.Sounds[i], k + 1, MaxInt)),
              U8Text('项目音频'), '音效');
        end;
      end;
      { menus }
      seen.Clear;
      for i := 0 to P.Menus.Count - 1 do
      begin
        m := TV2MenuDef(P.Menus[i]);
        if Trim(string(m.ID)) = '' then
          Err(U8Text('第 ') + UTF8String(IntToStr(i + 1)) + U8Text(' 个子菜单缺少 id'))
        else if seen.IndexOf(string(m.ID)) >= 0 then
          Err(U8Text('子菜单 id 重复：') + m.ID)
        else
          seen.Add(string(m.ID));
        if Trim(string(m.Title)) = '' then
          Warn(U8Text('子菜单 ') + m.ID + U8Text(' 缺少标题'));
        if m.Items.Count > 6 then
          Err(U8Text('子菜单 ') + m.ID + U8Text(' 超过 6 个选项（选择项请不超过 5 个，硬上限 6 个）'));
        if m.TimeoutSeconds < 0 then
          Err(U8Text('子菜单 ') + m.ID + U8Text(' 的 timeoutSeconds 不能为负数'));
        if m.TimeoutSeconds > 0 then
        begin
          if Trim(string(m.DefaultID)) = '' then
            Err(U8Text('子菜单 ') + m.ID + U8Text(' 设置了 timeoutSeconds，必须同时设置 defaultId 默认选项'))
          else if m.FindItem(m.DefaultID) = nil then
            Err(U8Text('子菜单 ') + m.ID + U8Text(' 的 defaultId 不存在：') + m.DefaultID);
          if Trim(string(m.Title)) = '' then
            Warn(U8Text('子菜单 ') + m.ID + U8Text(' 有超时默认但缺少明确题干标题'));
        end;
        CheckResourceRef(m.QuestionImage, U8Text('子菜单 ') + m.ID, '题目图片');
        CheckResourceRef(m.QuestionVideo, U8Text('子菜单 ') + m.ID, '题目视频');
        CheckResourceRef(m.QuestionSound, U8Text('子菜单 ') + m.ID, '题目声音');
        for k := 0 to m.Items.Count - 1 do
        begin
          it := TV2MenuItem(m.Items[k]);
          owner := U8Text('子菜单 ') + m.ID + U8Text(' 的条目 ') +
            UTF8String(IntToStr(k + 1));
          if Trim(string(it.Text)) = '' then
            Warn(owner + U8Text(' 缺少显示文本'));
          act := LowerCase(Trim(string(it.Action)));
          if (act <> '') and (act <> 'callback') and (act <> 'jump') and
             (act <> 'menu') and (act <> 'battle') and (act <> 'close') and
             (act <> 'sound') then
            Err(owner + U8Text(' 的动作类型无效：') + it.Action)
          else if act = 'jump' then
          begin
            if Trim(string(it.Jump)) = '' then
              Warn(owner + U8Text(' 使用 jump 动作但未设置 jump 跳转路径'))
            else if FindNodeByPath(P, it.Jump) = nil then
              Err(owner + U8Text(' 的跳转目标不存在：') + it.Jump);
          end
          else if act = 'callback' then
          begin
            if Trim(string(it.Callback)) = '' then
              Warn(owner + U8Text(' 使用 callback 动作但未设置回调名'));
          end
          else if act = 'sound' then
          begin
            if Trim(string(it.Sound)) = '' then
              Warn(owner + U8Text(' 使用 sound 动作但未设置音效'))
            else
              CheckAudioCue(it.Sound, owner, '音效');
          end;
          if (it.Sound <> '') and (act <> 'sound') then
            CheckAudioCue(it.Sound, owner, '音效');
          if (it.MenuID <> '') and (P.FindMenu(it.MenuID) = nil) then
            Err(owner + U8Text(' 引用了不存在的子菜单：') + it.MenuID);
          if (it.BattleID <> '') and (P.FindBattle(it.BattleID) = nil) then
            Err(owner + U8Text(' 引用了不存在的战斗：') + it.BattleID);
        end;
      end;
      { battles }
      seen.Clear;
      for i := 0 to P.Battles.Count - 1 do
      begin
        b := TV2BattleDef(P.Battles[i]);
        if Trim(string(b.ID)) = '' then
          Err(U8Text('第 ') + UTF8String(IntToStr(i + 1)) + U8Text(' 场战斗缺少 id'))
        else if seen.IndexOf(string(b.ID)) >= 0 then
          Err(U8Text('战斗 id 重复：') + b.ID)
        else
          seen.Add(string(b.ID));
        if Trim(string(b.Title)) = '' then
          Warn(U8Text('战斗 ') + b.ID + U8Text(' 缺少标题'));
        act := LowerCase(Trim(string(b.Mode)));
        if (act <> '') and (act <> 'duel') and (act <> 'tactical') and (act <> 'quick') then
          Err(U8Text('战斗 ') + b.ID + U8Text(' 的模式无效（应为 duel/tactical/quick）：') + b.Mode);
        if (b.Player = nil) or (Trim(string(b.Player.Name)) = '') then
          Warn(U8Text('战斗 ') + b.ID + U8Text(' 缺少我方名称'));
        if (b.Enemy = nil) or (Trim(string(b.Enemy.Name)) = '') then
          Warn(U8Text('战斗 ') + b.ID + U8Text(' 缺少敌方名称'));
        if (b.Player <> nil) and (b.Player.HP <= 0) then
          Err(U8Text('战斗 ') + b.ID + U8Text(' 我方气血必须大于 0'));
        if (b.Enemy <> nil) and (b.Enemy.HP <= 0) then
          Err(U8Text('战斗 ') + b.ID + U8Text(' 敌方气血必须大于 0'));
        if b.MaxRounds <= 0 then
          Warn(U8Text('战斗 ') + b.ID + U8Text(' 的 maxRounds 不大于 0'));
        if b.TurnSeconds < 0 then
          Err(U8Text('战斗 ') + b.ID + U8Text(' 的 turnSeconds 不能为负数'));
        if b.TotalSeconds < 0 then
          Err(U8Text('战斗 ') + b.ID + U8Text(' 的 totalSeconds 不能为负数'));
        if (b.TurnSeconds > 0) and (Trim(string(b.DefaultAction)) = '') then
          Err(U8Text('战斗 ') + b.ID + U8Text(' 设置了实时回合倒计时，必须设置 defaultAction 默认动作'));
        if b.Player <> nil then
          CheckResourceRef(b.Player.Icon, U8Text('战斗 ') + b.ID, '我方头像');
        if b.Enemy <> nil then
          CheckResourceRef(b.Enemy.Icon, U8Text('战斗 ') + b.ID, '敌方头像');
      end;
      { typed JSON validation for audio / menus / battles sections }
      if P.Audio <> nil then
      begin
        if not ValidateProjectExtrasJsonText('audio', U8Text(ProjectExtrasToJsonText(P, 'audio')), errText) then
          Err(U8Text('音频配置校验失败：') + U8Text(errText));
      end;
      if P.Menus.Count > 0 then
      begin
        if not ValidateProjectExtrasJsonText('menus', ProjectExtrasToJsonText(P, 'menus'), errText) then
          Err(U8Text('子菜单配置校验失败：') + U8Text(errText));
      end;
      if P.Battles.Count > 0 then
      begin
        if not ValidateProjectExtrasJsonText('battles', ProjectExtrasToJsonText(P, 'battles'), errText) then
          Err(U8Text('战斗配置校验失败：') + U8Text(errText));
      end;
    finally
      seen.Free;
    end;
  end;

  procedure WalkNode(N: TV2Node; const ParentPath: UTF8String);
  var
    path: UTF8String;
    i: Integer;
    child: TV2Node;
    idx: Integer;
  begin
    path := NodePathOf(ParentPath, N.ID);
    if pathMap.IndexOf(string(path)) >= 0 then
    begin
      Err(U8Text('节点路径重复：') + path);
    end
    else
      pathMap.AddObject(string(path), N);

    if not KnownNodeClass(N.Cls) then
      Warn(U8Text('节点 ') + path + U8Text(' 使用了未知类：') + N.Cls);

    dupCheck.Clear;
    for i := 0 to N.Children.Count - 1 do
    begin
      child := TV2Node(N.Children[i]);
      if dupCheck.IndexOf(IntToStr(child.ID)) >= 0 then
        Err(U8Text('同一父节点下存在重复 ID：') + path + U8Text(' 下 ID=') + UTF8String(IntToStr(child.ID)))
      else
        dupCheck.Add(IntToStr(child.ID));
    end;

    if SameText(string(N.Cls), 'Root') then
    begin
      if N.Entry = '' then
        Err(U8Text('Root 未设置入口路径 (entry)'));
      if N.Children.Count = 0 then
        Err(U8Text('Root 下没有任何剧情节点'));
    end
    else if SameText(string(N.Cls), 'Interactive') then
    begin
      if (N.OriginText.Count = 0) and (N.Text = '') and (N.Children.Count = 0) then
        Warn(U8Text('交互节点 ') + path + U8Text(' 缺少正文与子选项'));
      if (N.ActiveOriginTextIndex < -1) or
         ((N.ActiveOriginTextIndex >= 0) and (N.ActiveOriginTextIndex >= N.OriginTextTable.Count)) then
        Warn(U8Text('交互节点 ') + path + U8Text(' 的 activeOriginTextIndex 超出范围'));
      CheckScript(N.Script, U8Text('交互节点 ') + path);
    end
    else if SameText(string(N.Cls), 'InteractiveSub') then
    begin
      if N.Jump = '' then
        Warn(U8Text('选项节点 ') + path + U8Text(' 尚未设置跳转路径 (jump)'))
      else if pathMap.IndexOf(string(N.Jump)) < 0 then
      begin
        { Jump may point forward into a node declared later; resolve after walk. }
        if FindNodeByPath(P, N.Jump) = nil then
          Err(U8Text('选项节点 ') + path + U8Text(' 的跳转目标不存在：') + N.Jump);
      end;
      CheckScript(N.Script, U8Text('选项节点 ') + path);
    end
    else if SameText(string(N.Cls), 'InteractivePopupBack') then
    begin
      CheckScript(N.Script, U8Text('返回节点 ') + path);
    end
    else if SameText(string(N.Cls), 'Introduce') then
    begin
      if N.IntroduceNode = '' then
        Warn(U8Text('引导节点 ') + path + U8Text(' 未设置 introduceNode'))
      else if FindNodeByPath(P, N.IntroduceNode) = nil then
        Err(U8Text('引导节点 ') + path + U8Text(' 的目标不存在：') + N.IntroduceNode);
      CheckScript(N.Script, U8Text('引导节点 ') + path);
    end
    else
      CheckScript(N.Script, U8Text('节点 ') + path);

    CheckNodeExtras(N, path);

    if (N.LinkTaskProgress >= 0) and (P.TaskRoot <> nil) then
    begin
      idx := -1;
      for i := 0 to P.TaskRoot.Children.Count - 1 do
        if TV2Task(P.TaskRoot.Children[i]).ID = N.LinkTaskProgress then
          idx := i;
      if idx < 0 then
        Warn(U8Text('节点 ') + path + U8Text(' 关联的任务进度 ID 未在根任务下找到：') + UTF8String(IntToStr(N.LinkTaskProgress)));
    end;

    for i := 0 to N.Children.Count - 1 do
      WalkNode(TV2Node(N.Children[i]), path);
  end;

  procedure WalkTask(T: TV2Task; const ParentPath: UTF8String);
  var
    path: UTF8String;
    i: Integer;
    child: TV2Task;
  begin
    path := NodePathOf(ParentPath, T.ID);
    if T.Name = '' then
      Warn(U8Text('任务 ') + path + U8Text(' 未设置名称'));
    if SameText(string(T.Cls), 'ClockTimeBase') and (T.TriggerCycle <= 0) then
      Warn(U8Text('计时任务 ') + path + U8Text(' 的 triggerCycle 不大于 0'));
    CheckScript(T.Script, U8Text('任务 ') + path);
    dupCheck.Clear;
    for i := 0 to T.Children.Count - 1 do
    begin
      child := TV2Task(T.Children[i]);
      if dupCheck.IndexOf(IntToStr(child.ID)) >= 0 then
        Err(U8Text('同一父任务下存在重复 ID：') + path + U8Text(' 下 ID=') + UTF8String(IntToStr(child.ID)))
      else
        dupCheck.Add(IntToStr(child.ID));
      WalkTask(child, path);
    end;
  end;

  procedure CheckNumber(N: TV2Number; Idx: Integer);
  var
    sym: UTF8String;
    k: Integer;
    valid: Boolean;
  begin
    sym := N.SymbolName;
    if sym = '' then
      Err(U8Text('数值模块 #') + UTF8String(IntToStr(Idx + 1)) + U8Text(' 缺少符号名 (symbolName)'))
    else
    begin
      if numSymbols.IndexOf(string(sym)) >= 0 then
        Err(U8Text('数值模块符号名重复：') + sym)
      else
        numSymbols.Add(string(sym));
      valid := (Length(sym) > 0) and
        (((sym[1] >= 'A') and (sym[1] <= 'Z')) or ((sym[1] >= 'a') and (sym[1] <= 'z')) or (sym[1] = '_'));
      if valid then
        for k := 2 to Length(sym) do
          if not (((sym[k] >= 'A') and (sym[k] <= 'Z')) or
                  ((sym[k] >= 'a') and (sym[k] <= 'z')) or
                  ((sym[k] >= '0') and (sym[k] <= '9')) or (sym[k] = '_')) then
          begin
            valid := False;
            Break;
          end;
      if not valid then
        Warn(U8Text('数值模块符号名建议使用 ASCII 标识符：') + sym);
    end;
    if N.Name = '' then
      Warn(U8Text('数值模块 ') + sym + U8Text(' 未设置显示名称'));
    CheckScript(N.Script, U8Text('数值模块 ') + sym);
  end;

  procedure CheckUnit(U: TV2ScriptUnit);
  begin
    if U.Name = '' then
      Err(U8Text('脚本库单元缺少名称'))
    else if unitNames.IndexOf(string(U.Name)) >= 0 then
      Err(U8Text('脚本库单元重名：') + U.Name)
    else
      unitNames.Add(string(U.Name));
    if (U.Source = nil) or (U.Source.Count = 0) then
      Warn(U8Text('脚本库单元为空：') + U.Name);
  end;

var
  i: Integer;
  target: TV2Node;
begin
  Result := TContextValidation.Create;
  pathMap := TStringList.Create;
  dupCheck := TStringList.Create;
  numSymbols := TStringList.Create;
  unitNames := TStringList.Create;
  try
    if P = nil then
    begin
      Err(U8Text('工程为空'));
      Exit;
    end;
    if P.Title = '' then
      Warn(U8Text('工程标题为空'));
    if P.Root = nil then
      Err(U8Text('工程缺少根节点'))
    else
    begin
      WalkNode(P.Root, '');
      if P.Root.Entry <> '' then
      begin
        target := FindNodeByPath(P, P.Root.Entry);
        if target = nil then
          Err(U8Text('入口路径不存在：') + P.Root.Entry)
        else if not SameText(string(target.Cls), 'Interactive') then
          Warn(U8Text('入口节点不是 Interactive 类：') + target.Cls);
      end;
    end;

    if P.TaskRoot = nil then
      Err(U8Text('工程缺少任务根节点'))
    else
    begin
      dupCheck.Clear;
      for i := 0 to P.TaskRoot.Children.Count - 1 do
        WalkTask(TV2Task(P.TaskRoot.Children[i]), NodePathOf('', P.TaskRoot.ID));
    end;

    for i := 0 to P.Numbers.Count - 1 do
      CheckNumber(TV2Number(P.Numbers[i]), i);

    for i := 0 to P.ScriptUnits.Count - 1 do
      CheckUnit(TV2ScriptUnit(P.ScriptUnits[i]));

    CheckProjectExtras;

    begin
      dupCheck.Clear;
      for i := 0 to P.ResourceNames.Count - 1 do
      begin
        if Trim(P.ResourceNames[i]) = '' then
          Err(U8Text('资源列表存在空条目（第 ') + UTF8String(IntToStr(i + 1)) + U8Text(' 项）'))
        else
        begin
          if dupCheck.IndexOf(P.ResourceNames[i]) >= 0 then
            Err(U8Text('资源列表存在重复条目：') + UTF8String(P.ResourceNames[i]))
          else
            dupCheck.Add(P.ResourceNames[i]);
          if (ResourcesDir <> '') and
            not FileExists(string(ResourcesDir + U8Text('/') + P.ResourceNames[i])) then
            Err(U8Text('资源文件缺失：') + UTF8String(P.ResourceNames[i]));
        end;
      end;
    end;
  finally
    unitNames.Free;
    numSymbols.Free;
    dupCheck.Free;
    pathMap.Free;
  end;
end;

function NextChildNodeID(Parent: TV2Node): Integer;
var
  i, id: Integer;
begin
  Result := 1;
  if Parent = nil then
    Exit;
  for i := 0 to Parent.Children.Count - 1 do
  begin
    id := TV2Node(Parent.Children[i]).ID;
    if id >= Result then
      Result := id + 1;
  end;
end;

function NewChildNodeClass(Parent: TV2Node): UTF8String;
begin
  if Parent = nil then
    Exit('InteractiveSub');
  if SameText(string(Parent.Cls), 'Root') or SameText(string(Parent.Cls), 'Container') then
    Result := 'Interactive'
  else if SameText(string(Parent.Cls), 'Interactive') then
    Result := 'InteractiveSub'
  else if SameText(string(Parent.Cls), 'InteractiveSub') then
    Result := 'Interactive'
  else
    Result := 'InteractiveSub';
end;

function AddChildNode(Parent: TV2Node): TV2Node;
begin
  Result := nil;
  if Parent = nil then
    Exit;
  Result := Parent.AddChild(NewChildNodeClass(Parent), NextChildNodeID(Parent));
  if SameText(string(Result.Cls), 'Interactive') then
    Result.Text := U8Text('新章节')
  else if SameText(string(Result.Cls), 'InteractiveSub') then
    Result.Text := U8Text('新选项')
  else
    Result.Text := U8Text('新节点');
  Result.Visible := True;
  Result.LinkTaskProgress := -1;
  Result.ActiveOriginTextIndex := -1;
  Result.ActivePlanIndex := -1;
end;

function RemoveNode(P: TV2Project; Target: TV2Node): Boolean;
var
  found: Boolean;

  procedure Walk(Parent: TV2Node);
  var
    i: Integer;
  begin
    if found or (Parent = nil) then
      Exit;
    for i := 0 to Parent.Children.Count - 1 do
      if TV2Node(Parent.Children[i]) = Target then
      begin
        Parent.Children.Delete(i);
        found := True;
        Exit;
      end;
    for i := 0 to Parent.Children.Count - 1 do
      Walk(TV2Node(Parent.Children[i]));
  end;

begin
  found := False;
  if (P = nil) or (P.Root = nil) or (Target = nil) or (Target = P.Root) then
    Exit(False);
  Walk(P.Root);
  if found then
    Target.Free;
  Result := found;
end;

function NextChildTaskID(Parent: TV2Task): Integer;
var
  i, id: Integer;
begin
  Result := 1;
  if Parent = nil then
    Exit;
  for i := 0 to Parent.Children.Count - 1 do
  begin
    id := TV2Task(Parent.Children[i]).ID;
    if id >= Result then
      Result := id + 1;
  end;
end;

function AddChildTask(Parent: TV2Task): TV2Task;
begin
  Result := nil;
  if Parent = nil then
    Exit;
  Result := Parent.AddChild('!Base', NextChildTaskID(Parent));
  Result.Name := U8Text('新任务');
  Result.Visible := True;
end;

function RemoveTask(P: TV2Project; Target: TV2Task): Boolean;
var
  found: Boolean;

  procedure Walk(Parent: TV2Task);
  var
    i: Integer;
  begin
    if found or (Parent = nil) then
      Exit;
    for i := 0 to Parent.Children.Count - 1 do
      if TV2Task(Parent.Children[i]) = Target then
      begin
        Parent.Children.Delete(i);
        found := True;
        Exit;
      end;
    for i := 0 to Parent.Children.Count - 1 do
      Walk(TV2Task(Parent.Children[i]));
  end;

begin
  found := False;
  if (P = nil) or (P.TaskRoot = nil) or (Target = nil) or (Target = P.TaskRoot) then
    Exit(False);
  Walk(P.TaskRoot);
  if found then
    Target.Free;
  Result := found;
end;

function UniqueNumberSymbol(P: TV2Project; const Base: UTF8String): UTF8String;
var
  i, n: Integer;
  candidate: UTF8String;
  clash: Boolean;
begin
  n := 1;
  repeat
    if n = 1 then
      candidate := Base
    else
      candidate := Base + UTF8String(IntToStr(n));
    clash := False;
    for i := 0 to P.Numbers.Count - 1 do
      if SameText(string(TV2Number(P.Numbers[i]).SymbolName), string(candidate)) then
      begin
        clash := True;
        Break;
      end;
    Inc(n);
  until not clash;
  Result := candidate;
end;

function AddNumber(P: TV2Project): TV2Number;
begin
  Result := P.AddNumber;
  Result.Name := U8Text('新数值');
  Result.SymbolName := UniqueNumberSymbol(P, 'newNumber');
  Result.Origin := 0;
  Result.Current := 0;
end;

function RemoveNumber(P: TV2Project; Num: TV2Number): Boolean;
var
  i: Integer;
begin
  Result := False;
  if (P = nil) or (Num = nil) then
    Exit;
  for i := 0 to P.Numbers.Count - 1 do
    if TV2Number(P.Numbers[i]) = Num then
    begin
      P.Numbers.Delete(i);
      Num.Free;
      Exit(True);
    end;
end;

function UniqueScriptUnitName(P: TV2Project; const Base: UTF8String): UTF8String;
var
  i, n: Integer;
  candidate: UTF8String;
  clash: Boolean;
begin
  n := 1;
  repeat
    if n = 1 then
      candidate := Base
    else
      candidate := Base + UTF8String(IntToStr(n));
    clash := False;
    for i := 0 to P.ScriptUnits.Count - 1 do
      if SameText(string(TV2ScriptUnit(P.ScriptUnits[i]).Name), string(candidate)) then
      begin
        clash := True;
        Break;
      end;
    Inc(n);
  until not clash;
  Result := candidate;
end;

function AddScriptUnit(P: TV2Project): TV2ScriptUnit;
begin
  Result := TV2ScriptUnit.Create;
  Result.Name := UniqueScriptUnitName(P, 'scriptUnit');
  Result.Source.Add('unit ' + string(Result.Name) + ';');
  Result.Source.Add('');
  Result.Source.Add('interface');
  Result.Source.Add('');
  Result.Source.Add('implementation');
  Result.Source.Add('');
  Result.Source.Add('end.');
  P.ScriptUnits.Add(Result);
end;

function RemoveScriptUnit(P: TV2Project; Index: Integer): Boolean;
begin
  Result := False;
  if (P = nil) or (Index < 0) or (Index >= P.ScriptUnits.Count) then
    Exit;
  TV2ScriptUnit(P.ScriptUnits[Index]).Free;
  P.ScriptUnits.Delete(Index);
  Result := True;
end;

function AddResourceFile(P: TV2Project; const ProjectDir, SrcFile: UTF8String;
  out ResName: UTF8String): Boolean;
var
  resDir, dst: UTF8String;
  srcFS, dstFS: TFileStream;
  i: Integer;
begin
  Result := False;
  ResName := '';
  if (P = nil) or (SrcFile = '') or not FileExists(string(SrcFile)) then
    Exit;
  resDir := ProjectDir + U8Text('resources');
  ForceDirectories(string(resDir));
  ResName := ExtractFileName(SrcFile);
  dst := resDir + U8Text('/') + ResName;
  try
    srcFS := TFileStream.Create(string(SrcFile), fmOpenRead or fmShareDenyWrite);
    try
      dstFS := TFileStream.Create(string(dst), fmCreate);
      try
        if srcFS.Size > 0 then
          dstFS.CopyFrom(srcFS, srcFS.Size);
      finally
        dstFS.Free;
      end;
    finally
      srcFS.Free;
    end;
  except
    Exit(False);
  end;
  for i := 0 to P.ResourceNames.Count - 1 do
    if SameText(string(P.ResourceNames[i]), string(ResName)) then
      Exit(True);
  P.ResourceNames.Add(string(ResName));
  P.ResourceNames.Sort;
  Result := True;
end;

function ProjectDirFromFile(const FileName: UTF8String): UTF8String;
begin
  if SameText(string(ExtractFileName(FileName)), 'project.json') then
    Result := UTF8String(IncludeTrailingPathDelimiter(string(ExtractFileDir(string(FileName)))))
  else
    Result := UTF8String(IncludeTrailingPathDelimiter(string(FileName)));
end;

function SaveProjectToDir(P: TV2Project; const Dir: UTF8String): Boolean;
var
  d: string;
begin
  Result := False;
  if P = nil then
    Exit;
  d := IncludeTrailingPathDelimiter(string(Dir));
  try
    ForceDirectories(d);
    P.SaveJsonFile(UTF8String(d) + U8Text('project.json'));
    Result := True;
  except
    Result := False;
  end;
end;

function PackProjectToFile(P: TV2Project; const Dir, OutFile: UTF8String): Boolean;
var
  ms: TMS64;
  d: string;
begin
  Result := False;
  if P = nil then
    Exit;
  d := IncludeTrailingPathDelimiter(string(Dir));
  try
    ForceDirectories(ExtractFileDir(string(OutFile)));
    ms := TMS64.Create;
    try
      P.Pack(UTF8String(d) + U8Text('resources'), ms);
      ms.SaveToFile(OutFile);
    finally
      ms.Free;
    end;
    Result := True;
  except
    Result := False;
  end;
end;

end.