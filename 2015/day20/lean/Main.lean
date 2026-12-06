import Lib.Basic
import Lib.Brute
import Mathlib.NumberTheory.Divisors
import Mathlib.Data.Finset.Sort
import Mathlib.Data.Nat.Prime.Basic
import Mathlib.Data.Nat.Factorization.Basic
import Batteries.Data.Float.Basic

-- If the score has a factor f which comes from the underlying number having
-- a prime p^n, then f should be the output of `primeMultScoreFactor p n`
-- This finds all (p, n) for which this could be true
-- The result is not unique (e.g. for 31)
def basePrimesOfScoreFactor (f : Nat) : List (Nat × Nat) := do
  let factors := (f-1).divisors.sort
  let rec validRecurrence (val n : Nat) : Option Nat :=
    match val with
    | 0 => unreachable!
    | 1 => some 0
    | v + 1 =>
      if n ∣ v then
        validRecurrence (v/n) n |>.map (·+1)
      else
        none
    decreasing_by simp [Nat.div_le_self]

  let mut res := []
  for candidate in factors do
    if !Prime candidate then continue
    if let some pow := validRecurrence f candidate then
      res := (candidate, pow) :: res
  res
#guard (basePrimesOfScoreFactor 364) = [(3, 5)]


partial def leastNumForScore (score : Nat) : IO (Option Nat) := do
  let baseScore := score / 10

  let rec tryFactor (remScore : Nat) (prevPrimes : List Nat) : IO (Option (List Nat)) := do
    if remScore = 1 then return some []
    let factBasePrimes := remScore.divisors.sort.filterMap (fun f =>
      let l := basePrimesOfScoreFactor f
      if !l.isEmpty then some (f, l) else none
    )
    let mut bestNum := remScore -- Worst case is num == score
    let mut bestPrimeFactors : Option (List Nat) := none
    for (fact, l) in factBasePrimes do
      for (p, n) in l do
        if prevPrimes.contains p then continue
        let curPrimes := p :: prevPrimes

        let newRem := remScore / fact
        --IO.println s!">{remScore}: Try {fact}={p}^{n} rem={newRem}"
        let some newPrimeFactors := (← tryFactor newRem curPrimes) | continue
        let primeFactors := newPrimeFactors.append (List.replicate n p)
        --IO.println s!"<{remScore}: Got {fact}={p}^{n} => {primeFactors.prod} / {bestNum}"
        if primeFactors.prod < bestNum then
          bestNum := primeFactors.prod
          bestPrimeFactors := some primeFactors

    pure bestPrimeFactors
  let factors := ← tryFactor baseScore []
  let num := factors.map (·.prod)
  pure num

def main : IO Unit := do
  let input := 33100000

  IO.println s!"# Checking leastNumForScore for the first 100 numbers with a new max score"
  let mut scoreMax := 0
  for i in [1:100] do
    let score := scoreOfNum i
    if score > scoreMax then
      scoreMax := score
      let r := (scoreMax).toFloat32 / 10 / i.toFloat32
      IO.println s!"New max {i} : {score} {r} {i.divisors.card} - {prettyFactors <| factorize i}"
      assert! i == (← leastNumForScore score)

  IO.println s!"Least num for exact input: {← leastNumForScore input}"

  -- let mut curBest := input
  -- for i in [input/10:3361176] do
  --   let some num := (← leastNumForScore (10*i)) | continue
  --   if num < curBest then
  --     curBest := num
  --     IO.println s!"New least {num} : {i}"
  --   else if i % 100 = 0 then
  --     IO.println s!"{i}"

  IO.println s!"P1 by brute force: {← p1Brute input}"
  IO.println s!"P2 by brute force: {← p2Brute input}"

def ratioForPN (p n : Nat) : Float :=
  (primeMultScoreFactor p n).toFloat / (p^n).toFloat

-- The limit of (primeMultScoreFactor p n) / p^n as n->inf
def ratioLimitForP (p : Nat) : Float :=
  let pf := p.toFloat
  pf / (pf - 1)

--#eval (primeMultScoreFactor 2 10).toFloat * (primeMultScoreFactor 3 10).toFloat / (2^10 * 3^10)
#eval smallPrimes[12]!
#eval ratioForPN (smallPrimes[12]!) 1
#eval [:5].toList.map (ratioLimitForP smallPrimes[·]!) |>.prod
