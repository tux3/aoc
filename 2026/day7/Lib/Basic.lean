import Std.Data.HashMap

inductive Op where
  | at (pos : Int × Int)
  | rel (name : String) (off : Int × Int)
  | between (name1 name2 : String)
  | mirror (pivot name : String)
deriving Inhabited, BEq, Hashable

structure Instr where
  name : String
  ops : Std.HashSet Op
deriving Inhabited, BEq

abbrev InstrMap := Std.HashMap String (Std.HashSet Op)

abbrev Off := Int × Int

instance : ToString Op where
  toString op := match op with
  | .at (pos : Int × Int) => s!"is at {pos}"
  | .rel name off => s!"is {off} from {name}"
  | .between a b => s!"is between {a} and {b}"
  | .mirror pivot name => s!"is mirroring {name} around {pivot}"

instance : ToString Instr where
  toString i := s!"{i.name} {i.ops.toList}"

def addProd (a b : (Int × Int)) : (Int × Int) := (a.fst + b.fst, a.snd + b.snd)

def parseInstr (l : String.Slice) : Option Instr := do
  let name := (← l.split " " |>.first?).toString
  if let some pos := l.find? " is at " then
    let [sx, sy] := l.sliceFrom pos |>.drop " is at ".length |>.split "," |>.toList | failure
    return ⟨ name, Std.HashSet.ofList [Op.at (← sx.toInt?, ← sy.toInt?)] ⟩
  else if let some pos := l.find? " is between " then
    let [a, b] := l.sliceFrom pos |>.drop " is between ".length |>.split " and " |>.toList | failure
    return ⟨ name, Std.HashSet.ofList [Op.between a.toString b.toString] ⟩
  else
    let isPos ← l.find? " is "
    let fromPos ← l.find? " from "
    let relName := l.sliceFrom (fromPos.nextn " from ".length) |>.toString
    let coordSlice := l.slice! (isPos.nextn " is ".length) fromPos
    let [sx, sy] := coordSlice.split "," |>.toList | failure
    let op := Op.rel relName (← sx.dropPrefix "+"|>.toInt?, ← sy.dropPrefix "+"|>.toInt?)
    return ⟨ name, Std.HashSet.ofList [op] ⟩

def insertInstr (imap : InstrMap) (i : Instr) : InstrMap :=
  imap.alter i.name (fun opt =>
    if let some ops := opt then
      ops.union i.ops
    else
      i.ops
  )

def parse (s : String.Slice) : OptionT IO InstrMap := do
  let mut instrs : InstrMap := default
  for l in s.lines do
    let some newInstr := parseInstr l | failure
    instrs := insertInstr instrs newInstr
    let [op] := newInstr.ops.toList | failure
    if let Op.rel relName off := op then
      let revOp := Std.HashSet.ofList [Op.rel newInstr.name (-off.fst, -off.snd)]
      instrs := insertInstr instrs ⟨ relName, revOp ⟩
  return instrs

def mergeEqual (imap : InstrMap) (a b : String) : InstrMap := Id.run do
  if a == b then return imap
  if !imap.contains a || !imap.contains b then
    if !(imap.contains (a++b) || imap.contains (b++a)) then
      return panic s!"mergeEqual failed: {a}++{b} {imap.keys}"
    assert! imap.contains (a++b) || imap.contains (b++a)
    return imap
  let updateName (s : String) : String :=
    if s == a || s == b then a++b else s
  let updateOp : Op → Op
  | .at pos => Op.at pos
  | .rel name off => .rel (updateName name) off
  | .between x y => .between (updateName x) (updateName y)
  | .mirror pivot name => .mirror (updateName pivot) (updateName name)

  let abVal := Std.HashSet.ofList (imap.get! a |>.toList.append (imap.get! b |>.toList))

  imap.erase a
    |>.erase b
    |>.insert (a++b) abVal
    |>.map (fun _ ops => Std.HashSet.ofList <| ops.toList.map updateOp)

def mergedName (map : Std.HashMap String String) (n : String) : String := Id.run do
    let mut res := n
    while true do
      if let some merged := map.get? res then
        res := merged
      else break
    res

