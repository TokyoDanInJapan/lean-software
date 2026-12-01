
open ParcelHub ParcelHub.Access Chilled in
section
#guard (Monitor.initial.readAll (List.replicate 15 ⟨90⟩)).spoiled = false
#guard (Monitor.initial.readAll (List.replicate 16 ⟨90⟩)).spoiled = true
#guard (Monitor.initial.readAll (List.replicate 15 ⟨90⟩ ++ [⟨50⟩] ++ List.replicate 15 ⟨10⟩)).spoiled = false
#guard checkChilled (id : Nat → Nat) [⟨7, 4, hours 1⟩] (fun _ => false) (seconds 1) 7 = some 4
#guard checkChilled (id : Nat → Nat) [⟨7, 4, hours 1⟩] (· == 4) (seconds 1) 7 = none
example : ∀ (m : Monitor) (ts : List Tenths), m.spoiled = true → (m.readAll ts).spoiled = true := spoiled_is_permanent
example : ∀ before bad after : List Tenths, bad.length = 16 → (∀ t ∈ bad, t.inRange = false) →
    (Monitor.initial.readAll (before ++ bad ++ after)).spoiled = true := outside_too_long_spoils
example : ∀ ts : List Tenths, (Monitor.initial.readAll ts).spoiled = true →
    ∃ before bad after, ts = before ++ bad ++ after ∧ bad.length = 16 ∧ ∀ t ∈ bad, t.inRange = false := no_false_alarm
example {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash) : ∀ (cache : Cache Hash) (spoiled : Nat → Bool) (now : Duration) (code : Code) (n : Nat),
    checkChilled hash cache spoiled now code = some n → spoiled n = false := spoiled_opens_nothing hash
end
#assert_proved Chilled.spoiled_is_permanent
#assert_proved Chilled.outside_too_long_spoils
#assert_proved Chilled.no_false_alarm
#assert_proved Chilled.spoiled_opens_nothing
