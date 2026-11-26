/+  bounded=bounded-jam, *test
|%
++  test-roundtrip-and-byte-boundary
  =/  value  [42 (bex 40.000) (bex 40.000)]
  =/  packed  (jam value)
  ;:  weld
    (expect-eq !>(`value) !>((decode:bounded packed (met 3 packed) 100)))
    (expect-eq !>(`(unit *)`~) !>((decode:bounded packed (dec (met 3 packed)) 100)))
  ==
++  test-structural-boundary
  ;:  weld
    (expect !>((structure-valid:bounded [1 2] 3)))
    (expect !>(!(structure-valid:bounded [1 2] 2)))
    (expect-eq !>(`(unit *)`~) !>((decode:bounded (jam [1 2]) 100 2)))
  ==
++  test-malformed-and-trailing-data
  ;:  weld
    (expect-eq !>(`(unit *)`~) !>((decode:bounded 0 100 100)))
    (expect-eq !>(`(unit *)`~) !>((decode:bounded 3 100 100)))
    (expect-eq !>(`(unit *)`~) !>((decode:bounded (con (jam 42) (bex 100)) 100 100)))
  ==
++  test-shared-subtrees
  =/  value=*  [1 2]
  =/  count=@ud  20
  =.  value
    |-
    ?:  =(0 count)  value
    $(count (dec count), value [value value])
  (expect-eq !>(`value) !>((decode:bounded (jam value) 1.000 100)))
--
