program runner_smoke;

{ Headless smoke for the reusable runner session: load v2 project or ctxpkg,
  click choices, exercise number actions, save state and reload it. }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

uses
  SysUtils, Classes,
  Z.ContextRunner.Session;

function FileBytes(const fn: string): Int64;
var
  fs: TFileStream;
begin
  Result := 0;
  if FileExists(fn) then
  begin
    fs := TFileStream.Create(fn, fmOpenRead or fmShareDenyNone);
    try
      Result := fs.Size;
    finally
      fs.Free;
    end;
  end;
end;

var
  path, saveFile, loadFile: string;
  steps, i, fails, choiceCnt, numCnt, taskCnt: Integer;
  session: TContextRunnerSession;
  beforeScene, beforeNum: string;
begin
  if ParamCount < 1 then
  begin
    WriteLn('usage: runner_smoke <v2_project_dir|ctxpkg> [--steps=N] [--save=file] [--load=file]');
    Halt(1);
  end;
  path := ParamStr(1);
  steps := 5;
  saveFile := '';
  loadFile := '';
  for i := 2 to ParamCount do
  begin
    if Copy(ParamStr(i), 1, 8) = '--steps=' then
      steps := StrToIntDef(Copy(ParamStr(i), 9, MaxInt), 5);
    if Copy(ParamStr(i), 1, 7) = '--save=' then
      saveFile := Copy(ParamStr(i), 8, MaxInt);
    if Copy(ParamStr(i), 1, 7) = '--load=' then
      loadFile := Copy(ParamStr(i), 8, MaxInt);
  end;

  fails := 0;
  session := TContextRunnerSession.Create;
  try
    if not session.LoadPath(path) then
    begin
      WriteLn('FAIL load: ', session.LastError);
      Halt(2);
    end;
    WriteLn('loaded: title=', session.Title, ' scripts=', session.HasScripts,
      ' calls=', session.ExecutedCalls);
    WriteLn('sceneLen=', Length(session.SceneText), ' choices=', session.ChoiceCount,
      ' numbers=', session.NumberCount, ' tasks=', session.TaskCount);
    if session.SceneText = '' then
    begin
      Inc(fails);
      WriteLn('FAIL empty scene');
    end;

    for i := 1 to steps do
    begin
      choiceCnt := session.ChoiceCount;
      if choiceCnt = 0 then
      begin
        WriteLn('step ', i, ': no choices');
        Break;
      end;
      WriteLn('step ', i, ': choices=', choiceCnt, ' click=', session.ChoiceText(0),
        ' sceneLen=', Length(session.SceneText));
      if not session.ClickChoice(0) then
      begin
        Inc(fails);
        WriteLn('FAIL click: ', session.LastError);
        Break;
      end;
    end;

    numCnt := session.NumberCount;
    if numCnt > 0 then
    begin
      WriteLn('numbers=', numCnt, ' first=', session.NumberText(0));
      beforeNum := session.NumberText(0);
      if not session.NumberClick(0) then
      begin
        Inc(fails);
        WriteLn('FAIL number click: ', session.LastError);
      end;
    end;
    taskCnt := session.TaskCount;
    if taskCnt > 0 then
      WriteLn('tasks=', taskCnt, ' first=', session.TaskText(0));

    if saveFile <> '' then
    begin
      beforeScene := session.SceneText;
      beforeNum := '';
      if session.NumberCount > 0 then
        beforeNum := session.NumberText(0);
      if not session.SaveState(saveFile) then
      begin
        Inc(fails);
        WriteLn('FAIL save: ', session.LastError);
      end
      else
      begin
        WriteLn('saved: ', saveFile, ' bytes=', IntToStr(FileBytes(saveFile)));
        if not session.LoadState(saveFile) then
        begin
          Inc(fails);
          WriteLn('FAIL loadstate: ', session.LastError);
        end
        else
        begin
          WriteLn('reloaded: sceneSame=', session.SceneText = beforeScene,
            ' choices=', session.ChoiceCount, ' numbers=', session.NumberCount);
          if session.SceneText <> beforeScene then
          begin
            Inc(fails);
            WriteLn('FAIL scene changed after loadstate');
          end;
          if (beforeNum <> '') and (session.NumberCount > 0) and (session.NumberText(0) <> beforeNum) then
          begin
            Inc(fails);
            WriteLn('FAIL number changed after loadstate: ', session.NumberText(0), ' vs ', beforeNum);
          end;
        end;
      end;
    end;

    if loadFile <> '' then
    begin
      if not session.LoadState(loadFile) then
      begin
        Inc(fails);
        WriteLn('FAIL explicit load: ', session.LastError);
      end
      else
        WriteLn('explicit load ok: sceneLen=', Length(session.SceneText), ' choices=', session.ChoiceCount);
    end;

    if session.HasScripts and (session.ExecutedCalls = 0) then
    begin
      Inc(fails);
      WriteLn('FAIL scripts never executed');
    end;
    WriteLn('RESULT: ', BoolToStr(fails = 0, 'PASS', 'FAIL'), ' fails=', fails,
      ' calls=', session.ExecutedCalls);
  finally
    session.Free;
  end;
  if fails <> 0 then
    Halt(3);
end.