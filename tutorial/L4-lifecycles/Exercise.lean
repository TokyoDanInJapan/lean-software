import ParcelHub

-- Exercise for module L4. Complete the TODOs, and run `python tools/check.py L4`.
--
-- The lifecycle of a parcel, as in `ParcelLifecycle`. A courier company can also cancel a
-- booking while the parcel is announced.

namespace L4

inductive State where
  | announced | inLocker | expired | collected | returned | cancelled
  deriving DecidableEq, Repr

inductive Event where
  | deposited | collectedByRecipient | validityOver | returnedToCarrier | bookingCancelled
  deriving DecidableEq, Repr

open State Event

-- TODO 1: Complete the table of the SysML model, and add the cancellation.
def step : State → Event → Option State
  | announced, deposited => some inLocker
  | _, _ => none

-- The final states of the lifecycle.
def final (s : State) : Bool := s = collected || s = returned || s = cancelled

-- TODO 2: A final state accepts nothing.
theorem final_accepts_nothing (s : State) (e : Event) (h : final s = true) : step s e = none := sorry

-- TODO 3: Every other state accepts something.
theorem no_dead_end (s : State) (h : final s = false) : ∃ e t, step s e = some t := sorry

-- TODO 4: A cancellation is accepted only before the parcel is in the locker.
theorem cancel_only_announced (s t : State) (h : step s bookingCancelled = some t) :
    s = announced ∧ t = cancelled := sorry

end L4
