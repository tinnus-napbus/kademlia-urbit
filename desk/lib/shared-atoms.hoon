/-  *shared-atoms, pool=shared-atoms
/+  bounded=bounded-jam
|%
::  canonicalize whole large atoms, including atoms embedded inside evidence.
::  exact atom keys, not digests, prevent hash collisions from merging bundles.
++  retain
  |=  [state=state value=* limit=@ud]
  ^-  (unit [held state:pool])
  ?.  (structure-valid:bounded value 100.000)  ~
  =|  refs=(set @)
  =|  cache=(map * [canonical=* compact=*])
  =/  walked
    =/  input  value
    |-  ^-  [canonical=* compact=* refs=(set @) cache=(map * [canonical=* compact=*])]
    =/  cached  (~(get by cache) input)
    ?^  cached  [canonical.u.cached compact.u.cached refs cache]
    ?@  input
      ?:  (lth (met 3 input) 4.096)
        [input [%small input] refs cache]
      =/  existing  (~(get by atoms.state) input)
      =/  canonical  ?~(existing input value.u.existing)
      =/  compact  [%shared (shax input)]
      :*  canonical
          compact
          (~(put in refs) input)
          (~(put by cache) input [canonical compact])
      ==
    =/  left  $(input -.input)
    =/  right  $(input +.input, refs refs.left, cache cache.left)
    =/  canonical  [canonical.left canonical.right]
    =/  compact  [%cell compact.left compact.right]
    [canonical compact refs.right (~(put by cache.right) input [canonical compact])]
  =/  small=@ud  (met 3 (jam compact.walked))
  =.  bytes.state  (add bytes.state small)
  =/  todo  ~(tap in refs.walked)
  =.  state
    |-
    ?~  todo  state
    =/  existing  (~(get by atoms.state) i.todo)
    =?  bytes.state  ?=(~ existing)  (add bytes.state (met 3 i.todo))
    =.  atoms.state
      (~(put by atoms.state) i.todo ?~(existing [1 i.todo] [+(uses.u.existing) value.u.existing]))
    $(todo t.todo)
  ?:  (gth bytes.state limit)  ~
  `[[canonical.walked small refs.walked] state]
::
::  release only a charge produced by retain, exactly once per owner.
++  release
  |=  [state=state charge=charge]
  ^-  state:pool
  =.  bytes.state  (sub bytes.state small.charge)
  =/  todo  ~(tap in atoms.charge)
  |-
  ?~  todo  state
  =/  existing  (~(got by atoms.state) i.todo)
  ?:  =(1 uses.existing)
    %=  $
      todo  t.todo
      bytes.state  (sub bytes.state (met 3 value.existing))
      atoms.state  (~(del by atoms.state) i.todo)
    ==
  $(todo t.todo, atoms.state (~(put by atoms.state) i.todo [(dec uses.existing) value.existing]))
--
