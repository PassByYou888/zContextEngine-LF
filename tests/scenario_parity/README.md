# Scenario Parity Regression

`scenario_parity` drives the synthetic combined scenario fixture
`samples/v2/scenario` through the same deterministic policy used by the legacy
Delphi scenario harness: least-clicked choice selection, periodic `NM_score`
number click, and periodic time ticks. It emits one JSON object per step with
scene, choices, tasks, all number modules, and the resource probe.

The fixture exercises Root/Interactive/InteractiveSub/InteractivePopupBack,
Container + Introduce, plan jump, dynamic jump, popup jump, visibility rules,
task timers and task callbacks, include script library calls, dynamic text
paging through a cross-node symbol, and resource stream access.

Build and run:

```powershell
lazbuild tests/scenario_parity/scenario_parity.lpi
tests/scenario_parity/scenario_parity.exe samples/v2/scenario --trace=new.jsonl --steps=2000
python tests/scenario_parity/scenario_compare.py old.jsonl new.jsonl
```

Identical outputs from the legacy Delphi harness and the FPC v2 harness end
with `PARITY_OK all rows and fields identical`.