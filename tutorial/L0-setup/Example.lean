import ParcelHub

/-! A first definition, a first test and a first proof. -/

namespace L0

/-- The compartments of one locker that are free. -/
def free (total booked : Nat) : Nat := total - booked

#guard free 20 5 = 15

theorem free_le_total (total booked : Nat) : free total booked ≤ total := by
  unfold free
  omega

end L0
