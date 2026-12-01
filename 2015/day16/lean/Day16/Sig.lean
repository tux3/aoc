structure Sig where
  sue : Nat
  v : Vector (Option Nat) 10
  deriving Inhabited

namespace Sig

def set_compound (s : Sig) (p : Fin 10 × Nat) : Sig :=
  ⟨ s.sue, s.v.set p.fst p.snd ⟩

def idx_name (idx : Fin 10) : String :=
  match idx with
  | 0 => "children"
  | 1 => "cats"
  | 2 => "samoyeds"
  | 3 => "pomeranians"
  | 4 => "akitas"
  | 5 => "vizslas"
  | 6 => "goldfish"
  | 7 => "trees"
  | 8 => "cars"
  | 9 => "perfumes"

def compound_parse (s : String.Slice) : Option (Fin 10 × Nat) := do
  let [k, v] := (s.toString.split ": ").toList | none
  let idx ← match k.toString with
  | "children" => some 0
  | "cats" => some 1
  | "samoyeds" => some 2
  | "pomeranians" => some 3
  | "akitas" => some 4
  | "vizslas" => some 5
  | "goldfish" => some 6
  | "trees" => some 7
  | "cars" => some 8
  | "perfumes" => some 9
  | _ => none
  let val ← v.toNat?
  some (idx, val)

def parse_list (sl : List String.Slice) (sue : Nat) : Option Sig :=
  let sig : Sig := ⟨ sue, Vector.replicate 10 none ⟩
  sl.foldlM (fun sig str => compound_parse str |>.map sig.set_compound) sig

def parse (str : String) (sue : Nat := 0) : Option Sig :=
  parse_list (str.split ", ").toList sue

def parse! (str : String) (sue : Nat := 0) : Sig :=
  (parse str sue).get!

def is_match (sig target : Sig) : Bool :=
  (Vector.zip sig.v target.v).all fun (val, expect) => match val with
    | some v => v == expect.get!
    | none => true

def is_match_p2 (sig target : Sig) : Bool :=
  let rows := (Vector.zip sig.v target.v).mapFinIdx (fun idx (a, b) h =>
    (Sig.idx_name ⟨ idx, h ⟩, a, b)
  ) |>.toList

  rows.all fun (key, val, expect) => match val with
    | some v =>
      if ["cats", "trees"].contains key then
        v > expect.get!
      else if ["pomeranians", "goldfish"].contains key then
        v < expect.get!
      else
        v == expect.get!
    | none => true

end Sig

instance : ToString Sig where
  toString (s: Sig) : String :=
    let kv := s.v.mapFinIdx (fun i v h => v.map ((Sig.idx_name ⟨ i, h ⟩) ++ s!": {·.repr}"))
    "(" ++ ", ".intercalate (kv.toList.filterMap id) ++ ")"
