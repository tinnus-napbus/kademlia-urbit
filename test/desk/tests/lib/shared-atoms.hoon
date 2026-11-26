/-  pool=shared-atoms
/+  shared=shared-atoms, oracle=resource-accounting-oracle, *test
|%
++  blob  (bex 40.000)
++  test-accounting-owner-churn
  =|  owners=(map @ud held:pool)
  =|  state=state:pool
  =/  step  0
  |-  ^-  tang
  ~|  [%owner-churn step]
  =/  values  (turn ~(val by owners) |=(held=held:pool value.held))
  ?>  =((rebuild:oracle values) state)
  ?>  (levy ~(val by owners) |=(held=held:pool =((receipt:oracle value.held) charge.held)))
  ?:  =(256 step)
    =/  remaining  ~(val by owners)
    =.  state
      |-
      ?~  remaining  state
      $(remaining t.remaining, state (release:shared state charge.i.remaining))
    (expect-eq !>(*state:pool) !>(state))
  =/  key  (mod (mul step 7) 17)
  =/  old  (~(get by owners) key)
  =?  state  ?=(^ old)  (release:shared state charge.u.old)
  =.  owners  (~(del by owners) key)
  =/  atom  (add blob (mod step 4))
  =/  value  [step atom [atom atom]]
  ?>  ?=(~ (retain:shared state value bytes.state))
  =/  retained  (need (retain:shared state value 100.000))
  $(step +(step), state +.retained, owners (~(put by owners) key -.retained))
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
