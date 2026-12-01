import ParcelHub

-- Exercise for module L7. Complete the TODOs, and run `python tools/check.py L7`.
--
-- The operator asks for a counter: how many parcels were collected at this locker?

namespace L7
open ParcelHub.Sync

-- The first version counts every collection report that arrives.
def naiveCount (inputs : List Input) : Nat :=
  inputs.countP fun i => match i with
    | .fromLocker _ .collectedByRecipient => true
    | _ => false

-- TODO 1: The log holds one collection. Give inputs, all of them genuine, for which the naive
-- counter says 2.
theorem naive_counts_twice :
    ∃ inputs : List Input,
      (∀ i ∈ inputs, genuine [.deposited, .collectedByRecipient] i) ∧ naiveCount inputs = 2 := sorry

-- TODO 2: Count in the history of the cloud instead.
def Cloud.count (c : Cloud) : Nat := sorry

-- TODO 3: After one complete resend, the count is the count of the log. `resend_completes` gives
-- the history of the locker's reports.
theorem count_is_right (log : List Report) (noTimer : Report.validityOver ∉ log)
    (inputs : List Input) (real : ∀ i ∈ inputs, genuine log i) :
    Cloud.count (Cloud.initial.receiveAll (inputs ++ resend 0 log)) =
      log.countP (· = .collectedByRecipient) := sorry

end L7
