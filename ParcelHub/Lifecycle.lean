import ParcelHub.Trace

/-!
# The compartment lifecycle (module L4)

`step` is the transition table of `CompartmentLifecycle` in
`sysml/PH05_Behaviour.sysml`. An event that a state does not accept gives `none`.
-/

namespace ParcelHub.Lifecycle

inductive State where
  | available | reserved | depositing | occupied | collecting | awaitingReturn | outOfService
  deriving DecidableEq, Repr

inductive Event where
  | bookingConfirmed | faultDetected | courierAuthenticated | reservationTimeout | doorClosed
  | codeAccepted | codeExpired | returnCompleted | maintenanceCompleted
  deriving DecidableEq, Repr

open State Event

def State.all : List State :=
  [available, reserved, depositing, occupied, collecting, awaitingReturn, outOfService]

def Event.all : List Event :=
  [bookingConfirmed, faultDetected, courierAuthenticated, reservationTimeout, doorClosed,
   codeAccepted, codeExpired, returnCompleted, maintenanceCompleted]

/-- The lists are complete, so a proof by cases on the lists is a proof for every value. -/
theorem State.mem_all (s : State) : s ∈ State.all := by cases s <;> decide
theorem Event.mem_all (e : Event) : e ∈ Event.all := by cases e <;> decide

/-- The transition table of the SysML model. -/
def step : State → Event → Option State
  | available, bookingConfirmed => some reserved
  | available, faultDetected => some outOfService
  | reserved, courierAuthenticated => some depositing
  | reserved, reservationTimeout => some available
  | depositing, doorClosed => some occupied
  | occupied, codeAccepted => some collecting
  | occupied, codeExpired => some awaitingReturn
  | collecting, doorClosed => some available
  | awaitingReturn, returnCompleted => some available
  | outOfService, maintenanceCompleted => some available
  | _, _ => none

/-- Whether a transition sends an `UnlockCommand`. -/
def unlocks : State → Event → Bool
  | reserved, courierAuthenticated => true
  | occupied, codeAccepted => true
  | _, _ => false

/-- A door opens only for an authenticated courier, or for an accepted code. -/
@[satisfies "SWR-10"]
theorem unlock_is_authorised (s : State) (e : Event) (opened : unlocks s e = true) :
    (s = reserved ∧ e = courierAuthenticated) ∨ (s = occupied ∧ e = codeAccepted) := by
  cases s <;> cases e <;> simp_all [unlocks]

/-- Every unlock is a transition that the table allows. -/
theorem unlock_is_a_step (s : State) (e : Event) (opened : unlocks s e = true) :
    (step s e).isSome := by
  cases s <;> cases e <;> simp_all [unlocks, step]

/-- No state is a dead end. -/
theorem no_dead_end (s : State) : ∃ e s', step s e = some s' := by
  cases s
  · exact ⟨bookingConfirmed, reserved, rfl⟩
  · exact ⟨courierAuthenticated, depositing, rfl⟩
  · exact ⟨doorClosed, occupied, rfl⟩
  · exact ⟨codeAccepted, collecting, rfl⟩
  · exact ⟨doorClosed, available, rfl⟩
  · exact ⟨returnCompleted, available, rfl⟩
  · exact ⟨maintenanceCompleted, available, rfl⟩

/-- `Reaches s t` means that some events take a compartment from `s` to `t`. -/
inductive Reaches : State → State → Prop where
  | refl (s) : Reaches s s
  | next {s t u e} : step s e = some t → Reaches t u → Reaches s u

theorem every_state_is_reachable (s : State) : Reaches available s := by
  have r : Reaches available reserved := .next (e := bookingConfirmed) rfl (.refl _)
  have viaReserved {t} (h : Reaches reserved t) : Reaches available t :=
    .next (e := bookingConfirmed) rfl h
  have viaOccupied {t} (h : Reaches occupied t) : Reaches available t :=
    viaReserved (.next (e := courierAuthenticated) rfl (.next (e := doorClosed) rfl h))
  cases s
  · exact .refl _
  · exact r
  · exact viaReserved (.next (e := courierAuthenticated) rfl (.refl _))
  · exact viaOccupied (.refl _)
  · exact viaOccupied (.next (e := codeAccepted) rfl (.refl _))
  · exact viaOccupied (.next (e := codeExpired) rfl (.refl _))
  · exact .next (e := faultDetected) rfl (.refl _)

/-- A compartment can always become available again. -/
theorem always_recoverable (s : State) : Reaches s available := by
  cases s
  · exact .refl _
  · exact .next (e := reservationTimeout) rfl (.refl _)
  · exact .next (e := doorClosed) rfl (.next (e := codeAccepted) rfl
      (.next (e := doorClosed) rfl (.refl _)))
  · exact .next (e := codeAccepted) rfl (.next (e := doorClosed) rfl (.refl _))
  · exact .next (e := doorClosed) rfl (.refl _)
  · exact .next (e := returnCompleted) rfl (.refl _)
  · exact .next (e := maintenanceCompleted) rfl (.refl _)

/-- The states that ignore an event. The model must say why each one may. -/
def ignoring (e : Event) : List State := State.all.filter fun s => (step s e).isNone

