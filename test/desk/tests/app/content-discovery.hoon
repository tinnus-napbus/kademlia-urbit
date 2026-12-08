/-  ss=scheme-record-service, cs=content-scheme, sc=scheme-coordinator
/-  *kademlia, *kademlia-agent, *content-routing, *content-discovery, *content-discovery-agent, *bounded-poke
/+  kad=kademlia, discovery=content-discovery, *test, *test-jael
/+  schemes=content-scheme
/+  metadata=scheme-metadata
/=  agent  /app/content-discovery
|%
++  test-v2-upgrade-rebuilds-claim-index
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=discovery-state  (get-state on-save:+.initialized)
  =/  written
    (~(apply metadata [metadata.scheme-local.state ~zod ~2026.1.1]) %owner [%groundwire [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =.  metadata.scheme-local.state  state.written
  =/  local  scheme-local.state
  =/  legacy=discovery-state-v2
    [%2 state(scheme-local local(metadata [names.metadata.local topics.metadata.local providers.metadata.local])) %debug]
  =/  upgraded  (on-load:+.initialized !>(legacy))
  =/  reloaded  (on-load:+.initialized !>(`discovery-saved-state`[%3 state %debug]))
  ;:  weld
    (expect-eq on-save:+.reloaded on-save:+.upgraded)
    (expect-eq !>(-.reloaded) !>(-.upgraded))
    (expect-eq !>(metadata.scheme-local.state) !>(metadata.scheme-local:(get-state on-save:+.upgraded)))
  ==
::
++  test-reload-replaces-registry-watch
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  loaded  (on-load:+.initialized on-save:+.initialized)
  =/  relevant=(list card:agent:gall)
    %+  skim  -.loaded
    |=  card=card:agent:gall
    ?=([%pass [%scheme-registry ~] *] card)
  =/  expected=(list card:agent:gall)
    :~  [%pass /scheme-registry %agent [~zod %kademlia] %leave ~]
        [%pass /scheme-registry %agent [~zod %kademlia] %watch /schemes/v1]
    ==
  =/  state=discovery-state  (get-state on-save:+.loaded)
  ;:  weld
    (expect-eq !>(expected) !>(relevant))
    (expect !>(!ready.scheme.state))
  ==
::
++  test-many-managed-queries-clean-up-across-reload
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  app=agent:gall  +.initialized
  =/  n=@uv  0v1
  |-
  ?:  =(n 1.025)
    =/  state=discovery-state  (get-state on-save:app)
    ?>  ?=(~ completed-public.state)
    ?>  ?=(~ batches.state)
    ?>  ?=(~ task-owner.state)
    =/  loaded  (settle (on-load:app on-save:app))
    ;:  weld
      (expect-eq !>(0) !>(~(wyt by active.state)))
      (expect-eq !>(0) !>(~(wyt by completed.state)))
      (expect-eq !>(0) !>(~(wyt by callbacks.state)))
      (expect-eq !>(0) !>(~(wyt by pending.scheme.state)))
      (expect-eq !>(0) !>(pending-count.scheme.state))
      (expect-eq !>(0) !>(~(wyt in managed.state)))
      (expect-eq !>(state) !>((get-state on-save:+.loaded)))
    ==
  =/  started
    (on-poke:app %content-discovery-command !>(`discovery-command`[%request %sink /reply [%browse /software]]))
  =/  finished
    (on-poke:+.started %scheme-record-reply-1 !>(`reply:ss`[/standard/(scot %uv n) [%done ~ ~ ~ ~ |]]))
  ::  duplicate completion must not recreate forgotten results.
  =/  repeated
    (on-poke:+.finished %scheme-record-reply-1 !>(`reply:ss`[/standard/(scot %uv n) [%done ~ ~ ~ ~ |]]))
  ?>  =(on-save:+.finished on-save:+.repeated)
  =.  app  +.repeated
  =?  app  =(n 512)
    +:(on-load:app on-save:app)
  $(n +(n))
::
++  test-local-replication-failure-keeps-committed-metadata
  %-  with-jael
  |.
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  sap.clock  /gall/one
  =/  initialized  on-init:~(. agent clock)
  =/  started
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %one /write [%browse /test]]))
  =/  committed=discovery-state  (get-state on-save:+.started)
  =.  topic-heads.committed
    (~(put by topic-heads.committed) /test [1 ~2100.1.1 `[%test 0v42 1]])
  =.  local-revisions.committed  (~(put by local-revisions.committed) 0v1 1)
  =/  written  (on-load:+.started !>(`discovery-saved-state`[%3 committed %off]))
  =/  failed  (on-agent:+.written /scheme-start/0v1 [%poke-ack `~])
  =/  after=discovery-state  (get-state on-save:+.failed)
  =/  repeated  (on-agent:+.failed /scheme-start/0v1 [%poke-ack `~])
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
  %-  with-jael
  |.
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  sap.clock  /gall/reader
  =/  initialized  on-init:~(. agent clock)
  =/  state=discovery-state  (get-state on-save:+.initialized)
  =.  topic-heads.state
    (~(put by topic-heads.state) /test [7 ~2000.1.1 ~])
  =/  loaded  (settle (on-load:+.initialized !>(`discovery-saved-state`[%3 state %off])))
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
++  test-unknown-interface-version-rejected
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  rejected
    %-  mule
    |.  (on-poke:+.initialized %content-discovery-local-2 !>(`local-command`[/reply [%read-topic /test]]))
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
++  test-lookup-nack-notifies-and-cleans-up
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  started
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %sink /reply [%browse /software]]))
  =/  acked  (on-agent:+.started /scheme-start/0v1 [%poke-ack ~])
  =/  failed  (on-agent:+.acked /scheme-start/0v1 [%poke-ack `~])
  =/  final=discovery-state  (get-state on-save:+.failed)
  =/  repeated  (on-agent:+.failed /scheme-start/0v1 [%poke-ack `~])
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
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=discovery-state  (get-state on-save:+.initialized)
  ::
  ::  seed the batch without Jael: lookup rejection never examines the record.
  =/  op=operation  [%publish *record 0x1]
  =.  active.state  (~(gas by active.state) ~[[0v1 op] [0v2 op]])
  =.  batches.state
    (~(put by batches.state) 0v9 [(silt ~[0v1 0v2]) ~])
  =.  task-owner.state
    (~(gas by task-owner.state) ~[[0v1 0v9] [0v2 0v9]])
  =.  callbacks.state  (~(put by callbacks.state) 0v9 [%sink /batch])
  =.  managed.state  (~(put in managed.state) 0v9)
  =/  loaded  (settle (on-load:+.initialized !>(`discovery-saved-state`[%3 state %off])))
  =/  failed  (on-agent:+.loaded /scheme-start/0v1 [%poke-ack `~])
  =/  first=discovery-state  (get-state on-save:+.failed)
  =/  drained  (on-agent:+.failed /scheme-start/0v2 [%poke-ack `~])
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
  %-  with-jael
  |.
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
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  started
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %sink /reply [%browse /software]]))
  =/  finished
    (on-poke:+.started %scheme-record-reply-1 !>(`reply:ss`[/standard/0v1 [%done ~ ~ ~ ~ |]]))
  =/  state=discovery-state  (get-state on-save:+.finished)
  ;:  weld
    (expect !>(?=(~ managed.state)))
    (expect !>(?=(~ callbacks.state)))
    (expect !>(?=(~ completed-public.state)))
    (expect !>((gth (lent -.finished) 0)))
  ==
::
++  test-browse-completes-and-calls-back
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  observed
    %+  on-poke:+.initialized  %content-discovery-command
    !>(`discovery-command`[%observe 0v7 %sink /topic/reply])
  =/  started
    %+  on-poke:+.observed  %content-discovery-command
    !>(`discovery-command`[%browse 0v7 ~[%software]])
  =/  notice=reply:ss
    [/standard/(scot %uv 0v7) [%done ~ ~ ~ ~ |]]
  =/  finished  (on-poke:+.started %scheme-record-reply-1 !>(notice))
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
::  exercise the local batch transition with the deterministic jael fixture.
++  test-advertisement-batch-publishes-leaf-and-edges
  %-  with-jael
  |.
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
  =/  first=reply:ss
    [/standard/(scot %uv 0v1) [%done ~ ~ ~ ~ |]]
  =/  after-one  (on-poke:+.started %scheme-record-reply-1 !>(first))
  =/  second=reply:ss
    [/standard/(scot %uv 0v2) [%done ~ ~ ~ ~ |]]
  =/  after-two  (on-poke:+.after-one %scheme-record-reply-1 !>(second))
  =/  third=reply:ss
    [/standard/(scot %uv 0v3) [%done ~ ~ ~ ~ |]]
  =/  finished  (on-poke:+.after-two %scheme-record-reply-1 !>(third))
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
  %-  with-jael
  |.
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
::
++  test-breach-fails-acknowledged-request-once
  %-  with-jael
  |.
  (check-breach &)
::
++  test-breach-fails-unacknowledged-request-once
  %-  with-jael
  |.
  (check-breach |)
::
++  check-breach
  |=  acknowledge=?
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  ?>  (lien -.initialized |=(c=card:agent:gall =(c [%pass /peer-keys %arvo %j %public-keys ~])))
  =/  reloaded  (on-load:+.initialized on-save:+.initialized)
  ?>  (lien -.reloaded |=(c=card:agent:gall =(c [%pass /peer-keys %arvo %j %public-keys ~])))
  =/  seeded
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %sink /reply [%browse /test]]))
  =/  started  (peer-query seeded)
  =/  before=discovery-state  (get-state on-save:+.started)
  ?>  =(1 ~(wyt by pending.scheme.before))
  =/  full  (on-arvo:+.started /peer-keys [%jael %public-keys %full ~])
  ?>  =(on-save:+.started on-save:+.full)
  =/  changed  (on-arvo:+.full /peer-keys [%jael %public-keys %diff ~nec %keys [1 1 1] [2 1 2]])
  ?>  =(on-save:+.full on-save:+.changed)
  =/  unrelated  (on-arvo:+.full /peer-keys [%jael %public-keys %breach ~bud])
  ?>  =(on-save:+.full on-save:+.unrelated)
  =/  acked
    ?:  acknowledge  (on-agent:+.unrelated /delivery/~nec/0 [%poke-ack ~])
    unrelated
  ?>  =(1 ~(wyt by pending.scheme:(get-state on-save:+.acked)))
  =/  breached  (settle (on-arvo:+.acked /peer-keys [%jael %public-keys %breach ~nec]))
  =/  after=discovery-state  (get-state on-save:+.breached)
  =/  repeated  (on-arvo:+.breached /peer-keys [%jael %public-keys %breach ~nec])
  =/  late  (on-agent:+.repeated /delivery/~nec/0 [%poke-ack `~])
  ;:  weld
    (expect !>(?=(~ pending.scheme.after)))
    (expect !>(?=(~ active.after)))
    (expect !>(?=(~ peers.outbound.after)))
    (expect-eq !>(on-save:+.breached) !>(on-save:+.repeated))
    (expect-eq !>(on-save:+.repeated) !>(on-save:+.late))
  ==
