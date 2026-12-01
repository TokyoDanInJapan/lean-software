open ParcelHub
example : ¬ ∀ p : L3.NotificationPath, p.backend ≤ seconds 45 → p.lockerReport + p.backend + p.smsProvider ≤ seconds 60 := L3.swr04_is_not_enough
#assert_proved L3.swr04_is_not_enough
#assert_proved L3.lockerBudget
#assert_proved L3.providerBudget
example : L3.lockerBudget.ms > 0 ∧ L3.providerBudget.ms > 0 := by decide
example : ∀ p : L3.NotificationPath, p.backend ≤ seconds 45 → p.lockerReport ≤ L3.lockerBudget →
    p.smsProvider ≤ L3.providerBudget → p.lockerReport + p.backend + p.smsProvider ≤ seconds 60 := L3.sr03_of_budgets
#assert_proved L3.sr03_of_budgets
