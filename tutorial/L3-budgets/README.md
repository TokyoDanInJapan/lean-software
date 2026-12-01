# L3: Budgets: do the parts imply the whole?

A decomposition is a claim: if every part keeps its requirement, the system keeps its own. SysML records the claim with a
`dependency`. This module proves it, and finds that one claim is not true. It walks through `ParcelHub/Budget.lean`.

## Learning objectives

After this module, you can:

- State a decomposition as a theorem.
- Find the missing premise of a decomposition.
- Tell "the parts imply the whole" from "this design meets the limit".

## The claim in SysML

```sysml
// SWR-02 refines the system latency requirement SR-04
dependency swr02FromSr04 from UnlockPathBudget to DoorOpenLatency;
```

SWR-02 gives the firmware 1.5 seconds of the 2 seconds in SR-04. Its text says that the rest is a margin. The dependency has
no meaning that a tool can check.

## The claim in Lean

`Firmware.unlockLatency` is the sum from the SysML model. The recipient also waits for everything that is not firmware:

```lean
structure Locker where
  firmware : Firmware
  hardwareDelay : Duration

def Locker.doorOpenLatency (l : Locker) : Duration :=
  l.firmware.unlockLatency + l.hardwareDelay
```

The first attempt is "if SWR-02, then SR-04". It is false, and Lean accepts the proof that it is false:

```lean
theorem sr04_needs_more_than_swr02 :
    ¬ ∀ l : Locker, SWR_02 l.firmware → l.doorOpenLatency ≤ seconds 2 := by
  intro claim
  let slowLock : Locker := ⟨⟨millis 0, millis 0, millis 0, millis 1500⟩, millis 501⟩
  have : slowLock.doorOpenLatency ≤ seconds 2 := claim slowLock (by decide)
  exact absurd this (by decide)
```

A locker with a hardware delay of 501 ms keeps SWR-02 and misses SR-04. The SysML model has no requirement for the hardware.
The missing premise becomes a requirement with an owner:

```lean
def HWR_01 (l : Locker) : Prop := l.hardwareDelay ≤ millis 500

@[satisfies "SR-04", assumes "SWR-02", assumes "HWR-01"]
theorem sr04_of_budgets (l : Locker) (software : SWR_02 l.firmware) (hardware : HWR_01 l) :
    l.doorOpenLatency ≤ seconds 2 := by
  simp [SWR_02, HWR_01, Locker.doorOpenLatency] at *
  omega
```

The theorem covers every locker that keeps both budgets, including those that nobody has built.

## Two kinds of theorem

| Theorem | Says | Breaks when |
| ------- | ---- | ----------- |
| `sr04_of_budgets` | The decomposition is right | Someone changes a limit |
| `design_swr02` | The design values keep a budget | Someone changes a design value |

`design_swr02` is the claim that SysML calls `satisfy`. `decide` computes it:

```lean
@[satisfies "SWR-02"] theorem design_swr02 : SWR_02 designFirmware := by decide
```

## Worked example

1. In `ParcelHub/Budget.lean`, change the actuation time from `millis 800` to `millis 1900`, as if a cheaper lock had arrived.
   Run `lake build`:

   ```text
   error: ParcelHub/Budget.lean:57:59: Tactic `decide` proved that the proposition
     designFirmware.unlockLatency = millis 1020
   is false
   error: ParcelHub/Budget.lean:58:73: Tactic `decide` proved that the proposition
     SWR_02 designFirmware
   is false
   error: ParcelHub/Budget.lean:74:62: Tactic `decide` proved that the proposition
     SR_04 design
   is false
   ```

   `sr04_of_budgets` still holds. The decomposition is right, and the design is wrong. Undo the change.
2. Change the limit of `HWR_01` to `millis 600`. Which theorem fails now? Undo the change.

## Common mistakes

- A premise that says the conclusion in other words.
- A premise without an owner. Each one becomes a requirement, a test or an accepted risk.
- A budget with no margin. The theorem is true with a margin of zero, and the next change breaks it.

## Exercise

SR-03 allows 60 seconds for a notification, and SWR-04 gives 45 of them to the back end. Complete
[`Exercise.lean`](Exercise.lean) and run `python tools/check.py L3`. The starting file has 5 problems. The solution is in
[`Solution.lean`](Solution.lean).