::
++  test-reload-preserves-same-continuity
  %-  with-jael
  |.  (check-reload-rift `0 |)
::
++  test-reload-clears-missed-breach
  %-  with-jael
  |.  (check-reload-rift `1 |)
::
++  test-reload-fails-acknowledged-old-continuity
  %-  with-jael
  |.  (check-reload-rift `1 &)
::
++  test-reload-fails-unknown-continuity
  %-  with-jael
  |.  (check-reload-rift ~ &)
::
++  check-reload-rift
  |=  [current=(unit @ud) acknowledge=?]
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  queried
    (on-poke:+.initialized %content-discovery-command !>(`discovery-command`[%request %sink /reply [%browse /test]]))
  =/  started  (peer-query queried)
  =/  waiting
    ?:  acknowledge  (on-agent:+.started /delivery/~nec/0 [%poke-ack ~])
    started
  =/  before=discovery-state  (get-state on-save:+.waiting)
  ?>  =(1 ~(wyt by pending.scheme.before))
  ?>  =(`0 rift:(~(got by pending.scheme.before) 0v2))
  ?>  |(acknowledge =(`0 rift:(~(got by peers.outbound.before) ~nec)))
  %+  with-jael-rift  current
  |.
  =/  loaded  (settle (on-load:+.waiting on-save:+.waiting))
  =/  after=discovery-state  (get-state on-save:+.loaded)
  ?:  =(current `0)  (expect-eq !>(before(ready.scheme |)) !>(after))
  =/  repeated  (on-load:+.loaded on-save:+.loaded)
  =/  late  (on-agent:+.repeated /delivery/~nec/0 [%poke-ack ~])
  ;:  weld
    (expect !>(?=(~ pending.scheme.after)))
    (expect !>(?=(~ active.after)))
    (expect !>(?=(~ peers.outbound.after)))
    (expect-eq !>(next-id.outbound.before) !>(next-id.outbound.after))
    (expect-eq !>(1) !>((lent (replies -.loaded))))
    (expect !>(?=(~ (replies -.repeated))))
    (expect !>(?=(~ (replies -.late))))
    (expect-eq !>(on-save:+.loaded) !>(on-save:+.repeated))
    (expect-eq !>(on-save:+.repeated) !>(on-save:+.late))
  ==

::
::  deliver only the self-addressed scheme pokes emitted by this agent.
++  settle
  |=  out=(quip card:agent:gall agent:gall)
  ^-  (quip card:agent:gall agent:gall)
  =/  todo=(list card:agent:gall)  -.out
  =/  cards=(list card:agent:gall)  ~
  =/  app=agent:gall  +.out
  |-
  ?~  todo  [(flop cards) app]
  =/  card=card:agent:gall  i.todo
  ?.  ?=([%pass * %agent * %poke * *] card)
    $(todo t.todo, cards [card cards])
  ?.  &(=([~zod %content-discovery] +>+<.card) |(=(%scheme-record-command-1 +>+>+<.card) =(%scheme-record-reply-1 +>+>+<.card)))
    $(todo t.todo, cards [card cards])
  =/  done
    ?:  =(%scheme-record-command-1 +>+>+<.card)
      (on-poke:app %scheme-record-command-1 +>+>+>.card)
    (on-poke:app %scheme-record-reply-1 +>+>+>.card)
  $(todo (weld -.done t.todo), app +.done)
::
++  peer-query
  |=  out=(quip card:agent:gall agent:gall)
  ^-  (quip card:agent:gall agent:gall)
  =/  registry=registry:cs
    [1 (~(put by entries:default-registry:schemes) %urbit [1 ~ | ~])]
  =/  registered
    (on-agent:+.out /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[1 registry])])
  =/  sent  (settle [-.out +.registered])
  %-  settle
  (on-poke:+.sent %kademlia-result !>(`lookup-notice`[/scheme-lookup/0v1 [(topic-key:discovery /test) ~[(~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~nec)]]]))
--
