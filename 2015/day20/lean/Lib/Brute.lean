import Lib.Basic
import Mathlib.NumberTheory.Divisors

-- Brute force
def incrementPrimes (primes : Array Nat) (numBound : Nat) : IO <| Option (Nat × Array Nat) := do
  let mut primes := primes
  while primes.size < smallPrimes.size do
    for i in [:primes.size] do
      primes := primes.modify i (·+1)
      let num := primesToNat primes
      if num < numBound then
        return (num, primes)
      else
        primes := primes.set! i 0
    -- If we've bruteforced all smaller primes, we can add one more
    assert! primes = Array.replicate primes.size 0
    primes := primes.push 1
    IO.println s!"### incrementPrimes reached size {primes.size}"

  IO.println "### incrementPrimes reached end"
  pure none

def p1Brute (input : Nat) : IO Nat := do
  let n := input/10
  let mut numBound := n
  let mut curPrimes := #[0]

  -- I don't have a good stop condition...
  -- Intuitively we start having sparse prime factorization with a cluster at low primes,
  -- and then a couple high primes far away, which is clearly terrible for the score/num ratio
  -- But it's hard to prove that a worse ratio won't land just in the right place to still gain
  -- I let this run to a bruteforce of the first 50 primes, and nothing wins after the first 6
  while curPrimes.size <= 100 do
    let some (curNum, curPrimes') := ← incrementPrimes curPrimes numBound| break
    curPrimes := curPrimes'
    let score := 10 * (curPrimes.mapIdx (fun i e => primeMultScoreFactor smallPrimes[i]! e) |>.prod)
    if score >= input then
      numBound := curNum
      IO.println s!"@ {curNum} : {score} {curPrimes} {curNum.divisors.card}"
    --else IO.println s!". {curNum} : {score} {curPrimes} <{numBound}"
  pure <| numBound

def p2Brute (input : Nat) : IO Nat := do
  let n := input/10
  let mut numBound := n
  let mut curPrimes := #[0]

  -- Still don't have a good stop condition...
  while curPrimes.size <= 100 do
    let some (curNum, curPrimes') := ← incrementPrimes curPrimes numBound | break
    curPrimes := curPrimes'
    let score := scoreOfNumP2 curNum
    if score >= input then
      numBound := curNum
      IO.println s!"@ {curNum} : {score} {curPrimes} {curNum.divisors.card}"
  pure <| numBound
