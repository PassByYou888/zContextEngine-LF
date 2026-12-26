program ctxmig;

{ ctxmig - legacy TextGame project migrator + v2 package builder.

  usage:
    ctxmig migrate <legacy_project_dir> <out_v2_project_dir>
    ctxmig pack    <v2_project_dir> <out_file.ctxpkg>
    ctxmig info    <v2_project_dir>
    ctxmig legacy-info <legacy_project_dir>
}

{$mode delphi}{$H+}

uses
  SysUtils, Classes, Variants,
  Z.Core, Z.MemoryStream,
  Z.ContextEngine.V2, Z.ContextEngine.V2.Legacy;

function CountNodes(N: TV2Node): Integer;
var
  i: Integer;
begin
  Result := 1;
  for i := 0 to N.Children.Count - 1 do
    Inc(Result, CountNodes(TV2Node(N.Children[i])));
end;

function CountTasks(T: TV2Task): Integer;
var
  i: Integer;
begin
  Result := 1;
  for i := 0 to T.Children.Count - 1 do
    Inc(Result, CountTasks(TV2Task(T.Children[i])));
end;

procedure CmdMigrate(const LegacyDir, OutDir: UTF8String);
var
  P: TV2Project;
  Stats: TLegacyImportStats;
  rep: TStringList;
  i: Integer;
begin
  if not DirectoryExists(OutDir) then
    ForceDirectories(OutDir);
  P := ImportLegacyProject(LegacyDir, OutDir, Stats);
  try
    P.SaveJsonFile(IncludeTrailingPathDelimiter(OutDir) + 'project.json');
    rep := TStringList.Create;
    try
      rep.Add('schema=' + string(V2_SCHEMA_NAME));
      rep.Add('schemaVersion=' + IntToStr(V2_SCHEMA_VERSION));
      rep.Add('legacyDir=' + ExtractFileName(ExcludeTrailingPathDelimiter(LegacyDir)));
      rep.Add('title=' + string(P.Title));
      rep.Add('stateFilePrefix=' + string(P.StateFilePrefix));
      rep.Add('author=' + string(P.Author));
      rep.Add('web=' + string(P.Web));
      rep.Add('entry=' + string(P.Root.Entry));
      rep.Add('nodes=' + IntToStr(Stats.NodeCount));
      rep.Add('interactiveNodes=' + IntToStr(Stats.InteractiveCount));
      rep.Add('interactiveSubNodes=' + IntToStr(Stats.SubNodeCount));
      rep.Add('nodesWithScript=' + IntToStr(Stats.ScriptNodeCount));
      rep.Add('tasks=' + IntToStr(Stats.TaskCount));
      rep.Add('taskScripts=' + IntToStr(Stats.TaskScriptCount));
      rep.Add('numbers=' + IntToStr(Stats.NumberCount));
      rep.Add('numberScripts=' + IntToStr(Stats.NumberScriptCount));
      rep.Add('resources=' + IntToStr(Stats.ResourceCount));
      rep.Add('scriptUnits=' + IntToStr(Stats.ScriptUnitCount));
      rep.Add('convertedFromGbk=' + IntToStr(Stats.ConvertedFromGbk));
      rep.Add('warnings=' + IntToStr(Stats.Warnings.Count));
      for i := 0 to Stats.Warnings.Count - 1 do
        rep.Add('warning: ' + string(Stats.Warnings[i]));
      rep.SaveToFile(IncludeTrailingPathDelimiter(OutDir) + 'migration-report.txt');
    finally
      rep.Free;
    end;

    WriteLn(RawByteString('migrated: ' + P.Title));
    WriteLn('  nodes=', Stats.NodeCount, ' interactive=', Stats.InteractiveCount,
      ' sub=', Stats.SubNodeCount, ' nodeScripts=', Stats.ScriptNodeCount);
    WriteLn('  tasks=', Stats.TaskCount, ' taskScripts=', Stats.TaskScriptCount,
      ' numbers=', Stats.NumberCount, ' numberScripts=', Stats.NumberScriptCount,
      ' resources=', Stats.ResourceCount);
    WriteLn('  entry=', UTF8String(P.Root.Entry), ' warnings=', Stats.Warnings.Count);
    for i := 0 to Stats.Warnings.Count - 1 do
      WriteLn(RawByteString('  WARN: ' + Stats.Warnings[i]));
    FreeLegacyStats(Stats);
  finally
    P.Free;
  end;
