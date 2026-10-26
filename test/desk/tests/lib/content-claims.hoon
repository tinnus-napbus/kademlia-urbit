/-  *kademlia, *content-routing, *content-routing-agent
/+  claims=content-claims, cr=content-routing, *test
|%
++  now  ~2026.10.1
++  test-expiry-boundary-renewal-and-release
  =/  deadline=@da  (add now ~h1)
  =/  claimed
    (need (~(prepare claims [now *content-state]) [%claim 0v42 deadline ~[[%scry ~zod /page]]] %one 0x1))
  =/  original=provider  [-.claimed [1 0x1]]
  =/  before=provider-selection
    (select-admitted-providers:cr (dec deadline) ~[original])
  =/  at=provider-selection
    (select-admitted-providers:cr deadline ~[original])
  =/  scheduled  ~(schedule claims [now +.claimed])
  =/  expired  (~(body claims [deadline +.scheduled]) 0v42 0x1)
  =/  cleared  ~(schedule claims [deadline +.expired])
  =/  renewed
    (need (~(prepare claims [deadline +.cleared]) [%claim 0v42 (add deadline ~h2) ~[[%scry ~zod /page]]] %one 0x1))
  =/  replacement=provider  [-.renewed [1 0x3]]
  =/  selected=provider-selection
    (select-admitted-providers:cr deadline ~[original replacement])
  =/  released
    (need (~(prepare claims [deadline +.renewed]) [%release 0v42] %one 0x1))
  =/  withdrawn=provider  [-.released [1 0x4]]
  =/  final=provider-selection
    (select-admitted-providers:cr deadline ~[original replacement withdrawn])
  ;:  weld
    (expect-eq !>(`providers`~[original]) !>(records.before))
    (expect !>(?=(~ records.at)))
    (expect-eq !>(`deadline) !>(claim-wake.+.scheduled))
    (expect !>(?=(~ claims.+.expired)))
    (expect !>(?=(%withdraw -.status.-.expired)))
    (expect-eq !>(2) !>(revision.-.expired))
    (expect !>(?=(~ claim-wake.+.cleared)))
    (expect-eq !>(3) !>(revision.-.renewed))
    (expect-eq !>(`providers`~[replacement]) !>(records.selected))
    (expect-eq !>(4) !>(revision.-.released))
    (expect-eq !>((add deadline ~h2)) !>(expires.-.released))
    (expect !>(?=(~ claims.+.released)))
    (expect !>(?=(~ records.final)))
  ==
::
++  test-repeated-claims-and-releases-have-bounded-metadata
  =/  state=content-state  *content-state
  =/  n=@ud  0
  |-
  ?:  =(n 2.048)
    ;:  weld
      (expect-eq !>(0) !>(~(wyt by claims.state)))
      (expect-eq !>(1) !>(~(wyt by provider-revisions.state)))
      (expect-eq !>(1) !>(~(wyt by claim-horizons.state)))
      (expect-eq !>(4.096) !>((~(got by provider-revisions.state) 0v42)))
    ==
  =/  claimed
    (need (~(prepare claims [(add now (mul n ~s1)) state]) [%claim 0v42 (add now ~d1) ~[[%scry ~zod /page]]] %one 0x1))
  =/  released
    (need (~(prepare claims [(add now (mul n ~s1)) +.claimed]) [%release 0v42] %one 0x1))
  ?>  ?=(%withdraw -.status.-.released)
  ?>  =(revision.-.released (mul +(n) 2))
  $(n +(n), state +.released)
::
++  test-expired-distinct-claims-retain-only-history
  =/  state=content-state  *content-state
  =/  n=digest  0v0
  |-
  ?:  =(n 1.024)
    ;:  weld
      (expect-eq !>(0) !>(~(wyt by claims.state)))
      (expect-eq !>(1.024) !>(~(wyt by provider-revisions.state)))
      (expect-eq !>(1.024) !>(~(wyt by claim-horizons.state)))
    ==
  =/  claimed
    (need (~(prepare claims [now state]) [%claim `digest`n (add now ~s1) ~[[%scry ~zod /page]]] %one 0x1))
  =^  expired  state  (~(body claims [(add now ~d2) +.claimed]) `digest`n 0x1)
  ?>  ?=(%withdraw -.status.expired)
  ?>  =(revision.expired 2)
  $(n +(n))
::
++  test-two-clients-and-withdrawal
  =/  state=content-state  *content-state
  =/  content=digest  (digest-cask:cr [%noun 42])
  =.  state  (~(change claims [now state]) content %one `[(add now ~h1) ~[[%scry ~zod /one]]])
  =.  state  (~(change claims [now state]) content %two `[(add now ~h2) ~[[%scry ~zod /two]]])
  =^  both  state  (~(body claims [now state]) content 0x1)
  =.  state  (~(change claims [now state]) content %one ~)
  =^  single  state  (~(body claims [now state]) content 0x1)
  =.  state  (~(change claims [now state]) content %two ~)
  =^  none  state  (~(body claims [now state]) content 0x1)
  ?>  ?=(%serve -.status.both)
  ?>  ?=(%serve -.status.single)
  ;:  weld
    (expect-eq !>(2) !>((lent locations.status.both)))
    (expect-eq !>((add now ~h1)) !>(expires.both))
    (expect-eq !>(`locators`~[[%scry ~zod /two]]) !>(locations.status.single))
    (expect !>(?=(%withdraw -.status.none)))
    (expect-eq !>(3) !>(revision.none))
    (expect-eq !>((add now ~h2)) !>(expires.none))
  ==
::
++  test-expiry-retains-other-app-and-horizon
  =/  state=content-state  *content-state
  =/  content=digest  (digest-cask:cr [%noun 7])
  =.  state  (~(change claims [now state]) content %long `[(add now ~h6) ~[[%scry ~zod /long]]])
  =^  original  state  (~(body claims [now state]) content 0x1)
  =.  state  (~(change claims [now state]) content %short `[(add now ~h1) ~[[%scry ~zod /short]]])
  =^  combined  state  (~(body claims [now state]) content 0x1)
  =^  timers  state  ~(schedule claims [now state])
  =^  remaining  state  (~(body claims [(add now ~h2) state]) content 0x1)
  =.  state  (~(change claims [now state]) content %long ~)
  =^  withdrawn  state  (~(body claims [(add now ~h2) state]) content 0x1)
  ?>  ?=(%serve -.status.remaining)
  ;:  weld
    (expect-eq !>(`locators`~[[%scry ~zod /long]]) !>(locations.status.remaining))
    (expect-eq !>((add now ~h6)) !>(expires.withdrawn))
    (expect !>(?=(%withdraw -.status.withdrawn)))
    (expect-eq !>(1) !>((lent timers)))
  ==
::
++  test-revisions-and-cas
  =/  state=content-state  *content-state
  =.  pointer-revisions.state  (~(put by pointer-revisions.state) [%example /name] 9)
  ;:  weld
    (expect-eq !>(`10) !>((~(pointer-revision claims [now state]) %example /name [%auto ~])))
    (expect-eq !>(`(unit @ud)`~) !>((~(pointer-revision claims [now state]) %example /name [%cas 8 10])))
    (expect-eq !>(`12) !>((~(pointer-revision claims [now state]) %example /name [%cas 9 12])))
  ==
::
++  test-app-scoped-claims
  =/  state=content-state  *content-state
  =/  request=client-request
    [%claim 0v42 (add now ~h1) ~[[%scry ~zod /one]]]
  =/  first=(unit [provider-body content-state])
    (~(prepare claims [now state]) request %one 0x1)
  ?>  ?=(^ first)
  =/  second=(unit [provider-body content-state])
    (~(prepare claims [now +.u.first]) request %two 0x1)
  ?>  ?=(^ second)
  =/  released=(unit [provider-body content-state])
    (~(prepare claims [now +.u.second]) [%release 0v42] %one 0x1)
  ?>  ?=(^ released)
  =/  last=(unit [provider-body content-state])
    (~(prepare claims [now +.u.released]) [%release 0v42] %two 0x1)
  ?>  ?=(^ last)
  ;:  weld
    (expect !>(?=(%serve -.status.-.u.released)))
    (expect !>(?=(%withdraw -.status.-.u.last)))
    (expect-eq !>(4) !>(revision.-.u.last))
  ==
--
