/-  *kademlia, *kademlia-agent, *content-routing, *content-routing-agent, *bounded-poke
/+  kad=kademlia, cr=content-routing, *test
/=  agent  /app/content-routing
|%
++  test-local-replication-failure-keeps-committed-metadata
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  sap.clock  /gall/one
  =/  initialized  on-init:~(. agent clock)
  =/  started
    (on-poke:+.initialized %content-routing-command !>(`content-command`[%request %one /write [%find-providers 0v42]]))
  =/  committed=content-state  (get-state on-save:+.started)
  =.  name-heads.committed
    (~(put by name-heads.committed) [%test /name] [1 ~ [%content 0v42]])
  =.  local-revisions.committed  (~(put by local-revisions.committed) 0v1 1)
  =/  written  (on-load:+.started !>(`content-saved-state`[committed %off]))
  =/  failed  (on-agent:+.written /lookup/0v1 [%poke-ack `~])
  =/  after=content-state  (get-state on-save:+.failed)
  =/  repeated  (on-agent:+.failed /lookup/0v1 [%poke-ack `~])
  ;:  weld
    (expect-eq !>(`(list local-reply)`~[[/write [%replication 1 [%failed %dependency-failed]]]]) !>((local-replies -.failed)))
    (expect-eq !>(name-heads.committed) !>(name-heads.after))
    (expect-eq !>(origins.committed) !>(origins.after))
    (expect !>(?=(~ callbacks.after)))
    (expect !>(?=(~ local-revisions.after)))
    (expect !>(?=(~ completed.after)))
    (expect !>(?=(~ (local-replies -.repeated))))
  ==
