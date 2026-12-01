import ParcelHub.Units
import ParcelHub.Trace

/-!
# Access control and the code cache (module L5)

The locker keeps the hash of each code, the compartment and the time of expiry. `check`
is the pure core of `ValidateCode` in `sysml/PH05_Behaviour.sysml`. The hash function is
a parameter, because no theorem here depends on which one it is.
-/

namespace ParcelHub.Access

structure Entry (Hash : Type) where
  hash : Hash
  compartment : Nat
  expiresAt : Duration
  deriving DecidableEq, Repr

/-- The cache of one locker. -/
abbrev Cache (Hash : Type) := List (Entry Hash)

variable {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)

/-- The compartment to open, if the code is in the cache and has not expired. -/
def check (cache : Cache Hash) (now : Duration) (code : Code) : Option Nat :=
  (cache.find? fun e => e.hash = hash code && decide (now < e.expiresAt)).map (·.compartment)

/-- Every answer comes from an entry that matches and has not expired. -/
theorem check_sound (cache : Cache Hash) (now : Duration) (code : Code) (n : Nat)
    (answer : check hash cache now code = some n) :
    ∃ e ∈ cache, e.hash = hash code ∧ now < e.expiresAt ∧ e.compartment = n := by
  simp only [check, Option.map_eq_some_iff] at answer
  obtain ⟨e, found, same⟩ := answer
  have matched := List.find?_some found
  simp only [Bool.and_eq_true, decide_eq_true_eq] at matched
  exact ⟨e, List.mem_of_find?_eq_some found, matched.1, matched.2, same⟩

/-- A code whose entries have all expired opens nothing. -/
@[satisfies "SR-02"]
theorem expired_code_opens_nothing (cache : Cache Hash) (now : Duration) (code : Code)
    (expired : ∀ e ∈ cache, e.hash = hash code → e.expiresAt ≤ now) :
    check hash cache now code = none := by
  cases answer : check hash cache now code with
  | none => rfl
  | some n =>
    obtain ⟨e, inside, same, fresh, _⟩ := check_sound hash cache now code n answer
    have := expired e inside same
    simp at this fresh
    omega

/-! ## SR-01: the correct compartment -/

/-- Finding: two parcels with the same hash. A code opens the first compartment, whoever
enters it. -/
theorem same_hash_opens_the_wrong_compartment (a b : Code) (same : hash a = hash b) :
    check hash [⟨hash a, 1, hours 72⟩, ⟨hash b, 2, hours 72⟩] (hours 1) b = some 1 := by
  simp [check, same]

/-- No two entries have the same hash. SWR-05, which the SysML model does not have. -/
def Unique (cache : Cache Hash) : Prop :=
  ∀ a ∈ cache, ∀ b ∈ cache, a.hash = b.hash → a = b

/-- SR-01: a valid code opens the compartment that holds the parcel for that code, and no
other, if the hashes are unique. -/
@[satisfies "SR-01", assumes "SWR-05"]
theorem valid_code_opens_its_compartment (cache : Cache Hash) (now : Duration) (code : Code)
    (e : Entry Hash) (unique : Unique cache) (inside : e ∈ cache)
    (matched : e.hash = hash code) (fresh : now < e.expiresAt) :
    check hash cache now code = some e.compartment := by
  cases answer : check hash cache now code with
  | none =>
    simp only [check, Option.map_eq_none_iff, List.find?_eq_none] at answer
    have := answer e inside
    simp_all
  | some n =>
    obtain ⟨f, f_inside, f_matched, _, same⟩ := check_sound hash cache now code n answer
    have : f = e := unique f f_inside e inside (f_matched.trans matched.symm)
    simp [← same, this]

/-- Adds an entry, and refuses a hash that is already there. The cloud must then issue
another code. -/
def insert (cache : Cache Hash) (e : Entry Hash) : Option (Cache Hash) :=
  if cache.any (fun f => f.hash = e.hash) then none else some (e :: cache)

