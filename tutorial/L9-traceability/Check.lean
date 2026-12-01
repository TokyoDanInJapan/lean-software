example : ∀ total booked : Nat, L9.freeCount total booked ≤ total := L9.free_never_exceeds_total
#assert_proved L9.free_never_exceeds_total
#trace_report "sysml/PH02_Requirements.sysml" "sysml/PH07_Verification.sysml" "sysml/LN01_DerivedRequirements.sysml" "tutorial/L9-traceability/L9_Requirements.sysml"
open ParcelHub Lean Elab Command in
run_cmd do
  let links := linkExtension.getState (← getEnv)
  for (id, name) in [("SWR-12", `L9.free_never_exceeds_total), ("SWR-13", `L9.full_locker_has_none)] do
    unless links.any fun l => l.requirement == id && l.theoremName == name do
      throwError "{name} is not linked to {id}"