end;

procedure CmdPack(const ProjectDir, OutFile: UTF8String);
var
  P: TV2Project;
  fs: TFileStream;
  dir: UTF8String;
begin
  dir := IncludeTrailingPathDelimiter(ProjectDir);
  P := TV2Project.Create;
  try
    P.LoadJsonFile(dir + 'project.json');
    fs := TFileStream.Create(OutFile, fmCreate);
    try
      P.Pack(dir + 'resources', fs);
    finally
      WriteLn('packed ', UTF8String(OutFile), ' bytes=', fs.Size,
        ' title=', UTF8String(P.Title));
      fs.Free;
    end;
  finally
    P.Free;
  end;
end;

procedure CmdInfo(const ProjectDir: UTF8String);
var
  P: TV2Project;
  dir: UTF8String;
  i: Integer;
  n: TV2Number;
begin
  dir := IncludeTrailingPathDelimiter(ProjectDir);
  P := TV2Project.Create;
  try
    P.LoadJsonFile(dir + 'project.json');
    WriteLn(RawByteString('title=' + P.Title));
    WriteLn(RawByteString('prefix=' + P.StateFilePrefix + ' author=' + P.Author + ' web=' + P.Web));
    WriteLn(RawByteString('entry=' + P.Root.Entry));
    WriteLn('nodes=', CountNodes(P.Root), ' tasks=', CountTasks(P.TaskRoot),
      ' numbers=', P.Numbers.Count, ' resources=', P.ResourceNames.Count);
    for i := 0 to P.Numbers.Count - 1 do
    begin
      n := TV2Number(P.Numbers[i]);
      WriteLn('  NM[', i, '] ', UTF8String(n.Name), ' = ', UTF8String(VarToStr(n.Current)),
        ' script=', n.Script.Active, ' codeLines=', n.Script.Code.Count);
    end;
  finally
    P.Free;
  end;
end;

procedure CmdLegacyInfo(const LegacyDir: UTF8String);
var
  P: TV2Project;
  Stats: TLegacyImportStats;
  tmpDir: UTF8String;
begin
  tmpDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'legacy-info-tmp';
  P := ImportLegacyProject(LegacyDir, tmpDir, Stats);
  try
    WriteLn(RawByteString('legacy title=' + P.Title));
    WriteLn('nodes=', Stats.NodeCount, ' interactive=', Stats.InteractiveCount,
      ' sub=', Stats.SubNodeCount, ' nodeScripts=', Stats.ScriptNodeCount,
      ' tasks=', Stats.TaskCount, ' numbers=', Stats.NumberCount,
      ' resources=', Stats.ResourceCount, ' warnings=', Stats.Warnings.Count);
    FreeLegacyStats(Stats);
  finally
    P.Free;
  end;
end;

begin
  SetMultiByteConversionCodePage(CP_UTF8);
  if ParamCount < 1 then
  begin
    WriteLn('usage: ctxmig <migrate|pack|info|legacy-info> ...');
    Halt(1);
  end;
  try
    if (ParamStr(1) = 'migrate') and (ParamCount >= 3) then
      CmdMigrate(UTF8String(ParamStr(2)), UTF8String(ParamStr(3)))
    else if (ParamStr(1) = 'pack') and (ParamCount >= 3) then
      CmdPack(UTF8String(ParamStr(2)), UTF8String(ParamStr(3)))
    else if (ParamStr(1) = 'info') and (ParamCount >= 2) then
      CmdInfo(UTF8String(ParamStr(2)))
    else if (ParamStr(1) = 'legacy-info') and (ParamCount >= 2) then
      CmdLegacyInfo(UTF8String(ParamStr(2)))
    else
    begin
      WriteLn('usage: ctxmig <migrate|pack|info|legacy-info> ...');
      Halt(2);
    end;
  except
    on E: Exception do
    begin
      WriteLn(StdErr, 'ERROR: ', E.Message);
      Halt(3);
    end;
  end;
end.