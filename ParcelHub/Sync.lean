import ParcelHub.Trace

/-!
# Reports from a locker that was offline (module L7)

The locker buffers its reports and sends them when the link is back. The transport can
repeat, lose and reorder them. `apply` is `ParcelLifecycle` in
`sysml/PH05_Behaviour.sysml`. The report `validityOver` is the timer of the cloud, and the
locker sends the other three.
-/

namespace ParcelHub.Sync

inductive Parcel where
  | announced | inLocker | expired | collected | returned
  deriving DecidableEq, Repr

inductive Report where
  | deposited | collectedByRecipient | validityOver | returnedToCarrier
  deriving DecidableEq, Repr

open Parcel Report

/-- The transition table of the SysML model. A report that no transition accepts changes
nothing. -/
def apply : Parcel → Report → Parcel
  | announced, deposited => inLocker
  | inLocker, collectedByRecipient => collected
  | inLocker, validityOver => expired
  | expired, returnedToCarrier => returned
  | expired, collectedByRecipient => collected
  | p, _ => p

def replay (p : Parcel) (reports : List Report) : Parcel := reports.foldl apply p

@[simp] theorem replay_nil (p : Parcel) : replay p [] = p := rfl
@[simp] theorem replay_cons (p : Parcel) (r : Report) (rs : List Report) :
    replay p (r :: rs) = replay (apply p r) rs := rfl
theorem replay_append (p : Parcel) (rs ss : List Report) :
    replay p (rs ++ ss) = replay (replay p rs) ss := by simp [replay]

/-- A report that arrives twice in a row changes nothing the second time. -/
theorem apply_twice (p : Parcel) (r : Report) : apply (apply p r) r = apply p r := by
  cases p <;> cases r <;> rfl

/-- Finding: with other reports between the copies, the second copy can count. Here the
recipient's report overtakes the courier's, and is ignored. -/
theorem second_copy_can_count :
    ∃ p r between, apply (replay (apply p r) between) r ≠ replay (apply p r) between :=
  ⟨announced, collectedByRecipient, [deposited], by decide⟩

/-- Finding: if the reports arrive in the wrong order and only once, the cloud never hears of
the collection. -/
theorem overtaken_collection_is_lost :
    replay announced [deposited, collectedByRecipient] = collected ∧
    replay announced [collectedByRecipient, deposited] = inLocker := by decide

/-- The final states stay final. -/
theorem collected_is_final (reports : List Report) : replay collected reports = collected := by
  induction reports with
  | nil => rfl
  | cons r rest ih => cases r <;> exact ih

/-- A late collection counts, whether or not the cloud has expired the parcel. -/
theorem late_collection_counts (before : List Report)
    (there : replay announced before = inLocker ∨ replay announced before = expired) :
    replay announced (before ++ [collectedByRecipient]) = collected := by
  rw [replay_append]
  rcases there with h | h <;> rw [h] <;> rfl

/-! ## The corrected protocol

The locker numbers its reports and sends them again until the cloud has them. The cloud
accepts a report only if it has the next number. -/

/-- What can happen at the cloud. -/
inductive Input where
  | fromLocker (number : Nat) (report : Report)
  | timer
  deriving DecidableEq, Repr

structure Cloud where
  next : Nat
  /-- Everything that the cloud has applied, in order. -/
  history : List Report
  deriving DecidableEq, Repr

def Cloud.initial : Cloud := ⟨0, []⟩

def Cloud.parcel (c : Cloud) : Parcel := replay announced c.history

def Cloud.receive (c : Cloud) : Input → Cloud
  | .fromLocker number report =>
    if number = c.next then ⟨c.next + 1, c.history ++ [report]⟩ else c
  | .timer => { c with history := c.history ++ [validityOver] }

def Cloud.receiveAll (c : Cloud) (inputs : List Input) : Cloud := inputs.foldl receive c

/-- An input is genuine if the timer made it, or if it is a copy of an entry of the log. -/
def genuine (log : List Report) : Input → Prop
  | .fromLocker number report => log[number]? = some report
  | .timer => True

/-- The history of the cloud without its own timer. -/
def Cloud.lockerHistory (c : Cloud) : List Report := c.history.filter (· ≠ validityOver)

/-- What the cloud heard from the locker is a prefix of the locker's log. -/
def Cloud.faithful (log : List Report) (c : Cloud) : Prop :=
  c.lockerHistory = log.take c.next ∧ c.next ≤ log.length

