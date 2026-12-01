import ParcelHub

namespace L0

def free (total booked : Nat) : Nat := total - booked

theorem free_zero (total : Nat) : free total 0 = total := rfl

theorem free_succ (total booked : Nat) (room : booked < total) :
    free total (booked + 1) + 1 = free total booked := by
  unfold free
  omega

end L0
