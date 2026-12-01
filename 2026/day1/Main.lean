import Day1
import Std.Data.HashMap.Basic

def argCmp {α: Type} [BEq α] [Hashable α] (m : Std.HashMap α Nat) (cmp: Nat -> Nat -> Bool): Option α :=
  let cmpByVal := fun k1 k2 => if cmp (m.get! k1) (m.get! k2) then k1 else k2
  m.keys.foldl (fun argKey (key : α) => argKey.elim key (cmpByVal key ·)) none

def mulExtremums (l : List Nat) (cmp: Nat -> Nat -> Bool) (nFactors : Nat) : Option Nat := do
  let mut m : Std.HashMap Nat Nat := .emptyWithCapacity l.length
  m := l.foldl (·.alter · (·.map Nat.succ <|> some 1)) m
  let mut prod := 1
  for _ in [:nFactors] do
    let arg ← argCmp m cmp
    prod := prod * arg
    m := m.erase arg
  pure prod

def p1 (l : List Nat) : Option Nat := mulExtremums l (· > ·) 3
def p2 (l : List Nat) : Option Nat := mulExtremums l (· < ·) 3

def main : IO Unit := do
  let sample := (← IO.FS.readFile "sample").lines.map (·.toNat!) |>.toList
  let input := (← IO.FS.readFile "input").lines.map (·.toNat!) |>.toList

  IO.println s!"p1 sample: {p1 sample}"
  IO.println s!"p1: {p1 input}"

  IO.println s!"p2 sample: {p2 sample}"
  IO.println s!"p2: {p2 input}"
