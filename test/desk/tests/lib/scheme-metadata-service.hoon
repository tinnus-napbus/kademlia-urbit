/-  ms=scheme-metadata-service, sm=scheme-metadata, ss=scheme-record-service
/-  sr=scheme-record, cs=content-scheme
/-  gw=groundwire-introduction
/+  driver=scheme-metadata-service, records=scheme-record, record-crypto=urbit-record-crypto, groundwire=groundwire-record, *test
|%
++  sign-fixture
  |=  [our=@p now=@da bodies=(list body:sr)]
  ^-  (unit (list record:sr))
  `(turn bodies |=(body=body:sr [body now]))
::
++  context
  |=  [state=state:ms family=?(%routing %discovery) now=@da]
  ^-  [state=state:ms bowl=bowl:gall family=?(%routing %discovery) registry=registry:cs ready=? config=settings:ms]
  =/  bowl=bowl:gall  *bowl:gall
  :*  state
      bowl(our ~zod, src ~zod, dap ?:(=(%routing family) %content-routing %content-discovery), now now)
      family
      [1 (~(put by *(map scheme:cs registration:cs)) %groundwire [1 `%groundwire-verifier & ~])]
      &
      [~m5 ~h12 8 65.536 ~ 67.108.864]
  ==
::
++  replies
  |=  cards=(list card:agent:gall)
  ^-  (list result:ms)
  %+  murn  cards
  |=  card=card:agent:gall
  ?.  ?=([%pass * %agent * %poke %scheme-metadata-reply-1 *] card)  ~
  `result:!<(reply:ms +>+>+>.card)
::
++  test-commit-and-replication-are-distinct
  =/  local  driver(sign sign-fixture)
  =/  started  (~(start local (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]]])
  =/  id=@uv  p:(snag 0 ~(tap by tasks.state.started))
  =/  completed  (~(receive local (context state.started %routing ~2026.1.1)) id [%done (silt ~[~zod]) ~ ~ ~ |])
  ;:  weld
    (expect-eq !>(`(list result:ms)`~[[%committed 1]]) !>((replies cards.started)))
    (expect-eq !>(1) !>(~(wyt by tasks.state.started)))
    (expect-eq !>(0) !>(~(wyt by tasks.state.completed)))
    (expect-eq !>(0) !>(~(wyt by batches.state.completed)))
    (expect-eq !>(1) !>((lent (replies cards.completed))))
    (expect-eq !>(%replication) !>(-:(snag 0 (replies cards.completed))))
  ==
::
++  test-signing-failure-does-not-commit
  =/  failed  (~(start driver (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]]])
  ;:  weld
    (expect-eq !>(*state:ms) !>(state.failed))
    (expect-eq !>(`(list result:ms)`~[[%failed %unavailable]]) !>((replies cards.failed)))
  ==
::
++  test-urbit-does-not-get-a-second-authority
  =/  failed  (~(start driver (context *state:ms %routing ~2026.1.1)) %browser [/caller [%urbit [%read-name %gemtext /index]]])
  ;:  weld
    (expect-eq !>(*state:ms) !>(state.failed))
    (expect-eq !>(`(list result:ms)`~[[%failed %unsupported]]) !>((replies cards.failed)))
  ==
::
++  test-wrong-agent-family-is-rejected
  =/  failed  (~(start driver (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%read-topic /foo]]])
  (expect-eq !>(`(list result:ms)`~[[%failed %invalid]]) !>((replies cards.failed)))
::
++  test-read-does-not-sign-or-schedule
  =/  read  (~(start driver (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%read-name %gemtext /index]]])
  ;:  weld
    (expect-eq !>(`(list result:ms)`~[[%name ~]]) !>((replies cards.read)))
    (expect-eq !>(*state:ms) !>(state.read))
    (expect-eq !>(1) !>((lent cards.read)))
  ==
::
++  test-timeout-drains-batch-and-ignores-late-reply
  =/  local  driver(sign sign-fixture)
  =/  started  (~(start local (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]]])
  =/  id=@uv  p:(snag 0 ~(tap by tasks.state.started))
  =/  expired  ~(tick local (context state.started %routing (add ~2026.1.1 ~m5)))
  =/  late  (~(receive local (context state.expired %routing (add ~2026.1.1 ~m6))) id [%done (silt ~[~zod]) ~ ~ ~ |])
  ;:  weld
    (expect-eq !>((add ~2026.1.1 ~h12)) !>(refresh-at.state.started))
    (expect-eq !>((add ~2026.1.1 ~h12)) !>(refresh-at.state.expired))
    (expect-eq !>(0) !>(~(wyt by tasks.state.expired)))
    (expect-eq !>(0) !>(~(wyt by batches.state.expired)))
    (expect-eq !>(1) !>((lent (replies cards.expired))))
    (expect-eq !>(state.expired) !>(state.late))
    (expect-eq !>(`(list card:agent:gall)`~) !>(cards.late))
  ==
::
++  test-topic-batch-completes-once-after-all-replies
  =/  local  driver(sign sign-fixture)
  =/  started  (~(start local (context *state:ms %discovery ~2026.1.1)) %browser [/caller [%groundwire [%write-topic /foo/bar/baz [%set [%cas 0] ~2027.1.1 [%test 0v42 1]]]]])
  =/  tasks=(list @uv)  ~(tap in ~(key by tasks.state.started))
  =/  state=state:ms  state.started
  =/  notices=(list result:ms)  ~
  |-
  ?~  tasks
    ;:  weld
      (expect-eq !>(1) !>((lent notices)))
      (expect-eq !>(%replication) !>(-:(snag 0 notices)))
      (expect-eq !>(0) !>(~(wyt by batches.state)))
      (expect-eq !>(0) !>(~(wyt by tasks.state)))
    ==
  =/  done  (~(receive local (context state %discovery ~2026.1.1)) i.tasks [%done (silt ~[~zod]) ~ ~ ~ |])
  $(tasks t.tasks, state state.done, notices (weld notices (replies cards.done)))
::
++  test-refresh-keeps-revision-and-uses-current-evidence
  =/  local  driver(sign sign-fixture)
  =/  started  (~(start local (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]]])
  =/  done  (~(receive local (context state.started %routing ~2026.1.1)) p:(snag 0 ~(tap by tasks.state.started)) [%done (silt ~[~zod]) ~ ~ ~ |])
  =/  refreshed  ~(tick local (context state.done %routing (add ~2026.1.1 ~h12)))
  =/  publications=(list record:sr)
    %+  murn  cards.refreshed
    |=  card=card:agent:gall
    ?.  ?=([%pass * %agent * %poke %scheme-record-command-1 *] card)  ~
    =/  command  !<(command:ss +>+>+>.card)
    ?.  ?=(%publish -.request.command)  ~
    `value.request.command
  =/  record  (snag 0 publications)
  ?>  ?=(%pointer -.body.record)
  ;:  weld
    (expect-eq !>(1) !>(revision.value.body.record))
    (expect-eq !>((add ~2026.1.1 ~h12)) !>(evidence.record))
    (expect-eq !>(`(list result:ms)`~) !>((replies cards.refreshed)))
    (expect-eq !>(metadata.state.done) !>(metadata.state.refreshed))
  ==