def restoreMergedNames (imap : InstrMap) (mergeMap : Std.HashMap String String) : InstrMap := Id.run do
  let mut finalMergeMap : Std.HashMap String String := default
  let mut targets := Std.HashSet.ofList mergeMap.values
  for k in mergeMap.keys do
    if targets.contains k then continue
    finalMergeMap := finalMergeMap.insert k (mergedName mergeMap k)
  let mut imap := imap
  for (k, v) in finalMergeMap do
    assert! !imap.contains k
    imap := imap.insert k (Std.HashSet.ofList [Op.rel v (0,0)])
  imap

def simplify (imap : InstrMap) : IO InstrMap := do
  -- Some names may be referrenced only indirectly
  let allNameRefs := Std.HashSet.emptyWithCapacity (imap.size) |>.insertMany
    (imap.values.flatMap (fun ops => ops.toList.flatMap (fun op => match op with
    | Op.at _ => []
    | Op.rel name _ => [name]
    | Op.between a b => [a, b]
    | Op.mirror pivot name => [pivot, name]
  )))
  let mut imap := imap
  for ref in allNameRefs do
    imap := imap.insertIfNew ref default

  let mut mergeMap : Std.HashMap String String := default

  -- If A is at the same offset from B and C, then B=C
  for name in imap.keys do
    let mut offMap : Std.HashMap (Int×Int) String := default
    if mergeMap.contains name then
      continue
    for op in imap.get! name do
      let Op.rel relName off := op | continue
      let relName := mergedName mergeMap relName
      if off == (0, 0) then
        mergeMap := mergeMap.insert name (name++relName) |>.insert relName (name++relName)
        imap := mergeEqual imap name relName
      else if let some other := offMap.get? off then
        mergeMap := mergeMap.insert other (other++relName) |>.insert relName (other++relName)
        imap := mergeEqual imap other relName
      offMap := offMap.insert off relName

  -- Two between that share one name imply the other name are equal
  -- (Actually this could miss some transitive eqs, but good enough)
  for name in imap.keys do
    let mut betweenMap : Std.HashMap String String := default
    if mergeMap.contains name then
      continue
    for op in imap.get! name do
      let Op.between a b := op | continue
      let a := mergedName mergeMap a
      let b := mergedName mergeMap b
      if let some other := betweenMap.get? a then
        let other := mergedName mergeMap other
        if other != b then
          mergeMap := mergeMap.insert other (other++b) |>.insert b (other++b)
          imap := mergeEqual imap other b
      if let some other := betweenMap.get? b then
        let other := mergedName mergeMap other
        if other != a then
          mergeMap := mergeMap.insert other (other++a) |>.insert a (other++a)
          imap := mergeEqual imap other a
      betweenMap := betweenMap.insert a b
      betweenMap := betweenMap.insert b a

  imap := restoreMergedNames imap mergeMap

  -- Each between also generates two mirror: x = (a+b)/2 => a = x + (x-b)
  for (name, ops) in imap do
    for op in ops do
      let Op.between a b := op | continue
      imap := insertInstr imap ⟨ a, Std.HashSet.ofList [Op.mirror name b] ⟩
      imap := insertInstr imap ⟨ b, Std.HashSet.ofList [Op.mirror name a] ⟩

  -- Two mirrors that share one name in turn also imply equality
  for name in imap.keys do
    let mut mirrorMap : Std.HashMap String String := default
    if mergeMap.contains name then
      continue
    for op in imap.get! name do
      let Op.mirror a b := op | continue
      let a := mergedName mergeMap a
      let b := mergedName mergeMap b
      if let some other := mirrorMap.get? a then
        let other := mergedName mergeMap other
        if other != b then
          mergeMap := mergeMap.insert other (other++b) |>.insert b (other++b)
          imap := mergeEqual imap other b
      if let some other := mirrorMap.get? b then
        let other := mergedName mergeMap other
        if other != a then
          mergeMap := mergeMap.insert other (other++a) |>.insert a (other++a)
          imap := mergeEqual imap other a
      mirrorMap := mirrorMap.insert a b
      mirrorMap := mirrorMap.insert b a

  pure imap
