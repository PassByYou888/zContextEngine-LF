program core_smoke;

{$mode delphi}{$H+}

uses
  SysUtils,
  Z.Core, Z.DFE, Z.ListEngine,
  Z.ContextEngine.GameModule,
  Z.ContextEngine.Node,
  Z.ContextEngine.InteractiveNode,
  Z.ContextEngine.Task,
  Z.ContextEngine.NM_LIB,
  Z.ContextEngine.Interface_LIB;

var
  Root: TContextEngineNodeRoot;
  TaskRoot: TTaskBase;
  NMList: TNumberModuleList;
begin
  Root := TContextEngineNodeRoot.Create(nil);
  TaskRoot := TTaskBase.Create(nil);
  NMList := TNumberModuleList.Create;
  try
    WriteLn('core_smoke ok: nodes=', Root.Count, ' tasks=', TaskRoot.Count, ' nm_inst=', NMList <> nil);
  finally
    NMList.Free;
    TaskRoot.Free;
    Root.Free;
  end;
end.