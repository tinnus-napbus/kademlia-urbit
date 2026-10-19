/-  *publication-ownership
/+  ownership=publication-ownership, *test
|%
++  test-prune-preserves-current-fences
  =/  old=publication-intent  [[%one 0v1] 1]
  =/  released=ownership-state
    (~(release ownership *ownership-state) old /old)
  =/  other=ownership-state
    (~(release ownership released) [[%two 0v1] 1] /other)
  =/  fresh=ownership-result
    (~(reserve ownership other) old(generation 2) (silt ~[/new]))
  =/  late=ownership-state
    (~(release ownership state.fresh) old /old)
  =/  denied=ownership-result
    (~(reserve ownership late) old (silt ~[/old]))
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by released.late)))
    (expect !>((~(has by released.late) [/other [%two 0v1]])))
    (expect-eq !>(`(unit ownership-error)`[~ %superseded]) !>(error.denied))
    (expect !>((~(owns ownership late) old(generation 2) /new)))
  ==
::
++  test-release-history-does-not-grow-across-generations
  =/  state=ownership-state  *ownership-state
  =/  generation=@ud  1
  |-
  ?:  =(generation 1.001)
    ;:  weld
      (expect-eq !>(1) !>(~(wyt by epochs.state)))
      (expect-eq !>(1) !>(~(wyt by released.state)))
      (expect-eq !>(0) !>(~(wyt by slots.state)))
    ==
  =/  intent=publication-intent  [[%one 0v1] generation]
  =/  reserved=ownership-result
    (~(reserve ownership state) intent (silt ~[generation]))
  $(generation +(generation), state (~(release ownership state.reserved) intent generation))
::
++  test-conflicts-are-atomic
  =/  first=ownership-result
    (~(reserve ownership *ownership-state) [[%one 0v1] 1] (silt ~[/name/a]))
  =/  second=ownership-result
    (~(reserve ownership state.first) [[%two 0v1] 1] (silt ~[/name/a /name/b]))
  ;:  weld
    (expect !>(?=(~ error.first)))
    (expect-eq !>(`(unit ownership-error)`[%~ %conflict]) !>(error.second))
    (expect-eq !>(slots.state.first) !>(slots.state.second))
  ==
::
++  test-publications-within-one-app-have-separate-ownership
  =/  first=ownership-result
    (~(reserve ownership *ownership-state) [[%one 0v1] 1] (silt ~[/name/a]))
  =/  second=ownership-result
    (~(reserve ownership state.first) [[%one 0v2] 1] (silt ~[/name/a]))
  =/  third=ownership-result
    (~(reserve ownership state.second) [[%one 0v2] 2] (silt ~[/name/b]))
  ;:  weld
    (expect-eq !>(`(unit ownership-error)`[%~ %conflict]) !>(error.second))
    (expect !>(?=(~ error.third)))
    (expect-eq !>(2) !>(~(wyt by slots.state.third)))
  ==
::
++  test-supersession-and-delayed-release
  =/  old=publication-intent  [[%one 0v1] 1]
  =/  fresh=publication-intent  old(generation 2)
  =/  first=ownership-result
    (~(reserve ownership *ownership-state) old (silt ~[/name/a]))
  =/  second=ownership-result
    (~(reserve ownership state.first) fresh (silt ~[/name/a]))
  =/  released=ownership-state
    (~(release ownership state.second) old /name/a)
  =/  stale=ownership-result
    (~(reserve ownership released) old (silt ~[/name/a /name/b]))
  ;:  weld
    (expect !>((~(owns ownership released) fresh /name/a)))
    (expect !>(!(~(owns ownership released) old /name/a)))
    (expect-eq !>(`(unit ownership-error)`[%~ %superseded]) !>(error.stale))
    (expect-eq !>(slots.released) !>(slots.state.stale))
  ==
::
++  test-release-does-not-resurrect-or-remove-another-owner
  =/  owner=publication-intent  [[%one 0v1] 1]
  =/  first=ownership-result
    (~(reserve ownership *ownership-state) owner (silt ~[/topic/a]))
  =/  released=ownership-state
    (~(release ownership state.first) owner /topic/a)
  =/  repeated=ownership-result
    (~(reserve ownership released) owner (silt ~[/topic/a]))
  =/  other=ownership-result
    (~(reserve ownership released) [[%two 0v1] 1] (silt ~[/topic/a]))
  =/  delayed=ownership-state
    (~(release ownership state.other) owner /topic/a)
  ;:  weld
    (expect-eq !>(`(unit ownership-error)`[%~ %superseded]) !>(error.repeated))
    (expect !>(?=(~ error.other)))
    (expect-eq !>(slots.state.other) !>(slots.delayed))
  ==
::
++  test-release-before-delayed-reservation
  =/  intent=publication-intent  [[%one 0v1] 2]
  =/  retired=ownership-state
    (~(release ownership *ownership-state) intent /name/a)
  =/  delayed=ownership-result
    (~(reserve ownership retired) intent (silt ~[/name/a]))
  =/  old=ownership-result
    (~(reserve ownership retired) intent(generation 1) (silt ~[/name/b]))
  =/  new=ownership-result
    (~(reserve ownership retired) intent(generation 3) (silt ~[/name/a]))
  ;:  weld
    (expect-eq !>(`(unit ownership-error)`[%~ %superseded]) !>(error.delayed))
    (expect-eq !>(`(unit ownership-error)`[%~ %superseded]) !>(error.old))
    (expect !>(?=(~ error.new)))
  ==
--
