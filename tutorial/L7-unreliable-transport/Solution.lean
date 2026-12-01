import ParcelHub

namespace L7
open ParcelHub.Sync

def naiveCount (inputs : List Input) : Nat :=
  inputs.countP fun i => match i with
    | .fromLocker _ .collectedByRecipient => true
    | _ => false

theorem naive_counts_twice :
    ∃ inputs : List Input,
      (∀ i ∈ inputs, genuine [.deposited, .collectedByRecipient] i) ∧ naiveCount inputs = 2 :=
  ⟨[.fromLocker 1 .collectedByRecipient, .fromLocker 1 .collectedByRecipient],
    by simp [genuine], by decide⟩

def Cloud.count (c : Cloud) : Nat := c.lockerHistory.countP (· = .collectedByRecipient)

theorem count_is_right (log : List Report) (noTimer : Report.validityOver ∉ log)
    (inputs : List Input) (real : ∀ i ∈ inputs, genuine log i) :
    Cloud.count (Cloud.initial.receiveAll (inputs ++ resend 0 log)) =
      log.countP (· = .collectedByRecipient) := by
  rw [Cloud.count, resend_completes log noTimer inputs real]

end L7
