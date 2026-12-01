import ParcelHub

namespace L2
open ParcelHub

structure MiB where
  amount : Nat
  deriving DecidableEq, Repr

def fits (parts : List MiB) (budget : MiB) : Prop := (parts.map (·.amount)).sum ≤ budget.amount

theorem firmware_fits : fits [⟨120⟩, ⟨32⟩, ⟨16⟩, ⟨24⟩, ⟨8⟩, ⟨40⟩] ⟨256⟩ := by
  unfold fits
  decide

theorem fits_without (part : MiB) (rest : List MiB) (budget : MiB)
    (h : fits (part :: rest) budget) : fits rest budget := by
  simp only [fits, List.map_cons, List.sum_cons] at *
  omega

theorem sr02_shorter (s : System) (d : Duration) (shorter : d ≤ s.codeValidity) (h : SR_02 s) :
    SR_02 { s with codeValidity := d } := by
  simp only [SR_02, Duration.le_def] at *
  omega

end L2
