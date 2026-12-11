import Lib
import Std.Data.HashSet

abbrev Cache := Std.HashMap String (Option Off)

/-
Absolutely hardcoding this pattern, it's fine!
BETWEEN_SRC = (A + B) / 2
A is offA from X
B is offB from Y
BETWEEN_DST = (X + Y) / 2
This could return a list of matches, but we probably just need one
-/
def findShiftedBetween (imap : InstrMap) (a b : String) : List (String × Off × Off) := Id.run do
  let mut shifts := []
  -- Look for a matching Between from branch a
  let mut aRefPivots : Std.HashMap (String × String) (String × Off) := default
  for aOp in imap.get! a do
    if let Op.rel rela aOff := aOp then
      for relaOp in imap.get! rela do
        if let Op.mirror pivot side := relaOp then
          aRefPivots := aRefPivots.insert (pivot, side) (rela, aOff)

  -- See if we find the same one from branch b
  for bOp in imap.get! b do
    if let Op.rel relb bOff := bOp then
      for relbOp in imap.get! relb do
        if let Op.mirror pivot side := relbOp then
          if let some (rela, aOff) := aRefPivots.get? (pivot, relb) then
            if rela == side then
              shifts := (pivot, aOff, bOff) :: shifts
  shifts

partial def p1Rec (imap : InstrMap) (pending : Std.HashSet String) (iname : String)
    : OptionT (StateT Cache IO) (Int × Int) := do
  if let some cachedRes := (← get).get? iname then
    if let some success := cachedRes then
      return success

  let ops := imap.get! iname
  let pending := pending.insert iname

  let startCache := ← get
  let instrCost (name : String) : Nat :=
    if startCache.contains name then 0
    else if pending.contains name then 99
    else 1
  let opCost (op : Op) : Nat := match op with
    | Op.at _ => 0
    | Op.rel relName _ => instrCost relName
    | Op.between a b => instrCost a + instrCost b
    | Op.mirror pivot relName => instrCost pivot + instrCost relName

  let sortedOps := ops.toList.mergeSort (fun a b => opCost a < opCost b)
  --IO.println s!"Trying: {iname}, {sortedOps}"

  for op in sortedOps do
    let mut posOpt : Option (Int × Int)  := none
    match op with
    | Op.at (pos : Int × Int) => posOpt := some pos
    | Op.rel relName (offX, offY) =>
      if pending.contains relName then
        continue
      let relPosOpt : Option (Int × Int) ← OptionT.lift (p1Rec imap pending relName).run
      let some relPos := relPosOpt | continue
      posOpt := some (relPos.fst + offX, relPos.snd + offY)
    | Op.between a b =>
      if pending.contains a || pending.contains b then
        continue

      -- Fun special case! Is this between is a translation of another between?
      for (pivot, aOff, bOff) in findShiftedBetween imap a b do
        if !pending.contains pivot then
          --IO.println s!"> Trying shifted pivot: {iname} -> {pivot} ({aOff}, {bOff})"
          let pivotPosOpt : Option (Int × Int) ← OptionT.lift (p1Rec imap pending pivot).run
          if let some pivotPos := pivotPosOpt then
            let twicePivot := addProd pivotPos pivotPos
            let sumPos := addProd (addProd twicePivot aOff) bOff
            let pos := (sumPos.fst / 2, sumPos.snd / 2)
            modify (·.insert iname pos)
            --IO.println s!"< Shifted pivot solved: {iname} -> {pivot} : {pos}"
            return pos

      let aPosOpt : Option (Int × Int) ← OptionT.lift (p1Rec imap pending a).run
      let some aPos := aPosOpt | continue
      let bPosOpt : Option (Int × Int) ← OptionT.lift (p1Rec imap pending b).run
      let some bPos := bPosOpt | continue
      posOpt := some ((aPos.fst + bPos.fst) / 2, (aPos.snd + bPos.snd) / 2)
    | Op.mirror pivot relName =>
      if pending.contains pivot || pending.contains relName then
        continue
      let pivPosOpt : Option (Int × Int) ← OptionT.lift (p1Rec imap pending pivot).run
      let some pivPos := pivPosOpt | continue
      let relPosOpt : Option (Int × Int) ← OptionT.lift (p1Rec imap pending relName).run
      let some relPos := relPosOpt | continue
      posOpt := some (2 * pivPos.fst - relPos.fst, 2 * pivPos.snd - relPos.snd)
    if let some pos := posOpt then
      modify (·.insert iname pos)
      return pos

  --IO.println s!"Fail: {iname} {ops.toList}"
  modify (·.insert iname none)
  failure

def solve (imap : InstrMap) (root : String) : OptionT IO (Int × Int) := do
  let (resOpt, _) := ← (p1Rec imap default root).run.run default
  let some res := resOpt | failure
  pure res

def main : IO Unit := do
  let mut some sample := (← parse (← IO.FS.readFile "sample")) | throw (IO.userError "failed to parse")
  sample := ← simplify sample
  let mut some input := (← parse (← IO.FS.readFile "input")) | throw (IO.userError "failed to parse")
  input := ← simplify input

  IO.println s!"p1 sample: {← solve sample "SHOVEL"}"
  IO.println s!"p1 input: {← solve input "SHOVEL"}"
  IO.println ""
  IO.println s!"p2 input: {← solve input "X"}"