/-- Finding: only an available compartment reacts to a fault. -/
theorem faults_are_ignored :
    ignoring faultDetected =
      [reserved, depositing, occupied, collecting, awaitingReturn, outOfService] := by decide

/-! ## What is in the compartment?

The state machine does not know. The model below adds a fact about the world: whether
a parcel is inside. A person can close the door and leave the parcel where it is. -/

structure World where
  state : State
  parcelInside : Bool
  deriving DecidableEq, Repr

/-- What the person did before the door closed. -/
inductive Person where
  | didTheJob | didNothing
  deriving DecidableEq, Repr

def World.next (w : World) (e : Event) (p : Person) : Option World :=
  (step w.state e).map fun t =>
    let inside := match w.state, e, p with
      | depositing, doorClosed, .didTheJob => true
      | collecting, doorClosed, .didTheJob => false
      | awaitingReturn, returnCompleted, _ => false
      | _, _, _ => w.parcelInside
    ⟨t, inside⟩

/-- What the operator wants: a compartment that can be booked is empty. -/
def World.safe (w : World) : Prop := w.state = available → w.parcelInside = false

instance (w : World) : Decidable w.safe := inferInstanceAs (Decidable (_ → _))

/-- Finding: a safe compartment can become unsafe. The recipient opens the door, leaves the
parcel and closes the door. The compartment is then available with a parcel inside, and the
next courier opens it. -/
theorem collecting_can_leave_a_parcel :
    ∃ (w : World) (e : Event) (p : Person) (w' : World), w.safe ∧ w.next e p = some w' ∧ ¬ w'.safe :=
  ⟨⟨collecting, true⟩, doorClosed, .didNothing, ⟨available, true⟩, by decide, by decide, by decide⟩

/-! ## The corrected lifecycle

The door sensor is joined by a parcel sensor. A door that closes with a parcel inside takes
the compartment back to `occupied`, and a door that closes on an empty compartment never
takes it to `occupied`. -/

/-- The state after the door closed, when the sensor reports whether a parcel is inside. -/
def afterClosing (s : State) (sensedParcel : Bool) : Option State :=
  match s with
  | depositing | collecting => some (if sensedParcel then occupied else available)
  | _ => none

/-- The corrected table. A fault takes every state out of service. -/
def step' (s : State) (e : Event) (sensedParcel : Bool) : Option State :=
  match s, e with
  | outOfService, maintenanceCompleted => some (if sensedParcel then awaitingReturn else available)
  | outOfService, _ => none
  | _, faultDetected => some outOfService
  | s, doorClosed => afterClosing s sensedParcel
  | awaitingReturn, returnCompleted => some (if sensedParcel then awaitingReturn else available)
  | s, e => step s e

/-- The corrected compartment in the world. The sensor reports the truth, which is an
assumption about the hardware. -/
def World.next' (w : World) (e : Event) (p : Person) : Option World :=
  let inside := match w.state, e, p with
    | depositing, doorClosed, .didTheJob => true
    | collecting, doorClosed, .didTheJob => false
    | awaitingReturn, returnCompleted, .didTheJob => false
    | _, _, _ => w.parcelInside
  (step' w.state e inside).map fun t => ⟨t, inside⟩

/-- The facts that every step keeps. A compartment that waits for a booking or a courier is
empty. -/
def World.invariant (w : World) : Prop :=
  (w.state = available ∨ w.state = reserved ∨ w.state = depositing) → w.parcelInside = false

theorem invariant_is_safe (w : World) (h : w.invariant) : w.safe := fun s => h (.inl s)

/-- The corrected lifecycle keeps the invariant, whatever people do. -/
theorem next'_keeps_invariant (w w' : World) (e : Event) (p : Person)
    (before : w.invariant) (stepped : w.next' e p = some w') : w'.invariant := by
  obtain ⟨s, inside⟩ := w
  cases s <;> cases e <;> cases p <;> cases inside <;>
    simp_all [World.next', step', step, afterClosing, World.invariant] <;>
    (subst stepped; simp)

/-- Every compartment that a run of the corrected lifecycle reaches is safe. -/
inductive Run : World → Prop where
  | start : Run ⟨available, false⟩
  | next {w w' e p} : Run w → w.next' e p = some w' → Run w'

@[satisfies "SWR-07", assumes "HWR-02"]
theorem run_is_safe (w : World) (run : Run w) : w.safe := by
  apply invariant_is_safe
  induction run with
  | start => intro _; rfl
  | next _ stepped before => exact next'_keeps_invariant _ _ _ _ before stepped

/-- The corrected table still allows every unlock. -/
theorem unlock_is_a_step' (s : State) (e : Event) (b : Bool) (opened : unlocks s e = true) :
    (step' s e b).isSome := by
  cases s <;> cases e <;> simp_all [unlocks, step', step]

/-- Every state except `outOfService` reacts to a fault. -/
@[satisfies "SWR-09"]
theorem faults_are_handled (s : State) (b : Bool) (h : s ≠ outOfService) :
    step' s faultDetected b = some outOfService := by
  cases s <;> simp_all [step']

end ParcelHub.Lifecycle
