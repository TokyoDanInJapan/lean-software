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

-- TODO 1: One reading. The parcel is spoiled after 16 readings outside the range in a row, and
-- it stays spoiled.
def Monitor.read (m : Monitor) (t : Tenths) : Monitor := sorry

def Monitor.readAll (m : Monitor) (ts : List Tenths) : Monitor := ts.foldl Monitor.read m

-- TODO 2: SWR-14. Nothing un-spoils a parcel.
theorem spoiled_is_permanent (m : Monitor) (ts : List Tenths) (h : m.spoiled = true) :
    (m.readAll ts).spoiled = true := sorry

-- TODO 3: SR-09. Sixteen readings outside the range in a row spoil the parcel, whatever came
-- before and after.
theorem outside_too_long_spoils (before bad after : List Tenths) (long : bad.length = 16)
    (outside : ∀ t ∈ bad, t.inRange = false) :
    (Monitor.initial.readAll (before ++ bad ++ after)).spoiled = true := sorry

-- TODO 4: SWR-15. There is no false alarm.
theorem no_false_alarm (ts : List Tenths)
    (alarm : (Monitor.initial.readAll ts).spoiled = true) :
    ∃ before bad after, ts = before ++ bad ++ after ∧ bad.length = 16 ∧
      ∀ t ∈ bad, t.inRange = false := sorry

-- TODO 5: SR-10. A spoiled parcel cannot be collected. `spoiled n` says whether the parcel in
-- compartment `n` is spoiled.
def checkChilled {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash) (cache : Cache Hash)
    (spoiled : Nat → Bool) (now : Duration) (code : Code) : Option Nat := sorry

theorem spoiled_opens_nothing {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (spoiled : Nat → Bool) (now : Duration) (code : Code) (n : Nat)
    (opened : checkChilled hash cache spoiled now code = some n) : spoiled n = false := sorry

end Chilled
