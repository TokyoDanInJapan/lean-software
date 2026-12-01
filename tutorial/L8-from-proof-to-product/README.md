# L8: From proof to product

The firmware of ParcelHub is Rust and C, and the proofs are about Lean functions. This module connects them. The proved
function becomes a program, and another program is tested against it. The module also names everything that a proof trusts.

## Learning objectives

After this module, you can:

- Compile a proved function to an oracle.
- Test an implementation in another language against the oracle.
- Read the axioms of a theorem.
- List what remains trusted.

## Three ways to use a proof

| Way | Evidence for the product | Cost |
| --- | ------------------------ | ---- |
| Prove the design, and write the code by hand | The design is right | Low |
| Test the code against a proved oracle | The code agreed in every test | Medium |
| Ship the compiled Lean function | The shipped logic is the proved logic | High on a small device |

This module does the second.

## The oracle

[`Oracle.lean`](../../Oracle.lean) reads a trace and prints the states of `step'`, the function from module L4:

```bash
lake build oracle
echo "bookingConfirmed:0 courierAuthenticated:0 doorClosed:1 codeAccepted:1 doorClosed:1" | .lake/build/bin/oracle
```

```text
reserved depositing occupied collecting occupied
```

The number after the colon is the sensor. In the last step, the recipient closed the door and left the parcel, and the
compartment stays occupied.

## The conformance test

`solution_firmware.py` stands for the firmware of another team. `conformance.py` compares it with the oracle, on every trace of
up to three events and on 500 random traces of 60 events:

```bash
python tutorial/L8-from-proof-to-product/conformance.py --firmware tutorial/L8-from-proof-to-product/solution_firmware.py
```

```text
6674 traces, 0 disagreements
```

After each step, the test continues from the state of the oracle, so one mistake does not hide the next.

## Axioms

`#print axioms` says what a theorem rests on:

```text
'ParcelHub.Lifecycle.run_is_safe' depends on axioms: [propext]
'ParcelHub.sr04_of_budgets' depends on axioms: [propext, Quot.sound]
```

`propext`, `Quot.sound` and `Classical.choice` are the standard axioms of Lean. `#assert_proved`, from `ParcelHub/Trace.lean`,
accepts only these. It reports an unfinished proof, and a proof with `native_decide`, which trusts the compiler:

```text
error: cheat is not proved: it uses sorry
error: big rests on [big._native.native_decide.ax_1_1]
```

## What is still trusted

| Trusted | Why |
| ------- | --- |
| The kernel of Lean | It checks every proof. It is small, and other programs can check the same proofs |
| The statements | A person wrote them |
| The premises | HWR-01, HWR-02, SWR-06 and SWR-11 are only assumed |
| The Lean compiler and the code that reads the input | They make the oracle, and they are not proved |
| The test cases | The firmware can still differ in a case that was not tried |

## Exercise

`exercise_firmware.py` has three mistakes. Find them with `python tools/check.py L8`, which reports 4 problems, and correct
them. For each mistake, say which requirement it breaks. The solution is in [`solution_firmware.py`](solution_firmware.py).

## Common mistakes

- An oracle that is a second copy of the function. Compile the one that the theorems name.
- A conformance test that only follows expected paths.
- "Proved correct" in a report, with no list of premises.
