import Lib.Sig

def countP1 (rem : Nat) (conts : List Nat) : Nat :=
  match conts with
  | [] => 0
  | c :: cs =>
    if c > rem then
      countP1 rem cs
    else if c < rem then
      (countP1 (rem - c) cs) + (countP1 rem cs)
    else
      1 + (countP1 rem cs)

def combineP2Lt (p1 p2 : (Option Nat) × Nat) : (Option Nat) × Nat :=
  let (min1, count1) := p1
  let (min2, count2) := p2
  match (min1, min2) with
  | (none, none) => (none, 0)
  | (some min1, none) => (min1, count1)
  | (none, some min2) => (min2, count2)
  | (some min1, some min2) =>
    if min1 == min2 then (min1, count1 + count2)
    else if min1 < min2 then (min1, count1)
    else (min2, count2)

def combineP2Eq (cur : Nat) (p : (Option Nat) × Nat) : (Option Nat) × Nat :=
  let (newMin, newCount) := p
  match newMin with
  | none => (cur, 1)
  | some newMin =>
    if newMin == cur then (cur, 1 + newCount)
    else (cur, 1)

-- Returns minConts × count
def countP2Rec (rem cur : Nat) (minCont : Option Nat) (conts : List Nat) : (Option Nat) × Nat :=
  match conts with
  | [] => (minCont, 0)
  | c :: cs =>
    if c > rem then
      countP2Rec rem cur minCont cs
    else if c < rem then
      combineP2Lt (countP2Rec (rem - c) (cur+1) minCont cs) (countP2Rec rem cur minCont cs)
    else combineP2Eq cur (countP2Rec rem cur minCont cs)

def countP2 (rem : Nat) (conts : List Nat) : (Option Nat) × Nat :=
  countP2Rec rem 1 none conts

def main : IO Unit := do
  let target := 150
  let conts := (← IO.FS.readFile "../input").lines.map (·.toNat!)
    |>.toList.mergeSort.reverse

  IO.println s!"countP1 (sample): {countP1 25 [20, 15, 10, 5, 5]}"
  IO.println s!"countP1: {countP1 target conts}"

  IO.println s!"countP2 (sample): {countP2 25 [20, 15, 10, 5, 5]}"
  IO.println s!"countP2: {countP2 target conts}"
