open L4 L4.State L4.Event in
example : [step announced deposited, step announced bookingCancelled, step inLocker collectedByRecipient,
    step inLocker validityOver, step expired returnedToCarrier, step expired collectedByRecipient] =
    [some inLocker, some cancelled, some collected, some expired, some returned, some collected] := by decide
open L4 L4.State L4.Event in
example : ([announced, inLocker, expired, collected, returned, cancelled].flatMap fun s =>
    [deposited, collectedByRecipient, validityOver, returnedToCarrier, bookingCancelled].filterMap fun e => step s e).length = 6 := by decide
example : ∀ (s : L4.State) (e : L4.Event), (s = .collected || s = .returned || s = .cancelled) = true → L4.step s e = none := L4.final_accepts_nothing
#assert_proved L4.final_accepts_nothing
example : ∀ s : L4.State, (s = .collected || s = .returned || s = .cancelled) = false → ∃ e t, L4.step s e = some t := L4.no_dead_end
#assert_proved L4.no_dead_end
example : ∀ s t : L4.State, L4.step s .bookingCancelled = some t → s = .announced ∧ t = .cancelled := L4.cancel_only_announced
#assert_proved L4.cancel_only_announced
