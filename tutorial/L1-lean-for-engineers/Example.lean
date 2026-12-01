import ParcelHub

/-! Types, functions, propositions and the tactics that the tutorial uses. -/

namespace L1

/-- A closed list of values, like an enumeration. -/
inductive Lamp where
  | off | on | broken
  deriving DecidableEq, Repr

open Lamp

/-- A function must answer for every value. Delete a line, and Lean names the missing case. -/
def press : Lamp → Lamp
  | off => on
  | on => off
  | broken => broken

-- A test runs when the file is checked.
#guard press off = on

-- A theorem covers every value. `cases` makes one goal for each, and `rfl` computes.
theorem press_twice (l : Lamp) : press (press l) = l := by
  cases l <;> rfl

/-- A function on lists, by recursion. -/
def total : List Nat → Nat
  | [] => 0
  | n :: rest => n + total rest

-- `induction` proves it for lists of every length.
theorem total_append (a b : List Nat) : total (a ++ b) = total a + total b := by
  induction a with
  | nil => simp [total]
  | cons n rest ih =>
    simp only [List.cons_append, total, ih]
    omega

-- A false claim has no proof. A counterexample proves that it is false.
theorem not_every_lamp_works : ¬ ∀ l : Lamp, l ≠ broken := by
  intro claim
  exact claim broken rfl

end L1
