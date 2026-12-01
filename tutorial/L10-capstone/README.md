# L10: Capstone: chilled compartments

A grocery chain wants to deliver chilled food. The feature is the same as in the capstone of the
[SysML v2 course](https://github.com/TokyoDanInJapan/sysml-software). Here you prove that it is safe. Plan for one day.

## The feature

Food must stay between 2 °C and 8 °C until the recipient collects it. If the temperature leaves the range for more than 15
minutes, the parcel is spoiled, and nobody must be able to collect it.

| Requirement | Text |
| ----------- | ---- |
| SR-08 | The temperature of a chilled compartment shall stay between 2 °C and 8 °C |
| SR-09 | A parcel shall be marked as spoiled after more than 15 minutes outside the range |
| SR-10 | A spoiled parcel shall not be collected |
| SWR-14 | The mark shall be permanent |
| SWR-15 | A parcel shall not be marked if its temperature was never outside the range for more than 15 minutes |

The monitor takes one reading each minute. 16 readings in a row outside the range span at least 15 minutes.

## Deliverables

| Step | What to deliver |
| ---- | --------------- |
| 1 | The requirements in a SysML file of your own, in `exercise/` |
| 2 | The monitor and the five parts of [`exercise/Chilled.lean`](exercise/Chilled.lean) |
| 3 | At least one finding of your own, as a theorem or a counterexample |
| 4 | A `README.md` in `exercise/`, with the premises, their owners and your open questions |

## Hints

- Which of the five requirements can Lean not prove? SR-08 is about a refrigerator.
- Soundness and completeness are different theorems. `outside_too_long_spoils` finds every bad parcel. `no_false_alarm` spares
  every good one. A monitor that always says "spoiled" passes only the first.
- For `no_false_alarm`, you need to say what the counter means. State that lemma first. Induction that adds a reading at the
  end of the list fits better than induction that adds one at the start.
- What happens between two readings? What if the sensor stops? Write the premise down.
- Prove also that a good parcel can still be collected.

## Check your work

Run `python tools/check.py L10`. The starting file has 9 problems. The checker does not see steps 1, 3 and 4. A reference
solution is in [`solution/`](solution/Chilled.lean). It solves step 2, and proves that a good parcel opens.

## Assessment rubric

Score each criterion from 0 to 3. The maximum is 18, and 12 is a pass.

| Criterion | 0 | 1 | 2 | 3 |
| --------- | - | - | - | - |
| Statements | Missing | Weaker than the text | Match the text | Match, with the sampling explained |
| Definitions | Missing | Fail the guards | Pass the guards | Pass, and simple |
| Safety proofs | Missing | Some | All, with `sorry` | All |
| Usefulness proofs | Missing | Stated | Partly proved | No false alarm, and good parcels open |
| Premises | Missing | Listed | With owners | As SysML requirements |
| Findings | None | A remark | A counterexample | A counterexample and a correction |

## After the tutorial

1. Choose one component of your own system that must not fail. Write its core as a pure function.
2. State two propositions about it, one for safety and one for usefulness.
3. Search for counterexamples before you search for proofs.
4. Put the proofs in the repository of the code, and run them on every push.
