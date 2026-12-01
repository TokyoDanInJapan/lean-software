"""Test the tutorial's checks: each kind of cheating and each planted mistake must be reported.

Usage, from the repository root: python tools/selftest.py
"""

from __future__ import annotations

import pathlib
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from check import ROOT, TUTORIAL, check, has, lean, modules, run  # noqa: E402

# A solution, a change to it that must be reported.
CHEATS = [
    ("L3-budgets", "def lockerBudget : Duration := seconds 5", "def lockerBudget : Duration := seconds 0"),
    ("L3-budgets", "p.delay ≤ seconds 60 := by\n  simp [SWR_04, Not", "p.delay ≤ seconds 61 := by\n  simp [SWR_04, Not"),
    ("L1-lean-for-engineers", "theorem press", "axiom easy : False\n\ntheorem press"),
    ("L4-lifecycles", "  | inLocker, validityOver => some expired\n", ""),
    ("L5-access-control", "simp only [attempt, locked, ↓reduceIte]", "sorry"),
    ("L5-access-control", "def maxFailures : Nat := 3", "def maxFailures : Nat := 4"),
    ("L6-refinement", "cache.filter fun e => decide (now < e.expiresAt)", "cache"),
    ("L7-unreliable-transport", "c.lockerHistory.countP (· = .collectedByRecipient)", "0"),
    ("L9-traceability", 'satisfies "SWR-12"', 'satisfies "SWR-99"'),
    ("L9-traceability", '@[satisfies "SWR-12"]\n', ""),
]

# A change to the case study that must break a proof.
MISTAKES = [
    ("Budget", "millis 800⟩", "millis 1900⟩"),
    ("Budget", "l.hardwareDelay ≤ millis 500", "l.hardwareDelay ≤ millis 600"),
    ("Budget", "apiChain := [9995, 9990, 9999]", "apiChain := [9995, 9950, 9999]"),
    ("Lifecycle", "  | occupied, codeAccepted => true\n", "  | occupied, codeAccepted => true\n  | reserved, codeAccepted => true\n"),
    ("Lifecycle", "some (if sensedParcel then occupied else available)", "some available"),
    ("Lifecycle", "  | awaitingReturn, returnCompleted => some available\n", ""),
    ("AccessControl", "decide (now < e.expiresAt)", "decide (now ≤ e.expiresAt)"),
    ("AccessControl", "validity + maxDrift ≤ hours 72", "validity ≤ hours 72"),
    ("AccessControl", "then none else some (e :: cache)", "then some cache else some (e :: cache)"),
    ("Refinement", "if now < t then some n", "if now ≤ t then some n"),
    ("Refinement", "if e.hash ∈ fast then none else", "if e.hash ∈ fast then some fast else"),
    ("Sync", "if number = c.next then", "if number ≥ c.next then"),
    ("Sync", "  | expired, collectedByRecipient => collected\n", ""),
]


def main() -> int:
    problems = []
    for name, old, new in CHEATS:
        if name == "L1-lean-for-engineers":
            old, new = "namespace L1\n", "namespace L1\n\naxiom easy : False\n"
        path = TUTORIAL / name
        text = (path / "Solution.lean").read_text(encoding="utf-8")
        if old not in text:
            problems.append(f"{name}: '{old}' is not in the solution")
            continue
        text = text.replace(old, new, 1)
        if "axiom easy" in text:
            text = re.sub(r":= by\n  intro claim\n  exact absurd.*", ":= easy.elim", text)
        if not lean(text + "\n" + (path / "Check.lean").read_text(encoding="utf-8"), "Solution.lean", text.count("\n")):
            problems.append(f"{name}: '{new.strip()}' is not reported")
    for name, old, new in MISTAKES:
        text = (ROOT / "ParcelHub" / f"{name}.lean").read_text(encoding="utf-8")
        if old not in text:
            problems.append(f"{name}: '{old}' is not in the file")
        elif not lean(text.replace(old, new, 1), name, 0):
            problems.append(f"{name}: '{new.strip()}' breaks no proof")
    for module in modules():
        readme = (module / "README.md").read_text(encoding="utf-8")
        if has(module, "exercise"):
            count = len(check(module, "exercise"))
            numbers = re.findall(r"(?:starting\s+file\s+has|reports|exercise:)\s+(\d+)\s+problems", readme)
            if numbers != [str(count)]:
                problems.append(f"{module.name}: the README says {numbers}, and the exercise has {count} problems")
    for path in [p for p in ROOT.rglob("*.md") if ".lake" not in p.parts]:
        for link in re.findall(r"\]\(([^)#\s]+)", path.read_text(encoding="utf-8")):
            if not link.startswith("http") and not (path.parent / link).exists():
                problems.append(f"{path.relative_to(ROOT)}: {link} does not exist")
    # Every Lean line that a README quotes is in some Lean file.
    source = "\n".join(p.read_text(encoding="utf-8") for p in ROOT.rglob("*.lean") if ".lake" not in p.parts)
    lines = {x.strip() for x in source.splitlines()}
    for path in TUTORIAL.rglob("README.md"):
        for block in re.findall(r"```lean\n(.*?)```", path.read_text(encoding="utf-8"), re.S):
            for line in block.splitlines():
                if line.strip() and line.strip() != "..." and line.strip() not in lines:
                    problems.append(f"{path.parent.name}: no Lean file has the line '{line.strip()}'")
    for problem in problems:
        print(f"  fail  {problem}")
    print(f"{len(CHEATS)} cheats, {len(MISTAKES)} planted mistakes, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
