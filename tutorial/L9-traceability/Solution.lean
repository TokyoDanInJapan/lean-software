import ParcelHub

namespace L9
open ParcelHub

def freeCount (total booked : Nat) : Nat := total - booked

@[satisfies "SWR-12"]
theorem free_never_exceeds_total (total booked : Nat) : freeCount total booked ≤ total := by
  simp [freeCount]

@[satisfies "SWR-13"]
theorem full_locker_has_none (total : Nat) : freeCount total total = 0 := by simp [freeCount]

end L9
