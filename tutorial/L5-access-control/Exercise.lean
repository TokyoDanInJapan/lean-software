import ParcelHub

-- Exercise for module L5. Complete the TODOs, and run `python tools/check.py L5`.
--
-- Pickup codes are short, so someone can try them all. After three wrong codes, the locker
-- accepts no code for five minutes.

namespace L5
open ParcelHub ParcelHub.Access

structure Panel where
  failures : Nat
  lockedUntil : Duration
  deriving DecidableEq, Repr

def maxFailures : Nat := 3

-- TODO 1: One try. While the panel is locked, the answer is none and the panel is unchanged.
-- A code that opens a compartment resets the failures. A wrong code adds one failure. The
-- wrong code that reaches `maxFailures` locks the panel until `now + seconds 300`, and the
-- failures start again at 0.
def attempt {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code) :
    Option Nat × Panel := sorry

-- TODO 2: A locked panel opens nothing, whatever the code is.
theorem locked_opens_nothing {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code)
    (locked : now < panel.lockedUntil) : (attempt hash cache panel now code).1 = none := sorry

-- TODO 3: The panel never opens more than `check` would.
theorem attempt_sound {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code) (n : Nat)
    (opened : (attempt hash cache panel now code).1 = some n) : check hash cache now code = some n := sorry

-- TODO 4: The failures never reach the limit between tries.
theorem failures_bounded {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code)
    (h : panel.failures < maxFailures) :
    (attempt hash cache panel now code).2.failures < maxFailures := sorry

end L5
