import ParcelHub

-- Exercise for module L1. Replace each `sorry`, and run `python tools/check.py L1`.

namespace L1

inductive Door where
  | closed | open | jammed
  deriving DecidableEq, Repr

def push : Door → Door
  | .closed => .open
  | .open => .closed
  | .jammed => .jammed

-- TODO 1: Use `cases`.
theorem push_jammed_only (d : Door) (stuck : push d = .jammed) : d = .jammed := sorry

def longest : List Nat → Nat
  | [] => 0
  | n :: rest => max n (longest rest)

-- TODO 2: Use `induction` on `times`. `List.mem_cons` says what it means to be in `n :: rest`.
theorem le_longest (times : List Nat) (t : Nat) (inside : t ∈ times) : t ≤ longest times := sorry

-- TODO 3: Is the sum of the times always more than the longest? Give a counterexample.
theorem longest_can_be_the_sum : ¬ ∀ times : List Nat, longest times < times.sum := sorry

end L1
