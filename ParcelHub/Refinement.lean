import ParcelHub.AccessControl
import Std.Data.HashMap

/-!
# From a specification to a fast implementation (module L6)

`check` walks through a list. The firmware wants a hash table. `FastCache` is the
implementation, and `represents` says what it means. Each operation is proved to agree.
-/

namespace ParcelHub.Access

variable {Code Hash : Type} [DecidableEq Hash] [Hashable Hash] (hash : Code → Hash)

/-- The implementation. The key is the hash of the code. -/
abbrev FastCache (Hash : Type) [DecidableEq Hash] [Hashable Hash] :=
  Std.HashMap Hash (Nat × Duration)

/-- The table holds exactly the entries of the list. -/
def represents (fast : FastCache Hash) (cache : Cache Hash) : Prop :=
  ∀ h n t, fast[h]? = some (n, t) ↔ (⟨h, n, t⟩ : Entry Hash) ∈ cache

def fastCheck (fast : FastCache Hash) (now : Duration) (code : Code) : Option Nat :=
  match fast[hash code]? with
  | some (n, t) => if now < t then some n else none
  | none => none

def fastInsert (fast : FastCache Hash) (e : Entry Hash) : Option (FastCache Hash) :=
  if e.hash ∈ fast then none else some (fast.insert e.hash (e.compartment, e.expiresAt))

/-- The empty table represents the empty list. -/
theorem represents_empty : represents (∅ : FastCache Hash) [] := by
  intro h n t
  simp

/-- The implementation gives the same answer as the specification. -/
@[satisfies "SR-01", assumes "SWR-05"]
theorem fastCheck_eq (fast : FastCache Hash) (cache : Cache Hash) (now : Duration) (code : Code)
    (meaning : represents fast cache) (unique : Unique cache) :
    fastCheck hash fast now code = check hash cache now code := by
  unfold fastCheck
  cases found : fast[hash code]? with
  | none =>
    cases answer : check hash cache now code with
    | none => rfl
    | some n =>
      obtain ⟨e, inside, matched, _, _⟩ := check_sound hash cache now code n answer
      have : fast[e.hash]? = some (e.compartment, e.expiresAt) := (meaning _ _ _).mpr inside
      simp [matched, found] at this
  | some value =>
    obtain ⟨n, t⟩ := value
    have inside := (meaning _ _ _).mp found
    by_cases fresh : now < t
    · simp only [fresh, ↓reduceIte]
      exact (valid_code_opens_its_compartment hash cache now code _ unique inside rfl fresh).symm
    · simp only [fresh, ↓reduceIte]
      symm
      apply expired_code_opens_nothing
      intro e e_inside matched
      have := unique e e_inside _ inside matched
      subst this
      simp at fresh ⊢
      exact fresh

/-- The table accepts an entry exactly when the list does, and then still represents it. -/
theorem fastInsert_represents (fast : FastCache Hash) (cache : Cache Hash) (e : Entry Hash)
    (meaning : represents fast cache) :
    (fastInsert fast e = none ∧ insert cache e = none) ∨
    ∃ fast' cache', fastInsert fast e = some fast' ∧ insert cache e = some cache' ∧
      represents fast' cache' := by
  have agree : e.hash ∈ fast ↔ ∃ f ∈ cache, f.hash = e.hash := by
    constructor
    · intro inside
      have found := Std.HashMap.getElem?_eq_some_getElem inside
      exact ⟨_, (meaning _ _ _).mp found, rfl⟩
    · rintro ⟨f, inside, same⟩
      have found := (meaning f.hash f.compartment f.expiresAt).mpr inside
      rw [same] at found
      exact Std.HashMap.mem_iff_isSome_getElem?.mpr (by simp [found])
  by_cases inside : e.hash ∈ fast
  · left
    have present := agree.mp inside
    constructor
    · simp [fastInsert, inside]
    · simpa [insert] using present
  · right
    have absent : ¬ ∃ f ∈ cache, f.hash = e.hash := fun h => inside (agree.mpr h)
    refine ⟨fast.insert e.hash (e.compartment, e.expiresAt), e :: cache, ?_, ?_, ?_⟩
    · simp only [fastInsert, inside, ↓reduceIte]
    · simp only [insert, List.any_eq_true, decide_eq_true_eq, absent, ↓reduceIte]
    · intro h n t
      rw [Std.HashMap.getElem?_insert]
      by_cases same : e.hash = h
      · subst same
        have notInside : ∀ n t, (⟨e.hash, n, t⟩ : Entry Hash) ∉ cache :=
          fun n t inCache => absent ⟨_, inCache, rfl⟩
        simp only [beq_self_eq_true, ↓reduceIte, Option.some.injEq, Prod.mk.injEq,
          List.mem_cons, notInside, or_false]
        constructor
        · rintro ⟨rfl, rfl⟩
          rfl
        · intro equal
          rw [← equal]
          exact ⟨rfl, rfl⟩
      · simp only [beq_iff_eq, same, ↓reduceIte, List.mem_cons]
        constructor
        · exact fun found => .inr ((meaning _ _ _).mp found)
        · rintro (equal | inCache)
          · exact absurd (congrArg Entry.hash equal).symm same
          · exact (meaning _ _ _).mpr inCache

end ParcelHub.Access
