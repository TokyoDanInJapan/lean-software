open ParcelHub ParcelHub.Access L6 in
section
#guard purge [(⟨1, 1, hours 1⟩ : Entry Nat), ⟨2, 2, hours 3⟩] (hours 2) = [⟨2, 2, hours 3⟩]
#guard purge [(⟨1, 1, hours 2⟩ : Entry Nat)] (hours 2) = []
example {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash) : ∀ (cache : Cache Hash) (purgedAt now : Duration) (code : Code),
    purgedAt ≤ now → check hash (purge cache purgedAt) now code = check hash cache now code := purge_invisible hash
example {Hash : Type} : ∀ (cache : Cache Hash) (now : Duration), Unique cache → Unique (purge cache now) := purge_unique
end
#assert_proved L6.purge_invisible
#assert_proved L6.purge_unique
