example : ∀ d : L1.Door, L1.push d = .jammed → d = .jammed := L1.push_jammed_only
#assert_proved L1.push_jammed_only
example : ∀ (times : List Nat) (t : Nat), t ∈ times → t ≤ L1.longest times := L1.le_longest
#assert_proved L1.le_longest
example : ¬ ∀ times : List Nat, L1.longest times < times.sum := L1.longest_can_be_the_sum
#assert_proved L1.longest_can_be_the_sum
#guard L1.push .closed = .open ∧ L1.longest [3, 9, 4] = 9
