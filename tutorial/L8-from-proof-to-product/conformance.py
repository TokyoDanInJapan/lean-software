"""Compare a firmware with the oracle, which Lean compiled from the proved lifecycle.

Usage, from the repository root:

    lake build oracle
    python tutorial/L8-from-proof-to-product/conformance.py --firmware FILE

Every trace of up to three events is compared, and 500 random traces of 60 events. The
exit status is 1 if the two disagree.
"""

from __future__ import annotations

import argparse
import importlib.util
import itertools
import pathlib
import random
import subprocess
import sys

sys.dont_write_bytecode = True
ROOT = pathlib.Path(__file__).resolve().parents[2]
EVENTS = ("bookingConfirmed", "faultDetected", "courierAuthenticated", "reservationTimeout", "doorClosed",
          "codeAccepted", "codeExpired", "returnCompleted", "maintenanceCompleted")


def traces():
    steps = list(itertools.product(EVENTS, (0, 1)))
    for length in (1, 2, 3):
        yield from itertools.product(steps, repeat=length)
    source = random.Random(1)
    for _ in range(500):
        yield tuple(source.choice(steps) for _ in range(60))


def main() -> int:
    parser = argparse.ArgumentParser(description="Compare a firmware with the oracle.")
    parser.add_argument("--firmware", type=pathlib.Path, required=True)
    args = parser.parse_args()
    spec = importlib.util.spec_from_file_location("firmware", args.firmware)
    firmware = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(firmware)
    cases = list(traces())
    text = "".join(" ".join(f"{e}:{s}" for e, s in case) + "\n" for case in cases)
    oracle = subprocess.run([ROOT / ".lake/build/bin/oracle"], input=text, capture_output=True, text=True, check=True)
    answers = oracle.stdout.splitlines()
    assert len(answers) == len(cases)
    wrong = {}
    for case, answer in zip(cases, answers):
        state = "available"
        for (event, sensed), expected in zip(case, answer.split()):
            found = firmware.step(state, event, bool(sensed))
            if found != expected:
                wrong.setdefault((state, event, sensed), (found, expected))
            state = expected
    for (state, event, sensed), (found, expected) in sorted(wrong.items()):
        print(f"  {state}, {event}, parcel {'seen' if sensed else 'not seen'}: the firmware goes to {found}, "
              f"the oracle to {expected}")
    print(f"{len(cases)} traces, {len(wrong)} disagreements")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
