# L9: Traceability and CI

Theorems are evidence only if somebody can find them. This module links theorems to SysML requirements, compares the links with
the models, and runs everything in CI. It walks through `ParcelHub/Trace.lean` and `TraceReport.lean`.

## Learning objectives

After this module, you can:

- Link a theorem to the requirement that it concludes, and to those that it assumes.
- Read the trace report, and turn its open premises into tests.
- Run the proofs and the report in CI.

## Links

```lean
@[satisfies "SR-04", assumes "SWR-02", assumes "HWR-01"]
theorem sr04_of_budgets (l : Locker) (software : SWR_02 l.firmware) (hardware : HWR_01 l) :
```

`satisfies` and `assumes` are attributes that the tutorial defines in a few dozen lines of Lean. A link is stored with the
theorem, so it moves when the theorem moves.

## The report

```bash
lake env lean TraceReport.lean
```

```text
SN-01   -
...
SR-04   sr04_of_budgets, design_sr04
SR-05   design_sr05, Access.works_offline
...
SWR-02  design_swr02 | premise of sr04_of_budgets
...
HWR-01  PREMISE of sr04_of_budgets
HWR-02  PREMISE of Lifecycle.run_is_safe
...
24 requirements, 15 with a theorem, 4 only assumed: [HWR-01, HWR-02, SWR-06, SWR-11]
```

| Row | Means | Next step |
| --- | ----- | --------- |
| A theorem | Some theorem concludes it | Review the statement |
| `PREMISE of` | A proof needs it, and nothing shows it | Write a test, a measurement or a proof |
| `-` | No theorem | Other evidence, as for the needs |

The report fails if a link names a requirement that no SysML file defines, or if a linked theorem uses `sorry` or an extra
axiom. It cannot know whether the theorem says what the requirement means. A reviewer must.

`design_sr02` and SWR-06 show why both kinds of link matter. The design value of 72 hours meets SR-02 on paper. The proof for
a real clock assumes SWR-06, and the design does not keep it unless the drift is zero.

## Back to SysML

[`LN01_DerivedRequirements.sysml`](../../sysml/LN01_DerivedRequirements.sysml) holds the nine requirements that the proofs asked
for, with a dependency to the requirement that each one supports. The path is a loop:

```text
SysML requirement -> Lean proposition -> proof attempt -> missing premise -> new SysML requirement
```

## CI

The workflow builds every proof, checks the tutorial, prints the report and validates the SysML files. A change to a limit, a
table or a design value fails the build at the theorem that it breaks.

## Where a proof is worth its cost

Prove first what is small, what is critical, and what tests cover badly: decisions about access, state machines, protocols,
budgets. Test the rest. The ParcelHub library is about 1,000 lines of Lean, and covers no user interface, no database and no
network code.

## Worked example

1. Delete the line `@[satisfies "SWR-09"]` in `ParcelHub/Lifecycle.lean`. Run `lake build`, then the report. What changes? Undo the change.
2. Change `"SWR-09"` to `"SWR-99"` in the same line and run the report. Undo the change.

## Exercise

Complete [`Exercise.lean`](Exercise.lean) and run `python tools/check.py L9`. The starting file has 4 problems. The solution is
in [`Solution.lean`](Solution.lean).
