# L4: Lifecycles and invariants

A state machine is a function from a state and an event to a state. This module writes the compartment lifecycle of ParcelHub
as a Lean function, proves what is good about it, and finds two things that are not. It walks through
`ParcelHub/Lifecycle.lean`.

## Learning objectives

After this module, you can:

- Translate a SysML state machine to a transition function.
- Prove that a state machine has no dead end and can always recover.
- Find the events that a state ignores.
- Add a fact about the world, and prove an invariant over every run.

## The transition function

```lean
def step : State → Event → Option State
  | available, bookingConfirmed => some reserved
  | available, faultDetected => some outOfService
  | reserved, courierAuthenticated => some depositing
  ...
  | _, _ => none
```

Each line is a row of the table in [`PH05_Behaviour.sysml`](../../sysml/PH05_Behaviour.sysml). `none` means that the state
ignores the event.

## What is good

| Theorem | Says |
| ------- | ---- |
| `unlock_is_authorised` | A door opens only for a courier in `reserved` or for a code in `occupied` |
| `no_dead_end` | Every state accepts something |
| `every_state_is_reachable` | No state is left over |
| `always_recoverable` | From every state, some events lead back to `available` |

The state and the event have few values, so `cases s <;> cases e` covers all 63 pairs:

```lean
@[satisfies "SWR-10"]
theorem unlock_is_authorised (s : State) (e : Event) (opened : unlocks s e = true) :
    (s = reserved ∧ e = courierAuthenticated) ∨ (s = occupied ∧ e = codeAccepted) := by
  cases s <;> cases e <;> simp_all [unlocks]
```

## Finding 1: ignored faults

```lean
theorem faults_are_ignored :
    ignoring faultDetected =
      [reserved, depositing, occupied, collecting, awaitingReturn, outOfService] := by decide
```

Only an available compartment reacts to a fault. If a lock fails while a parcel is inside, the model does nothing. In the
corrected table `step'`, every state except `outOfService` goes out of service, and maintenance looks at the sensor.

## Finding 2: the parcel that stays behind

The state machine assumes that people do their part. `World` adds what is really in the compartment, and `Person` says
whether somebody did the job:

```lean
def World.safe (w : World) : Prop := w.state = available → w.parcelInside = false

theorem collecting_can_leave_a_parcel :
    ∃ (w : World) (e : Event) (p : Person) (w' : World), w.safe ∧ w.next e p = some w' ∧ ¬ w'.safe :=
  ⟨⟨collecting, true⟩, doorClosed, .didNothing, ⟨available, true⟩, by decide, by decide, by decide⟩
```

A recipient opens the door, changes their mind and closes it. The compartment is now available with a parcel inside, and the
next courier opens it. SN-04 says that only the intended recipient can open the compartment that holds a parcel.

## The corrected lifecycle

A sensor reports whether a parcel is inside when the door closes. With it, the model has an **invariant**, a fact that every
step keeps:

```lean
def World.invariant (w : World) : Prop :=
  (w.state = available ∨ w.state = reserved ∨ w.state = depositing) → w.parcelInside = false
```

A safety property holds for every run if it holds at the start and every step keeps it. `World.safe` alone is too weak for
this, because a reserved compartment with a parcel inside can become available. The invariant is stronger, and
`next'_keeps_invariant` proves the step. Induction over the run gives the result:

```lean
@[satisfies "SWR-07", assumes "HWR-02"]
theorem run_is_safe (w : World) (run : Run w) : w.safe := by
```

The proof assumes that the sensor tells the truth. That is a requirement for hardware, HWR-02, and a person must test it. The
model also assumes that the contents change only when a door closes or a return is complete.

## Worked example

1. Add a transition `reserved, codeAccepted => some collecting` to `step`, and make `unlocks` true for it. Run `lake build`:

   ```text
   error: ParcelHub/Lifecycle.lean:59:85: unsolved goals
   case reserved.codeAccepted
   ⊢ False
   ```

   The case names the state and the event. Undo the change.
2. Try to prove `next'_keeps_invariant` with `World.safe` in place of `World.invariant`. Which case fails?

## Common mistakes

- An event list that only has the events that the designer expected.
- A state machine without a world. It cannot say anything about parcels.
- An invariant that is true and that no step keeps. Make it stronger.

## Exercise

Write the parcel lifecycle with a cancellation in [`Exercise.lean`](Exercise.lean), and run `python tools/check.py L4`. The
starting file has 5 problems. The solution is in [`Solution.lean`](Solution.lean).
