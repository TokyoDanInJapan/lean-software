# L5: Verified functions

`check` decides whether a pickup code opens a compartment. It is a few lines, and SR-01, SR-02 and SR-05 depend on it. This
module proves them, and each proof asks for a premise. It walks through `ParcelHub/AccessControl.lean`.

## Learning objectives

After this module, you can:

- Write a pure core for a component, with the clock and the cache as parameters.
- Prove that a function is sound: every answer has a reason.
- Read a premise as a requirement that the model forgot.
- Leave a part abstract, such as the hash function.

## The function

```lean
def check (cache : Cache Hash) (now : Duration) (code : Code) : Option Nat :=
  (cache.find? fun e => e.hash = hash code && decide (now < e.expiresAt)).map (·.compartment)
```

`hash : Code → Hash` is a parameter, so the theorems hold for every hash function. The time is a parameter too. The function
reads no clock, which makes it easy to test and to prove.

## Soundness

```lean
theorem check_sound (cache : Cache Hash) (now : Duration) (code : Code) (n : Nat)
    (answer : check hash cache now code = some n) :
    ∃ e ∈ cache, e.hash = hash code ∧ now < e.expiresAt ∧ e.compartment = n := by
```

Every answer comes from an entry that matches and has not expired. The other proofs use this lemma.

## SR-01 and the second parcel

"A valid code opens only the compartment that holds the parcel for that code." Two parcels can have codes with the same
hash, and short codes repeat:

```lean
theorem same_hash_opens_the_wrong_compartment (a b : Code) (same : hash a = hash b) :
    check hash [⟨hash a, 1, hours 72⟩, ⟨hash b, 2, hours 72⟩] (hours 1) b = some 1 := by
  simp [check, same]
```

The code of parcel 2 opens compartment 1. No SysML requirement says that the codes in one locker differ. With `Unique`, the
proof succeeds, and `insert` keeps the cache unique because it refuses a hash that is already there (SWR-05).

## SR-05 and the undelivered code

SWR-01 keeps each entry for 24 hours after the last sync. `works_offline` derives SR-05 from it, and needs the premise
`delivered : e ∈ synced`. A code that was sent to the recipient before it reached the locker does not work offline. SWR-11
makes the order a requirement.

## SR-02 and the slow clock

The locker decides by its own clock:

```lean
theorem slow_clock_breaks_sr02 (code : Code) :
    check hash [⟨hash code, 1, hours 72⟩] (lockerClock (hours 72) (seconds 30)) code = some 1 := by
  simp [check, lockerClock]
```

With a validity of exactly 72 hours, a clock that is 30 seconds slow accepts a code after the limit. `margin_keeps_sr02`
proves the correction: the validity plus the largest drift must not exceed 72 hours (SWR-06). The ParcelHub design has a
validity of 72 hours, so it has no room for any drift. The model calls the drift out of scope. The proof says what that
costs.

## SR-07

`store_depends_on_hash_only` says that two codes with the same hash give the same store. The store therefore holds no more
about a code than its hash. Whether a hash of a six-digit code hides the code is a question of cryptography and salts. Lean
does not answer it here.

## Worked example

1. In `check`, change `now < e.expiresAt` to `now ≤ e.expiresAt`. Which theorems fail? Undo the change.
2. Read the premises of `valid_code_opens_its_compartment`. For each one, name the person or the component that makes it true.

## Common mistakes

- A theorem with a premise that can never be true. Give one example that satisfies all premises, with `#guard` or `example`.
- Proofs only of "nothing bad". A function that always answers `none` is safe and useless. Prove that good codes work too.
- A clock inside the function.

## Exercise

Protect the panel against guessing in [`Exercise.lean`](Exercise.lean), and run `python tools/check.py L5`. The starting file
has 7 problems. The solution is in [`Solution.lean`](Solution.lean).
