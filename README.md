# Proving a Software Design with Lean

This tutorial teaches software engineers how to use [Lean 4](https://lean-lang.org/) to improve a software system that was
decomposed from SysML v2 requirements. Lean is a programming language and a proof assistant. You state a requirement as a
proposition, write the design as a function, and prove that the design keeps the requirement for every input. If no proof
exists, Lean shows the case that fails.

The proofs work on **ParcelHub**, the parcel locker network of the course
[Designing Software-Based Systems with SysML v2](https://github.com/TokyoDanInJapan/sysml-software). The SysML model is in
[`sysml/`](sysml/), so the tutorial is self-contained. It needs no earlier Lean or formal methods.

## What the proofs found

The ParcelHub model passes its checkers, and every numeric claim in it holds. The proofs still found these gaps:

| Finding | Theorem | Module | New requirement |
| ------- | ------- | ------ | --------------- |
| SR-04 does not follow from SWR-02. Nobody is responsible for the last 0.5 s | `sr04_needs_more_than_swr02` | L3 | HWR-01 |
| A fault is ignored in six of the seven states | `faults_are_ignored` | L4 | SWR-09 |
| A compartment can be booked with a parcel still inside | `collecting_can_leave_a_parcel` | L4 | SWR-07, HWR-02 |
| Two codes with the same hash open the wrong compartment | `same_hash_opens_the_wrong_compartment` | L5 | SWR-05 |
| A slow locker clock accepts a code after 72 hours | `slow_clock_breaks_sr02` | L5 | SWR-06 |
| SR-05 holds only for codes that reached the locker | `works_offline` (a premise) | L5 | SWR-11 |
| A collection report that overtakes the deposit report is lost | `overtaken_collection_is_lost` | L7 | SWR-08 |

The model's own README already lists two of them, the clock and the reordered reports, as left out. The other five were not
listed. [`sysml/LN01_DerivedRequirements.sysml`](sysml/LN01_DerivedRequirements.sysml) feeds all of them back into SysML.

## Who this tutorial is for

- Software engineers who want stronger evidence than tests for the parts that must not fail.
- Systems engineers who decompose requirements and want to know if the parts imply the whole.
- Technical leads who must decide where a proof is worth its cost.

Participants need programming experience and Git. Knowledge of SysML v2 helps, and the tutorial explains what it uses.

## Learning outcomes

After the tutorial, a participant can:

1. Read and write small Lean programs, propositions and proofs.
2. Say which requirements can become propositions, and which need a test, a measurement or a person.
3. Prove that a set of software requirements implies a system requirement, and find the missing premise.
4. Prove safety properties of a state machine, with an invariant.
5. Write verified functions, and prove that a fast implementation agrees with a simple specification.
6. Prove a protocol correct for a transport that loses, repeats and reorders messages.
7. Test code in another language against a proved oracle, and name what the proof still trusts.
8. Keep requirements and theorems linked in CI.

## Modules

| Module | Topic | Lean file |
| ------ | ----- | --------- |
| [L0](tutorial/L0-setup/README.md) | Set up Lean and prove a first theorem | |
| [L1](tutorial/L1-lean-for-engineers/README.md) | Lean for engineers | |
| [L2](tutorial/L2-requirements/README.md) | From requirements to propositions | `Units.lean`, `Requirements.lean` |
| [L3](tutorial/L3-budgets/README.md) | Budgets: do the parts imply the whole? | `Budget.lean` |
| [L4](tutorial/L4-lifecycles/README.md) | Lifecycles and invariants | `Lifecycle.lean` |
| [L5](tutorial/L5-access-control/README.md) | Verified functions | `AccessControl.lean` |
| [L6](tutorial/L6-refinement/README.md) | From specification to implementation | `Refinement.lean` |
| [L7](tutorial/L7-unreliable-transport/README.md) | An unreliable transport | `Sync.lean` |
| [L8](tutorial/L8-from-proof-to-product/README.md) | From proof to product | `Oracle.lean` |
| [L9](tutorial/L9-traceability/README.md) | Traceability and CI | `Trace.lean`, `TraceReport.lean` |
| [L10](tutorial/L10-capstone/README.md) | Capstone: chilled compartments | Your own |

Most modules take one to two hours, and the capstone takes a day. The tutorial suits a four-day course:

| Day | Morning | Afternoon |
| --- | ------- | --------- |
| 1 | L0, L1 | L1, L2 |
| 2 | L3, L4 | L4, L5 |
| 3 | L6, L7 | L8, L9 |
| 4 | L10 | L10 and review |

## Commands

Run them from the repository root:

```bash
lake build                                   # compile and check every proof of the case study
lake env lean TraceReport.lean               # requirements and their theorems
python tools/check.py L3                     # check your exercise in module L3
python tools/check.py L3 --target solution   # check the solution instead
python tools/check.py --course               # check everything, as CI does
```

The proofs use Lean's core library only. There is no Mathlib to download.

## What a proof does not say

- **The propositions are written by people.** Lean proves that the design keeps the proposition. A person must check that
  the proposition says what the requirement means.
- **The numbers are estimates.** `actuationTime` is 0.8 s because the model says so. A measurement is still necessary.
- **The premises need their own evidence.** The trace report lists the requirements that are only assumed.
- **The firmware is other code.** Module L8 tests it against the proved function. A test is not a proof.

## References

- [Functional Programming in Lean](https://lean-lang.org/functional_programming_in_lean/)
- [Theorem Proving in Lean 4](https://lean-lang.org/theorem_proving_in_lean4/)
- [The Lean language reference](https://lean-lang.org/doc/reference/latest/)
- [OMG SysML v2 specification](https://www.omg.org/spec/SysML/)

## Contributing

To work through the exercises, fork the repository, as module [L0](tutorial/L0-setup/README.md) explains. To report a
mistake, see [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Licence

The text, proofs, models and scripts are available under the [MIT licence](LICENSE). The files `PH00` to `PH07` in `sysml/`
are copies from the [SysML v2 course](https://github.com/TokyoDanInJapan/sysml-software), under the same licence.
