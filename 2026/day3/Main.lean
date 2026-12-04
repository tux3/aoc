import Lib

def main : IO Unit := do
  let some sample := Grid.parse (← IO.FS.readFile "sample")
    | throw (IO.userError "failed to parse sample")
  let some input := Grid.parse (← IO.FS.readFile "input")
    | throw (IO.userError "failed to parse input")

  IO.println s!"p1 sample: {sample.countSquares}"
  IO.println s!"p1 input: {input.countSquares}"
  IO.println ""
  IO.println s!"p2 sample: {sample.countSquaresP2}"
  IO.println s!"p2 input: {input.countSquaresP2}"
