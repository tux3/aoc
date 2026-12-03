import Std.Data.HashMap
import Lean.Data.Trie

open Lean.Data

structure Rules where
  rules : Std.HashMap String (List String)

instance : ToString Rules where
  toString r := r.rules.keys.flatMap (fun key =>
    (r.rules.get! key).map (key ++ " => " ++ ·)
  ) |> String.intercalate "\n"

structure TokenRules where
  tokens : Array String
  endStates : List String
  revRules : Array (String × String)
  revTree : Trie String

structure P2State where
  r : TokenRules
  steps : Nat
  best : Option Nat
  str : String

-- This makes each "atom" a single byte, keeping a String for the better API
def tokenize (str : String) (tokens : Array String) : String :=
  tokens.mapIdx Prod.mk |>.foldl (fun s (idx, tok) => s.replace tok (Char.ofNat idx).toString) str
#guard tokenize "SiRnFYFAr" #["Si", "Y", "F", "Ar", "Rn"] == "\x00\x04\x02\x01\x02\x03"

def untokenize (tokenStr : String) (tokens : Array String) : String :=
  tokenStr.foldl (· ++ tokens[·.toNat]!) ""
#guard untokenize "\x00\x04\x02\x01\x02\x03" #["Si", "Y", "F", "Ar", "Rn"] == "SiRnFYFAr"

instance : ToString TokenRules where
  toString r := r.revRules.map (fun (key, val) =>
    (untokenize key r.tokens) ++ " => " ++ (untokenize val r.tokens)
  ) |>.toList |> String.intercalate "\n"

namespace Rules

def parse (str : String.Slice) : Option Rules := do
  let lines := str.lines.toList
  let mut rules := Std.HashMap.emptyWithCapacity lines.length
  for line in lines do
    let [l, r] := line.toString.split " => " |>.toStringList | none
    rules := rules.alter l (r :: ·.getD [])
  pure ⟨ rules ⟩

def endStates (r : Rules) : List String := r.rules.getD "e" []

-- Excludes e rules which are special (they define the end states)
def reverseRules (r : Rules) : Std.HashMap String String := Id.run do
  let mut rev := Std.HashMap.emptyWithCapacity r.rules.size
  for (key, values) in r.rules do
    if key == "e" then continue
    rev := rev.insertMany (values.map (·, key))
  rev

def tokenDict (r : Rules) : Array String := Id.run do
  let mut dict : Std.HashSet String := default
  dict := dict.insertMany <| r.rules.keys.filter (· != "e")

  let mut output := String.join r.rules.values.flatten
  while output.length != 0 do
    let chars := output.chars.take 2 |>.toList
    let c1 := chars[0]!
    assert! c1.isUpper
    let mut tok := c1.toString
    if let some c2 := chars[1]? then
      if c2.isLower then
        tok := tok ++ c2.toString

    assert! tok != ""
    dict := dict.insert tok
    output := output.replace tok ""
  dict.toArray

def toTokenRules (r : Rules) : TokenRules := Id.run do
  let tokens := r.tokenDict
  let endStates := r.endStates.map (tokenize · tokens)
  let revRules := r.reverseRules.toArray.map (fun (k,v) =>
    let tk := tokenize k tokens
    let tv := tokenize v tokens
    assert! tv.length == 1
    (tk, tv)
  ) |>.mergeSort (fun (k1, _) (k2, _) => k1.length > k2.length)
  let revTree := revRules.foldl (fun t r => t.insert r.fst r.snd) Trie.empty
  ⟨ tokens, endStates, revRules, revTree ⟩

end Rules
