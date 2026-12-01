import ParcelHub.Lifecycle

/-!
# The oracle (module L8)

Reads one trace on each line, such as `bookingConfirmed:0 faultDetected:1`, and prints the
states that the corrected lifecycle goes through. The number says whether the sensor sees a
parcel. `step'` is the function that the theorems are about.
-/

open ParcelHub.Lifecycle

def readEvent (word : String) : Option (Event × Bool) :=
  match word.splitOn ":" with
  | [name, sensed] => do
    let e ← Event.all.find? fun e => ((toString (repr e)).splitOn ".").getLast? == some name
    return (e, sensed == "1")
  | _ => none

def nameOf (s : State) : String := ((toString (repr s)).splitOn ".").getLastD ""

/-- An event that a state does not accept changes nothing. -/
def run (s : State) : List (Event × Bool) → List State
  | [] => []
  | (e, sensed) :: rest =>
    let t := (step' s e sensed).getD s
    t :: run t rest

/-- The state after a whole trace is the last state that `run` prints. -/
def main : IO UInt32 := do
  let stdin ← IO.getStdin
  let mut line ← stdin.getLine
  while !line.isEmpty do
    let words := line.trimAscii.toString.splitOn " " |>.filter (!·.isEmpty)
    match words.mapM readEvent with
    | some events => IO.println (" ".intercalate ((run .available events).map nameOf))
    | none =>
      IO.eprintln s!"cannot read: {line.trimAscii}"
      return 1
    line ← stdin.getLine
  return 0
