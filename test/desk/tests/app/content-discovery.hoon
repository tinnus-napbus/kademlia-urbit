/-  *kademlia, *kademlia-agent, *content-routing, *content-discovery, *content-discovery-agent, *bounded-poke
/+  discovery=content-discovery, *test
/=  agent  /app/content-discovery
|%
++  test-local-replication-failure-keeps-committed-metadata
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  sap.clock  /gall/one
  =/  initialized  on-init:~(. agent clock)
  =/  started
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %one /write [%browse /test]]))
  =/  committed=discovery-state  (get-state on-save:+.started)
  =.  topic-heads.committed
    (~(put by topic-heads.committed) /test [1 ~2100.1.1 `[%test 0v42 1]])
  =.  local-revisions.committed  (~(put by local-revisions.committed) 0v1 1)
  =/  written  (on-load:+.started !>(`discovery-saved-state`[committed %off]))
  =/  failed  (on-agent:+.written /lookup/0v1 [%poke-ack `~])
  =/  after=discovery-state  (get-state on-save:+.failed)
  =/  repeated  (on-agent:+.failed /lookup/0v1 [%poke-ack `~])
  ;:  weld
    (expect-eq !>(`(list local-reply)`~[[/write [%replication 1 [%failed %dependency-failed]]]]) !>((local-replies -.failed)))
    (expect-eq !>(topic-heads.committed) !>(topic-heads.after))
    (expect-eq !>(origins.committed) !>(origins.after))
    (expect !>(?=(~ callbacks.after)))
    (expect !>(?=(~ local-revisions.after)))
    (expect !>(?=(~ completed-public.after)))
    (expect !>(?=(~ (local-replies -.repeated))))
  ==
::
++  test-local-read-and-conflict-do-not-start-replication
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  sap.clock  /gall/reader
  =/  initialized  on-init:~(. agent clock)
  =/  state=discovery-state  (get-state on-save:+.initialized)
  =.  topic-heads.state
    (~(put by topic-heads.state) /test [7 ~2000.1.1 ~])
  =/  loaded  (on-load:+.initialized !>(`discovery-saved-state`[state %off]))
  =/  read
    (on-poke:+.loaded %content-discovery-local-1 !>(`local-command`[/read [%read-topic /test]]))
  =/  conflict
    (on-poke:+.read %content-discovery-local-1 !>(`local-command`[/write [%write-topic /test [%delete [%cas 6]]]]))
  =/  after=discovery-state  (get-state on-save:+.conflict)
  ;:  weld
    (expect-eq !>(`(list local-reply)`~[[/read [%topic `[7 ~2000.1.1 ~]]]]) !>((local-replies -.read)))
    (expect-eq !>(`(list local-reply)`~[[/write [%revision-conflict 7]]]) !>((local-replies -.conflict)))
    (expect-eq !>(topic-heads.state) !>(topic-heads.after))
    (expect !>(?=(~ active.after)))
    (expect !>(?=(~ local-revisions.after)))
  ==
::
++  local-replies
  |=  cards=(list card:agent:gall)
  ^-  (list local-reply)
  ?~  cards  ~
  =/  card=card:agent:gall  i.cards
  ?.  ?=([%pass * %agent * %poke %content-discovery-local-reply-1 *] card)
    $(cards t.cards)
  [!<(local-reply +>+>+>.card) $(cards t.cards)]
