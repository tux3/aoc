import Lib
import Std.Data.HashMap.Basic

def parse (s : String) : Option (List Waypoint) :=
  s.chars.mapM (Waypoint.ofChar?) |>.toList

def p1 (l : List Waypoint) : Nat :=
  let (_wEnd, dist) := l.foldl (fun (cur,d) next => (next, d + cur.dist next)) (Waypoint.r, 0)
  dist

def p2NextColor (cur : Waypoint) (counts : Vector Nat 6) : (Nat × Waypoint × Vector Nat 6) := Id.run do
  for i in [:Waypoint.N] do
    let nextIdx := ⟨((cur.toNat + Waypoint.N - i) % Waypoint.N), by unfold Waypoint.N; omega ⟩
    let next := Waypoint.ofFin nextIdx
    let count := counts.get nextIdx
    if counts.get nextIdx > 0 then
      let counts := counts.set nextIdx 0
      return (count, next, counts)
  (0, cur, counts)

def p2 (l : List Waypoint) : Nat × List Waypoint := Id.run do
  let mut counts := Waypoint.rainbow.map (fun tgt => l.foldl (fun n w => n + (w == tgt).toNat) 0)
  let mut dist : Nat := 0
  let mut cur := Waypoint.r
  let mut sorted : List Waypoint := []
  for _ in [:Waypoint.N] do
    let (nCount, nCur, nCounts) := p2NextColor cur counts
    if nCount == 0 then break
    dist := dist + (cur.dist nCur) + (Waypoint.N * (nCount - 1))
    sorted := sorted.append (List.replicate nCount nCur)
    cur := nCur
    counts := nCounts
  (dist, sorted)

def main : IO Unit := do
  let some sample := (← IO.FS.readFile "sample").chars.mapM (Waypoint.ofChar?) |>.toList
    | throw (IO.userError "failed to parse sample")
  let some input := (← IO.FS.readFile "input").chars.mapM (Waypoint.ofChar?) |>.toList
    | throw (IO.userError "failed to parse input")

  IO.println s!"p1 sample: {p1 sample}"
  IO.println s!"p1 roygbv: {p1 (parse "roygbv").get!}"
  IO.println s!"p1 vbgyor: {p1 (parse "vbgyor").get!}"
  IO.println s!"p1 vvvvvv: {p1 (parse "vvvvvv").get!}"
  IO.println s!"p1 input: {p1 input}"
  IO.println ""
  IO.println s!"p2 rybryb: {p2 (parse "rybryb").get!}"
  IO.println s!"p2 vrvbvg: {p2 (parse "vrvbvg").get!}"
  IO.println s!"p2 groovyyoyo: {p2 (parse "groovyyoyo").get!}"
  IO.println s!"p2 roygbvroygbvroygbv: {p2 (parse "roygbvroygbvroygbv").get!}"
  IO.println s!"p2 input: {p2 input}"
