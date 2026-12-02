
structure Grid where
  size : Nat
  rows : Vector (Vector Bool size) size

instance : ToString Grid where
  toString g := g.rows.foldl (fun s row =>
    s ++ (row.foldl (fun (s : String) (b : Bool) => s ++ (if b then  "#" else ".")) "") ++ "\n"
  ) ""

namespace Grid

def parseP1 (str : String) : Option Grid := do
  let vecLines ← str.lines.toArray.toVector.mapM (fun strLine =>
    strLine.chars.toArray.mapM (fun c => match c with
      | '#' => some true
      | '.' => some false
      | _ => none
    )
  )
  let rows ← vecLines.mapM (fun line => do
    let lineVec := line.toVector
    let Decidable.isTrue h := decEq lineVec.size vecLines.size | none
    some (lineVec.cast h)
  )
  pure ⟨ vecLines.size, rows ⟩

def parseP2 (str : String) : Option Grid := do
  let g ← parseP1 str
  let rows := g.rows.mapIdx (fun y row => row.mapIdx (fun x b =>
    if (x == 0 || x == g.size - 1) && (y == 0 || y == g.size - 1) then true
    else b
  ))
  pure ⟨ g.size, rows ⟩

def atP1? (g : Grid) (xi yi : Int) : Option Bool := do
  let x ← xi.toNat?
  let y ← yi.toNat?
  if h : x < g.size ∧ y < g.size then
    g.rows.get ⟨ y, h.right ⟩ |>.get ⟨ x, h.left ⟩
  else none

def atP2? (g : Grid) (xi yi : Int) : Option Bool := do
  let x ← xi.toNat?
  let y ← yi.toNat?
  if (x == 0 || x == g.size - 1) && (y == 0 || y == g.size - 1) then
    true
  else  if h : x < g.size ∧ y < g.size then
    g.rows.get ⟨ y, h.right ⟩ |>.get ⟨ x, h.left ⟩
  else none

def neigh (g : Grid) (x y : Nat) (atFn : Grid → Int → Int → Option Bool) : Nat :=
  let boolNum (p : Int × Int) : Nat := atFn g p.fst p.snd |>.getD false |>.toNat
  boolNum (x-1, y-1) + boolNum (x, y-1) + boolNum (x+1, y-1)
    + boolNum (x-1, y)                  + boolNum (x+1, y)
    + boolNum (x-1, y+1) + boolNum (x, y+1) + boolNum (x+1, y+1)

def stepP1 (g : Grid) : Grid :=
  let rows := g.rows.mapIdx (fun y row => row.mapIdx (fun x b =>
    let neigh := g.neigh x y Grid.atP1?
    if b then neigh == 2 || neigh == 3
    else neigh == 3
  ))
  ⟨ g.size, rows ⟩

def stepP2 (g : Grid) : Grid :=
  let rows := g.rows.mapIdx (fun y row => row.mapIdx (fun x b =>
    if (x == 0 || x == g.size - 1) && (y == 0 || y == g.size - 1) then
      true
    else
      let neigh := g.neigh x y Grid.atP2?
      if b then neigh == 2 || neigh == 3
      else neigh == 3
  ))
  ⟨ g.size, rows ⟩

def countOn (g : Grid) : Nat :=
  g.rows.foldl (fun n row => n + (row.map Bool.toNat).sum) 0

end Grid
