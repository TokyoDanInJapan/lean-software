# L0: Set up Lean and prove a first theorem

This module installs Lean, builds the case study, and proves a first theorem. It takes about 45 minutes, most of it the
download.

## Learning objectives

After this module, you can:

- Build the proofs of the repository and check an exercise.
- See the goals of a proof in the editor.
- Tell an error from an unfinished proof.

## Step 1: Get the tutorial

Fork [the repository](https://github.com/TokyoDanInJapan/lean-software) on GitHub. Then clone your fork and make a branch:

```bash
git clone https://github.com/<your-github-name>/lean-software.git
cd lean-software
git switch -c exercises/<your-name>
```

## Step 2: Install Lean

[elan](https://github.com/leanprover/elan) installs the Lean version that the repository names in `lean-toolchain`:

```bash
curl https://elan.lean-lang.org/elan-init.sh -sSf | sh
lake build
```

Read a script from the internet before you run it, or install elan with your package manager. Lean 4.36.0 needs about 3 GB
of disk space.

Install VS Code and the **Lean 4** extension (`leanprover.lean4`), and open the repository folder. The checker also needs
Python 3.12 or later.

## Step 3: Read a first file

Open [`Example.lean`](Example.lean):

```lean
def free (total booked : Nat) : Nat := total - booked

#guard free 20 5 = 15

theorem free_le_total (total booked : Nat) : free total booked ≤ total := by
  unfold free
  omega
```

- `def` defines a function.
- `#guard` is a test of one case. It runs when Lean reads the file.
- `theorem` states a proposition, and the text after `:= by` proves it. This one covers every pair of numbers.

Put the cursor after `unfold free`. The **Lean Infoview** shows the goal:

```text
total booked : Nat
⊢ total - booked ≤ total
```

The line with `⊢` is what is left to prove. `omega` decides goals about whole numbers with addition and order.

## Step 4: See a mistake

Change `≤ total` to `< total`. Lean reports:

```text
Example.lean:14:2: error: omega could not prove the goal:
a possible counterexample may satisfy the constraints
  a ≥ 0
  a ≥ 0
where
 a := ↑total
```

The claim is false when nothing is booked, because the two sides are then equal. `omega` describes the cases that it could not
rule out, and you find the concrete one. Undo the change.

## Step 5: Check the exercise

```bash
python tools/check.py L0
```

```text
  fail  Check.lean: L0.free_zero is not proved: it uses sorry
  fail  Check.lean: L0.free_succ is not proved: it uses sorry
FAIL  L0-setup, exercise: 2 problems
```

`sorry` stands for a proof that is missing. Lean accepts it with a warning, so that you can work on one part at a time. The
checker does not accept it.

## Exercise

Complete [`Exercise.lean`](Exercise.lean), commit it and push your branch. Enable workflows in the **Actions** tab of your
fork once. The workflow then checks the exercises that your branch changes. The solution is in
[`Solution.lean`](Solution.lean).

## Common mistakes

- A file opened alone. Open the repository folder, so that `import ParcelHub` is found.
- A subtraction that goes below zero. In `Nat`, `3 - 5` is `0`.
