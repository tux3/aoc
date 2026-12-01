import Day16.Sig
import Day16.Sue


def main : IO Unit := do
  let input ← IO.FS.readFile "../input"
  let target := Sig.parse! "children: 3, cats: 7, samoyeds: 2, pomeranians: 3, akitas: 0, vizslas: 0, goldfish: 5, trees: 3, cars: 2, perfumes: 1"
  IO.println s!"Target: {target}"

  let some sigs := parse_sues input
    | throw <| IO.userError "failed to parse input"

  for sig in sigs do
    if sig.is_match target then
      IO.println s!"Found p1 Sue {sig.sue}: {sig}"

  for sig in sigs do
    if sig.is_match_p2 target then
      IO.println s!"Found p2 Sue {sig.sue}: {sig}"
