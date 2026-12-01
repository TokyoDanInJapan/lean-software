import ParcelHub

namespace L4

inductive State where
  | announced | inLocker | expired | collected | returned | cancelled
  deriving DecidableEq, Repr

inductive Event where
  | deposited | collectedByRecipient | validityOver | returnedToCarrier | bookingCancelled
  deriving DecidableEq, Repr

open State Event

def step : State → Event → Option State
  | announced, deposited => some inLocker
  | announced, bookingCancelled => some cancelled
  | inLocker, collectedByRecipient => some collected
  | inLocker, validityOver => some expired
  | expired, returnedToCarrier => some returned
  | expired, collectedByRecipient => some collected
  | _, _ => none

def final (s : State) : Bool := s = collected || s = returned || s = cancelled

theorem final_accepts_nothing (s : State) (e : Event) (h : final s = true) : step s e = none := by
  cases s <;> cases e <;> simp_all [final, step]

theorem no_dead_end (s : State) (h : final s = false) : ∃ e t, step s e = some t := by
  cases s
  · exact ⟨deposited, inLocker, rfl⟩
  · exact ⟨validityOver, expired, rfl⟩
  · exact ⟨returnedToCarrier, returned, rfl⟩
  all_goals simp [final] at h

theorem cancel_only_announced (s t : State) (h : step s bookingCancelled = some t) :
    s = announced ∧ t = cancelled := by
  cases s <;> simp_all [step]

end L4
