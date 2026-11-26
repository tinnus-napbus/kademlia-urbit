/-  pool=shared-atoms
/+  shared=shared-atoms, *test
|%
++  blob  (bex 40.000)
++  test-shared-bundle-distinct-records
  =/  first  (need (retain:shared *state:pool [%record 1 blob] 100.000))
  =/  second  (need (retain:shared +.first [%record 2 blob] 100.000))
  =/  released  (release:shared +.second charge.-.first)
  ;:  weld
    (expect-eq !>([%record 1 blob]) !>(value.-.first))
    (expect-eq !>([%record 2 blob]) !>(value.-.second))
    (expect-eq !>(1) !>(~(wyt by atoms.+.second)))
    (expect-eq !>(2) !>(uses:(~(got by atoms.+.second) blob)))
    (expect-eq !>((add bytes.+.first small.charge.-.second)) !>(bytes.+.second))
    (expect-eq !>((add (met 3 blob) small.charge.-.second)) !>(bytes.released))
    (expect-eq !>(*state:pool) !>((release:shared released charge.-.second)))
  ==
++  test-exact-capacity-and-no-partial-admission
  =/  accepted  (need (retain:shared *state:pool [blob blob] 100.000))
  ;:  weld
    (expect-eq !>(`accepted) !>((retain:shared *state:pool [blob blob] bytes.+.accepted)))
    (expect-eq !>(`(unit [held:pool state:pool])`~) !>((retain:shared *state:pool [blob blob] (dec bytes.+.accepted))))
    (expect-eq !>(1) !>(uses:(~(got by atoms.+.accepted) blob)))
  ==
++  test-distinct-atoms-and-release-order
  =/  first  (need (retain:shared *state:pool [blob +(blob)] 100.000))
  =/  second  (need (retain:shared +.first blob 100.000))
  =/  released  (release:shared +.second charge.-.second)
  ;:  weld
    (expect-eq !>(2) !>(~(wyt by atoms.+.first)))
    (expect-eq !>(+.first) !>(released))
    (expect-eq !>(*state:pool) !>((release:shared released charge.-.first)))
  ==
++  test-small-atoms-stay-local
  =/  accepted  (need (retain:shared *state:pool [42 42] 100))
  ;:  weld
    (expect-eq !>(0) !>(~(wyt by atoms.+.accepted)))
    (expect-eq !>(small.charge.-.accepted) !>(bytes.+.accepted))
    (expect-eq !>(*state:pool) !>((release:shared +.accepted charge.-.accepted)))
  ==
--
