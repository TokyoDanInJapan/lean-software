import ParcelHub

-- Exercise for module L2. Replace each `sorry`, and run `python tools/check.py L2`.

namespace L2
open ParcelHub

-- The deployment view limits the memory of the firmware. A size is a type of its own, like
-- `Duration`.
structure MiB where
  amount : Nat
  deriving DecidableEq, Repr

-- TODO 1: The proposition "the sum of the parts is at most the budget".
def fits (parts : List MiB) (budget : MiB) : Prop := sorry

-- TODO 2: The parts of the ParcelHub firmware fit on the standard board, which has 256 MiB.
theorem firmware_fits : fits [⟨120⟩, ⟨32⟩, ⟨16⟩, ⟨24⟩, ⟨8⟩, ⟨40⟩] ⟨256⟩ := sorry

-- TODO 3: A part that leaves keeps the rest within the budget.
theorem fits_without (part : MiB) (rest : List MiB) (budget : MiB)
    (h : fits (part :: rest) budget) : fits rest budget := sorry

-- TODO 4: SR-02 is a limit, so a shorter validity also keeps it.
theorem sr02_shorter (s : System) (d : Duration) (shorter : d ≤ s.codeValidity) (h : SR_02 s) :
    SR_02 { s with codeValidity := d } := sorry

end L2
