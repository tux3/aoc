import Mathlib.NumberTheory.Divisors
import Mathlib.Data.Finset.Sort
import Mathlib.Data.Nat.Prime.Basic
import Mathlib.NumberTheory.PrimeCounting

-- The number of house presents
def scoreOfNum (n : Nat) : Nat :=
  10 * (n.divisors.sum id)

-- Elf d visits n iff n = k*d with k ≤ 50, so sum n/k over the k ≤ 50 dividing n
def scoreOfNumP2 (n : Nat) : Nat :=
  11 * ((List.range' 1 50).foldl (fun s k => if n % k == 0 then s + n / k else s) 0)

def factorize (num : Nat) : List (Nat × Nat) :=
  num.primeFactorsList.foldl (fun l fact => match l with
    | [] => [(fact, 1)]
    | (p, n) :: ps =>
      if fact == p then
        (p, n+1) :: ps
      else
        (fact, 1) :: (p, n) :: ps
  ) [] |>.reverse

def prettyFactors (l : List (Nat × Nat)) : String :=
  String.intercalate " " <| l.map (fun (p, n) => s!"{p}^{n}")

-- A prime with multiplicity p^n increases the score by this factor
-- (against a number with the prime completely factored out, p^0)
def primeMultScoreFactor (p n : Nat) : Nat :=
  -- Two equivalent forms:
  --n.fold (fun _ _ f => f * p + 1) 1
  (p^(n+1) - 1) / (p-1)
#guard [1, 2, 3, 4, 5].map (primeMultScoreFactor 3 ·) = [4, 13, 40, 121, 364]

-- Good enough, ain't no way we'd need more, right?
def smallPrimes : Array Nat := (5000).primesLE.sort.toArray
#eval smallPrimes.size

def primesToNat (primes : Array Nat) : Nat :=
  primes.mapIdx (fun idx n => smallPrimes[idx]! ^ n) |>.prod
