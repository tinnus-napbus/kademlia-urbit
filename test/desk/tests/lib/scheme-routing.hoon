/-  sr=scheme-routing, cs=content-scheme, *kademlia
/+  routing=scheme-routing, kad=kademlia, schemes=content-scheme, *test
|%
++  cfg  [20 20 3 12 %kademlia-urbit-v1]
++  now  ~2026.11.9
++  self  (~(ship-to-node kad cfg) ~zod)
++  peer  (~(ship-to-node kad cfg) ~nec)
++  registry
  ^-  registry:cs
  :-  3
  %-  malt
  ^-  (list [scheme:cs registration:cs])
  :~  [%urbit `registration:cs`[1 ~ & ~]]
      [%test `registration:cs`[2 `%verifier & (silt ~[~zod ~nec])]]
      [%other `registration:cs`[3 `%verifier & (silt ~[~wes])]]
  ==
++  initial
  ^-  state:sr
  ~(reconcile routing [cfg self now registry [1 ~]])
++  seeded
  ^-  state:sr
  (~(heard routing [cfg self now registry initial]) %test peer &)
++  request
  ^-  query:sr
  =/  started=[query:sr state:sr]
    (need (~(start routing [cfg self now registry seeded]) %test peer))
  =/  dispatched=[peers=(list node-id) state=lookup]
    (~(dispatch kad cfg) lookup.-.started)
  -.started(lookup state.dispatched)
::
++  test-independent-memberships
  =/  state=state:sr  seeded
  =/  test-table=table  routing:(~(got by overlays.state) %test)
  =/  other-table=table  routing:(~(got by overlays.state) %other)
  ;:  weld
    (expect-eq !>(3) !>(~(wyt by overlays.state)))
    (expect-eq !>(4) !>(next-epoch.state))
    (expect-eq !>(`contacts`~[[peer now 0]]) !>((~(contacts kad cfg) test-table)))
    (expect-eq !>(`contacts`~) !>((~(contacts kad cfg) other-table)))
    (expect !>((~(table-valid kad cfg) self test-table)))
    (expect-eq !>(state) !>(~(reconcile routing [cfg self +(now) registry state])))
  ==
::
++  test-verifier-replacement-and-outage-preserve-routing
  =/  replacement=registry-result:cs
    (change:schemes registry [%register %test %renamed])
  ?>  ?=(%ok -.replacement)
  =/  removed=registry-result:cs
    (change:schemes value.replacement [%unregister %test])
  ?>  ?=(%ok -.removed)
  ;:  weld
    (expect-eq !>(seeded) !>(~(reconcile routing [cfg self +(now) value.replacement seeded])))
    (expect-eq !>(seeded) !>(~(reconcile routing [cfg self +(now) value.removed seeded])))
  ==
::
++  test-seeds-are-scoped-and-not-live-contacts
  =/  a=[query:sr state:sr]
    (need (~(start routing [cfg self now registry initial]) %test peer))
  =/  b=[query:sr state:sr]
    (need (~(start routing [cfg self now registry initial]) %other peer))
  ;:  weld
    (expect-eq !>(`lookup-candidates`~[[peer %unasked]]) !>(candidates.lookup.-.a))
    (expect-eq !>(`lookup-candidates`~[[(~(ship-to-node kad cfg) ~wes) %unasked]]) !>(candidates.lookup.-.b))
    (expect-eq !>(initial) !>(+.a))
    (expect-eq !>(initial) !>(+.b))
    (expect-eq !>(`(unit [query:sr state:sr])`~) !>((~(start routing [cfg self now registry initial]) %unknown peer)))
    (expect-eq !>(`(unit [query:sr state:sr])`~) !>((~(start routing [cfg self now registry initial]) %test (bex 128))))
  ==
::
++  test-client-only-lookups-do-not-retain-contacts
  =/  left=registry-result:cs  (change:schemes registry [%leave %test])
  ?>  ?=(%ok -.left)
  =/  state=state:sr  ~(reconcile routing [cfg self now value.left seeded])
  =/  started=[query:sr state:sr]
    (need (~(start routing [cfg self now value.left state]) %test peer))
  =/  dispatched=[peers=(list node-id) state=lookup]
    (~(dispatch kad cfg) lookup.-.started)
  =/  answered=[query:sr state:sr]
    (~(receive routing [cfg self now value.left state]) %test peer ~ -.started(lookup state.dispatched))
  ;:  weld
    (expect-eq !>(`(unit @ud)`~) !>(epoch.-.started))
    (expect-eq !>(state) !>(+.answered))
    (expect-eq !>(`(unit (list node-id))`[~ ~[peer]]) !>((~(lookup-result kad cfg) lookup.-.answered)))
    (expect-eq !>(`(unit contacts)`~) !>((~(nearest routing [cfg self now value.left state]) %test peer 20 ~)))
    (expect-eq !>(state) !>((~(heard routing [cfg self now value.left state]) %test peer &)))
  ==
::
++  test-responses-cannot-cross-schemes
  =/  answered=[query:sr state:sr]
    (~(receive routing [cfg self +(now) registry seeded]) %test peer ~ request)
  ;:  weld
    (expect-eq !>([request seeded]) !>((~(receive routing [cfg self +(now) registry seeded]) %other peer ~ request)))
    (expect-eq !>([request seeded]) !>((~(receive routing [cfg self +(now) registry seeded]) %test (bex 128) ~ request)))
    (expect-eq !>((~(got by overlays:seeded) %other)) !>((~(got by overlays.+.answered) %other)))
    (expect-eq !>(`(unit (list node-id))`[~ ~[peer]]) !>((~(lookup-result kad cfg) lookup.-.answered)))
    (expect-eq !>(answered) !>((~(receive routing [cfg self (add 2 now) registry +.answered]) %test peer ~ -.answered)))
  ==
