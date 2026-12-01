"""Check the Lean files of one tutorial module, or of the whole tutorial.

Usage, from the repository root:

    python tools/check.py L3                     Check your exercise in module L3
    python tools/check.py L3 --target solution
    python tools/check.py --changed origin/main  Check the exercises that a branch changes
    python tools/check.py --course               Check the whole tutorial, as CI does

A check joins the file with the module's `Check.lean`, which states each theorem again. A
statement that was changed, a `sorry`, or an axiom that Lean does not need is a problem.
Module L8 compares two programs instead, and the capstone is a folder of Lean files.

The exit status is 0 if every check passes and 1 otherwise.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
TUTORIAL = ROOT / "tutorial"


def run(*command: str) -> subprocess.CompletedProcess:
    return subprocess.run(command, cwd=ROOT, capture_output=True, text=True)


def lean(text: str, shown: str, lines: int) -> list[str]:
    """The errors of a text. The first `lines` lines are the learner's file."""
    with tempfile.TemporaryDirectory() as folder:
        path = pathlib.Path(folder) / "Joined.lean"
        path.write_text(text, encoding="utf-8")
        result = run("lake", "env", "lean", str(path))
    problems = []
    for match in re.finditer(r"^\S*Joined\.lean:(\d+):\d+: error(?:\([^)]*\))?: (.*)$", result.stdout, re.M):
        line = int(match[1])
        place = f"{shown}:{line}" if line <= lines else "Check.lean"
        problems.append(f"{place}: {match[2]}")
    if result.returncode and not problems:
        problems.append((result.stderr or result.stdout).strip() or "Lean failed")
    return problems


def check(module: pathlib.Path, target: str) -> list[str]:
    if (module / "conformance.py").exists():
        result = run(sys.executable, str(module / "conformance.py"), "--firmware", str(module / f"{target}_firmware.py"))
        return [x.strip() for x in result.stdout.splitlines() if x.startswith("  ")] or (
            [result.stderr.strip()] if result.returncode else [])
    files = sorted((module / target).glob("*.lean")) if (module / target).is_dir() else [module / f"{target.title()}.lean"]
    if not files or not all(f.exists() for f in files):
        return [f"{module.name} has no {target}"]
    text = "\n".join(f.read_text(encoding="utf-8") for f in files)
    extra = (module / "Check.lean").read_text(encoding="utf-8") if target != "example" and (module / "Check.lean").exists() else ""
    return lean(text + "\n" + extra, files[0].name, text.count("\n") + 1)


def modules() -> list[pathlib.Path]:
    return sorted((p for p in TUTORIAL.iterdir() if p.is_dir()), key=lambda p: int(re.match(r"L(\d+)", p.name)[1]))


def has(module: pathlib.Path, target: str) -> bool:
    return any((module / x).exists() for x in (f"{target.title()}.lean", target, f"{target}_firmware.py"))


def report(name: str, problems: list[str]) -> bool:
    for problem in problems:
        print(f"  fail  {problem}")
    count = len(problems)
    print(f"FAIL  {name}: {count} problem{'s' if count > 1 else ''}" if problems else f"PASS  {name}")
    return not problems


def main() -> int:
    parser = argparse.ArgumentParser(description="Check the Lean files of the tutorial.")
    parser.add_argument("module", nargs="?")
    parser.add_argument("--target", choices=("exercise", "solution", "example"), default="exercise")
    parser.add_argument("--changed", metavar="REF")
    parser.add_argument("--course", action="store_true")
    args = parser.parse_args()
    built = run("lake", "build")
    if built.returncode:
        print(built.stdout + built.stderr)
        return 1
    ok = True
    if args.course:
        ok = report("ParcelHub, no sorry", [x for x in built.stdout.splitlines() if "sorry" in x])
        traced = run("lake", "env", "lean", "TraceReport.lean")
        ok &= report("ParcelHub, trace report", [x for x in traced.stdout.splitlines() if "error" in x])
        for module in modules():
            for target in ("example", "solution"):
                if has(module, target):
                    ok &= report(f"{module.name}, {target}", check(module, target))
            if has(module, "exercise"):
                problems = check(module, "exercise")
                if problems:
                    print(f"PASS  {module.name}, exercise: fails as it should, with {len(problems)} problems")
                else:
                    ok = report(f"{module.name}, exercise", ["the exercise starts out solved"])
    elif args.changed:
        diff = run("git", "diff", "--name-only", f"{args.changed}...HEAD").stdout.split()
        for module in modules():
            mine = [f for f in diff if f.startswith(f"tutorial/{module.name}/") and "xercise" in f]
            if mine:
                ok &= report(f"{module.name}, exercise", check(module, "exercise"))
    elif args.module:
        found = [m for m in modules() if m.name.split("-")[0].lower() == args.module.lower()]
        if not found:
            sys.exit(f"There is no module {args.module}.")
        ok = report(f"{found[0].name}, {args.target}", check(found[0], args.target))
    else:
        parser.error("give a module, --changed or --course")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
