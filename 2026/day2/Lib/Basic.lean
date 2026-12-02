inductive Waypoint where
  | r
  | o
  | y
  | g
  | b
  | v
  deriving BEq

instance : ToString Waypoint where
  toString (w : Waypoint) : String := match w with
  | .r => "r"
  | .o => "o"
  | .y => "y"
  | .g => "g"
  | .b => "b"
  | .v => "v"

instance : ToString (List Waypoint) where
  toString (lw : List Waypoint) : String := lw.foldl (· ++ toString ·) ""

namespace Waypoint

def rainbow : Vector Waypoint 6 :=
  #[Waypoint.r, Waypoint.o, Waypoint.y, Waypoint.g, Waypoint.b, Waypoint.v].toVector

def toNat : Waypoint → Nat
| .r => 0
| .o => 1
| .y => 2
| .g => 3
| .b => 4
| .v => 5

def ofFin : Fin 6 → Waypoint
| 0 => .r
| 1 => .o
| 2 => .y
| 3 => .g
| 4 => .b
| 5 => .v

def ofChar? : Char → Option Waypoint
| 'r' => some .r
| 'o' => some .o
| 'y' => some .y
| 'g' => some .g
| 'b' => some .b
| 'v' => some .v
| _ => none

def N : Nat := 6

def dist (frm to : Waypoint) : Nat :=
  let mod := (to.toNat + Waypoint.N - frm.toNat) % Waypoint.N
  if mod == 0 then Waypoint.N else mod

#guard Waypoint.dist Waypoint.r Waypoint.v == 5
#guard Waypoint.dist Waypoint.v Waypoint.b == 5
#guard Waypoint.dist Waypoint.v Waypoint.r == 1
#guard Waypoint.dist Waypoint.r Waypoint.r == 6
#guard Waypoint.dist Waypoint.g Waypoint.g == 6

end Waypoint
