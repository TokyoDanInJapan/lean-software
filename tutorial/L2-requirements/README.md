# L2: From requirements to propositions

A SysML requirement is text, a subject and often a constraint. This module turns requirements into Lean propositions, and
says which requirements cannot become one. It walks through `ParcelHub/Units.lean` and `ParcelHub/Requirements.lean`.

## Learning objectives

After this module, you can:

- Sort requirements by the evidence that they need.
- Write a requirement with a limit as a proposition about a design.
- Make units part of the types.
- Keep the identifier of the requirement in the name.

## Sort the requirements first

| Requirement | Kind | Evidence |
| ----------- | ---- | -------- |
| SN-01 to SN-04 | Needs, in the words of people | Review, demonstration |
| SR-02, SR-03, SR-04, SR-05, SR-06 | Limits on values | Proof that the parts imply the limit, and a measurement of the parts |
| SR-01 | Behaviour of a function | Proof, for every input |
| SR-07 | A property of what is stored | Proof about the store, and a cryptographic argument for the hash |
| SWR-02 | A limit for one component | Proof from the design values, and a measurement |

A proof is strong evidence for logic and arithmetic. It says nothing about the speed of a lock.

## Units

SysML v2 has `ISQ::duration`. In Lean, a duration is a type:

```lean
structure Duration where
  ms : Nat
  deriving DecidableEq, Repr, Inhabited, Ord

instance : Add Duration := ⟨fun a b => ⟨a.ms + b.ms⟩⟩
instance : LE Duration := ⟨fun a b => a.ms ≤ b.ms⟩
```

You can add two durations and compare them. If you add a duration to a number, Lean reports an error. Milliseconds in natural
numbers are exact, so no proof depends on rounding. `seconds` and `hours` convert:

```lean
@[simp] def seconds (n : Nat) : Duration := ⟨n * 1000⟩
```

## The black box

`System` has the attributes of `ParcelHubSystem`, and each requirement is a proposition about a system:

```lean
def SR_04 (s : System) : Prop := s.doorOpenLatency ≤ seconds 2
```

| SysML v2 | Lean |
| -------- | ---- |
| `subject hub : ParcelHubSystem` | The parameter `s : System` |
| `attribute :>> measured = hub.doorOpenLatency` | `s.doorOpenLatency` |
| `attribute :>> limit = 2 [SI::s]` | `seconds 2` |
| `require constraint { measured <= limit }` | `≤` |
| `<'SR-04'>` | The name `SR_04` |

`Decidable` instances let Lean compute whether one design keeps the requirement.

SR-06 is a product of three availabilities. Fractions would work, and whole numbers are simpler. An availability is a
number of ten thousandths, and the proposition multiplies both sides:

```lean
def SR_06 (s : System) : Prop :=
  s.apiChain.foldl (· * ·) 1 * 1000 ≥ 995 * 10000 ^ s.apiChain.length
```

Read such a definition twice. It is right only if a person agrees that it says "at least 0.995".

## Worked example

1. In the editor, write `#check (seconds 2 + 3)` at the end of a scratch file that imports `ParcelHub`. Read the error.
2. Write `#eval seconds 2 ≤ hours 1`.
3. Which of the requirements in [`PH02_Requirements.sysml`](../../sysml/PH02_Requirements.sysml) says "if the locker is
   online"? Find it in `SR_03`. It is not there. Who must make sure of it?

## Common mistakes

- A proposition that is easier to prove than the requirement. Start from the text, and prove later.
- A limit written twice. Give each limit one definition.
- A formal version of a need. Derive a requirement first.

## Exercise

Complete [`Exercise.lean`](Exercise.lean) and run `python tools/check.py L2`. The starting file has 4 problems. The solution
is in [`Solution.lean`](Solution.lean).
