import Std.Data.HashMap

abbrev EdgeMap := Std.HashMap Nat (List Nat)

structure Graph where
  edges : EdgeMap
  coords : Std.HashMap Nat (Nat × Nat)
  atCoord : Std.HashMap (Nat × Nat) Nat

instance : ToString EdgeMap where
  toString (edges : EdgeMap) : String :=
  String.intercalate "\n" <| edges.toList.map (fun (k,v) =>
    let vals := String.intercalate "," <| v.map ToString.toString
    s!"{k}-{vals}"
  )

instance : ToString Graph where
  toString (g : Graph) : String := (ToString.toString g.edges) ++
      s!"\n{g.coords.toList}"

def Graph.draw (g : Graph) : String := Id.run do
  let (maxX, maxY) := g.coords.valuesIter.fold (fun (mx, my) (x,y) =>
    (max mx x, max my y)
  ) (0,0)
  let mut s := ""
  for y in [:maxY+1] do
    let mut line := #[]
    for x in [:maxX+1] do
      let mut p := ToString.toString <| g.atCoord.get! (x,y)
      if p.length < 4 then
        p := String.join (List.replicate (4 - p.length) " ") ++ p
      line := line.push p
    s := s ++ (" ".intercalate line.toList) ++ "\n"
  s

def fillCoords (edges : EdgeMap) : IO <| Std.HashMap Nat (Nat × Nat) := do
  let mut coords := default
  let leastConnected := edges.toList.mergeSort (fun (_,v1) (_,v2) => v1.length < v2.length)
  let (startCorner, startVals) :: _ := leastConnected | return default

  -- Arbitrarily pick an x and y axis
  -- TODO: Could make this generic over number of dimensions, maybe?
  coords := coords.insert startCorner (0,0)
  assert! startVals.length == 2
  coords := coords.insert startVals[0]! (1,0)
  coords := coords.insert startVals[1]! (0,1)

  let findNeighCoord (start target : Nat) (coords : Std.HashMap Nat (Nat × Nat)) : Option (Nat × Nat) := do
    let startPos ← coords.get? start
    let neighs := edges.get! start
    for n in neighs do
      for n2 in edges.get! n do
        if !(edges.get! n2 |>.contains target) then
          continue
        if let some pos := coords.get? n2 then
          if pos != startPos then
            return pos
    none

  let mut toVisit := startVals
  while let cur :: nextVisits := toVisit do
    toVisit := nextVisits
    let vals := edges.get! cur
    let (x,y) := coords.get! cur
    -- TODO: Insert coords of neighbors, add unvisited neighs
    for val in vals do
      if coords.contains val
        then continue
      toVisit := toVisit.append [val]
      if let some (nx, ny) := findNeighCoord cur val coords then
        -- We move from 0,0 outwards, so this is a diagonal
        coords := coords.insert val (max x nx, max y ny)
      else if x != y then
        -- This doesn't share a neighbor, so we're moving along our main axis
        if x > y then
          coords := coords.insert val (x+1, y)
        else
          coords := coords.insert val (x, y+1)

  pure coords

def Graph.parse (s : String.Slice) : OptionT IO Graph := do
  let mut edges : EdgeMap := default
  for l in s.lines do
    let [kStr, valsStr] := l.split "-" |>.toList | failure
    let some k := kStr.toNat? | failure
    let vals ← valsStr.split "," |>.mapM (OptionT.mk <| pure ·.toNat?) |>.toList
    edges := edges.insert k ((edges.getD k []).append vals)
    for v in vals do
      edges := edges.insert v ((edges.getD v []).insert k)
  let coords := ← fillCoords edges
  let atCoord := Std.HashMap.ofList <| coords.toList.map (fun (k,v) => (v,k))
  let g : Graph := ⟨ edges, coords, atCoord ⟩
  pure g
