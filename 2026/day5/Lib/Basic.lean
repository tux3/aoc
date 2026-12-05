inductive Op where
| N (a : Nat)
| Mul (a : Nat)
| Div (a : Nat)
| Subst (a b : Nat)
| Oct
| Bksp

instance : ToString Op where
  toString : Op → String
  | .N a => s!"[{a}]"
  | .Mul a => s!"[*{a}]"
  | .Div a => s!"[/{a}]"
  | .Subst a b => s!"[{a}->{b}]"
  | .Oct => "[oct]"
  | .Bksp => "[bksp]"

instance : ToString (List Op) where
  toString (l : List Op) : String :=
    l.foldl (s!"{·} {·}") ""

def decToOct (n : Nat) (i : Nat := 0) : Nat :=
  if n = 0 then 0
  else n % 8 * 10^i + decToOct (n/8) (i+1)
#guard decToOct 401 == 621

def Op.apply : Op → Nat → Nat
| .N a, n => 10 * n + a
| .Mul a, n => n * a
| .Div a, n => n / a
| .Subst a b, n => s!"{n}".replace a.digitChar b.digitChar.toString |>.toNat!
| .Oct, n => decToOct n
| .Bksp, n => n / 10

def Op.parse (s : String.Slice) : Option Op := do
  if !s.startsWith "[" || !s.endsWith "]" then
    failure
  let s := s.drop 1 |>.dropEnd 1
  if s == "oct" then return Op.Oct
  if s == "bksp" then return Op.Bksp
  if s.startsWith "*" then return Op.Mul (← s.drop 1 |>.toNat?)
  if s.startsWith "/" then return Op.Div (← s.drop 1 |>.toNat?)
  if let [l, r] := s.split "->" |>.toList then return Op.Subst (← l.toNat?) (← r.toNat?)
  if let some n := s.toNat? then return Op.N n
  failure

def parseOps (s : String) : Option (List Op) := do
  s.trimAscii.split " " |>.toList |>.mapM Op.parse
