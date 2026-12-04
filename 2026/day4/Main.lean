import Lib

def tryCodeN (s : String) (n : Nat) : Option String := Id.run do
  let mut pat := Array.replicate n '?'
  let chars := s.chars.toList
  for (i, c) in chars.mapIdx (·,·) do
    if c == '?' then
      continue
    if pat[i % n]! == c then
      continue
    else if pat[i % n]! == '?' then
      pat := pat.set! (i % n) c
    else
      return none
  some (String.ofList pat.toList)

def codeCost (s : String) : IO Nat := do
  for n in [1:s.length] do
    if let some _code := tryCodeN s n then
      --IO.println s!"{s} => {_code}"
      return n
  return s.length

def p1 (l : List String) : IO Nat := do
  l.foldlM (fun acc s => do
    let cost ← codeCost s
    pure (acc + cost)
  ) 0

def p2 (l : List String) : IO Nat :=
  codeCost <| l.foldl (· ++ ·) ""

def main : IO Unit := do
  let sample := (← IO.FS.readFile "sample").lines.toList.map (·.toString)
  let sample2 := (← IO.FS.readFile "sample2").lines.toList.map (·.toString)
  let input := (← IO.FS.readFile "input").lines.toList.map (·.toString)

  IO.println s!"p1 sample: {← p1 sample}"
  IO.println s!"p1 input: {← p1 input}"
  IO.println ""
  IO.println s!"p2 sample: {← p2 sample2}"
  IO.println s!"p2 input: {← p2 input}"
