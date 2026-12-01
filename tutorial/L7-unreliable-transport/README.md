# L7: An unreliable transport

A locker that was offline sends its reports later. The network can lose, repeat and reorder them. This module shows what the
ParcelHub lifecycle does with such reports, and proves a protocol that is right for all of them. It walks through
`ParcelHub/Sync.lean`.

## Learning objectives

After this module, you can:

- Model a transport by what it can deliver, with no model of the network.
- Find a lost update with a counterexample.
- Prove that a receiver hears a prefix of what was sent.
- Prove that a resend brings it up to date.

## What the model does

`apply` is the parcel lifecycle. A report that no transition accepts changes nothing. A report that arrives twice in a row is
therefore harmless:

```lean
theorem apply_twice (p : Parcel) (r : Report) : apply (apply p r) r = apply p r := by
  cases p <;> cases r <;> rfl
```

It is tempting to conclude that all repeated reports are harmless. The search for a proof gives a counterexample instead:

```lean
theorem overtaken_collection_is_lost :
    replay announced [deposited, collectedByRecipient] = collected ∧
    replay announced [collectedByRecipient, deposited] = inLocker := by decide
```

If the collection overtakes the deposit, the cloud ignores it. The parcel stays in the locker for the cloud, and the courier
is sent to fetch a parcel that is not there. The README of the case study says that the model leaves reordered reports out.
The theorem shows what that means.

## The corrected protocol

The locker numbers its reports and keeps them until the cloud has them. The cloud accepts only the next number:

```lean
def Cloud.receive (c : Cloud) : Input → Cloud
  | .fromLocker number report =>
    if number = c.next then ⟨c.next + 1, c.history ++ [report]⟩ else c
  | .timer => { c with history := c.history ++ [validityOver] }
```

An input is `genuine` if it is a copy of an entry of the locker's log, or the cloud's own timer. This is the whole model of
the transport. Any list of genuine inputs is allowed, so the network can lose, repeat and reorder as it likes. It cannot
invent a report. TLS must prevent that.

| Theorem | Says |
| ------- | ---- |
| `cloud_is_faithful` | The locker's part of the history is always a prefix of the log |
| `resend_completes` | After anything at all, one complete resend gives the whole log |

The first is about safety: nothing wrong is applied. The second is about progress: the cloud catches up.

## The proof

`receive_faithful` proves that one input keeps the invariant, and induction over the inputs gives `cloud_is_faithful`. The
pattern is the one of module L4. The invariant has two parts, `lockerHistory = log.take next` and `next ≤ log.length`. The
second part looks like a detail, and without it `resend_completes` has no proof.

## Worked example

1. In `Cloud.receive`, change `number = c.next` to `number ≥ c.next`. Which goal remains? Give a list of inputs that shows the
   problem. Undo the change.
2. `log` must not contain `validityOver`. Why?

## Common mistakes

- "Messages are never reordered", in no requirement.
- Idempotence claimed for every repeat, and checked only for repeats in a row.
- Safety without progress. A cloud that ignores everything is faithful.

## Exercise

Build a counter that is right in [`Exercise.lean`](Exercise.lean), and run `python tools/check.py L7`. The starting file has 3
problems. The solution is in [`Solution.lean`](Solution.lean).
