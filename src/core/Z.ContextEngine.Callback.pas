{ ****************************************************************************** }
{ * Callback context bridge                                                  * }
{ *                                                                            * }
{ * The legacy engine trigger interfaces are plain procedural pointers without * }
{ * a receiver argument (TNodeEvent = procedure; etc.). A script host needs to * }
{ * know which node/task/number-module is currently dispatching a callback in   * }
{ * order to route it to that object's script. Core trigger call sites publish * }
{ * the receiver here for the duration of the call; nested calls save/restore  * }
{ * the previous value.                                                        * }
{ ****************************************************************************** }
unit Z.ContextEngine.Callback;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\Z.Define.inc}

interface

uses SysUtils;

var
  { Receiver of the trigger callback currently being dispatched, or nil.
    Single-threaded assumption: game logic runs on the UI/logic thread. }
  ContextCallbackObject: TObject = nil;

function SaveCallbackContext(AObject: TObject): TObject;
procedure RestoreCallbackContext(AOld: TObject);

implementation

function SaveCallbackContext(AObject: TObject): TObject;
begin
  Result := ContextCallbackObject;
  ContextCallbackObject := AObject;
end;

procedure RestoreCallbackContext(AOld: TObject);
begin
  ContextCallbackObject := AOld;
end;

end.