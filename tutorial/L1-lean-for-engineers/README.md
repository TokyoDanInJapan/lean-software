# L1: Lean for engineers

This module teaches the part of Lean that the tutorial uses: types, functions, propositions and nine tactics.

## Learning objectives

After this module, you can:

- Define an enumeration, a structure and a recursive function.
- Read a theorem as a function from premises to a conclusion.
- Prove a claim by cases, by induction and by arithmetic.
- Disprove a claim with a counterexample.

## Types and functions

```lean
inductive Lamp where
  | off | on | broken
  deriving DecidableEq, Repr

def press : Lamp → Lamp
  | off => on
  | on => off
  | broken => broken
```

`inductive` lists every value of a type. A function must answer for each one. Delete the line for `broken`, and Lean reports
`Missing cases`. In module L4, this rule finds the events that a state machine forgets.

A `structure` is a record:

```lean
structure Duration where
  ms : Nat
```

## Propositions

| Lean | Means |
| ---- | ----- |
| `a ≤ b` | a is at most b |
| `p → q` | if p, then q |
| `∀ x, p x` | p holds for every x |
| `∃ x, p x` | p holds for some x |
| `p ∧ q`, `p ∨ q`, `¬ p` | and, or, not |
| `x ∈ list` | x is in the list |

A theorem is a name, premises, a conclusion and a proof:

```lean
theorem press_twice (l : Lamp) : press (press l) = l := by
  cases l <;> rfl
```

`cases l` makes one goal for each value, and `<;>` runs the next tactic on all of them.

## Nine tactics

| Tactic | Use it when |
| ------ | ----------- |
| `rfl` | Both sides compute to the same value |
| `decide` | The claim has no variables and can be computed |
| `omega` | The claim is linear arithmetic on whole numbers |
| `simp [f]` | Definitions and rewriting rules make the goal simpler |
| `cases x` | The claim differs for each value of `x` |
| `induction x` | The claim is about a list or a number of any size |
| `intro h` | The goal is `∀` or `→` |
| `exact e` | You have the proof `e` |
| `rw [h]` | `h` is an equation, and the goal contains its left side |

`have name : claim := proof` makes a step on the way.

## Induction

```lean
theorem total_append (a b : List Nat) : total (a ++ b) = total a + total b := by
  induction a with
  | nil => simp [total]
  | cons n rest ih =>
    simp only [List.cons_append, total, ih]
    omega
```

The first case is the empty list. In the second case, `ih` says that the claim already holds for `rest`.

## Counterexamples

A false claim has no proof. You can prove that it is false:

```lean
theorem not_every_lamp_works : ¬ ∀ l : Lamp, l ≠ broken := by
  intro claim
  exact claim broken rfl
```

Most findings of this tutorial have this form. A counterexample that Lean has checked is hard to argue with.

## Tests and proofs

A `#guard` checks the cases that you thought of. A theorem covers all of them. Use both. Write the guards first, because a
wrong definition fails a guard in a second and can cost an hour in a proof.

## Worked example

1. Open [`Example.lean`](Example.lean). Put the cursor after each tactic and watch the goal.
2. Delete the case `broken` from `press`, and read the message. Undo the change.
3. Change `press broken` to `off`. Which theorem fails? Undo the change.

## Common mistakes

- `simp` without the name of the definition. Write `simp [total]`.
- An induction hypothesis that is too weak. Add `generalizing x` if another value changes on the way.
- A proof attempt for a false claim. Try small values first.

## Exercise

Complete [`Exercise.lean`](Exercise.lean) and run `python tools/check.py L1`. The starting file has 3 problems. The solution
is in [`Solution.lean`](Solution.lean).

## Further reading

- [Functional Programming in Lean](https://lean-lang.org/functional_programming_in_lean/)
- [Theorem Proving in Lean 4](https://lean-lang.org/theorem_proving_in_lean4/)
