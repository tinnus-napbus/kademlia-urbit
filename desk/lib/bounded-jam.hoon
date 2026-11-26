::
::  bound both the encoded stream and subsequent noun traversal. backreferences
::  are checked by cue; the scanner never allocates the encoded atoms.
|%
++  encoded-valid
  |=  [packed=@ limit=@ud]
  ^-  ?
  =/  bits  (met 0 packed)
  =/  offset=@ud  0
  =/  pending=@ud  1
  =/  tokens=@ud  0
  |-
  ?:  =(0 pending)  =(offset bits)
  ?:  |((gte tokens limit) (gte offset bits))  |
  =/  tag  (cut 0 [offset 2] packed)
  ?:  =(1 tag)
    $(offset (add offset 2), pending +(pending), tokens +(tokens))
  =/  start  (add offset ?:(=(3 tag) 2 1))
  =/  zeros=@ud  0
  =/  next=(unit @ud)
    |-
    ?:  |((gth zeros 26) (gte (add start zeros) bits))  ~
    ?:  =(0 (cut 0 [(add start zeros) 1] packed))  $(zeros +(zeros))
    ?:  =(0 zeros)  `(add start 1)
    =/  length  (add (bex (dec zeros)) (cut 0 [(add start +(zeros)) (dec zeros)] packed))
    =/  end  (add start (add (mul 2 zeros) length))
    ?:  (gth end bits)  ~
    `end
  ?~  next  |
  $(offset u.next, pending (dec pending), tokens +(tokens))
::
++  structure-valid
  |=  [value=* limit=@ud]
  ^-  ?
  =/  todo=(list *)  ~[value]
  =|  seen=(set *)
  =/  visits=@ud  0
  |-
  ?~  todo  &
  ?:  (gte visits limit)  |
  =.  visits  +(visits)
  ?:  (~(has in seen) i.todo)  $(todo t.todo)
  =.  seen  (~(put in seen) i.todo)
  ?@  i.todo  $(todo t.todo)
  $(todo [-.i.todo +.i.todo t.todo])
::
++  decode
  |=  [packed=@ bytes=@ud nodes=@ud]
  ^-  (unit *)
  ?.  &((lte (met 3 packed) bytes) (encoded-valid packed nodes))  ~
  =/  decoded  (mule |.((cue packed)))
  ?:  ?=(%| -.decoded)  ~
  ?.  (structure-valid p.decoded nodes)  ~
  `p.decoded
--
