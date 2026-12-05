import Lib
import Std.Data.HashSet

abbrev NatSet := Std.HashSet Nat

def newReachable (ops : List Op) (all lastNew : NatSet) :  NatSet := Id.run do
  let mut new : Std.HashSet Nat := default
  for n in lastNew do
    for op in ops do
      let r := op.apply n
      if !all.contains r && r <= 9999 then
        new := new.insert r
  new

def p1 (ops : List Op) : IO Nat := do
  let mut newReach := {0}
  let mut allReach := newReach
  for i in [:3] do -- :3
    newReach := newReachable ops allReach newReach
    allReach := allReach.union newReach
    IO.println s!"Newly reachable in {i+1} step: {newReach.toList}"
  pure allReach.toList.sum

def p2 (ops : List Op) : IO Nat := do
  let mut newReach := {0}
  let mut allReach := newReach
  while !newReach.isEmpty do
    newReach := newReachable ops allReach newReach
    allReach := allReach.union newReach
  pure allReach.toList.sum

def main : IO Unit := do
  let some sample := parseOps (← IO.FS.readFile "sample") | throw (IO.userError "failed to parse")
  let some input := parseOps (← IO.FS.readFile "input") | throw (IO.userError "failed to parse")

  IO.println s!"p1 sample: {← p1 sample} ({sample})"
  IO.println s!"p1 input: {← p1 input} ({input})"
  IO.println ""
  IO.println s!"p2 sample: {← p2 sample}"
  IO.println s!"p2 input: {← p2 input}"
