open ParcelHub in
example : ∀ (parts : List L2.MiB) (b : L2.MiB), L2.fits parts b ↔ (parts.map (·.amount)).sum ≤ b.amount := by
  intro parts b; first | exact Iff.rfl | simp [L2.fits]
example : L2.fits [⟨120⟩, ⟨32⟩, ⟨16⟩, ⟨24⟩, ⟨8⟩, ⟨40⟩] ⟨256⟩ := L2.firmware_fits
#assert_proved L2.firmware_fits
example : ∀ (p : L2.MiB) (rest : List L2.MiB) (b : L2.MiB), L2.fits (p :: rest) b → L2.fits rest b := L2.fits_without
#assert_proved L2.fits_without
open ParcelHub in
example : ∀ (s : System) (d : Duration), d ≤ s.codeValidity → SR_02 s → SR_02 { s with codeValidity := d } := L2.sr02_shorter
#assert_proved L2.sr02_shorter
