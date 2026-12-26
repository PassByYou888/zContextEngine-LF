{ ****************************************************************************** }
{ * Interactive System                                                         * }
{ ****************************************************************************** }
unit Z.ContextEngine.GameModule;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\Z.Define.inc}

interface

uses Z.Core, Z.ContextEngine.Interface_LIB, Z.MemoryStream, Z.PascalStrings, Z.UPascalStrings;

type
  TGameModuleProc = procedure(InterfaceEngine: TContextInterfaceDataEngine);
  TGameModuleGetStream = procedure(output: TCore_Stream);

  TGameModuleStruct = record
    GameTitle: SystemString;
    OnModuleGetStream: TGameModuleGetStream;
    OnInitGameDefine: TGameModuleProc;
    OnInitGameNode: TGameModuleProc;
    OnInitGameTask: TGameModuleProc;
    OnInitGameNumber: TGameModuleProc;

    ActivtedLicense: Boolean;
    LicenseTitle: SystemString;
    LicenseText: TCore_Strings;

    ActivtedLogo: Boolean;
    LogoSource: TMS64;
  end;

  PGameModuleStruct = ^TGameModuleStruct;

var
  GameModuleList: TCore_List;

function RegisterModule(GameTitle: SystemString;
  OnModuleGetStream: TGameModuleGetStream; OnInitGameDefine, OnInitGameNode, OnInitGameTask, OnInitGameNumber: TGameModuleProc): PGameModuleStruct;

implementation

function RegisterModule(GameTitle: SystemString;
  OnModuleGetStream: TGameModuleGetStream; OnInitGameDefine, OnInitGameNode, OnInitGameTask, OnInitGameNumber: TGameModuleProc): PGameModuleStruct;
var
  p: PGameModuleStruct;
begin
  new(p);
  p^.GameTitle := GameTitle;
  p^.OnModuleGetStream := OnModuleGetStream;
  p^.OnInitGameDefine := OnInitGameDefine;
  p^.OnInitGameNode := OnInitGameNode;
  p^.OnInitGameTask := OnInitGameTask;
  p^.OnInitGameNumber := OnInitGameNumber;
  p^.ActivtedLicense := False;
  p^.LicenseTitle := '';
  p^.LicenseText := TCore_StringList.Create;
  p^.ActivtedLogo := False;
  p^.LogoSource := TMS64.Create;

  GameModuleList.Add(p);

  Result := p;
end;

initialization

GameModuleList := TCore_List.Create;

finalization

while GameModuleList.Count > 0 do
  begin
    DisposeObject(PGameModuleStruct(GameModuleList[0])^.LicenseText);
    Dispose(PGameModuleStruct(GameModuleList[0]));
    GameModuleList.Delete(0);
  end;
DisposeObject(GameModuleList);
GameModuleList := nil;

end.
