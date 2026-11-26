/-  pool=shared-atoms
|%
::  rebuild from retained nouns, never from production receipts or counters.
++  receipt
  |=  value=*
  ^-  charge:pool
  =/  compact
    |-  ^-  *
    ?@  value
      ?:  (lth (met 3 value) 4.096)  [%small value]
      [%shared (shax value)]
    [%cell $(value -.value) $(value +.value)]
  :-  (met 3 (jam compact))
  =|  refs=(set @)
  |-  ^-  (set @)
  ?@  value
    ?:  (lth (met 3 value) 4.096)  refs
    (~(put in refs) value)
  $(value +.value, refs $(value -.value))
++  rebuild
  |=  values=(list *)
  ^-  state:pool
  =|  state=state:pool
  |-
  ?~  values  state
  =/  charge  (receipt i.values)
  =.  bytes.state  (add bytes.state small.charge)
  =.  state
    =/  atoms  ~(tap in atoms.charge)
    |-
    ?~  atoms  state
    =/  old  (~(get by atoms.state) i.atoms)
    =?  bytes.state  ?=(~ old)  (add bytes.state (met 3 i.atoms))
    $(atoms t.atoms, atoms.state (~(put by atoms.state) i.atoms [?~(old 1 +(uses.u.old)) i.atoms]))
  $(values t.values)
--
