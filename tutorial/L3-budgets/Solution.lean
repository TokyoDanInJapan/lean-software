import ParcelHub

namespace L3
open ParcelHub

structure NotificationPath where
  lockerReport : Duration
  backend : Duration
  smsProvider : Duration

def NotificationPath.delay (p : NotificationPath) : Duration :=
  p.lockerReport + p.backend + p.smsProvider

def SWR_04 (p : NotificationPath) : Prop := p.backend ≤ seconds 45

theorem swr04_is_not_enough :
    ¬ ∀ p : NotificationPath, SWR_04 p → p.delay ≤ seconds 60 := by
  intro claim
  have := claim ⟨seconds 10, seconds 45, seconds 6⟩ (by simp [SWR_04])
  simp [NotificationPath.delay] at this

def lockerBudget : Duration := seconds 5
def providerBudget : Duration := seconds 10

theorem sr03_of_budgets (p : NotificationPath) (backend : SWR_04 p)
    (locker : p.lockerReport ≤ lockerBudget) (provider : p.smsProvider ≤ providerBudget) :
    p.delay ≤ seconds 60 := by
  simp [SWR_04, NotificationPath.delay, lockerBudget, providerBudget] at *
  omega

end L3