::
++  test-leave-rejoin-rejects-old-membership-writes
  =/  left=registry-result:cs  (change:schemes registry [%leave %test])
  ?>  ?=(%ok -.left)
  =/  absent=state:sr  ~(reconcile routing [cfg self now value.left seeded])
  =/  state=state:sr  ~(reconcile routing [cfg self now registry absent])
  =/  answered=[query:sr state:sr]
    (~(receive routing [cfg self +(now) registry state]) %test peer ~ request)
  =/  failed=[query:sr state:sr]
    (~(timeout routing [cfg self +(now) registry state]) peer 1 request)
  ;:  weld
    (expect !>(!(~(has by overlays.absent) %test)))
    (expect !>(!=(epoch:(~(got by overlays:seeded) %test) epoch:(~(got by overlays.state) %test))))
    (expect-eq !>(state) !>(+.answered))
    (expect-eq !>(state) !>(+.failed))
    (expect-eq !>(0) !>(in-flight.lookup.-.answered))
    (expect-eq !>(0) !>(in-flight.lookup.-.failed))
    (expect-eq !>((~(got by overlays:seeded) %other)) !>((~(got by overlays.state) %other)))
  ==
::
++  test-requester-membership-and-nearest-isolation
  ;:  weld
    (expect-eq !>(initial) !>((~(heard routing [cfg self now registry initial]) %test peer |)))
    (expect-eq !>(initial) !>((~(heard routing [cfg self now registry initial]) %unknown peer &)))
    (expect-eq !>(initial) !>((~(heard routing [cfg self now registry initial]) %test (bex 128) &)))
    (expect-eq !>(`(unit contacts)`[~ ~[[peer now 0]]]) !>((~(nearest routing [cfg self now registry seeded]) %test peer 20 ~)))
    (expect-eq !>(`(unit contacts)`[~ ~]) !>((~(nearest routing [cfg self now registry seeded]) %other peer 20 ~)))
    (expect-eq !>(`(unit contacts)`[~ ~]) !>((~(nearest routing [cfg self now registry seeded]) %test peer 20 `peer)))
  ==
::
++  test-timeout-only-penalizes-own-overlay
  =/  both=state:sr  (~(heard routing [cfg self now registry seeded]) %other peer &)
  =/  failed=[query:sr state:sr]
    (~(timeout routing [cfg self +(now) registry both]) peer 1 request)
  ;:  weld
    (expect-eq !>(`contacts`~) !>((~(contacts kad cfg) routing:(~(got by overlays.+.failed) %test))))
    (expect-eq !>((~(got by overlays.both) %other)) !>((~(got by overlays.+.failed) %other)))
    (expect-eq !>(0) !>(in-flight.lookup.-.failed))
    (expect-eq !>(failed) !>((~(timeout routing [cfg self (add 2 now) registry +.failed]) peer 1 -.failed)))
  ==
::
++  test-refresh-selects-global-oldest-and-earliest-future
  =/  state=state:sr  initial
  =.  overlays.state
    (~(put by overlays.state) %test [7 [%fork [%leaf [(sub now ~h2) [0 ~] [0 ~]]] [%leaf [now [0 ~] [0 ~]]]]])
  =.  overlays.state
    (~(put by overlays.state) %other [8 [%leaf [(sub now ~m30) [0 ~] [0 ~]]]])
  =/  scan=refresh-plan:sr
    (~(scan-refresh routing [cfg self now registry state]) ~h1)
  ;:  weld
    (expect-eq !>(`(unit refresh-candidate:sr)`[~ %test 1 0x0 (sub now ~h2)]) !>(due.scan))
    (expect-eq !>(`(unit @da)`[~ (add now ~m30)]) !>(future.scan))
    (expect-eq !>(`refresh-plan:sr`[~ ~]) !>((~(scan-refresh routing [cfg self now registry *state:sr]) ~h1)))
    (expect-eq !>(`refresh-plan:sr`[~ `(add now ~h1)]) !>((~(scan-refresh routing [cfg self now registry initial]) ~h1)))
  ==
::
++  test-refresh-does-not-consider-left-scheme
  =/  state=state:sr  initial
  =.  overlays.state
    (~(put by overlays.state) %test [7 [%leaf [(sub now ~h2) [0 ~] [0 ~]]]])
  =/  left=registry-result:cs  (change:schemes registry [%leave %test])
  ?>  ?=(%ok -.left)
  =.  state  ~(reconcile routing [cfg self now value.left state])
  %+  expect-eq  !>(`refresh-plan:sr`[~ `(add now ~h1)])
  !>((~(scan-refresh routing [cfg self now value.left state]) ~h1))
::
++  test-client-query-does-not-populate-subsequent-join
  =/  left=registry-result:cs  (change:schemes registry [%leave %test])
  ?>  ?=(%ok -.left)
  =/  state=state:sr  ~(reconcile routing [cfg self now value.left initial])
  =/  started=[query:sr state:sr]
    (need (~(start routing [cfg self now value.left state]) %test peer))
  =/  dispatched=[peers=(list node-id) state=lookup]
    (~(dispatch kad cfg) lookup.-.started)
  =.  state  ~(reconcile routing [cfg self now registry state])
  =/  answered=[query:sr state:sr]
    (~(receive routing [cfg self now registry state]) %test peer ~ -.started(lookup state.dispatched))
  ;:  weld
    (expect-eq !>(state) !>(+.answered))
    (expect-eq !>(0) !>(in-flight.lookup.-.answered))
  ==
--