theorem receive_faithful (log : List Report) (noTimer : validityOver ∉ log) (c : Cloud)
    (input : Input) (before : c.faithful log) (real : genuine log input) :
    (c.receive input).faithful log := by
  obtain ⟨same, short⟩ := before
  cases input with
  | timer => exact ⟨by simpa [Cloud.receive, Cloud.lockerHistory] using same, short⟩
  | fromLocker number report =>
    by_cases isNext : number = c.next
    · subst isNext
      simp only [genuine] at real
      obtain ⟨inside, value⟩ := List.getElem?_eq_some_iff.mp real
      have notTimer : report ≠ validityOver := by
        rintro rfl
        exact noTimer (value ▸ List.getElem_mem inside)
      refine ⟨?_, ?_⟩
      · simp only [Cloud.receive, ↓reduceIte, Cloud.lockerHistory, List.filter_append] at same ⊢
        rw [same, List.take_add_one, real]
        simp [notTimer]
      · simp only [Cloud.receive, ↓reduceIte]
        omega
    · simpa [Cloud.receive, isNext, Cloud.faithful] using And.intro same short

/-- Whatever the transport does, the cloud never loses, repeats or reorders a report that it
applies. -/
theorem cloud_is_faithful (log : List Report) (noTimer : validityOver ∉ log)
    (inputs : List Input) (real : ∀ i ∈ inputs, genuine log i) :
    (Cloud.initial.receiveAll inputs).faithful log := by
  suffices ∀ c : Cloud, c.faithful log → (c.receiveAll inputs).faithful log from
    this _ ⟨rfl, Nat.zero_le _⟩
  induction inputs with
  | nil => exact fun _ h => h
  | cons i rest ih =>
    intro c h
    exact ih (fun j hj => real j (by simp [hj])) _
      (receive_faithful log noTimer c i h (real i (by simp)))

/-- The locker sends the whole log again, from number `start`. -/
def resend (start : Nat) : List Report → List Input
  | [] => []
  | r :: rest => .fromLocker start r :: resend (start + 1) rest

theorem resend_next (rest : List Report) (start : Nat) (c : Cloud)
    (low : start ≤ c.next) (high : c.next ≤ start + rest.length) :
    (c.receiveAll (resend start rest)).next = start + rest.length := by
  induction rest generalizing start c with
  | nil => simp only [resend, Cloud.receiveAll, List.foldl_nil, List.length_nil] at *; omega
  | cons r rest ih =>
    simp only [resend, Cloud.receiveAll, List.foldl_cons, List.length_cons] at *
    by_cases isNext : start = c.next
    · rw [show start + (rest.length + 1) = (start + 1) + rest.length by omega]
      exact ih (start + 1) _ (by simp [Cloud.receive, isNext])
        (by simp [Cloud.receive, isNext])
    · rw [show start + (rest.length + 1) = (start + 1) + rest.length by omega]
      exact ih (start + 1) _ (by simp [Cloud.receive, isNext]; omega)
        (by simp [Cloud.receive, isNext]; omega)

theorem genuine_resend (log pre rest : List Report) (split : log = pre ++ rest) :
    ∀ i ∈ resend pre.length rest, genuine log i := by
  induction rest generalizing pre with
  | nil => simp [resend]
  | cons r rest ih =>
    intro i inside
    simp only [resend, List.mem_cons] at inside
    rcases inside with rfl | inside
    · simp [genuine, split]
    · have := ih (pre ++ [r]) (by simp [split])
      simp only [List.length_append, List.length_cons, List.length_nil] at this
      exact this i inside

/-- After any history, one complete resend brings the cloud up to date. -/
@[satisfies "SWR-08"]
theorem resend_completes (log : List Report) (noTimer : validityOver ∉ log)
    (inputs : List Input) (real : ∀ i ∈ inputs, genuine log i) :
    (Cloud.initial.receiveAll (inputs ++ resend 0 log)).lockerHistory = log := by
  have all : ∀ i ∈ inputs ++ resend 0 log, genuine log i := by
    intro i inside
    rcases List.mem_append.mp inside with h | h
    · exact real i h
    · exact genuine_resend log [] log rfl i h
  have faithful := cloud_is_faithful log noTimer _ all
  have before := cloud_is_faithful log noTimer inputs real
  have done : (Cloud.initial.receiveAll (inputs ++ resend 0 log)).next = log.length := by
    simp only [Cloud.receiveAll, List.foldl_append]
    have := resend_next log 0 (Cloud.initial.receiveAll inputs) (Nat.zero_le _)
      (by simpa using before.2)
    simpa [Cloud.receiveAll] using this
  rw [faithful.1, done, List.take_length]

end ParcelHub.Sync
