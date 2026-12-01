import ParcelHub

-- Exercise for module L0. Replace each `sorry`, and run `python tools/check.py L0`.

namespace L0

def free (total booked : Nat) : Nat := total - booked

-- TODO 1: Nothing is booked, so everything is free. Try `rfl` or `by simp [free]`.
theorem free_zero (total : Nat) : free total 0 = total := sorry

-- TODO 2: One more booking, when a compartment is free, takes one away. Try
-- `unfold free` and then `omega`.
theorem free_succ (total booked : Nat) (room : booked < total) :
    free total (booked + 1) + 1 = free total booked := sorry

end L0
