import ParcelHub

-- Exercise for module L3. Replace each `sorry`, and run `python tools/check.py L3`.

namespace L3
open ParcelHub

-- SR-03 allows 60 seconds from the closed door to the notification. The path has three parts.
structure NotificationPath where
  lockerReport : Duration
  backend : Duration
  smsProvider : Duration

def NotificationPath.delay (p : NotificationPath) : Duration :=
  p.lockerReport + p.backend + p.smsProvider

-- SWR-04, from the SysML v2 course: the back end gets 45 of the 60 seconds.
def SWR_04 (p : NotificationPath) : Prop := p.backend ≤ seconds 45

-- TODO 1: SR-03 does not follow from SWR-04. Give a path that keeps SWR-04 and misses 60 seconds.
theorem swr04_is_not_enough :
    ¬ ∀ p : NotificationPath, SWR_04 p → p.delay ≤ seconds 60 := sorry

-- TODO 2: Choose a budget for each of the other parts. The two must be more than zero.
def lockerBudget : Duration := sorry
def providerBudget : Duration := sorry

-- TODO 3: Prove that the three budgets give SR-03.
theorem sr03_of_budgets (p : NotificationPath) (backend : SWR_04 p)
    (locker : p.lockerReport ≤ lockerBudget) (provider : p.smsProvider ≤ providerBudget) :
    p.delay ≤ seconds 60 := sorry

end L3
