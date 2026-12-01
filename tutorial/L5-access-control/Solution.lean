import ParcelHub

namespace L5
open ParcelHub ParcelHub.Access

structure Panel where
  failures : Nat
  lockedUntil : Duration
  deriving DecidableEq, Repr

def maxFailures : Nat := 3

def attempt {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code) :
    Option Nat × Panel :=
  if now < panel.lockedUntil then (none, panel)
  else match check hash cache now code with
    | some n => (some n, { panel with failures := 0 })
    | none =>
      if panel.failures + 1 < maxFailures then (none, { panel with failures := panel.failures + 1 })
      else (none, ⟨0, now + seconds 300⟩)

theorem locked_opens_nothing {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code)
    (locked : now < panel.lockedUntil) : (attempt hash cache panel now code).1 = none := by
  simp only [attempt, locked, ↓reduceIte]

theorem attempt_sound {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code) (n : Nat)
    (opened : (attempt hash cache panel now code).1 = some n) : check hash cache now code = some n := by
  unfold attempt at opened
  split at opened
  · simp at opened
  · split at opened
    · rename_i answer
      simpa [answer] using opened
    · split at opened <;> simp at opened

theorem failures_bounded {Code Hash : Type} [DecidableEq Hash] (hash : Code → Hash)
    (cache : Cache Hash) (panel : Panel) (now : Duration) (code : Code)
    (h : panel.failures < maxFailures) :
    (attempt hash cache panel now code).2.failures < maxFailures := by
  unfold attempt
  split
  · exact h
  · split
    · simp [maxFailures]
    · split
      · assumption
      · simp [maxFailures]

end L5