::
++  test-superseded-receipts-pruned-on-control-and-load
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=discovery-state  (get-state on-save:+.initialized)
  =/  old=publication-intent  [[%sink 0v1] 1]
  =/  fresh=publication-intent  old(generation 2)
  =.  epochs.ownership.state
    (malt ~[[owner.old 1] [[%other 0v1] 1]])
  =.  jobs.retries.state
    %-  malt
    :~  :-  0v3
        ^-  publication-retry
        [[[%other 0v1] 1] /slot /reply ~ ~s5 `~2100.1.1]
    ==
  =.  receipts.state
    %-  malt
    :~  [[old /slot] [*client-request ~ 0v1]]
        [[fresh /slot] [*client-request ~ 0v2]]
        [[[[%other 0v1] 1] /slot] [*client-request ~ 0v3]]
    ==
  =/  loaded
    (on-load:+.initialized !>(`discovery-saved-state`[state %off]))
  =/  advanced
    (on-poke:+.loaded %publication-control-1 !>(`ownership-command`[fresh /reply [%reserve ~]]))
  =/  after=discovery-state  (get-state on-save:+.advanced)
  =/  repeated
    (on-poke:+.advanced %publication-control-1 !>(`ownership-command`[old /reply [%reserve ~]]))
  =.  epochs.ownership.state  (~(put by epochs.ownership.state) owner.old 2)
  =/  reloaded
    (on-load:+.initialized !>(`discovery-saved-state`[state %off]))
  =/  recovered=discovery-state  (get-state on-save:+.reloaded)
  ;:  weld
    (expect-eq !>(2) !>(~(wyt by receipts.after)))
    (expect !>(!(~(has by receipts.after) [old /slot])))
    (expect !>((~(has by receipts.after) [fresh /slot])))
    (expect !>((~(has by receipts.after) [[[%other 0v1] 1] /slot])))
    (expect-eq !>(receipts.after) !>(receipts:(get-state on-save:+.repeated)))
    (expect-eq !>(receipts.after) !>(receipts.recovered))
    (expect-eq !>(jobs.retries.state) !>(jobs.retries.after))
    (expect-eq !>(jobs.retries.state) !>(jobs.retries.recovered))
  ==
::
++  test-unknown-interface-version-rejected
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  rejected
    %-  mule
    |.  (on-poke:+.initialized %publication-control-2 !>(`ownership-command`[[[%sink 0v1] 1] /reply [%reserve ~]]))
  (expect !>(?=(%| -.rejected)))
::
++  now  ~2026.8.30
::
++  replies
  |=  cards=(list card:agent:gall)
  ^-  (list operation-notice)
  ?~  cards  ~
  =/  card=card:agent:gall  i.cards
  ?.  ?=([%pass * %agent * %poke %content-discovery-result-1 *] card)
    $(cards t.cards)
  [!<(operation-notice +>+>+>.card) $(cards t.cards)]
::
++  test-owned-withdrawal-requires-current-reservation
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  intent=publication-intent  [[%sink 0v1] 1]
  =/  reserved
    (on-poke:+.initialized %publication-control-1 !>(`ownership-command`[intent /reserve [%reserve (silt ~[`*`[%topic /software]])]]))
  =/  denied
    (on-poke:+.reserved %publication-discovery-1 !>(`discovery-command`[%owned [[%sink 0v2] 1] /denied [%withdraw /software]]))
  =/  withdrawn
    (on-poke:+.denied %publication-discovery-1 !>(`discovery-command`[%owned intent /withdrawn [%withdraw /software]]))
  =/  out=discovery-state  (get-state on-save:+.withdrawn)
  =/  repeated
    (on-poke:+.withdrawn %publication-discovery-1 !>(`discovery-command`[%owned intent /withdrawn [%withdraw /software]]))
  ;:  weld
    (expect-eq !>(`(list operation-notice)`~[[/denied [%failed %superseded]]]) !>((replies -.denied)))
    (expect-eq !>(`(list operation-notice)`~[[/withdrawn [%accepted ~]] [/withdrawn [%advertised ~]]]) !>((replies -.withdrawn)))
    (expect-eq !>((replies -.withdrawn)) !>((replies -.repeated)))
    (expect !>(?=(~ slots.ownership.out)))
    (expect-eq !>(1) !>(~(wyt by receipts.out)))
  ==
::
++  test-legacy-cannot-overwrite-reserved-topic
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  reserved
    (on-poke:+.initialized %publication-control-1 !>(`ownership-command`[[[%sink 0v1] 1] /reserve [%reserve (silt ~[`*`[%topic /software]])]]))
  =/  loaded  (on-load:+.reserved on-save:+.reserved)
  =/  attempted
    %-  mule
    |.  (on-poke:+.loaded %content-discovery-command !>(`discovery-command`[%advertise 0v1 /software %test 0v42 1 1 ~2100.1.1]))
  ;:  weld
    (expect-eq on-save:+.reserved on-save:+.loaded)
    (expect !>(?=(%| -.attempted)))
  ==
::
++  test-owned-retry-reuses-signed-records
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=discovery-state  (get-state on-save:+.initialized)
  =/  intent=publication-intent  [[%sink 0v1] 1]
  =/  request=client-request  [%advertise /software %test 0v42 1 ~ ~2100.1.1]
  =/  rec=record
    [%catalog [/software (topic-key:discovery /software) 0x1 7 ~2100.1.1 | [%test 0v42 1]] [1 0x1]]
  =.  epochs.ownership.state
    (~(put by epochs.ownership.state) owner.intent 1)
  =.  slots.ownership.state
    (~(put by slots.ownership.state) `*`[%topic /software] intent)
  =.  receipts.state  (~(put by receipts.state) [intent /software] [request ~[rec] 0v99])
  =.  revisions.state  (~(put by revisions.state) /software 7)
  =/  loaded  (on-load:+.initialized !>(`discovery-saved-state`[state %off]))
  =/  retry
    (on-poke:+.loaded %publication-discovery-1 !>(`discovery-command`[%owned intent /retry request]))
  =/  out=discovery-state  (get-state on-save:+.retry)
  =/  repeated
    (on-poke:+.retry %publication-discovery-1 !>(`discovery-command`[%owned intent /again request]))
  =/  again=discovery-state  (get-state on-save:+.repeated)
  =/  failed  (on-agent:+.repeated /lookup/0v2 [%poke-ack `~])
  =/  waiting=discovery-state  (get-state on-save:+.failed)
  =/  reloaded  (on-load:+.failed on-save:+.failed)
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  now.clock  (add now ~s5)
  =/  resumed
    (on-arvo:~(. +.reloaded clock) /publication-retry/(scot %da now.clock) [%behn %wake ~])
  =/  resumed-state=discovery-state  (get-state on-save:+.resumed)
  ;:  weld
    (expect-eq !>(revisions.state) !>(revisions.out))
    (expect-eq !>(1) !>(~(wyt by active.out)))
    (expect-eq !>(active.out) !>(active.again))
    (expect-eq !>(batches.out) !>(batches.again))
    (expect-eq !>(receipts.out) !>(receipts.again))
    (expect-eq !>(1) !>(~(wyt by callbacks.again)))
    (expect-eq !>(`(add now ~s5)) !>(wake.retries.waiting))
    (expect-eq !>(revisions.state) !>(revisions.resumed-state))
    (expect-eq !>(1) !>(~(wyt by active.resumed-state)))
    (expect-eq !>(1) !>(~(wyt by jobs.retries.resumed-state)))
    (expect-eq !>(~[rec]) !>(value:(~(got by receipts.resumed-state) [intent /software])))
  ==
::
++  bowl
  |=  [our=@p src=@p]
  ^-  bowl:gall
  %*  .  *bowl:gall
    our  our
    src  src
    dap  %content-discovery
    now  now
  ==
::
++  test-owned-retry-waits-for-sibling-requests
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=discovery-state  (get-state on-save:+.initialized)
  =/  intent=publication-intent  [[%sink 0v1] 1]
  =/  request=client-request  [%advertise /software %test 0v42 1 ~ ~2100.1.1]
  =/  rec=record
    [%catalog [/software (topic-key:discovery /software) 0x1 7 ~2100.1.1 | [%test 0v42 1]] [1 0x1]]
  =.  epochs.ownership.state
    (~(put by epochs.ownership.state) owner.intent 1)
  =.  slots.ownership.state
    (~(put by slots.ownership.state) `*`[%topic /software] intent)
  =.  receipts.state
    (~(put by receipts.state) [intent /software] [request ~[rec] 0v9])
  =.  jobs.retries.state
    (~(put by jobs.retries.state) 0v9 [intent `*`[%topic /software] /batch `~2100.1.1 ~s5 ~])
  =/  op=operation  [[%publish rec (topic-key:discovery /software) (jam rec)] | ~ 0 ~ ~ ~ ~ ~ ~]
  =.  active.state  (~(gas by active.state) ~[[0v1 op] [0v2 op]])
  =.  batches.state
    (~(put by batches.state) 0v9 [(silt ~[0v1 0v2]) ~])
  =.  task-owner.state
    (~(gas by task-owner.state) ~[[0v1 0v9] [0v2 0v9]])
  =.  callbacks.state  (~(put by callbacks.state) 0v9 [%sink /batch])
  =.  managed.state  (~(put in managed.state) 0v9)
  =/  loaded  (on-load:+.initialized !>(`discovery-saved-state`[state %off]))
  =/  failed  (on-agent:+.loaded /lookup/0v1 [%poke-ack `~])
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  now.clock  (add now ~s5)
  =/  waiting
    (on-arvo:~(. +.failed clock) /publication-retry/(scot %da now.clock) [%behn %wake ~])
  =/  middle=discovery-state  (get-state on-save:+.waiting)
  =/  repeated
    (on-poke:+.waiting %publication-discovery-1 !>(`discovery-command`[%owned intent /again request]))
  =/  duplicate=discovery-state  (get-state on-save:+.repeated)
  =/  drained  (on-agent:+.repeated /lookup/0v2 [%poke-ack `~])
  =.  now.clock  (add now ~s10)
  =/  resumed
    (on-arvo:~(. +.drained clock) /publication-retry/(scot %da now.clock) [%behn %wake ~])
  =/  final=discovery-state  (get-state on-save:+.resumed)
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by active.middle)))
    (expect !>((~(has by active.middle) 0v2)))
    (expect-eq !>(`(add now ~s10)) !>(wake.retries.middle))
    (expect-eq !>(active.middle) !>(active.duplicate))
    (expect !>(?=(~ callbacks.duplicate)))
    (expect !>(?=(~ managed.duplicate)))
    (expect-eq !>(1) !>(~(wyt by active.final)))
    (expect-eq !>(1) !>(~(wyt by batches.final)))
    (expect-eq !>(1) !>(~(wyt by callbacks.final)))
    (expect !>((levy ~(tap by jobs.retries.final) |=([id=@uv job=publication-retry] =(reply-path.job /again)))))
  ==
::
++  test-lookup-nack-notifies-and-cleans-up
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  started
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %sink /reply [%browse /software]]))
  =/  acked  (on-agent:+.started /lookup/0v1 [%poke-ack ~])
  =/  failed  (on-agent:+.acked /lookup/0v1 [%poke-ack `~])
  =/  final=discovery-state  (get-state on-save:+.failed)
  =/  repeated  (on-agent:+.failed /lookup/0v1 [%poke-ack `~])
  =/  callbacks=(list card:agent:gall)
    %+  skim  -.failed
    |=  card=card:agent:gall
    ?.  ?=([%pass * %agent * %poke %content-discovery-result-1 *] card)  |
    &(=(/callback/0v1 p.card) =([~zod %sink] +>+<.card))
  ?>  ?=(^ callbacks)
  =/  callback=card:agent:gall  i.callbacks
  ?>  ?=([%pass * %agent * %poke * *] callback)
  ;:  weld
    (expect-eq on-save:+.started on-save:+.acked)
    (expect-eq !>(1) !>((lent callbacks)))
    (expect-eq !>(`operation-notice`[/reply [%failed %dependency-failed]]) !>(!<(operation-notice +>+>+>.callback)))
    (expect !>(?=(~ active.final)))
    (expect !>(?=(~ callbacks.final)))
    (expect !>(?=(~ managed.final)))
    (expect !>(?=(~ completed-public.final)))
    (expect-eq on-save:+.failed on-save:+.repeated)
    ::  the verb wrapper still emits telemetry facts for ignored events.
    (expect !>((levy -.repeated |=(card=card:agent:gall ?=([%give %fact * [?(%verb-event %verb-event-plus) *]] card)))))
  ==
::
++  test-advertisement-lookup-failure-notifies-once
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=discovery-state  (get-state on-save:+.initialized)
  ::
  ::  seed the batch without Jael: lookup rejection never examines the record.
  =/  op=operation  [[%publish *record 0x1 0] | ~ 0 ~ ~ ~ ~ ~ ~]
  =.  active.state  (~(gas by active.state) ~[[0v1 op] [0v2 op]])
  =.  batches.state
    (~(put by batches.state) 0v9 [(silt ~[0v1 0v2]) ~])
  =.  task-owner.state
    (~(gas by task-owner.state) ~[[0v1 0v9] [0v2 0v9]])
  =.  callbacks.state  (~(put by callbacks.state) 0v9 [%sink /batch])
  =.  managed.state  (~(put in managed.state) 0v9)
  =/  loaded  (on-load:+.initialized !>(`discovery-saved-state`[state %off]))
  =/  failed  (on-agent:+.loaded /lookup/0v1 [%poke-ack `~])
  =/  first=discovery-state  (get-state on-save:+.failed)
  =/  drained  (on-agent:+.failed /lookup/0v2 [%poke-ack `~])
  =/  final=discovery-state  (get-state on-save:+.drained)
  =/  callbacks=(list card:agent:gall)
    %+  skim  -.failed
    |=  card=card:agent:gall
    ?.  ?=([%pass * %agent * %poke %content-discovery-result-1 *] card)  |
    &(=(/callback/0v9 p.card) =([~zod %sink] +>+<.card))
  ?>  ?=(^ callbacks)
  =/  callback=card:agent:gall  i.callbacks
  ?>  ?=([%pass * %agent * %poke * *] callback)
  ;:  weld
    (expect-eq !>(1) !>((lent callbacks)))
    (expect-eq !>(`operation-notice`[/batch [%failed %dependency-failed]]) !>(!<(operation-notice +>+>+>.callback)))
    (expect !>(?=(~ batches.first)))
    (expect !>(?=(~ callbacks.first)))
    (expect !>(?=(~ managed.first)))
    (expect !>((~(has by active.first) 0v2)))
    (expect !>(?=(~ active.final)))
    (expect !>(?=(~ task-owner.final)))
    (expect !>(?=(~ completed.final)))
    (expect !>(?=(~ completed-public.final)))
    (expect !>((levy -.drained |=(card=card:agent:gall ?=([%give %fact * [?(%verb-event %verb-event-plus) *]] card)))))
  ==
::
++  get-state
  |=  saved=vase
  ^-  discovery-state
  =/  app=discovery-saved-state  !<(discovery-saved-state saved)
  state.app
::
++  test-init-and-settings
  =/  out  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=discovery-state  (get-state on-save:+.out)
  =/  peek=(unit (unit cage))  (on-peek:+.out /x/settings)
  =/  got=discovery-config  !<(discovery-config q:(need (need peek)))
  =/  delivery-peek=(unit (unit cage))  (on-peek:+.out /x/delivery)
  =/  delivery=delivery-summary
    !<(delivery-summary q:(need (need delivery-peek)))
  ;:  weld
    %+  expect-eq  !>(config.state)
    !>(got)
    %+  expect-eq  !>(0)
    !>((lent ~(tap by active.state)))
    %+  expect-eq  !>(*delivery-summary)
    !>(delivery)
  ==
::
++  test-managed-browse-cleans-up
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  started
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %sink /reply [%browse /software]]))
  =/  finished
    (on-poke:+.started %kademlia-result !>(`lookup-notice`[/operation/0v1 [(topic-key:discovery /software) ~]]))
  =/  state=discovery-state  (get-state on-save:+.finished)
  ;:  weld
    (expect !>(?=(~ managed.state)))
    (expect !>(?=(~ callbacks.state)))
    (expect !>(?=(~ completed-public.state)))
    (expect !>((gth (lent -.finished) 0)))
  ==
::
++  test-browse-completes-and-calls-back
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  observed
    %+  on-poke:+.initialized  %content-discovery-command
    !>(`discovery-command`[%observe 0v7 %sink /topic/reply])
  =/  started
    %+  on-poke:+.observed  %content-discovery-command
    !>(`discovery-command`[%browse 0v7 ~[%software]])
  =/  notice=lookup-notice
    [/operation/(scot %uv 0v7) [(topic-key:discovery ~[%software]) ~]]
  =/  finished  (on-poke:+.started %kademlia-result !>(notice))
  =/  state=discovery-state  (get-state on-save:+.finished)
  =/  result=discovery-result
    (need (~(get by completed-public.state) 0v7))
  ;:  weld
    (expect !>(?=(%topic -.result)))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by callbacks.state)))
    (expect !>((gth (lent -.finished) 0)))
  ==
::
::  Kept as a compile-time exercise for the batch transition.  Executing this
::  arm needs live Jael signing, which is covered by the Aqua network test.
++  exercise-advertisement-batch-publishes-leaf-and-edges
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  observed
    %+  on-poke:+.initialized  %content-discovery-command
    !>(`discovery-command`[%observe 0v10 %sink /advertise/reply])
  =/  command=discovery-command
    [%advertise 0v10 ~[%software %urbit %hoon] %demo 0v42 2 1 ~2100.1.1]
  =/  started  (on-poke:+.observed %content-discovery-command !>(command))
  =/  state=discovery-state  (get-state on-save:+.started)
  =/  one=operation  (need (~(get by active.state) 0v1))
  =/  two=operation  (need (~(get by active.state) 0v2))
  =/  three=operation  (need (~(get by active.state) 0v3))
  =/  first=lookup-notice
    [/operation/(scot %uv 0v1) [0x0 ~]]
  =/  after-one  (on-poke:+.started %kademlia-result !>(first))
  =/  second=lookup-notice
    [/operation/(scot %uv 0v2) [0x0 ~]]
  =/  after-two  (on-poke:+.after-one %kademlia-result !>(second))
  =/  third=lookup-notice
    [/operation/(scot %uv 0v3) [0x0 ~]]
  =/  finished  (on-poke:+.after-two %kademlia-result !>(third))
  =/  final=discovery-state  (get-state on-save:+.finished)
  =/  result=discovery-result
    (need (~(get by completed-public.final) 0v10))
  ?>  ?=(%advertised -.result)
  ;:  weld
    %+  expect-eq  !>(3)
    !>((lent ~(tap by origins.state)))
    %+  expect-eq  !>(3)
    !>((lent records.value.result))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by batches.final)))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by task-owner.final)))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by callbacks.final)))
  ==
::
++  test-reset-clears-state
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  started
    %+  on-poke:+.initialized  %content-discovery-command
    !>(`discovery-command`[%browse 0v1 ~[%software]])
  =/  reset
    %+  on-poke:+.started  %content-discovery-command
    !>(`discovery-command`[%reset ~])
  =/  state=discovery-state  (get-state on-save:+.reset)
  ;:  weld
    %+  expect-eq  !>(0)
    !>((lent ~(tap by active.state)))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by origins.state)))
  ==
--
