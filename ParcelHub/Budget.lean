import ParcelHub.Requirements
import ParcelHub.Trace

/-!
# Budgets: do the software requirements imply the system requirements? (module L3)

The values are those of `PH03_LogicalArchitecture.sysml` in the SysML v2 course.
-/

namespace ParcelHub

/-- The components on the unlock path, as in `LockerFirmware`. -/
structure Firmware where
  uiTime : Duration
  accessControlTime : Duration
  compartmentManagerTime : Duration
  actuationTime : Duration

def Firmware.unlockLatency (f : Firmware) : Duration :=
  f.uiTime + f.accessControlTime + f.compartmentManagerTime + f.actuationTime

/-- SWR-02: the locker firmware shall unlock a door within 1.5 seconds. -/
def SWR_02 (f : Firmware) : Prop := f.unlockLatency ≤ millis 1500

instance (f : Firmware) : Decidable (SWR_02 f) := inferInstanceAs (Decidable (_ ≤ _))

/-- What the recipient waits for: the firmware, and everything that is not firmware. -/
structure Locker where
  firmware : Firmware
  hardwareDelay : Duration

def Locker.doorOpenLatency (l : Locker) : Duration :=
  l.firmware.unlockLatency + l.hardwareDelay

/-- The premise that no SysML requirement states. SWR-02 leaves 0.5 seconds "for the
hardware and for growth", and nobody is responsible for the half second. -/
def HWR_01 (l : Locker) : Prop := l.hardwareDelay ≤ millis 500

/-- SR-04 does not follow from SWR-02 alone. -/
theorem sr04_needs_more_than_swr02 :
    ¬ ∀ l : Locker, SWR_02 l.firmware → l.doorOpenLatency ≤ seconds 2 := by
  intro claim
  let slowLock : Locker := ⟨⟨millis 0, millis 0, millis 0, millis 1500⟩, millis 501⟩
  have : slowLock.doorOpenLatency ≤ seconds 2 := claim slowLock (by decide)
  exact absurd this (by decide)

/-- SR-04 follows from SWR-02 and HWR-01, for every locker. -/
@[satisfies "SR-04", assumes "SWR-02", assumes "HWR-01"]
theorem sr04_of_budgets (l : Locker) (software : SWR_02 l.firmware) (hardware : HWR_01 l) :
    l.doorOpenLatency ≤ seconds 2 := by
  simp [SWR_02, HWR_01, Locker.doorOpenLatency] at *
  omega

/-- The design values of the SysML model. -/
def designFirmware : Firmware := ⟨millis 150, millis 50, millis 20, millis 800⟩

example : designFirmware.unlockLatency = millis 1020 := by decide
@[satisfies "SWR-02"] theorem design_swr02 : SWR_02 designFirmware := by decide

/-- The path that SR-03 limits: fleet, bookings, codes, notifications and the dispatch. -/
def notificationDelay : Duration :=
  millis 100 + millis 200 + millis 100 + millis 200 + seconds 20

/-- The black box, with the design values. -/
def design : System where
  codeValidity := hours 72
  notificationDelay := notificationDelay
  doorOpenLatency := designFirmware.unlockLatency
  offlineAutonomy := hours 72
  apiChain := [9995, 9990, 9999]

@[satisfies "SR-02"] theorem design_sr02 : SR_02 design := by decide
@[satisfies "SR-03"] theorem design_sr03 : SR_03 design := by decide
@[satisfies "SR-04"] theorem design_sr04 : SR_04 design := by decide
@[satisfies "SR-05"] theorem design_sr05 : SR_05 design := by decide
@[satisfies "SR-06"] theorem design_sr06 : SR_06 design := by decide

end ParcelHub