::
++  test-failed-expiry-signing-does-not-spin
  =/  local  driver(sign sign-fixture)
  =/  started  (~(start local (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%claim 0v42 (add ~2026.1.1 ~s30) ~[[%custom %test 1]]]]])
  =/  failed  ~(tick driver (context state.started %routing (add ~2026.1.1 ~s30)))
  ;:  weld
    (expect-eq !>(metadata.state.started) !>(metadata.state.failed))
    (expect-eq !>(`(add ~2026.1.1 ~s90)) !>(wake.state.failed))
  ==
::
++  test-publication-budget-failure-is-atomic
  =/  local  driver(sign sign-fixture)
  =/  sample  (context *state:ms %routing ~2026.1.1)
  =.  config.sample  [~m5 ~h12 8 1 ~ 1]
  =/  failed  (~(start local sample) %browser [/caller [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]]])
  ;:  weld
    (expect-eq !>(*state:ms) !>(state.failed))
    (expect-eq !>(`(list result:ms)`~[[%failed %too-large]]) !>((replies cards.failed)))
  ==
::
++  test-unregistered-or-unavailable-never-falls-back
  =/  local  driver(sign sign-fixture)
  =/  sample  (context *state:ms %routing ~2026.1.1)
  =/  missing  (~(start local sample(registry [0 ~])) %browser [/caller [%groundwire [%read-name %gemtext /index]]])
  =/  waiting  (~(start local sample(ready |)) %browser [/caller [%groundwire [%read-name %gemtext /index]]])
  ;:  weld
    (expect-eq !>(`(list result:ms)`~[[%failed %unsupported]]) !>((replies cards.missing)))
    (expect-eq !>(`(list result:ms)`~[[%failed %unavailable]]) !>((replies cards.waiting)))
    (expect-eq !>(*state:ms) !>(state.missing))
    (expect-eq !>(*state:ms) !>(state.waiting))
  ==
::
++  test-pending-bytes-cover-all-concurrent-publications
  =/  local  driver(sign sign-fixture)
  =/  first  (~(start local (context *state:ms %routing ~2026.1.1)) %browser [/caller [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]]])
  =/  sample  (context state.first %routing ~2026.1.1)
  =.  max-pending-bytes.config.sample  pending-bytes.state.first
  =/  second  (~(start local sample) %browser [/caller [%groundwire [%write-name %gemtext /another [%set [%cas 0] ~ [%content 0v42]]]]])
  =/  done  (~(receive local (context state.first %routing ~2026.1.1)) p:(snag 0 ~(tap by tasks.state.first)) [%failed %dependency-failed])
  ;:  weld
    (expect-eq !>(`(list result:ms)`~[[%failed %too-large]]) !>((replies cards.second)))
    (expect-eq !>(state.first) !>(state.second))
    (expect-eq !>(0) !>(pending-bytes.state.done))
  ==
::
++  with-groundwire
  |=  [running=? exported=exported:gw test=(trap tang)]
  ^-  tang
  =/  result
    %+  mock  [test %9 2 %0 1]
    |=  [ref=* path=*]
    ^-  (unit (unit))
    ?:  ?=([%gu @ %gw-btc @ %$ ~] path)  ``running
    ?:  ?=([%gx @ %gw-btc @ %contact-bundle %v1 @ %noun ~] path)  ``exported
    ?:  ?=([%j @ %life @ @ ~] path)  ``1
    ?:  ?=([%j @ %vein @ @ ~] path)
      =/  key  (pit:nu:cric:crypto 512 ~zod %b ~)
      ``sec:ex:key
    ~
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-scry p.result] !!)
    %2  p.result
  ==
::
++  test-live-signing-includes-bundle-and-valid-signature
  %^  with-groundwire  &
    [%bundle [%contact-bundle-1 ~zod ~ `~zod]]
  |.
  =/  body=body:sr  [%pointer [%groundwire ~zod] %gemtext /index 1 ~ [%content 0v42]]
  =/  signed  (need (sign-live:driver ~zod ~2026.1.1 ~[body]))
  =/  record=record:sr  (snag 0 signed)
  =/  proof  (need (parse:groundwire (verification:records record)))
  =/  key  (pit:nu:cric:crypto 512 ~zod %b ~)
  ;:  weld
    (expect-eq !>(body) !>(body.record))
    (expect-eq !>(`(jam `bundle:gw`[%contact-bundle-1 ~zod ~ `~zod])) !>(bundle.proof))
    (expect-eq !>(%valid) !>((check:record-crypto ~zod (message:records body) signature.proof `[1 pub:ex:key] |)))
  ==
::
++  test-live-signing-refuses-unavailable-or-wrong-export
  ;:  weld
    %^  with-groundwire  |
      [%failed ~zod %missing]
    |.
    (expect-eq !>(~) !>((sign-live:driver ~zod ~2026.1.1 ~[[%pointer [%groundwire ~zod] %gemtext /index 1 ~ [%content 0v42]]])))
  ::
    %^  with-groundwire  &
      [%failed ~zod %unverified]
    |.
    (expect-eq !>(~) !>((sign-live:driver ~zod ~2026.1.1 ~[[%pointer [%groundwire ~zod] %gemtext /index 1 ~ [%content 0v42]]])))
  ::
    %^  with-groundwire  &
      [%bundle [%contact-bundle-1 ~nec ~ `~nec]]
    |.
    (expect-eq !>(~) !>((sign-live:driver ~zod ~2026.1.1 ~[[%pointer [%groundwire ~zod] %gemtext /index 1 ~ [%content 0v42]]])))
  ==
--
