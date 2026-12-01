example : ∀ total : Nat, total - 0 = total := L0.free_zero
#assert_proved L0.free_zero
example : ∀ total booked : Nat, booked < total → total - (booked + 1) + 1 = total - booked := L0.free_succ
#assert_proved L0.free_succ
