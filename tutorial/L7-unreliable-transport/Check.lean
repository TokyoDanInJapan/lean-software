open ParcelHub.Sync in
section
example : ∃ inputs : List Input, (∀ i ∈ inputs, genuine [.deposited, .collectedByRecipient] i) ∧
    (inputs.countP fun i => match i with | .fromLocker _ .collectedByRecipient => true | _ => false) = 2 := L7.naive_counts_twice
example : ∀ log : List Report, Report.validityOver ∉ log → ∀ inputs : List Input, (∀ i ∈ inputs, genuine log i) →
    L7.Cloud.count (Cloud.initial.receiveAll (inputs ++ resend 0 log)) = log.countP (· = .collectedByRecipient) := L7.count_is_right
#guard L7.Cloud.count ⟨2, [.deposited, .validityOver, .collectedByRecipient]⟩ = 1
end
#assert_proved L7.naive_counts_twice
#assert_proved L7.count_is_right
