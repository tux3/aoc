structure Grid where
  size : Nat
  rows : Vector (Vector Bool size) size
  deriving Inhabited

instance : ToString Grid where
  toString g := g.rows.foldl (fun s row =>
    s ++ (row.foldl (fun (s : String) (b : Bool) => s ++ (if b then  "#" else ".")) "") ++ "\n"
  ) ""

namespace Grid

def parse (str : String) : Option Grid := do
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

def at? (g : Grid) (xi yi : Int) : Option Bool := do
  let x ← xi.toNat?
  let y ← yi.toNat?
  if h : x < g.size ∧ y < g.size then
    g.rows.get ⟨ y, h.right ⟩ |>.get ⟨ x, h.left ⟩
  else none

def atD (g : Grid) (xi yi : Int) : Bool :=
  (g.at? xi yi).getD false

-- How many squares is this the top left corner of?
def isSquaresTopLeft (g : Grid) (x y : Nat) : Nat := Id.run do
  if !g.atD x y then return 0
  let mut count := 0
  let posBound := g.size - (max x y)
  for i in [1:posBound] do
    if g.atD (x+i) y && g.atD x (y+i) && g.atD (x+i) (y+i) then
      count := count + 1
  return count

def countSquares (g : Grid) : Nat := Id.run do
  let mut count := 0
  for x in [:g.size - 1] do
    for y in [:g.size - 1] do
      count := count + g.isSquaresTopLeft x y
  pure count

def isSquaresTopLeftP2 (g : Grid) (x y : Nat) : Nat := Id.run do
  if !g.atD x y then return 0
  let mut count := 0
  let baseBound := g.size - (max x y)
  let offBound := 1 + max (max x y) (g.size - (max x y)) -- I think?
  for i in [1:baseBound] do
    for j in [:offBound] do
      if g.atD (x+i) (y-j) && g.atD (x+j) (y+i) && g.atD (x+i+j) (y+i-j) then
        count := count + 1
  return count

def countSquaresP2 (g : Grid) : Nat := Id.run do
  let mut count := 0
  for x in [:g.size - 1] do
    for y in [:g.size - 1] do
      count := count + g.isSquaresTopLeftP2 x y
  pure count

end Grid
