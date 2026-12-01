open ParcelHub ParcelHub.Access L5 in
section
def L5test.cache : Cache Nat := [⟨7, 4, hours 1⟩]
#guard attempt id L5test.cache ⟨2, seconds 0⟩ (seconds 10) 7 = (some 4, ⟨0, seconds 0⟩)
#guard attempt id L5test.cache ⟨0, seconds 0⟩ (seconds 10) 8 = (none, ⟨1, seconds 0⟩)
#guard attempt id L5test.cache ⟨2, seconds 0⟩ (seconds 10) 8 = (none, ⟨0, seconds 310⟩)
#guard attempt id L5test.cache ⟨1, seconds 20⟩ (seconds 10) 7 = (none, ⟨1, seconds 20⟩)
example {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash) : ∀ (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code),
    now < panel.lockedUntil → (attempt hash cache panel now code).1 = none := locked_opens_nothing hash
example {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash) : ∀ (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code) (n : Nat),
    (attempt hash cache panel now code).1 = some n → check hash cache now code = some n := attempt_sound hash
example {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash) : ∀ (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code),
    panel.failures < 3 → (attempt hash cache panel now code).2.failures < 3 := failures_bounded hash
end
#assert_proved L5.locked_opens_nothing
#assert_proved L5.attempt_sound
#assert_proved L5.failures_bounded
