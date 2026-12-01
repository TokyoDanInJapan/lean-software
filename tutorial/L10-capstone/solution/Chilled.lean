import ParcelHub

namespace Chilled
open ParcelHub ParcelHub.Access

/-- A temperature in tenths of a degree Celsius. -/
structure Tenths where
  value : Int
  deriving DecidableEq, Repr

/-- The range of SR-08, from 2 to 8 degrees. -/
def Tenths.inRange (t : Tenths) : Bool := 20 ≤ t.value && t.value ≤ 80

/-- The monitor takes one reading each minute. -/
structure Monitor where
  minutesOutside : Nat
  spoiled : Bool
  deriving DecidableEq, Repr

def Monitor.initial : Monitor := ⟨0, false⟩

def Monitor.read (m : Monitor) (t : Tenths) : Monitor :=
  let outside := if t.inRange then 0 else m.minutesOutside + 1
  ⟨outside, m.spoiled || decide (16 ≤ outside)⟩

def Monitor.readAll (m : Monitor) (ts : List Tenths) : Monitor := ts.foldl Monitor.read m

theorem readAll_append (m : Monitor) (as bs : List Tenths) :
    m.readAll (as ++ bs) = (m.readAll as).readAll bs := by simp [Monitor.readAll]

theorem spoiled_is_permanent (m : Monitor) (ts : List Tenths) (h : m.spoiled = true) :
    (m.readAll ts).spoiled = true := by
  induction ts generalizing m with
  | nil => exact h
  | cons t rest ih => exact ih (m.read t) (by simp [Monitor.read, h])

/-- While every reading is outside, the counter grows, and 16 of them spoil the parcel. -/
theorem counting (m : Monitor) (bad : List Tenths) (outside : ∀ t ∈ bad, t.inRange = false)
    (some_ : bad ≠ []) (long : 16 ≤ m.minutesOutside + bad.length) :
    (m.readAll bad).spoiled = true := by
  induction bad generalizing m with
  | nil => contradiction
  | cons t rest ih =>
    have out : t.inRange = false := outside t (by simp)
    by_cases last : rest = []
    · subst last
      simp only [List.length_cons, List.length_nil] at long
      simp [Monitor.readAll, Monitor.read, out]
      omega
    · apply ih (m.read t) (fun u hu => outside u (by simp [hu])) last
      simp only [Monitor.read, out, List.length_cons] at *
      simp
      omega

theorem outside_too_long_spoils (before bad after : List Tenths) (long : bad.length = 16)
    (outside : ∀ t ∈ bad, t.inRange = false) :
    (Monitor.initial.readAll (before ++ bad ++ after)).spoiled = true := by
  rw [readAll_append, readAll_append]
  apply spoiled_is_permanent
  apply counting _ bad outside
  · intro empty
    simp [empty] at long
  · omega

/-- Induction that adds the last reading, as time does. -/
theorem snoc_induction {P : List Tenths → Prop} (empty : P [])
    (snoc : ∀ ts t, P ts → P (ts ++ [t])) (ts : List Tenths) : P ts := by
  have : ∀ rs : List Tenths, P rs.reverse := by
    intro rs
    induction rs with
    | nil => exact empty
    | cons r rest ih =>
      rw [List.reverse_cons]
      exact snoc _ _ ih
  simpa using this ts.reverse

/-- What the counter means: that many readings at the end were outside. -/
theorem counter_means (ts : List Tenths) :
    ∃ before bad, ts = before ++ bad ∧ bad.length = (Monitor.initial.readAll ts).minutesOutside ∧
      ∀ t ∈ bad, t.inRange = false := by
  induction ts using snoc_induction with
  | empty => exact ⟨[], [], rfl, rfl, by simp⟩
  | snoc ts t ih =>
    obtain ⟨before, bad, split, count, outside⟩ := ih
    rw [readAll_append]
    by_cases out : t.inRange = true
    · exact ⟨ts ++ [t], [], by simp, by simp [Monitor.readAll, Monitor.read, out], by simp⟩
    · refine ⟨before, bad ++ [t], by simp [split], ?_, ?_⟩
      · simp [Monitor.readAll, Monitor.read, out] at count ⊢
        exact count
      · intro u hu
        rcases List.mem_append.mp hu with h | h
        · exact outside u h
        · simp only [List.mem_singleton] at h
          subst h
          simpa using out

theorem no_false_alarm (ts : List Tenths)
    (alarm : (Monitor.initial.readAll ts).spoiled = true) :
    ∃ before bad after, ts = before ++ bad ++ after ∧ bad.length = 16 ∧
      ∀ t ∈ bad, t.inRange = false := by
  induction ts using snoc_induction with
  | empty => simp [Monitor.readAll, Monitor.initial] at alarm
  | snoc ts t ih =>
    by_cases earlier : (Monitor.initial.readAll ts).spoiled = true
    · obtain ⟨before, bad, after, split, long, outside⟩ := ih earlier
      exact ⟨before, bad, after ++ [t], by simp [split], long, outside⟩
    · obtain ⟨before, bad, split, count, outside⟩ := counter_means (ts ++ [t])
      have enough : 16 ≤ bad.length := by
        rw [count]
        rw [readAll_append] at alarm ⊢
        simp only [Monitor.readAll, List.foldl_cons, List.foldl_nil, Monitor.read] at *
        simp_all
      refine ⟨before ++ bad.take (bad.length - 16), bad.drop (bad.length - 16), [], ?_, ?_, ?_⟩
      · simp [split, List.append_assoc]
      · simp only [List.length_drop]
        omega
      · exact fun u hu => outside u (List.mem_of_mem_drop hu)

def checkChilled {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash) (cache : Cache Hash)
    (spoiled : Nat → Bool) (now : Duration) (code : Code) : Option Nat :=
  (check hash cache now code).filter fun n => !spoiled n

theorem spoiled_opens_nothing {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (spoiled : Nat → Bool) (now : Duration) (code : Code) (n : Nat)
    (opened : checkChilled hash cache spoiled now code = some n) : spoiled n = false := by
  simp only [checkChilled, Option.filter_eq_some_iff] at opened
  simpa using opened.2

/-- A parcel that is not spoiled can still be collected. -/
theorem good_parcel_opens {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (spoiled : Nat → Bool) (now : Duration) (code : Code) (n : Nat)
    (answer : check hash cache now code = some n) (good : spoiled n = false) :
    checkChilled hash cache spoiled now code = some n := by
  simp [checkChilled, answer, good, Option.filter]

end Chilled
