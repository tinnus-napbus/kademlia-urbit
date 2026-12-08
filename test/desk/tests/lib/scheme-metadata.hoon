/-  *scheme-metadata, sm=scheme-metadata
/+  metadata=scheme-metadata, records=scheme-record, *test
|%
++  index-valid
  |=  state=state:sm
  ^-  ?
  =/  expected=(map provider-key @da)
    %-  ~(rep by providers.state)
    |=  [[key=provider-key value=provider] out=(map provider-key @da)]
    =/  deadline=(unit @da)
      %-  ~(rep by claims.value)
      |=  [[owner=@tas claim=claim] deadline=(unit @da)]
      `?~(deadline expires.claim (min u.deadline expires.claim))
    ?~  deadline  out
    (~(put by out) key u.deadline)
  =/  earliest=(unit @da)
    %-  ~(rep by expected)
    |=  [[key=provider-key deadline=@da] out=(unit @da)]
    `?~(out deadline (min u.out deadline))
  =/  entries=(set expiry)
    %-  ~(rep by expected)
    |=  [[key=provider-key deadline=@da] out=(set expiry)]
    (~(put in out) [deadline key])
  =/  due=(set provider-key)
    %-  ~(rep by expected)
    |=  [[key=provider-key deadline=@da] out=(set provider-key)]
    ?:  (gth deadline (add ~2026.1.1 ~s200))  out
    (~(put in out) key)
  ?&  =(expected deadlines.state)
      =(entries (~(gas in *(set expiry)) ~(tap in expiries.state)))
      =(earliest ~(next-expiry metadata [state ~zod ~2026.1.1]))
      =(due (~(gas in *(set provider-key)) ~(due metadata [state ~zod (add ~2026.1.1 ~s200)])))
  ==
::
++  test-index-matches-full-scan-through-churn
  =|  state=state:sm
  =/  step  0
  |-  ^-  tang
  ?:  =(step 768)  ~
  =/  content=digest:cr  (mod (mul step 37) 193)
  =/  scheme=scheme:cs  ?:(=(0 (mod step 2)) %urbit %groundwire)
  =/  owner=@tas  ?:(=(0 (mod step 3)) %one %two)
  =/  action
    ?:  =(0 (mod step 5))
      (~(apply metadata [state ~zod ~2026.1.1]) owner [scheme [%release content]])
    (~(apply metadata [state ~zod ~2026.1.1]) owner [scheme [%claim content (add ~2026.1.1 (mul ~s1 +((mod step 397)))) ~[[%custom %test 1]]]])
  ?.  (index-valid state.action)  (expect !>(|))
  $(step +(step), state state.action)
::
++  test-renewal-moves-index-and-release-preserves-history
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%urbit [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %one [%urbit [%claim 0v42 ~2029.1.1 ~[[%custom %test 1]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %two [%urbit [%claim 0v42 ~2028.1.1 ~[[%custom %test 2]]]])
  =/  fourth  (~(expire metadata [state.third ~zod ~2028.1.1]) [%urbit 0v42])
  =/  fifth  (~(apply metadata [state.fourth ~zod ~2028.1.1]) %one [%urbit [%release 0v42]])
  ;:  weld
    (expect-eq !>(`~2029.1.1) !>(~(next-expiry metadata [state.second ~zod ~2026.1.1])))
    (expect-eq !>(`~2028.1.1) !>(~(next-expiry metadata [state.third ~zod ~2026.1.1])))
    (expect-eq !>(`~2029.1.1) !>(~(next-expiry metadata [state.fourth ~zod ~2028.1.1])))
    (expect-eq !>(`(unit @da)`~) !>(~(next-expiry metadata [state.fifth ~zod ~2028.1.1])))
    (expect !>(?=(~ deadlines.state.fifth)))
    (expect !>(?=(~ expiries.state.fifth)))
    (expect-eq !>(5) !>(revision:(~(got by providers.state.fifth) [%urbit 0v42])))
  ==
::
++  test-equal-deadlines-remain-distinct
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%urbit [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %one [%groundwire [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %one [%urbit [%claim 0v43 ~2028.1.1 ~[[%custom %test 1]]]])
  =/  fourth  (~(expire metadata [state.third ~zod ~2027.1.1]) [%urbit 0v42])
  ;:  weld
    (expect-eq !>(2) !>((lent ~(due metadata [state.third ~zod ~2027.1.1]))))
    (expect-eq !>(`(list provider-key)`~[[%groundwire 0v42]]) !>(~(due metadata [state.fourth ~zod ~2027.1.1])))
    (expect-eq !>(`~2027.1.1) !>(~(next-expiry metadata [state.fourth ~zod ~2027.1.1])))
  ==
::
++  test-name-revisions-are-scheme-scoped
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%urbit [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v43]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %two [%groundwire [%write-name %gemtext /index [%delete [%cas 1]]]])
  ;:  weld
    (expect-eq !>(1) !>(revision:(~(got by names.state.third) [%urbit %gemtext /index])))
    (expect-eq !>(2) !>(revision:(~(got by names.state.third) [%groundwire %gemtext /index])))
    (expect-eq !>(`target:cr`[%content 0v42]) !>(target:(~(got by names.state.third) [%urbit %gemtext /index])))
    (expect-eq !>(`target:cr`[%deleted ~]) !>(target:(~(got by names.state.third) [%groundwire %gemtext /index])))
  ==
::
++  test-same-scheme-writers-share-cas
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v43]]]])
  ;:  weld
    (expect-eq !>(`result:sm`[%revision-conflict 1]) !>(result.second))
    (expect-eq !>(state.first) !>(state.second))
  ==
