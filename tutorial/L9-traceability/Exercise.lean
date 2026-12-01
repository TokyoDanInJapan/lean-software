import ParcelHub

-- Exercise for module L9. Complete the TODOs, and run `python tools/check.py L9`.
--
-- `L9_Requirements.sysml` in this folder has a new requirement, SWR-12: the operator's free
-- count never exceeds the number of compartments.

namespace L9
open ParcelHub

def freeCount (total booked : Nat) : Nat := total - booked

-- TODO 1: State and prove SWR-12 for `freeCount`. Name the theorem `free_never_exceeds_total`,
-- and link it to SWR-12.

-- TODO 2: The theorem below is linked to a requirement that does not exist. Link it to SWR-13.
@[satisfies "SWR-31"]
theorem full_locker_has_none (total : Nat) : freeCount total total = 0 := by simp [freeCount]

end L9
