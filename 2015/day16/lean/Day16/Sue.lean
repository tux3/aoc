import Day16.Sig

def parse_sue (s : String.Slice) : Option Sig := do
  let str ← if (s.startsWith "Sue ") then some (s.drop 4) else none
  let sep ← str.find? ": "
  let sue_number ← (str.sliceTo sep).toNat?
  Sig.parse (str.drop (sep.offset.byteIdx + 2)).toString sue_number

def parse_sues (str : String) : Option (List Sig) :=
  str.lines.foldM (fun l s => (parse_sue s).map (·::l)) []