::
++  test-name-key-and-signed-body-include-scheme
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%urbit [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]])
  =/  second  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]])
  ?>  ?=(%committed -.result.first)
  ?>  ?=(%committed -.result.second)
  =/  a  (snag 0 bodies.result.first)
  =/  b  (snag 0 bodies.result.second)
  ;:  weld
    (expect !>(!=((record-key:records a) (record-key:records b))))
    (expect !>(!=((message:records a) (message:records b))))
    (expect-eq !>(`identity:cs`[%groundwire ~zod]) !>((publisher:records b)))
  ==
::
++  test-read-name-stays-in-scheme
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]])
  =/  absent  (~(apply metadata [state.first ~zod ~2026.1.1]) %one [%urbit [%read-name %gemtext /index]])
  =/  found  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%groundwire [%read-name %gemtext /index]])
  ;:  weld
    (expect-eq !>(`result:sm`[%name ~]) !>(result.absent))
    (expect-eq !>(`result:sm`[%name `[1 ~ [%content 0v42]]]) !>(result.found))
    (expect-eq !>(state.first) !>(state.found))
  ==
::
++  test-provider-withdrawal-does-not-cross-schemes
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%urbit [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %one [%groundwire [%claim 0v42 ~2028.1.1 ~[[%custom %test 2]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %one [%groundwire [%release 0v42]])
  ?>  ?=(%committed -.result.third)
  =/  body  (snag 0 bodies.result.third)
  ?>  ?=(%provider -.body)
  ;:  weld
    (expect-eq !>(1) !>(revision:(~(got by providers.state.third) [%urbit 0v42])))
    (expect-eq !>(2) !>(revision.value.body))
    (expect-eq !>(`provider-status:cr`[%withdraw ~]) !>(status.value.body))
    (expect-eq !>(~2028.1.1) !>(expires.value.body))
    (expect-eq !>(1) !>(~(wyt by claims:(~(got by providers.state.third) [%urbit 0v42]))))
  ==
::
++  test-provider-claims-aggregate-within-scheme
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%groundwire [%claim 0v42 ~2028.1.1 ~[[%custom %test 2]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %one [%groundwire [%release 0v42]])
  ?>  ?=(%committed -.result.third)
  =/  body  (snag 0 bodies.result.third)
  ?>  ?=(%provider -.body)
  ;:  weld
    (expect-eq !>(3) !>(revision.value.body))
    (expect-eq !>(~2028.1.1) !>(expires.value.body))
    (expect-eq !>(`provider-status:cr`[%serve ~[[%custom %test 2]]]) !>(status.value.body))
  ==
::
++  test-claim-expiry-republishes-remaining-owner
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%groundwire [%claim 0v42 ~2028.1.1 ~[[%custom %test 2]]]])
  =/  due  ~(due metadata [state.second ~zod ~2027.1.1])
  =/  third  (~(expire metadata [state.second ~zod ~2027.1.1]) [%groundwire 0v42])
  ?>  ?=(%committed -.result.third)
  =/  body  (snag 0 bodies.result.third)
  ?>  ?=(%provider -.body)
  ;:  weld
    (expect-eq !>(`(list [scheme=scheme:cs content=digest:cr])`~[[%groundwire 0v42]]) !>(due))
    (expect-eq !>(`provider-status:cr`[%serve ~[[%custom %test 2]]]) !>(status.value.body))
    (expect-eq !>(`(list [scheme=scheme:cs content=digest:cr])`~) !>(~(due metadata [state.third ~zod ~2027.1.1])))
  ==
::
++  test-invalid-claim-does-not-allocate-revision
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%claim 0v42 ~2026.1.1 ~[[%custom %test 1]]]])
  ;:  weld
    (expect-eq !>(`result:sm`[%failed %invalid]) !>(result.first))
    (expect-eq !>(*state:sm) !>(state.first))
  ==
::
++  test-topic-and-ancestor-records-retain-scheme
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%write-topic /foo/bar/baz [%set [%cas 0] ~2027.1.1 [%test 0v42 1]]]])
  ?>  ?=(%committed -.result.first)
  ;:  weld
    (expect-eq !>(3) !>((lent bodies.result.first)))
    (expect !>((levy bodies.result.first |=(body=body:sr =([%groundwire ~zod] (publisher:records body))))))
    (expect !>((levy bodies.result.first body-valid:records)))
  ==
::
++  test-topic-revisions-are-scheme-scoped
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%urbit [%write-topic /foo/bar [%set [%cas 0] ~2027.1.1 [%test 0v42 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%groundwire [%write-topic /foo/bar [%set [%cas 0] ~2028.1.1 [%test 0v43 2]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %two [%groundwire [%write-topic /foo/bar [%delete [%cas 1]]]])
  ?>  ?=(%committed -.result.third)
  =/  withdrawn=?
    %+  levy  bodies.result.third
    |=  body=body:sr
    ?-  -.body
      %catalog   withdrawn.value.body
      %edge      withdrawn.value.body
      %pointer   |
      %provider  |
    ==
  ;:  weld
    (expect-eq !>(1) !>(revision.head:(~(got by topics.state.third) [%urbit /foo/bar])))
    (expect-eq !>(2) !>(revision.head:(~(got by topics.state.third) [%groundwire /foo/bar])))
    (expect !>(withdrawn))
  ==
::
++  test-delete-unknown-topic-retains-revision-without-fabricating-record
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%write-topic /foo [%delete [%cas 0]]]])
  ;:  weld
    (expect-eq !>(`result:sm`[%committed 1 ~]) !>(result.first))
    (expect-eq !>(1) !>(revision.head:(~(got by topics.state.first) [%groundwire /foo])))
  ==
::
++  test-invalid-scheme-does-not-mutate
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%$ [%release 0v42]])
  ;:  weld
    (expect-eq !>(`result:sm`[%failed %invalid]) !>(result.first))
    (expect-eq !>(*state:sm) !>(state.first))
  ==
::
++  test-no-expiry-before-deadline-and-idempotent-expiry
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  early  (~(expire metadata [state.first ~zod ~2026.1.1]) [%groundwire 0v42])
  =/  expired  (~(expire metadata [state.first ~zod ~2027.1.1]) [%groundwire 0v42])
  =/  again  (~(expire metadata [state.expired ~zod ~2027.1.1]) [%groundwire 0v42])
  ;:  weld
    (expect-eq !>(state.first) !>(state.early))
    (expect-eq !>(state.expired) !>(state.again))
    (expect-eq !>(`result:sm`[%committed 2 ~]) !>(result.again))
    (expect-eq !>(`(unit @da)`~) !>(~(next-expiry metadata [state.expired ~zod ~2027.1.1])))
  ==
::
++  test-global-expiry-timer-finds-earliest-across-schemes
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%claim 0v42 ~2029.1.1 ~[[%custom %test 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%groundwire [%claim 0v42 ~2028.1.1 ~[[%custom %test 2]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %one [%urbit [%claim 0v43 ~2027.1.1 ~[[%custom %test 1]]]])
  ;:  weld
    (expect-eq !>(`~2028.1.1) !>(~(next-expiry metadata [state.second ~zod ~2026.1.1])))
    (expect-eq !>(`~2027.1.1) !>(~(next-expiry metadata [state.third ~zod ~2026.1.1])))
  ==
::
++  test-topic-withdrawal-outlives-older-longer-announcement
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%groundwire [%write-topic /foo/bar [%set [%cas 0] ~2029.1.1 [%test 0v42 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %one [%groundwire [%write-topic /foo/bar [%set [%cas 1] ~2027.1.1 [%test 0v43 1]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %one [%groundwire [%write-topic /foo/bar [%delete [%cas 2]]]])
  ?>  ?=(%committed -.result.third)
  =/  expires=?
    %+  levy  bodies.result.third
    |=  body=body:sr
    ?-  -.body
      %catalog   =(~2029.1.1 expires.value.body)
      %edge      =(~2029.1.1 expires.value.body)
      %pointer   |
      %provider  |
    ==
  (expect !>(expires))
--
