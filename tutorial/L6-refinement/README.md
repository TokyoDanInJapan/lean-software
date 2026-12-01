# L6: From specification to implementation

`check` walks through a list. That is easy to reason about, and slow for a large cache. This module writes a fast version with
a hash table, and proves that nobody can tell the two apart. It walks through `ParcelHub/Refinement.lean`.

## Learning objectives

After this module, you can:

- Separate a simple specification from a fast implementation.
- State what a data structure represents.
- Transfer theorems from the specification to the implementation.

## The relation

```lean
def represents (fast : FastCache Hash) (cache : Cache Hash) : Prop :=
  ∀ h n t, fast[h]? = some (n, t) ↔ (⟨h, n, t⟩ : Entry Hash) ∈ cache
```

`FastCache` is `Std.HashMap`. The relation says that the table and the list hold the same entries. Each operation then needs
one theorem:

| Operation | Theorem |
| --------- | ------- |
| Start | `represents_empty` |
| Insert | `fastInsert_represents`: both refuse the entry, or both accept it and still agree |
| Check | `fastCheck_eq`: both give the same answer |

```lean
@[satisfies "SR-01", assumes "SWR-05"]
theorem fastCheck_eq (fast : FastCache Hash) (cache : Cache Hash) (now : Duration) (code : Code)
    (meaning : represents fast cache) (unique : Unique cache) :
    fastCheck hash fast now code = check hash cache now code := by
```

Every theorem of module L5 about `check` is now a theorem about `fastCheck`, with one `rw`. The proof needs `Unique`. The
table holds one entry for each hash, and the list could hold two.

## Where to stop

You can refine again, to an array with a fixed size or to the memory layout of the device. Each step costs a relation and one
theorem for each operation. Stop when the code is close enough to test the rest, as in module L8.

## Worked example

1. In `fastCheck`, change `now < t` to `now ≤ t`. Read the goal that remains in `fastCheck_eq`. Undo the change.
2. Change `fastInsert` so that it always inserts. Which case of `fastInsert_represents` fails, and which entry is lost? Undo
   the change.

## Common mistakes

- A relation in one direction. With `→` only, an empty table represents everything.
- A fast version that is proved by itself. Prove that it equals the simple one, and get the rest for free.

## Exercise

The firmware wants to remove expired entries. Prove in [`Exercise.lean`](Exercise.lean) that nobody notices, and run
`python tools/check.py L6`. The starting file has 4 problems. The solution is in [`Solution.lean`](Solution.lean).
