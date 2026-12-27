unit zcontext_editor.templates;

{ 节点 / 任务 / 数值 / 脚本库的 PascalScript 模板生成。
  节点属性编辑器、主界面“模板”按钮与“为当前对象生成脚本模板”菜单共用本单元，
  保证生成的事件签名与 Z.ContextEngine.ScriptHost 实际回调一致。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Z.ContextEngine.V2;

function BuildNodeScriptTemplate(ANode: TV2Node; AProject: TV2Project): string;
function BuildTaskScriptTemplate(ATask: TV2Task; AProject: TV2Project): string;
function BuildNumberScriptTemplate(ANumber: TV2Number; AProject: TV2Project): string;
function BuildScriptUnitTemplate(const AUnitName: string): string;
function ProjectUsesLine(AProject: TV2Project): string;
function ProjectLibraryComment(AProject: TV2Project): string;
function InsertProjectLibraryUse(const ASource, AUnitName: string): string;

implementation

function StrListText(const AValue: string): string;
begin
  Result := AValue;
end;

function ProjectUsesLine(AProject: TV2Project): string;
var
  names: TStringList;
  i: Integer;
  u: TV2ScriptUnit;
  s: string;

  procedure AddName(const AName: string);
  begin
    if Trim(AName) = '' then Exit;
    if names.IndexOf(AName) >= 0 then Exit;
    { 标准运行时单元已由引擎内置提供，不重复添加。 }
    if SameText(AName, 'Bytecode') or SameText(AName, 'DataFrameEngine') or
       SameText(AName, 'ContextEngine') or SameText(AName, 'CoreClasses') or
       SameText(AName, 'System') or SameText(AName, 'Game') or
       SameText(AName, 'Variants') then Exit;
    names.Add(AName);
  end;

begin
  names := TStringList.Create;
  try
    names.CaseSensitive := False;
    if AProject <> nil then
      for i := 0 to AProject.ScriptUnits.Count - 1 do
      begin
        u := TV2ScriptUnit(AProject.ScriptUnits[i]);
        AddName(string(u.Name));
      end;
    Result := 'Bytecode, DataFrameEngine, ContextEngine, CoreClasses, System, Game, Variants';
    for i := 0 to names.Count - 1 do
      Result := Result + ', ' + names[i];
    Result := 'uses ' + Result + ';';
  finally
    names.Free;
  end;
end;

function ProjectLibraryComment(AProject: TV2Project): string;
var
  i: Integer;
  names: string;
  u: TV2ScriptUnit;
begin
  names := '';
  if AProject <> nil then
    for i := 0 to AProject.ScriptUnits.Count - 1 do
    begin
      u := TV2ScriptUnit(AProject.ScriptUnits[i]);
      if Trim(string(u.Name)) = '' then Continue;
      if names <> '' then names := names + '、';
      names := names + string(u.Name);
    end;
  if names <> '' then
    Result := '// 脚本库：' + names + '（项目公共脚本单元，已在本文件 uses 中引用，可直接调用其中函数）'
  else
    Result := '// 脚本库：在左侧“脚本库”页新建公共单元（如 Common），节点/任务/数值脚本可通过 uses 引用并调用公共函数';
end;

function BuildNodeScriptTemplate(ANode: TV2Node; AProject: TV2Project): string;
var
  cls: string;
  sl: TStringList;

  procedure AddLines(const ALines: array of string);
  var
    i: Integer;
  begin
    for i := Low(ALines) to High(ALines) do
      sl.Add(ALines[i]);
  end;

begin
  sl := TStringList.Create;
  try
    cls := '';
    if ANode <> nil then cls := string(ANode.Cls);
    sl.Add('// Z.PascalScript 节点脚本模板（' + cls + '）');
    sl.Add(ProjectLibraryComment(AProject));
    sl.Add(ProjectUsesLine(AProject));
    sl.Add('');
    if SameText(cls, 'Root') then
    begin
      AddLines([
        'var',
        '  Node : TContextEngineNodeRoot;',
        '',
        'procedure Loaded;',
        'begin',
        '  Node := TContextEngineNodeRoot(Instance.Data);',
        '  // 根节点就绪：可在此初始化全局状态',
        'end;',
        '',
        'procedure Progress(deltaTime : Double);',
        'begin',
        '  // 每个逻辑帧调用，deltaTime 为距上一帧的秒数',
        'end;',
        '',
        'procedure OnDestroy;',
        'begin',
        'end;'
      ]);
    end
    else if SameText(cls, 'InteractiveSub') then
    begin
      AddLines([
        'var',
        '  Node : TContextEngineInteractiveSubNode;',
        '',
        'procedure Loaded;',
        'begin',
        '  Node := TContextEngineInteractiveSubNode(Instance.Data);',
        'end;',
        '',
        'procedure OnVisible;',
        'begin',
        '  // 决定该选项是否可见；写条件表达式，例如：',
        '  // Node.Visible := Game.NM_Silver.AsInteger >= 1;',
        '  Node.Visible := True;',
        'end;',
        '',
        'procedure OnJump;',
        'begin',
        '  // 玩家点击该选项后、跳转之前触发',
        'end;',
        '',
        'procedure OnDestroy;',
        'begin',
        'end;',
        '',
        'procedure Progress(deltaTime : Double);',
        'begin',
        'end;'
      ]);
    end
    else if (Pos('popupback', LowerCase(cls)) > 0) or
            (Pos('popup_back', LowerCase(cls)) > 0) then
    begin
      AddLines([
        'var',
        '  Node : TContextEngineInteractivePopupBackNode;',
        '',
        'procedure Loaded;',
        'begin',
        '  Node := TContextEngineInteractivePopupBackNode(Instance.Data);',
        'end;',
        '',
        'procedure OnVisible;',
        'begin',
        '  Node.Visible := True;',
        'end;',
        '',
        'procedure OnJump(popupBackPath : string);',
        'begin',
        '  // 从弹窗返回时触发；popupBackPath 为返回路径',
        'end;',
        '',
        'procedure OnDestroy;',
        'begin',
        'end;',
        '',
        'procedure Progress(deltaTime : Double);',
        'begin',
        'end;'
      ]);
    end
    else
    begin
      AddLines([
        'var',
        '  Node : TContextEngineInteractiveNode;',
        '',
        'procedure Loaded;',
        'begin',
        '  Node := TContextEngineInteractiveNode(Instance.Data);',
        'end;',
        '',
        'procedure InHere;',
        'begin',
        '  // 玩家进入本章节时触发：可开启/完成任务、播放提示、弹出子菜单',
        '  // 示例：Game.InterfaceEngine.PostTextInfo(' + '''进入章节''' + ');',
        'end;',
        '',
        'procedure OutHere;',
        'begin',
        '  // 玩家离开本章节时触发',
        'end;',
        '',
        'procedure Progress(deltaTime : Double);',
        'begin',
        'end;',
        '',
        'procedure OnDestroy;',
        'begin',
        'end;'
      ]);
    end;
    Result := sl.Text;
  finally
    sl.Free;
  end;
end;

function BuildTaskScriptTemplate(ATask: TV2Task; AProject: TV2Project): string;
var
  cls, flag, flagHint: string;
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    cls := '';
    flag := '';
    if ATask <> nil then
    begin
      cls := string(ATask.Cls);
      flag := Trim(string(ATask.Flag));
    end;
    if SameText(cls, 'ClockTimeBase') then
      cls := '计时任务 ClockTimeBase（按计时周期触发 OnTimer）'
    else
      cls := '基础任务 !Base（由脚本或关联操作 Open / Close / Finish）';
    if flag <> '' then
      flagHint := '// 任务标记：' + flag + '（其它脚本中可用 Game.' + flag + ' 访问本任务）'
    else
      flagHint := '// 任务标记：在属性面板“任务标记”填写唯一名称（如 T_Ch1），其它脚本用 Game.T_Ch1 访问';

    sl.Add('// Z.PascalScript 任务脚本模板（' + cls + '）');
    sl.Add(flagHint);
    sl.Add(ProjectLibraryComment(AProject));
    sl.Add(ProjectUsesLine(AProject));
    sl.Add('');
    sl.Add('var');
    sl.Add('  Task : TTaskBase;');
    sl.Add('');
    sl.Add('procedure Loaded;');
    sl.Add('begin');
    sl.Add('  Task := TTaskBase(Instance.Data);');
    sl.Add('  // 任务实例就绪后执行一次');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure GetStateInformation;');
    sl.Add('begin');
    sl.Add('  // 返回任务状态区显示文字；可留空');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure Open(ID : Integer);');
    sl.Add('begin');
    sl.Add('  if ID = Task.ID then');
    sl.Add('  begin');
    sl.Add('    // 任务被启动（打开）时执行，可设置 CurrentTask');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure Close(ID : Integer);');
    sl.Add('begin');
    sl.Add('  if ID = Task.ID then');
    sl.Add('  begin');
    sl.Add('    // 任务被关闭时执行');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure Finish(ID : Integer);');
    sl.Add('begin');
    sl.Add('  if ID = Task.ID then');
    sl.Add('  begin');
    sl.Add('    // 任务完成时执行；可在这里发放奖励或推进后续任务');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure UnFinish(ID : Integer);');
    sl.Add('begin');
    sl.Add('  if ID = Task.ID then');
    sl.Add('  begin');
    sl.Add('    // 任务被撤销完成状态时执行');
    sl.Add('  end;');
    sl.Add('end;');
    if SameText(string(ATask.Cls), 'ClockTimeBase') then
    begin
      sl.Add('');
      sl.Add('procedure OnTimer;');
      sl.Add('begin');
      sl.Add('  // 计时任务：每隔 TriggerCycle 秒自动触发一次');
      sl.Add('  // 示例：Game.InterfaceEngine.PostTextInfo(' + '''计时任务触发''' + ');');
      sl.Add('end;');
    end;
    sl.Add('');
    sl.Add('procedure Progress(deltaTime : Double);');
    sl.Add('begin');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnDestroy;');
    sl.Add('begin');
    sl.Add('end;');
    Result := sl.Text;
  finally
    sl.Free;
  end;
end;

function BuildNumberScriptTemplate(ANumber: TV2Number; AProject: TV2Project): string;
var
  sym: string;
  sl: TStringList;
begin
  sym := '';
  if ANumber <> nil then
  begin
    sym := Trim(string(ANumber.SymbolName));
    if sym = '' then sym := Trim(string(ANumber.Name));
  end;
  sl := TStringList.Create;
  try
    if sym <> '' then
      sl.Add('// Z.PascalScript 数值模块脚本模板（' + sym + '）')
    else
      sl.Add('// Z.PascalScript 数值模块脚本模板');
    sl.Add(ProjectLibraryComment(AProject));
    sl.Add(ProjectUsesLine(AProject));
    sl.Add('');
    sl.Add('var');
    sl.Add('  NM : TNumberModule;');
    sl.Add('');
    sl.Add('procedure Loaded;');
    sl.Add('begin');
    sl.Add('  NM := TNumberModule(Instance.Data);');
    sl.Add('  // 数值模块就绪后执行一次');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnClick(var Handled : Boolean);');
    sl.Add('begin');
    sl.Add('  Handled := True;');
    sl.Add('  // 玩家点击该数值时触发；把 Handled 设为 True 表示事件已处理');
    sl.Add('  Game.InterfaceEngine.PostObjectTextInfo(NM, NM.DetailDescription);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure NMChanged(OldValue, NewValue : Variant);');
    sl.Add('begin');
    sl.Add('  // 数值变化时触发（例如到达阈值时打开任务或播放音效）');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnDestroy;');
    sl.Add('begin');
    sl.Add('end;');
    Result := sl.Text;
  finally
    sl.Free;
  end;
end;

function BuildScriptUnitTemplate(const AUnitName: string): string;
var
  u: string;
  sl: TStringList;
begin
  u := Trim(AUnitName);
  if u = '' then u := 'Common';
  u := StringReplace(u, ' ', '_', [rfReplaceAll]);
  sl := TStringList.Create;
  try
    sl.Add('unit ' + u + ';');
    sl.Add('');
    sl.Add('interface');
    sl.Add('');
    sl.Add('uses Bytecode, DataFrameEngine, ContextEngine, System, Game, Variants;');
    sl.Add('');
    sl.Add('// 公共函数声明：节点 / 任务 / 数值脚本引用本单元后可直接调用');
    sl.Add('function ClampValue(Value, MinValue, MaxValue : Integer) : Integer;');
    sl.Add('');
    sl.Add('implementation');
    sl.Add('');
    sl.Add('function ClampValue(Value, MinValue, MaxValue : Integer) : Integer;');
    sl.Add('begin');
    sl.Add('  if Value < MinValue then Exit(MinValue);');
    sl.Add('  if Value > MaxValue then Exit(MaxValue);');
    sl.Add('  Result := Value;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('end.');
    Result := sl.Text;
  finally
    sl.Free;
  end;
end;

function InsertProjectLibraryUse(const ASource, AUnitName: string): string;
var
  u, s, low: string;
  p, semi, i: Integer;
  names: TStringList;
  part: string;
  lineEnd: Integer;
begin
  Result := ASource;
  u := Trim(AUnitName);
  if u = '' then Exit;
  s := ASource;
  { 跳过开头的空行与 // 注释，定位第一个 uses 子句。 }
  i := 1;
  while i <= Length(s) do
  begin
    lineEnd := i;
    while (lineEnd <= Length(s)) and (s[lineEnd] <> #10) do Inc(lineEnd);
    part := Trim(Copy(s, i, lineEnd - i));
    if part = '' then
    begin
      i := lineEnd + 1;
      Continue;
    end;
    low := LowerCase(part);
    if (Length(low) >= 2) and (Copy(low, 1, 2) = '//') then
    begin
      i := lineEnd + 1;
      Continue;
    end;
    Break;
  end;
  low := LowerCase(Trim(Copy(s, i, MaxInt)));
  if (Length(low) >= 5) and (Copy(low, 1, 5) = 'uses ') and
     (Pos('uses ', LowerCase(s)) > 0) then
  begin
    p := Pos('uses ', LowerCase(s));
    semi := Pos(';', Copy(s, p, MaxInt));
    if (p > 0) and (semi > 0) then
    begin
      semi := p + semi - 1;
      part := Copy(s, p + 5, semi - p - 5);
      names := TStringList.Create;
      try
        names.CaseSensitive := False;
        names.Delimiter := ',';
        names.StrictDelimiter := False;
        names.DelimitedText := part;
        for i := 0 to names.Count - 1 do
          if SameText(Trim(names[i]), u) then
            Exit(ASource);
        part := Trim(Copy(s, p + 5, semi - p - 5));
        if part = '' then
          Result := Copy(s, 1, semi - 1) + ' ' + u + Copy(s, semi, MaxInt)
        else
          Result := Copy(s, 1, semi - 1) + ', ' + u + Copy(s, semi, MaxInt);
      finally
        names.Free;
      end;
      Exit;
    end;
  end;
  { 没有 uses 子句：在最前面补一条独立 uses，重写器会剥离并由项目单元表接管。 }
  Result := 'uses ' + u + ';' + #13#10 + s;
end;

end.