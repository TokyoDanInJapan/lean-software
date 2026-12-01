import Lean

/-!
# Trace links between theorems and SysML requirements (module L9)

`@[satisfies "SR-04"]` records that a theorem concludes what a requirement asks for, and
`@[assumes "SWR-02"]` that it has a requirement as a premise. A premise that nothing
satisfies must be checked in another way, such as a test or a measurement. `#assert_proved` refuses a theorem that is unfinished or that trusts something
other than Lean's three standard axioms. `#trace_report` compares the links with
the requirements of the SysML files.
-/

open Lean Elab Command

namespace ParcelHub

inductive LinkKind where
  | satisfies | assumes
  deriving BEq, Inhabited

/-- A link from a theorem to a requirement. -/
structure Link where
  kind : LinkKind
  requirement : String
  theoremName : Name
  deriving Inhabited

initialize linkExtension : SimplePersistentEnvExtension Link (Array Link) ←
  registerSimplePersistentEnvExtension {
    addEntryFn := Array.push
    addImportedFn := fun imported => imported.foldl (· ++ ·) #[]
  }

/-- `@[satisfies "SR-04"] theorem ...` -/
syntax (name := satisfies) "satisfies" str : attr

/-- `@[assumes "SWR-02"] theorem ...` -/
syntax (name := assumes) "assumes" str : attr

def addLink (kind : LinkKind) (id : String) (declaration : Name) : AttrM Unit :=
  modifyEnv fun env => linkExtension.addEntry env ⟨kind, id, declaration⟩

initialize registerBuiltinAttribute {
  name := `satisfies
  descr := "the theorem concludes what a SysML requirement asks for"
  add := fun declaration stx _ => do
    let `(attr| satisfies $id:str) := stx | throwError "write @[satisfies \"SR-04\"]"
    addLink .satisfies id.getString declaration
}

initialize registerBuiltinAttribute {
  name := `assumes
  descr := "the theorem has a SysML requirement as a premise"
  add := fun declaration stx _ => do
    let `(attr| assumes $id:str) := stx | throwError "write @[assumes \"SWR-02\"]"
    addLink .assumes id.getString declaration
}

/-- The axioms that Lean itself is built on. -/
def standardAxioms : List Name := [``propext, ``Classical.choice, ``Quot.sound]

/-- The axioms of a theorem that are not standard. An unfinished proof uses `sorryAx`. -/
def extraAxioms (theoremName : Name) : CommandElabM (Array Name) := do
  let used ← liftCoreM <| collectAxioms theoremName
  return used.filter (!standardAxioms.contains ·)

/-- Fails if the theorem is unfinished, or rests on an axiom that is not standard. -/
elab "#assert_proved " id:ident : command => do
  let theoremName ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo id
  let extra ← extraAxioms theoremName
  if extra.contains ``sorryAx then
    throwErrorAt id "{theoremName} is not proved: it uses sorry"
  if !extra.isEmpty then
    throwErrorAt id "{theoremName} rests on {extra.toList}"

/-- The identifiers of the requirement definitions in a SysML file. -/
def requirementIds (text : String) : List String :=
  (text.splitOn "requirement def <'").drop 1 |>.filterMap fun rest =>
    (rest.splitOn "'>").head?

/-- `#trace_report "a.sysml" "b.sysml"` prints the theorems behind each requirement. It fails
if a link names a requirement that no file defines, or if a theorem is not proved. -/
elab "#trace_report " files:str+ : command => do
  let mut ids : Array String := #[]
  for file in files do
    let text ← IO.FS.readFile file.getString
    ids := ids ++ requirementIds text
  let links := linkExtension.getState (← getEnv)
  let mut problems : Array String := #[]
  for link in links do
    unless ids.contains link.requirement do
      problems := problems.push s!"{link.theoremName}: no SysML file defines {link.requirement}"
    let extra ← extraAxioms link.theoremName
    unless extra.isEmpty do
      problems := problems.push s!"{link.theoremName} is not proved: it rests on {extra.toList}"
  let names (kind : LinkKind) (id : String) := links.filterMap fun l =>
    if l.kind == kind && l.requirement == id then
      some (l.theoremName.replacePrefix `ParcelHub .anonymous).toString else none
  let mut rows : Array String := #[]
  for id in ids do
    let proved := names .satisfies id
    let premise := names .assumes id
    let text := ", ".intercalate proved.toList ++
      (if premise.isEmpty then "" else
        (if proved.isEmpty then "PREMISE of " else " | premise of ") ++ ", ".intercalate premise.toList)
    rows := rows.push s!"{id.pushn ' ' (8 - id.length)}{if text.isEmpty then "-" else text}"
  let covered := ids.filter fun id => !(names .satisfies id).isEmpty
  let open_ := ids.filter fun id => (names .satisfies id).isEmpty && !(names .assumes id).isEmpty
  rows := rows.push s!"{ids.size} requirements, {covered.size} with a theorem, {open_.size} only assumed: {open_.toList}"
  logInfo ("\n".intercalate rows.toList)
  for problem in problems do
    logError problem

end ParcelHub
