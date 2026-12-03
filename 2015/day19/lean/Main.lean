import Lib.Basic
import Std.Data.String
import Lean.Data.Trie

open Lean.Data

def parse (str : String) : Option (String.Slice × Rules) := do
  let [rulesStr, input] := str.split "\n\n" |>.toList | none
  let rules ← Rules.parse rulesStr
  pure (input.trimAsciiEnd.toString, rules)

def p1 (input : String.Slice) (r : Rules) : Std.HashSet String := Id.run do
  let mut set : Std.HashSet String := default
  for (key, values) in r.rules do
    for res in String.Slice.Pattern.ToForwardSearcher.toSearcher key input do
      match res with
      | .matched start stop => set := set.insertMany <| values.map (fun v =>
          (input.slice! input.startPos start).toString ++ v ++ input.slice! stop input.endPos
        )
      | .rejected .. => ()
  set

-- Every string we've visited with the best step count when we reached it
abbrev CacheMap := Std.HashMap String Nat

-- Either finds a rule that matches (is a prefix of the input string),
-- or returns the position where it stopped matching
-- No complete rule is a prefix or another rule
partial def p2FindPartial (s : String.Slice) (t : Trie String) : Except Nat (Nat × String × String) := do
  let rec loop : Nat → Trie String → Except Nat (Nat × String × String)
  | i, .leaf valOpt =>
    if let some val := valOpt then
      Except.ok (i, s.take i |>.toString, val)
    else
      Except.error i
  | i, .node1 valOpt c' t' =>
    if h : i < s.utf8ByteSize then
      let c := s.getUTF8Byte ⟨i⟩ h
      if c == c'
      then loop (i + 1) t'
      else Except.error i
    else
      if let some val := valOpt then
        Except.ok (i, s.take i |>.toString, val)
      else
        Except.error i
  | i, .node valOpt cs ts =>
    if h : i < s.utf8ByteSize then
      let c := s.getUTF8Byte ⟨i⟩ h
      match cs.findIdx? (· == c) with
      | none   => Except.error i
      | some idx => loop (i + 1) ts[idx]!
    else
      if let some val := valOpt then
        Except.ok (i, s.take i |>.toString, val)
      else
        Except.error i
  loop 0 t

partial def p2FindLeftRule (s : P2State) (startOff : s.str.Pos := s.str.startPos) : IO (List (Nat × String × String)) := do
  let mut slice := s.str.sliceFrom startOff
  while slice.utf8ByteSize > 0 do
    match p2FindPartial slice s.r.revTree with
    | .ok (i, k, v) =>
      let absOff := slice.startPos.str.offset.byteIdx + i
      let mut rules := [(absOff, k, v)]
      -- Check for other valid rule starts within this rule
      let nextPos := s.str.startPos.nextn absOff
      for j in [1:k.length] do
        rules := rules ++ (← p2FindLeftRule s (nextPos.nextn j))
      return rules
    | .error pos =>
      --IO.println s!"> Partial: {pos} {slice.utf8ByteSize} '{untokenize (slice.take pos).toString s.r.tokens}'"
      if pos == 0 then break
      slice := slice.drop pos
  pure []

-- Yes, O(n) and called in a loop. But n is small, it's fine!
def ruleCommutes (rule : Nat × String × String) (rules : List (Nat × String × String)) : Bool := Id.run do
  let (startPos, ruleKey, _) := rule
  let endPos := startPos + ruleKey.length
  for (idx, k, _) in rules do
    let (rStart, rEnd) := (idx, idx + k.length)
    if endPos > rStart && startPos < rEnd && (startPos, endPos) != (rStart, rEnd) then
      return false
  return true

-- This terminates if the rules have no loop, which I don't feel like proving at the moment!
partial def p2Rec (s : P2State) : StateT CacheMap IO (Option Nat) := do
  modify (·.insert s.str s.steps)
  if s.r.endStates.any (s.str == ·) then
    IO.println s!"VALID: steps={s.steps + 1}, best={s.best}, end state={untokenize s.str s.r.tokens}"
    return some (s.steps + 1)

  let mut leftRules := (← p2FindLeftRule s) |>.mergeSort (·.fst > ·.fst) |>.eraseDups

  -- If a rule's pattern doesn't overlap any other rule, it can be applied without backtracking,
  -- because it will commute with other rules without possibility of failure
  let commRulesIdx := leftRules.filterMap (fun r =>
    if ruleCommutes r leftRules then some r.fst else none
  ) |> Std.HashSet.ofList

  -- The sort is actually important, starting with commutative rules
  -- and indexes further to the right helps us prune the search space
  leftRules := leftRules.mergeSort (fun (a, _, _) (b, _, _) =>
    let (ca, cb) := (commRulesIdx.contains a, commRulesIdx.contains b)
    if ca && !cb then true
    else if cb && !ca then false
    else a > b
  )

  let mut best := s.best
  for (idx, rule) in leftRules do
    if let some pos := s.str.find? rule.fst then
      --IO.println s!"LEFT RULE: {untokenize rule.fst s.r.tokens} → {untokenize rule.snd s.r.tokens} in {untokenize (s.str.sliceTo (pos.nextn (rule.fst.length + 4))).toString s.r.tokens}"
      -- There's no "String.replaceOne", so we do it very manually
      let newStr := (s.str.sliceTo pos).toString ++ rule.snd
                    ++ s.str.sliceFrom (pos.nextn rule.fst.length)
      if let some cachedHitSteps := (← get).get? newStr then
        if cachedHitSteps <= s.steps + 1 then
          --IO.println s!"SKIP CACHED: {cachedHitSteps}<={s.steps+1} {untokenize rule.fst s.r.tokens} {untokenize newStr s.r.tokens}"
          continue
      let newState := ⟨ s.r, s.steps + 1, best, newStr ⟩
      let result ← p2Rec newState
      if let some resSteps := result then
        if let some bestSteps := best then
          best := some (max resSteps bestSteps)
        else
          best := result
        -- If this rule worked and is independent of other rules, we don't need to backtrack after it
        if commRulesIdx.contains idx then
          break
  return best

def p2 (tokenStr : String) (r : TokenRules) : IO (Option Nat) := do
  let (result, _cache) := ← (p2Rec ⟨ r, 0, none, tokenStr ⟩).run {}
  pure result

def main : IO Unit := do
  let some (sample, sampleRules) := parse (← IO.FS.readFile "../sample")
    | throw (IO.userError "Failed to parse sample")
  let some (input, inputRules) := parse (← IO.FS.readFile "../input")
    | throw (IO.userError "Failed to parse input")

  IO.println s!"P1 sample count: {p1 sample sampleRules |>.size}"
  IO.println s!"P1 input count: {p1 input inputRules |>.size}"
  IO.println ""

  -- let sampleTokRules := sampleRules.toTokenRules
  -- IO.println s!"P2 sample: {← p2 (tokenize sample.toString sampleTokRules.tokens) sampleTokRules}"

  let tokRules := inputRules.toTokenRules
  IO.println s!"P2 reverse rules: \n{tokRules}"
  IO.println s!"P2 tokens: {tokRules.tokens.toList}"
  IO.println s!"P2 solution: {← p2 (tokenize input.toString tokRules.tokens) tokRules}"
