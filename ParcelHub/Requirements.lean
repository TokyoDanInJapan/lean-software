import ParcelHub.Units

/-!
# The system requirements as propositions (module L2)

Each definition has the identifier of a requirement in
`sysml/PH02_Requirements.sysml`. The black box has the attributes of
`ParcelHubSystem`. SR-01 and SR-07 are about behaviour, so they are in
`ParcelHub.AccessControl`.
-/

namespace ParcelHub

/-- An availability in ten thousandths, so that 9950 is 99.5 percent. -/
abbrev PerTenThousand := Nat

/-- The black box of the requirements view. -/
structure System where
  codeValidity : Duration
  notificationDelay : Duration
  doorOpenLatency : Duration
  offlineAutonomy : Duration
  /-- The availabilities of the parts that the API needs, in a row. -/
  apiChain : List PerTenThousand

def SR_02 (s : System) : Prop := s.codeValidity ≤ hours 72
def SR_03 (s : System) : Prop := s.notificationDelay ≤ seconds 60
def SR_04 (s : System) : Prop := s.doorOpenLatency ≤ seconds 2
def SR_05 (s : System) : Prop := s.offlineAutonomy ≥ hours 24

/-- The product of the chain is at least 0.995. Both sides are whole numbers. -/
def SR_06 (s : System) : Prop :=
  s.apiChain.foldl (· * ·) 1 * 1000 ≥ 995 * 10000 ^ s.apiChain.length

instance (s : System) : Decidable (SR_02 s) := inferInstanceAs (Decidable (_ ≤ _))
instance (s : System) : Decidable (SR_03 s) := inferInstanceAs (Decidable (_ ≤ _))
instance (s : System) : Decidable (SR_04 s) := inferInstanceAs (Decidable (_ ≤ _))
instance (s : System) : Decidable (SR_05 s) := inferInstanceAs (Decidable (_ ≤ _))
instance (s : System) : Decidable (SR_06 s) := inferInstanceAs (Decidable (_ ≥ _))

end ParcelHub