@[satisfies "SWR-05"]
theorem insert_keeps_unique (cache cache' : Cache Hash) (e : Entry Hash)
    (unique : Unique cache) (inserted : insert cache e = some cache') : Unique cache' := by
  unfold insert at inserted
  split at inserted
  · contradiction
  · rename_i absent
    cases inserted
    simp only [List.any_eq_true, decide_eq_true_eq, not_exists, not_and] at absent
    intro a ha b hb same
    simp only [List.mem_cons] at ha hb
    rcases ha with rfl | ha <;> rcases hb with rfl | hb
    · rfl
    · exact absurd same.symm (absent b hb)
    · exact absurd same (absent a ha)
    · exact unique a ha b hb same

/-! ## SR-05: 24 hours without the cloud

SWR-01 says that the cache keeps each entry for at least 24 hours after its last sync. -/

/-- What the cache still holds at a time. The sync at `lastSync` delivered `synced`. -/
def heldAt (synced : Cache Hash) (lastSync retention now : Duration) : Cache Hash :=
  if now ≤ lastSync + retention then synced else []

/-- SWR-01 for one design value. -/
def SWR_01 (retention : Duration) : Prop := hours 24 ≤ retention

/-- The design value of `CodeCache::retention`. -/
@[satisfies "SWR-01"] theorem design_swr01 : SWR_01 (hours 72) := by simp [SWR_01]

/-- SR-05, from SWR-01. The theorem has a premise that SR-05 does not state: the sync before
the link went down delivered the entry. -/
@[satisfies "SR-05", assumes "SWR-01", assumes "SWR-05", assumes "SWR-11"]
theorem works_offline (synced : Cache Hash) (lastSync retention now : Duration) (code : Code)
    (e : Entry Hash) (kept : SWR_01 retention) (unique : Unique synced)
    (delivered : e ∈ synced) (matched : e.hash = hash code) (fresh : now < e.expiresAt)
    (soon : now ≤ lastSync + hours 24) :
    check hash (heldAt synced lastSync retention now) now code = some e.compartment := by
  have held : now ≤ lastSync + retention := by
    simp [SWR_01] at *
    omega
  simp only [heldAt, held, ↓reduceIte]
  exact valid_code_opens_its_compartment hash synced now code e unique delivered matched fresh

/-! ## SR-02 and the clock of the locker -/

/-- A locker whose clock is slow by `drift` shows an earlier time. -/
def lockerClock (trueTime drift : Duration) : Duration := ⟨trueTime.ms - drift.ms⟩

/-- Finding: with a validity of exactly 72 hours, a slow clock accepts a code too late. -/
theorem slow_clock_breaks_sr02 (code : Code) :
    check hash [⟨hash code, 1, hours 72⟩] (lockerClock (hours 72) (seconds 30)) code = some 1 := by
  simp [check, lockerClock]

/-- A validity that leaves room for the drift keeps SR-02 at every true time. -/
@[satisfies "SR-02", assumes "SWR-06"]
theorem margin_keeps_sr02 (cache : Cache Hash) (deposited validity maxDrift drift now : Duration)
    (code : Code) (bounded : drift ≤ maxDrift) (margin : validity + maxDrift ≤ hours 72)
    (issued : ∀ e ∈ cache, e.hash = hash code → e.expiresAt = deposited + validity)
    (late : deposited + hours 72 ≤ now) :
    check hash cache (lockerClock now drift) code = none := by
  apply expired_code_opens_nothing
  intro e inside same
  rw [issued e inside same]
  simp [lockerClock] at *
  omega

/-! ## SR-07: no code in clear text -/

/-- What the locker stores for a list of issued codes. -/
def store (issued : List (Code × Nat × Duration)) : Cache Hash :=
  issued.map fun (code, compartment, expiresAt) => ⟨hash code, compartment, expiresAt⟩

omit [DecidableEq Hash] in
/-- The store depends on a code only through its hash: two codes with the same hash give the
same store. Whether the hash hides the code is a question of cryptography. -/
@[satisfies "SR-07", satisfies "SWR-03"]
theorem store_depends_on_hash_only (a b : Code) (compartment : Nat) (expiresAt : Duration)
    (rest : List (Code × Nat × Duration)) (same : hash a = hash b) :
    store hash ((a, compartment, expiresAt) :: rest) = store hash ((b, compartment, expiresAt) :: rest) := by
  simp [store, same]

end ParcelHub.Access
