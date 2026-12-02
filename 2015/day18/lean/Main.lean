import Lib.Grid

def main : IO Unit := do
  let some sample := Grid.parseP1 (← IO.FS.readFile "../sample")
    | throw (IO.userError "Failed to parse sample")
  let some input := Grid.parseP1 (← IO.FS.readFile "../input")
    | throw (IO.userError "Failed to parse input")

  IO.println s!"P1 sample:\n{sample}"
  let mut cur := sample
  for i in [:4] do
    cur := cur.stepP1
    IO.println s!"P1 sample step {i+1}:\n{cur}"

  cur := input
  for _ in [:100] do
    cur := cur.stepP1
  IO.println s!"P1 count: {cur.countOn}"

  let some sample := Grid.parseP2 (← IO.FS.readFile "../sample")
    | throw (IO.userError "Failed to parse sample")
  let some input := Grid.parseP2 (← IO.FS.readFile "../input")
    | throw (IO.userError "Failed to parse input")

  IO.println s!"P2 sample:\n{sample}"
  cur := sample
  for i in [:5] do
    cur := cur.stepP2
    IO.println s!"P2 sample step {i+1}:\n{cur}"

  cur := input
  for _ in [:100] do
    cur := cur.stepP2
  IO.println s!"P2 count: {cur.countOn}"