::
++  test-local-read-and-conflict-do-not-start-replication
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  sap.clock  /gall/reader
  =/  initialized  on-init:~(. agent clock)
  =/  state=content-state  (get-state on-save:+.initialized)
  =.  name-heads.state
    (~(put by name-heads.state) [%test /name] [7 ~ [%deleted ~]])
  =/  loaded  (on-load:+.initialized !>(`content-saved-state`[state %off]))
  =/  read
    (on-poke:+.loaded %content-routing-local-1 !>(`local-command`[/read [%read-name %test /name]]))
  =/  conflict
    (on-poke:+.read %content-routing-local-1 !>(`local-command`[/write [%write-name %test /name [%delete [%cas 6]]]]))
  =/  after=content-state  (get-state on-save:+.conflict)
  ;:  weld
    (expect-eq !>(`(list local-reply)`~[[/read [%name `[7 ~ [%deleted ~]]]]]) !>((local-replies -.read)))
    (expect-eq !>(`(list local-reply)`~[[/write [%revision-conflict 7]]]) !>((local-replies -.conflict)))
    (expect-eq !>(name-heads.state) !>(name-heads.after))
    (expect !>(?=(~ active.after)))
    (expect !>(?=(~ local-revisions.after)))
  ==
::
++  local-replies
  |=  cards=(list card:agent:gall)
  ^-  (list local-reply)
  ?~  cards  ~
  =/  card=card:agent:gall  i.cards
  ?.  ?=([%pass * %agent * %poke %content-routing-local-reply-1 *] card)
    $(cards t.cards)
  [!<(local-reply +>+>+>.card) $(cards t.cards)]
::
++  test-superseded-receipts-pruned-on-control-and-load
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=content-state  (get-state on-save:+.initialized)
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
    :~  [[old /slot] [*client-request *record 0v1]]
        [[fresh /slot] [*client-request *record 0v2]]
        [[[[%other 0v1] 1] /slot] [*client-request *record 0v3]]
    ==
  =/  loaded
    (on-load:+.initialized !>(`content-saved-state`[state %off]))
  =/  advanced
    (on-poke:+.loaded %publication-control-1 !>(`ownership-command`[fresh /reply [%reserve ~]]))
  =/  after=content-state  (get-state on-save:+.advanced)
  =/  repeated
    (on-poke:+.advanced %publication-control-1 !>(`ownership-command`[old /reply [%reserve ~]]))
  =.  epochs.ownership.state  (~(put by epochs.ownership.state) owner.old 2)
  =/  reloaded
    (on-load:+.initialized !>(`content-saved-state`[state %off]))
  =/  recovered=content-state  (get-state on-save:+.reloaded)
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
++  now  ~2026.8.10..12.00.00
::
++  replies
  |=  cards=(list card:agent:gall)
  ^-  (list client-reply)
  ?~  cards  ~
  =/  card=card:agent:gall  i.cards
  ?.  ?=([%pass * %agent * %poke %content-routing-reply-1 *] card)
    $(cards t.cards)
  [!<(client-reply +>+>+>.card) $(cards t.cards)]
::
++  test-ownership-reservation-and-legacy-conflict
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  intent=publication-intent  [[%sink 0v1] 1]
  =/  command=ownership-command
    [intent /reserve [%reserve (silt ~[`*`[%name %test /name]])]]
  =/  reserved  (on-poke:+.initialized %publication-control-1 !>(command))
  =/  saved=content-state  (get-state on-save:+.reserved)
  =/  loaded  (on-load:+.reserved on-save:+.reserved)
  =/  attempted
    %-  mule
    |.  (on-poke:+.loaded %content-routing-command !>(`content-command`[%publish-pointer 0v9 %test /name 1 ~ [%content 0v42]]))
  ;:  weld
    (expect-eq !>(`intent) !>((~(get by slots.ownership.saved) `*`[%name %test /name])))
    (expect !>(?=(%| -.attempted)))
    (expect-eq on-save:+.reserved on-save:+.loaded)
  ==
::
++  test-owned-request-rejects-stale-generation
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  command=ownership-command
    [[[%sink 0v1] 2] /reserve [%reserve ~]]
  =/  reserved  (on-poke:+.initialized %publication-control-1 !>(command))
  =/  out
    (on-poke:+.reserved %publication-routing-1 !>(`content-command`[%owned [[%sink 0v1] 1] /result [%release 0v42]]))
  =/  final=content-state  (get-state on-save:+.out)
  ;:  weld
    (expect-eq !>(`(list client-reply)`~[[/result [%failed %superseded]]]) !>((replies -.out)))
    (expect !>(?=(~ claims.final)))
  ==
::
++  test-owned-retry-reuses-record-and-revision
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  state=content-state  (get-state on-save:+.initialized)
  =/  intent=publication-intent  [[%sink 0v1] 1]
  =/  request=client-request  [%pointer %test /name [%auto ~] ~ [%content 0v42]]
  =/  rec=record
    [%pointer [%test 0x1 0x2 7 ~ [%content 0v42]] [1 0x1]]
  =.  ownership.state
    [(~(put by *(map publication-owner @ud)) owner.intent 1) ~ ~]
  =.  slots.ownership.state
    (~(put by slots.ownership.state) `*`[%name %test /name] intent)
  =.  receipts.state  (~(put by receipts.state) [intent `*`[%name %test /name]] [request rec 0v99])
  =.  pointer-revisions.state  (~(put by pointer-revisions.state) [%test /name] 7)
  =/  loaded  (on-load:+.initialized !>(`content-saved-state`[state %off]))
  =/  retry
    (on-poke:+.loaded %publication-routing-1 !>(`content-command`[%owned intent /retry request]))
  =/  out=content-state  (get-state on-save:+.retry)
  =/  repeated
    (on-poke:+.retry %publication-routing-1 !>(`content-command`[%owned intent /again request]))
  =/  again=content-state  (get-state on-save:+.repeated)
  =/  changed
    (on-poke:+.retry %publication-routing-1 !>(`content-command`[%owned intent /changed [%pointer %test /name [%auto ~] ~ [%content 0v43]]]))
  =/  failed  (on-agent:+.repeated /lookup/0v1 [%poke-ack `~])
  =/  waiting=content-state  (get-state on-save:+.failed)
  =/  reloaded  (on-load:+.failed on-save:+.failed)
  =/  clock=bowl:gall  (bowl ~zod ~zod)
  =.  now.clock  (add now ~s5)
  =/  resumed
    (on-arvo:~(. +.reloaded clock) /publication-retry/(scot %da now.clock) [%behn %wake ~])
  =/  resumed-state=content-state  (get-state on-save:+.resumed)
  =/  local-only
    (on-poke:+.retry %kademlia-result !>(`lookup-notice`[/operation/0v1 [0x1 ~]]))
  =/  local-state=content-state  (get-state on-save:+.local-only)
  =/  peer=node-id  (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~nec)
  =/  dispatched
    (on-poke:+.retry %kademlia-result !>(`lookup-notice`[/operation/0v1 [0x1 ~[peer]]]))
  =/  replicated
    (on-poke:~(. +.dispatched (bowl ~zod ~nec)) %content-routing-message !>(`content-message`[%stored %content-routing-v2 0v1 [%accepted ~]]))
  =/  remote-state=content-state  (get-state on-save:+.replicated)
  ;:  weld
    (expect-eq !>(pointer-revisions.state) !>(pointer-revisions.out))
    (expect-eq !>(1) !>(~(wyt by active.out)))
    (expect-eq !>(active.out) !>(active.again))
    (expect-eq !>(receipts.out) !>(receipts.again))
    (expect-eq !>(1) !>(~(wyt by callbacks.again)))
    (expect-eq !>(`(list client-reply)`~[[/changed [%failed %superseded]]]) !>((replies -.changed)))
    (expect-eq !>(`(add now ~s5)) !>(wake.retries.waiting))
    (expect-eq !>(pointer-revisions.state) !>(pointer-revisions.resumed-state))
    (expect-eq !>(1) !>(~(wyt by active.resumed-state)))
    (expect-eq !>(1) !>(~(wyt by jobs.retries.resumed-state)))
    (expect !>((levy ~(tap by jobs.retries.resumed-state) |=([id=@uv job=publication-retry] &(=(delay.job ~s10) =(reply-path.job /again))))))
    (expect-eq !>(rec) !>(value:(~(got by receipts.resumed-state) [intent `*`[%name %test /name]])))
    (expect-eq !>(1) !>(~(wyt by jobs.retries.local-state)))
    (expect-eq !>(`(add now ~s5)) !>(wake.retries.local-state))
    (expect !>(?=(~ jobs.retries.remote-state)))
  ==
::
++  bowl
  |=  [our=@p src=@p]
  ^-  bowl:gall
  %*  .  *bowl:gall
    our  our
    src  src
    dap  %content-routing
    now  now
  ==
::
++  test-lookup-nack-notifies-and-cleans-up
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  started
    (on-poke:+.initialized %content-routing-command !>(`content-command`[%request %sink /reply [%find-providers 0v42]]))
  =/  acked  (on-agent:+.started /lookup/0v1 [%poke-ack ~])
  =/  failed  (on-agent:+.acked /lookup/0v1 [%poke-ack `~])
  =/  final=content-state  (get-state on-save:+.failed)
  =/  repeated  (on-agent:+.failed /lookup/0v1 [%poke-ack `~])
  =/  callbacks=(list card:agent:gall)
    %+  skim  -.failed
    |=  card=card:agent:gall
    ?.  ?=([%pass * %agent * %poke %content-routing-reply-1 *] card)  |
    &(=(/callback/0v1 p.card) =([~zod %sink] +>+<.card))
  ?>  ?=(^ callbacks)
  =/  callback=card:agent:gall  i.callbacks
  ?>  ?=([%pass * %agent * %poke * *] callback)
  ;:  weld
    (expect-eq on-save:+.started on-save:+.acked)
    (expect-eq !>(1) !>((lent callbacks)))
    (expect-eq !>(`client-reply`[/reply [%failed %dependency-failed]]) !>(!<(client-reply +>+>+>.callback)))
    (expect !>(?=(~ active.final)))
    (expect !>(?=(~ callbacks.final)))
    (expect !>(?=(~ managed.final)))
    (expect !>(?=(~ completed.final)))
    (expect-eq on-save:+.failed on-save:+.repeated)
    ::  the verb wrapper still emits telemetry facts for ignored events.
    (expect !>((levy -.repeated |=(card=card:agent:gall ?=([%give %fact * [?(%verb-event %verb-event-plus) *]] card)))))
  ==
::
++  get-state
  |=  saved=vase
  ^-  content-state
  =/  app=content-saved-state  !<(content-saved-state saved)
  state.app
::
++  test-init-and-settings-scry
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  out  on-init:~(. agent bol)
  =/  saved=content-state  (get-state on-save:+.out)
  =/  peek=(unit (unit cage))  (on-peek:+.out /x/settings)
  =/  got=content-config  !<(content-config q:(need (need peek)))
  =/  delivery-peek=(unit (unit cage))  (on-peek:+.out /x/delivery)
  =/  delivery=delivery-summary
    !<(delivery-summary q:(need (need delivery-peek)))
  ;:  weld
    %+  expect-eq  !>(3)
    !>((lent -.out))
    %+  expect-eq  !>(config.saved)
    !>(got)
    %+  expect-eq  !>((add ~h12 now))
    !>(refresh-at.saved)
    %+  expect-eq  !>(*delivery-summary)
    !>(delivery)
  ==
::
++  test-query-callback-completes
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent bol)
  =/  content=digest  (digest-cask:cr `(cask)`[%noun 42])
  =/  observe=content-command
    [%observe 0v7 %test-recipient /test/reply]
  =/  observed  (on-poke:+.initialized %content-routing-command !>(observe))
  =/  command=content-command  [%find-providers 0v7 content]
  =/  started  (on-poke:+.observed %content-routing-command !>(command))
  =/  saved=content-state  (get-state on-save:+.started)
  =/  notice=lookup-notice  [/operation/(scot %uv 0v7) [(provider-key:cr content) ~]]
  =/  finished  (on-poke:+.started %kademlia-result !>(notice))
  =/  final=content-state  (get-state on-save:+.finished)
  =/  path=path  /x/operation/(scot %uv 0v7)
  =/  peek=(unit (unit cage))  (on-peek:+.finished path)
  =/  view=operation-view  !<(operation-view q:(need (need peek)))
  ?>  ?=(%complete -.view)
  ?>  ?=(%providers -.value.view)
  ;:  weld
    %+  expect-eq  !>(1)
    !>((lent ~(tap by active.saved)))
    %+  expect-eq  !>(`providers`~)
    !>(records.selection.value.value.view)
    %+  expect-eq  !>(3)
    !>((lent -.finished))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by callbacks.final)))
  ==
::
++  test-managed-requests-allocate-and-clean-up
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod))
  =/  content=digest  (digest-cask:cr [%noun 42])
  =/  first
    (on-poke:+.initialized %content-routing-command !>(`content-command`[%request %one /one [%find-providers content]]))
  =/  second
    (on-poke:+.first %content-routing-command !>(`content-command`[%request %two /two [%find-providers content]]))
  =/  saved=content-state  (get-state on-save:+.second)
  =/  completed
    (on-poke:+.second %kademlia-result !>(`lookup-notice`[/operation/0v1 [(provider-key:cr content) ~]]))
  =/  final=content-state  (get-state on-save:+.completed)
  ;:  weld
    (expect !>((~(has by active.saved) 0v1)))
    (expect !>((~(has by active.saved) 0v2)))
    (expect !>(!(~(has by managed.final) 0v1)))
    (expect !>(!(~(has by completed.final) 0v1)))
    (expect !>(!(~(has by callbacks.final) 0v1)))
    (expect !>((~(has by managed.final) 0v2)))
  ==
::
++  test-verbosity-command-scry-and-load
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent bol)
  =/  initial=content-saved-state
    !<(content-saved-state on-save:+.initialized)
  =/  command=content-command  [%set-verbosity %info]
  =/  changed
    (on-poke:+.initialized %content-routing-command !>(command))
  =/  saved=content-saved-state  !<(content-saved-state on-save:+.changed)
  =/  peek=(unit (unit cage))  (on-peek:+.changed /x/verbosity)
  =/  got=verbosity  !<(verbosity q:(need (need peek)))
  =/  loaded  (on-load:~(. agent bol) !>(saved))
  =/  restored=content-saved-state  !<(content-saved-state on-save:+.loaded)
  ;:  weld
    %+  expect-eq  !>(%off)
    !>(verbosity.initial)
    %+  expect-eq  !>(%info)
    !>(got)
    %+  expect-eq  !>(%info)
    !>(verbosity.restored)
  ==
::
++  test-callback-persists-and-forget-cleans-up
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent bol)
  =/  observe=content-command
    [%observe 0v8 %test-recipient /test/reply]
  =/  observed  (on-poke:+.initialized %content-routing-command !>(observe))
  =/  saved=content-saved-state  !<(content-saved-state on-save:+.observed)
  =/  loaded  (on-load:~(. agent bol) !>(saved))
  =/  restored=content-state  (get-state on-save:+.loaded)
  =/  forget=content-command  [%forget 0v8]
  =/  forgotten  (on-poke:+.loaded %content-routing-command !>(forget))
  =/  final=content-state  (get-state on-save:+.forgotten)
  ;:  weld
    %+  expect-eq  !>(1)
    !>((lent ~(tap by callbacks.restored)))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by callbacks.final)))
  ==
::
++  test-observe-completed-operation-notifies-immediately
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent bol)
  =/  content=digest  (digest-cask:cr `(cask)`[%noun 42])
  =/  command=content-command  [%find-providers 0v9 content]
  =/  started  (on-poke:+.initialized %content-routing-command !>(command))
  =/  notice=lookup-notice
    [/operation/(scot %uv 0v9) [(provider-key:cr content) ~]]
  =/  finished  (on-poke:+.started %kademlia-result !>(notice))
  =/  observe=content-command
    [%observe 0v9 %test-recipient /test/reply]
  =/  observed  (on-poke:+.finished %content-routing-command !>(observe))
  =/  final=content-state  (get-state on-save:+.observed)
  ;:  weld
    %+  expect-eq  !>(3)
    !>((lent -.observed))
    %+  expect-eq  !>(0)
    !>((lent ~(tap by callbacks.final)))
  ==
::
++  test-oversized-local-operation-id-nacks
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent bol)
  =/  command=content-command
    [%find-providers ;;(@uv (pow 2 64)) ;;(@uvI 1)]
  %-  expect-fail
  |.  (on-poke:+.initialized %content-routing-command !>(command))
::
++  test-oversized-peer-request-id-is-ignored
  =/  bol=bowl:gall  (bowl ~zod ~nec)
  =/  initialized  on-init:~(. agent bol)
  =/  before=content-state  (get-state on-save:+.initialized)
  =/  message=content-message
    [%find-records %content-routing-v2 ;;(@uv (pow 2 64)) [%providers ;;(@uvI 1)]]
  =/  out  (on-poke:+.initialized %content-routing-message !>(message))
  =/  after=content-state  (get-state on-save:+.out)
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent -.out))
    %+  expect-eq  !>(before)
    !>(after)
  ==
::
++  test-oversized-peer-queries-are-ignored
  =/  bol=bowl:gall  (bowl ~zod ~nec)
  =/  initialized  on-init:~(. agent bol)
  =/  before=content-state  (get-state on-save:+.initialized)
  =/  pointer=content-message
    [%find-records %content-routing-v2 0v1 [%pointer ;;(@ux (pow 2 128))]]
  =/  pointer-out  (on-poke:+.initialized %content-routing-message !>(pointer))
  =/  pointer-state=content-state  (get-state on-save:+.pointer-out)
  =/  providers=content-message
    [%find-records %content-routing-v2 0v2 [%providers ;;(@uvI (pow 2 256))]]
  =/  providers-out  (on-poke:+.pointer-out %content-routing-message !>(providers))
  =/  providers-state=content-state  (get-state on-save:+.providers-out)
  ;:  weld
    %+  expect-eq  !>(before)
    !>(pointer-state)
    %+  expect-eq  !>(before)
    !>(providers-state)
  ==
::
++  test-oversized-local-query-inputs-nack
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent bol)
  ;:  weld
    %-  expect-fail
    |.  %+  on-poke:+.initialized
          %content-routing-command
        !>(`content-command`[%find-pointer 0v1 %test ;;(@ux (pow 2 128)) ~])
    %-  expect-fail
    |.  %+  on-poke:+.initialized
          %content-routing-command
        !>(`content-command`[%find-providers 0v2 ;;(@uvI (pow 2 256))])
    %-  expect-fail
    |.  %+  on-poke:+.initialized
          %content-routing-command
        !>(`content-command`[%find-pointer 0v3 %test 0x12 ~])
    %-  expect-fail
    |.  %+  on-poke:+.initialized
          %content-routing-command
        !>(`content-command`[%find-pointer 0v4 %test 0x12 ~[%a %b %c %d %e %f %g %h %i %j %k %l %m %n %o %p %q]])
  ==
::
++  test-response-admission-precedes-processing
  =/  home=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent home)
  =/  state=content-state  (get-state on-save:+.initialized)
  =/  cfg=config  [20 20 3 12 %kademlia-urbit-v1]
  =/  peer=node-id  (~(ship-to-node kad cfg) ~nec)
  =.  pending.state
    (~(put by pending.state) 0v3 `pending-content-request`[0v30 peer %.y +(now) 0])
  =.  pending.state
    (~(put by pending.state) 0v4 `pending-content-request`[0v40 peer %.n +(now) 0])
  =.  pending-count.state  2
  =/  records-message=content-message
    [%records %content-routing-v2 0v3 1 0]
  =/  stored-message=content-message
    [%stored %content-routing-v2 0v4 [%accepted ~]]
  =/  wrong-loaded
    (on-load:~(. agent (bowl ~zod ~bud)) !>(`content-saved-state`[state %off]))
  =/  wrong-records
    (on-poke:+.wrong-loaded %content-routing-message !>(records-message))
  =/  wrong-records-state=content-state  (get-state on-save:+.wrong-records)
  =/  wrong-stored
    (on-poke:+.wrong-loaded %content-routing-message !>(stored-message))
  =/  wrong-stored-state=content-state  (get-state on-save:+.wrong-stored)
  =/  correct-loaded
    (on-load:~(. agent (bowl ~zod ~nec)) !>(`content-saved-state`[state %off]))
  =/  correct-records
    (on-poke:+.correct-loaded %content-routing-message !>(records-message))
  =/  correct-records-state=content-state  (get-state on-save:+.correct-records)
  =/  correct-stored
    (on-poke:+.correct-loaded %content-routing-message !>(stored-message))
  =/  correct-stored-state=content-state  (get-state on-save:+.correct-stored)
  ;:  weld
    (expect !>((~(has by pending.wrong-records-state) 0v3)))
    (expect !>((~(has by pending.wrong-stored-state) 0v4)))
    (expect !>(!(~(has by pending.correct-records-state) 0v3)))
    (expect !>(!(~(has by pending.correct-stored-state) 0v4)))
    %+  expect-eq  !>(1)
    !>(pending-count.correct-records-state)
    %+  expect-eq  !>(1)
    !>(pending-count.correct-stored-state)
  ==
::
++  test-malformed-store-payload-is-ignored
  =/  bol=bowl:gall  (bowl ~zod ~nec)
  =/  initialized  on-init:~(. agent bol)
  =/  before=content-state  (get-state on-save:+.initialized)
  =/  message=content-message  [%store %content-routing-v2 0v1 0]
  =/  out  (on-poke:+.initialized %content-routing-message !>(message))
  =/  after=content-state  (get-state on-save:+.out)
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent -.out))
    %+  expect-eq  !>(before)
    !>(after)
  ==
::
++  test-reset-restores-empty-default-state
  =/  bol=bowl:gall  (bowl ~zod ~zod)
  =/  initialized  on-init:~(. agent bol)
  =/  changed-config=content-config
    [1 1 1 ~s1 ~d2 ~d1 1 1.024 2 3]
  =/  changed
    %+  on-poke:+.initialized  %content-routing-command
    !>(`content-command`[%set-config changed-config])
  =/  reset
    (on-poke:+.changed %content-routing-command !>(`content-command`[%reset ~]))
  =/  state=content-state  (get-state on-save:+.reset)
  ;:  weld
    %+  expect-eq  !>(20)
    !>(replication.config.state)
    %+  expect-eq  !>(0)
    !>(replica-count.state)
    %+  expect-eq  !>(0)
    !>((lent ~(tap by origins.state)))
  ==
--
