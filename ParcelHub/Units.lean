/-!
# Durations (module L2)

SysML v2 has quantities with units. Lean has types. A duration is a type of its
own, so nobody can add a duration to a count or compare seconds with hours.
Milliseconds and natural numbers are exact, so no proof depends on rounding.
-/

namespace ParcelHub

/-- A length of time, or a moment counted from some fixed start. -/
structure Duration where
  ms : Nat
  deriving DecidableEq, Repr, Inhabited, Ord

namespace Duration

instance : Add Duration := ⟨fun a b => ⟨a.ms + b.ms⟩⟩
instance : LE Duration := ⟨fun a b => a.ms ≤ b.ms⟩
instance : LT Duration := ⟨fun a b => a.ms < b.ms⟩

instance (a b : Duration) : Decidable (a ≤ b) := inferInstanceAs (Decidable (a.ms ≤ b.ms))
instance (a b : Duration) : Decidable (a < b) := inferInstanceAs (Decidable (a.ms < b.ms))

@[simp] theorem add_ms (a b : Duration) : (a + b).ms = a.ms + b.ms := rfl
@[simp] theorem le_def (a b : Duration) : a ≤ b ↔ a.ms ≤ b.ms := Iff.rfl
@[simp] theorem lt_def (a b : Duration) : a < b ↔ a.ms < b.ms := Iff.rfl

end Duration

@[simp] def millis (n : Nat) : Duration := ⟨n⟩
@[simp] def seconds (n : Nat) : Duration := ⟨n * 1000⟩
@[simp] def hours (n : Nat) : Duration := ⟨n * 3600000⟩

end ParcelHub
