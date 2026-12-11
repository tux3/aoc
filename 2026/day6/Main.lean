import Lib
import Std.Data.HashSet

def p1 (g : Graph) : Nat := Id.run do
  let (maxX, maxY) := g.coords.valuesIter.fold (fun (mx, my) (x,y) =>
    (max mx x, max my y)
  ) (0,0)
  g.coords.toList.find? (fun (k, x, y) => (x, y) == (maxX/2, maxY/2)) |>.get!.fst

def p2 (g : Graph) : IO (Int × Int) := do
  let new1 : (Int × Int) := (47, 30)
  let new2 : (Int × Int) := (29, 59)
  let new3 : (Int × Int) := (56, 35)
  let old1 : (Int × Int) := g.coords.get! 1 |>.map Int.ofNat Int.ofNat
  let old2 := g.coords.get! 2 |>.map Int.ofNat Int.ofNat
  let old3 := g.coords.get! 3 |>.map Int.ofNat Int.ofNat

  let new12 := (new2.fst - new1.fst, new2.snd - new1.snd)
  let new13 := (new3.fst - new1.fst, new3.snd - new1.snd)
  let old12 := (old2.fst - old1.fst, old2.snd - old1.snd)
  let old13 := (old3.fst - old1.fst, old3.snd - old1.snd)

  IO.println s!"New: {new12} {new13}"
  IO.println s!"Old: {old12} {old13}"

  -- I got lucky, and my axes were already aligned!?
  -- Lazyness wins today :3
  assert! new12 == old12
  assert! new13 == old13

  let old2026 : (Int × Int) := g.coords.get! 2026 |>.map Int.ofNat Int.ofNat
  let new2026 := (old2026.fst - old1.fst + new1.fst, old2026.snd - old1.snd + new1.snd)
  pure new2026

def main : IO Unit := do
  let some sample := ← Graph.parse (← IO.FS.readFile "sample") | throw (IO.userError "failed to parse")
  let some input := ← Graph.parse (← IO.FS.readFile "input") | throw (IO.userError "failed to parse")

  IO.println s!"sample:\n{sample.draw}"
  IO.println s!"input:\n{input.draw}"

  IO.println s!"p1 sample: {p1 sample}"
  IO.println s!"p1 input: {p1 input}"
  IO.println ""
  IO.println s!"p2 input: {← p2 input}"
