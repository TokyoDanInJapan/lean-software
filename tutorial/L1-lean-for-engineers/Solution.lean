import ParcelHub

namespace L1

inductive Door where
  | closed | open | jammed
  deriving DecidableEq, Repr

def push : Door → Door
  | .closed => .open
  | .open => .closed
  | .jammed => .jammed

theorem push_jammed_only (d : Door) (stuck : push d = .jammed) : d = .jammed := by
  cases d <;> simp_all [push]

def longest : List Nat → Nat
  | [] => 0
  | n :: rest => max n (longest rest)

theorem le_longest (times : List Nat) (t : Nat) (inside : t ∈ times) : t ≤ longest times := by
  induction times with
  | nil => simp at inside
  | cons n rest ih =>
    simp only [List.mem_cons] at inside
    simp only [longest]
    rcases inside with rfl | inside
    · omega
    · have := ih inside
      omega

theorem longest_can_be_the_sum : ¬ ∀ times : List Nat, longest times < times.sum := by
  intro claim
  exact absurd (claim [5]) (by decide)

end L1
