/-  *scheme-record-service, ss=scheme-record-service, cs=content-scheme, sr=scheme-record
/+  service=scheme-record-service, records=scheme-record, schemes=content-scheme
/+  verifier=scheme-test-verifier, kad=kademlia, oracle=resource-accounting-oracle, *test
/+  migrate=scheme-record-migrate
=>
|%
++  known-rift
  |=  [our=@p now=@da peer=@p]
  ^-  (unit @ud)
  `0
--
=/  service  service(read-rift known-rift)
|%
++  builtin
  |=  input=verification:cs
  ^-  verdict:cs
  %valid
++  clock
  ^-  bowl:gall
  =|  bol=bowl:gall
  bol(our ~zod, src ~nec, dap %content-routing, now ~2026.11.9)
++  limits
  ^-  limits:ss
  [~d1 10 64 2 65.536 ~s30 20 3 12]
++  ready
  ^-  state
  =/  registry=registry:cs
    [2 (~(put by entries:default-registry:schemes) %test [2 `%verifier & ~])]
  =|  state=state
  state(snapshot [2 registry], ready &)
++  value
  ^-  record:sr
  =/  body=body:sr
    [%pointer [%test 42] %example /page 1 `~2027.1.1 [%content 0v42]]
  [body (sign:verifier [%test 42] (message:records body))]
++  started
  ^-  action
  (~(receive-store service [clock %routing limits ready builtin]) 0v7 %test (record-key:records body:value) (jam value))
++  approved
  ^-  action
  (~(receive-result service [clock %routing limits state:started builtin]) 0v1 %valid)
::
++  client
  ^-  state
  =/  state=state  ready
  state(snapshot [2 [2 (~(put by entries.registry.snapshot.state) %test [2 `%verifier | ~])]])
++  peer
  ^-  @ux
  (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~nec)
++  publishing
  ^-  action
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /pub [%publish value])
  =/  verified
    (~(receive-result service [clock %routing limits state.sent builtin]) 0v1 %valid)
  (~(receive-lookup service [clock %routing limits state.verified builtin]) 0v1 (record-key:records body:value) ~[peer])
++  querying
  ^-  action
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /find [%find [%pointer [%test 42] %example /page]])
  (~(receive-lookup service [clock %routing limits state.sent builtin]) 0v1 (record-key:records body:value) ~[peer])
::
++  test-overlap-waits-for-final-and-newer-record
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /find [%find [%pointer [%test 42] %example /page]])
  =/  early
    (~(receive-progress service [clock %routing limits state.sent builtin]) 0v1 (record-key:records body:value) ~[peer])
  =/  received
    (~(receive-records service [clock %routing limits state.early builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  =/  approved
    (~(receive-result service [clock %routing limits state.received builtin]) 0v1 %valid)
  =/  waiting  ~(pump service [clock %routing limits state.approved builtin])
  =/  duplicate
    (~(receive-progress service [clock %routing limits state.waiting builtin]) 0v1 (record-key:records body:value) ~[peer peer])
  =/  final
    (~(receive-lookup service [clock %routing limits state.duplicate builtin]) 0v1 (record-key:records body:value) ~[peer (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~bud)])
  ?>  ?=(^ pending.state.final)
  =/  request  p.n.pending.state.final
  =/  newer=record:sr  value
  ?>  ?=(%pointer -.body.newer)
  =.  revision.value.body.newer  2
  =.  evidence.newer  (sign:verifier [%test 42] (message:records body.newer))
  =/  arrived
    (~(receive-records service [%*(. clock src ~bud) %routing limits state.final builtin]) request 1 (jam `(list record:sr)`~[newer]))
  =/  verified
    (~(receive-result service [clock %routing limits state.arrived builtin]) 0v2 %valid)
  =/  done  ~(pump service [clock %routing limits state.verified builtin])
  =/  reply  (snag 0 (replies cards.done))
  ?>  ?=(%done -.result.reply)
  ;:  weld
    (expect-eq !>(1) !>(pending-count.state.early))
    (expect-eq !>(0) !>(pending-count.state.waiting))
    (expect-eq !>(~) !>((replies cards.waiting)))
    (expect-eq !>(~) !>(responses.duplicate))
    (expect-eq !>(1) !>(pending-count.state.final))
    (expect-eq !>(~bud) !>(ship.q.n.pending.state.final))
    (expect-eq !>(`(list record:sr)`~[newer]) !>(records.result.reply))
  ==
::
++  test-overlap-bounded-and-timeout-cleans-up
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /find [%find [%pointer [%test 42] %example /page]])
  =/  peers=(list @ux)
    (turn `(list @p)`~[~nec ~bud ~wes ~dev ~wet] |=(ship=@p (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ship)))
  =/  early
    (~(receive-progress service [clock %routing limits state.sent builtin]) 0v1 (record-key:records body:value) peers)
  =/  again
    (~(receive-progress service [clock %routing limits state.early builtin]) 0v1 (record-key:records body:value) (flop peers))
  =/  timed
    ~(reconcile service [%*(. clock now (add now:clock ~m1)) %routing limits state.again builtin])
  ;:  weld
    (expect-eq !>(3) !>(pending-count.state.again))
    (expect-eq !>(~) !>(responses.again))
    (expect-eq !>(~) !>(operations.state.timed))
    (expect-eq !>(0) !>(pending-count.state.timed))
  ==
::
++  test-overlap-final-drops-unselected-slow-peer
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /find [%find [%pointer [%test 42] %example /page]])
  =/  early
    (~(receive-progress service [clock %routing limits state.sent builtin]) 0v1 (record-key:records body:value) ~[peer])
  =/  final
    (~(receive-lookup service [clock %routing limits state.early builtin]) 0v1 (record-key:records body:value) ~[(~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~bud)])
  =/  late
    (~(receive-progress service [clock %routing limits state.final builtin]) 0v1 (record-key:records body:value) ~[peer])
  ?>  ?=(^ pending.state.final)
  =/  done
    (~(receive-records service [%*(. clock src ~bud) %routing limits state.late builtin]) 0v3 0 (jam ~))
  ;:  weld
    (expect-eq !>(1) !>(pending-count.state.final))
    (expect-eq !>(~bud) !>(ship.q.n.pending.state.final))
    (expect-eq !>(state.final) !>(state.late))
    (expect-eq !>(~) !>(operations.state.done))
    (expect-eq !>(1) !>((lent (replies cards.done))))
  ==
::
++  test-overlap-final-waits-for-in-progress-verification
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /find [%find [%pointer [%test 42] %example /page]])
  =/  early
    (~(receive-progress service [clock %routing limits state.sent builtin]) 0v1 (record-key:records body:value) ~[peer])
  =/  received
    (~(receive-records service [clock %routing limits state.early builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  =/  final
    (~(receive-lookup service [clock %routing limits state.received builtin]) 0v1 (record-key:records body:value) ~)
  =/  verified
    (~(receive-result service [clock %routing limits state.final builtin]) 0v1 %valid)
  =/  done  ~(pump service [clock %routing limits state.verified builtin])
  =/  failed
    (~(fail-lookup service [clock %routing limits state.received builtin]) 0v1)
  ;:  weld
    (expect-eq !>(1) !>(pending-count.state.final))
    (expect-eq !>(~) !>((replies cards.final)))
    (expect-eq !>(1) !>((lent (replies cards.done))))
    (expect-eq !>(~) !>(operations.state.done))
    (expect-eq !>(~) !>(jobs.state.failed))
    (expect-eq !>(0) !>(pending-count.state.failed))
  ==
::
++  replies
  |=  cards=(list card:agent:gall)
  ^-  (list reply)
  %+  murn  cards
  |=  card=card:agent:gall
  ^-  (unit reply)
  ?.  ?=([%pass * %agent * %poke %scheme-record-reply-1 *] card)  ~
  `!<(reply +>+>+>.card)
::
++  provider-value
  ^-  record:sr
  =/  body=body:sr
    [%provider [%test 42] 0v42 1 ~2027.1.1 [%serve ~[[%scry ~nec /page]]]]
  [body (sign:verifier [%test 42] (message:records body))]
++  streaming
  ^-  action
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /stream [%stream-providers %test 0v42])
  (~(receive-lookup service [clock %routing limits state.sent builtin]) 0v1 (record-key:records body:provider-value) ~[peer (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~bud)])
::
++  test-local-provider-streams-before-discovery-and-deduplicates
  =/  stored
    (~(put service [clock %routing limits client builtin]) provider-value (fingerprint:records provider-value) 0v1)
  =/  sent
    (~(start service [clock %routing limits +.stored builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  discovered
    (~(receive-lookup service [clock %routing limits state.sent builtin]) 0v1 (record-key:records body:provider-value) ~[peer])
  =/  duplicate
    (~(receive-records service [clock %routing limits state.discovered builtin]) 0v2 1 (jam `(list record:sr)`~[provider-value]))
  =/  cancelled
    (~(start service [clock %routing limits state.sent builtin]) %sink /stream [%cancel-stream ~])
  ;:  weld
    (expect-eq !>(1) !>((lent (updates cards.sent))))
    (expect-eq !>(~) !>((replies cards.sent)))
    (expect-eq !>(0) !>(pending-count.state.sent))
    (expect !>((lien cards.sent |=(card=card:agent:gall ?=([%pass * %agent [* %kademlia] %poke %kademlia-command *] card)))))
    (expect-eq !>(~) !>((updates cards.duplicate)))
    (expect-eq !>(0) !>(count.admissions.state.duplicate))
    (expect-eq !>(~) !>(operations.state.duplicate))
    (expect-eq !>(0) !>(bytes.result-pool.state.duplicate))
    (expect-eq !>(0) !>(bytes.result-pool.state.cancelled))
    (expect !>((gth bytes.replica-pool.state.cancelled 0)))
  ==
::
++  test-retain-result-duplicate-does-not-charge-or-notify
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  first
    (~(retain-result service [clock %routing limits state.sent builtin]) 0v1 (fingerprint:records provider-value) provider-value)
  =/  state  state.action.first
  =/  duplicate
    (~(retain-result service [clock %routing limits state builtin]) 0v1 (fingerprint:records provider-value) provider-value)
  =/  lowered  state(results-bytes.resources 0, lookup-bytes.resources 0)
  =/  capped
    (~(retain-result service [clock %routing %*(. limits max-records 0) lowered builtin]) 0v1 (fingerprint:records provider-value) provider-value)
  ;:  weld
    (expect !>(!full.first))
    (expect-eq !>(1) !>((lent (updates cards.action.first))))
    (expect-eq !>([| state ~ ~]) !>(duplicate))
    (expect-eq !>([| lowered ~ ~]) !>(capped))
    (expect !>((gth bytes.result-pool.state 0)))
  ==
::
++  test-retain-result-capacity-failure-is-atomic
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  state  state.sent
  =/  global-full  state(results-bytes.resources 0)
  =/  local-full  state(lookup-bytes.resources 0)
  ;:  weld
    (expect-eq !>([& global-full ~ ~]) !>((~(retain-result service [clock %routing limits global-full builtin]) 0v1 (fingerprint:records provider-value) provider-value)))
    (expect-eq !>([& local-full ~ ~]) !>((~(retain-result service [clock %routing limits local-full builtin]) 0v1 (fingerprint:records provider-value) provider-value)))
    (expect-eq !>([& state ~ ~]) !>((~(retain-result service [clock %routing %*(. limits max-records 0) state builtin]) 0v1 (fingerprint:records provider-value) provider-value)))
  ==
::
++  test-local-provider-expiry-conflict-and-withdrawal
  =/  stored
    (~(put service [clock %routing limits client builtin]) provider-value (fingerprint:records provider-value) 0v1)
  =/  expired
    (~(start service [%*(. clock now ~2027.1.1) %routing limits +.stored builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  ordinary
    (~(start service [clock %routing limits +.stored builtin]) %sink /find [%find [%providers %test 0v42]])
  =/  newer  provider-value
  ?>  ?=(%provider -.body.newer)
  =.  status.value.body.newer  [%serve ~[[%scry ~bud /different]]]
  =/  conflicting
    (~(put service [clock %routing limits +.stored builtin]) newer (fingerprint:records newer) 0v1)
  =/  conflict
    (~(start service [clock %routing limits +.conflicting builtin]) %sink /stream [%stream-providers %test 0v42])
  =.  revision.value.body.newer  2
  =.  status.value.body.newer  [%withdraw ~]
  =/  withdrawn
    (~(put service [clock %routing limits +.stored builtin]) newer (fingerprint:records newer) 0v1)
  =/  stopped
    (~(start service [clock %routing limits +.withdrawn builtin]) %sink /stream [%stream-providers %test 0v42])
  ;:  weld
    (expect-eq !>(~) !>((updates cards.expired)))
    (expect-eq !>(~) !>((updates cards.ordinary)))
    (expect-eq !>(~) !>((updates cards.conflict)))
    (expect-eq !>(~) !>((updates cards.stopped)))
    (expect !>(?=(^ operations.state.stopped)))
  ==
::
++  test-local-provider-quarantine-lease-and-budget
  =/  stored
    (~(put service [clock %routing limits client builtin]) provider-value (fingerprint:records provider-value) 0v1)
  =/  state  +.stored
  =/  hidden
    (~(start service [clock %routing limits state(quarantine (~(put by quarantine.state) [%test [%all ~]] 0v2)) builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  leased
    (~(start service [%*(. clock now (add now:clock ~d1)) %routing limits state builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  full
    (~(start service [clock %routing limits state(results-bytes.resources 0) builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  other
    (~(start service [clock %routing limits state builtin]) %sink /stream [%stream-providers %test 0v43])
  ;:  weld
    (expect-eq !>(~) !>((updates cards.hidden)))
    (expect-eq !>(~) !>((updates cards.leased)))
    (expect-eq !>(~) !>((updates cards.full)))
    (expect-eq !>(~) !>((updates cards.other)))
    (expect-eq !>(0) !>(bytes.result-pool.state.full))
    (expect !>(?=(^ operations.state.full)))
  ==
++  updates
  |=  cards=(list card:agent:gall)
  ^-  (list provider-update)
  %+  murn  cards
  |=  card=card:agent:gall
  ^-  (unit provider-update)
  ?.  ?=([%pass * %agent * %poke %scheme-provider-update-1 *] card)  ~
  `!<(provider-update +>+>+>.card)
::
++  test-stream-only-after-verification-before-final
  =/  sent  streaming
  =/  received
    (~(receive-records service [clock %routing limits state.sent builtin]) 0v2 1 (jam `(list record:sr)`~[provider-value]))
  =/  approved
    (~(receive-result service [clock %routing limits state.received builtin]) 0v1 %valid)
  =/  finished
    (~(receive-records service [%*(. clock src ~bud) %routing limits state.approved builtin]) 0v3 0 (jam ~))
  =/  completed=reply  (snag 0 (replies cards.finished))
  ?>  ?=(%done -.result.completed)
  =/  provider  provider-value
  ?>  ?=(%provider -.body.provider)
  ;:  weld
    (expect-eq !>(~) !>((updates cards.received)))
    (expect-eq !>(~) !>((replies cards.approved)))
    (expect-eq !>(1) !>(pending-count.state.approved))
    (expect-eq !>(`(list provider-update)`~[[/stream value.body.provider]]) !>((updates cards.approved)))
    (expect-eq !>(~) !>(records.result.completed))
    (expect-eq !>(~) !>(operations.state.finished))
  ==
::
++  test-stream-cancel-cleans-proof-and-delivery
  =/  sent  streaming
  =/  pending  (~(got by pending.state.sent) 0v3)
  =/  state  state.sent(pending (~(put by pending.state.sent) 0v3 pending(delivery `77)))
  =/  received
    (~(receive-records service [clock %routing limits state builtin]) 0v2 1 (jam `(list record:sr)`~[provider-value]))
  =/  wrong
    (~(start service [clock %routing limits state.received builtin]) %other /stream [%cancel-stream ~])
  =/  cancelled
    (~(start service [clock %routing limits state.wrong builtin]) %sink /stream [%cancel-stream ~])
  =/  late
    (~(receive-result service [clock %routing limits state.cancelled builtin]) 0v1 %valid)
  ;:  weld
    (expect-eq !>(state.received) !>(state.wrong))
    (expect-eq !>(~) !>(operations.state.cancelled))
    (expect-eq !>(~) !>(jobs.state.cancelled))
    (expect-eq !>(0) !>(pending-count.state.cancelled))
    (expect-eq !>(0) !>(count.admissions.state.cancelled))
    (expect-eq !>(0) !>(bytes.result-pool.state.cancelled))
    (expect-eq !>(`(list [@p @ud])`~[[~bud 77]]) !>(cancelled.state.cancelled))
    (expect-eq !>(~) !>((replies cards.cancelled)))
    (expect-eq !>(state.cancelled) !>(state.late))
    (expect-eq !>(~) !>((updates cards.late)))
  ==
::
++  test-stream-cancel-releases-verified-records-and-lookup
  =/  sent  streaming
  =/  received
    (~(receive-records service [clock %routing limits state.sent builtin]) 0v2 1 (jam `(list record:sr)`~[provider-value]))
  =/  approved
    (~(receive-result service [clock %routing limits state.received builtin]) 0v1 %valid)
  =/  cancelled
    (~(start service [clock %routing limits state.approved builtin]) %sink /stream [%cancel-stream ~])
  =/  looking
    (~(start service [clock %routing limits client builtin]) %sink /stream [%stream-providers %test 0v42])
  =/  stopped
    (~(start service [clock %routing limits state.looking builtin]) %sink /stream [%cancel-stream ~])
  =/  late
    (~(receive-lookup service [clock %routing limits state.stopped builtin]) 0v1 (record-key:records body:provider-value) ~[peer])
  ;:  weld
    (expect !>((gth bytes.result-pool.state.approved 0)))
    (expect-eq !>(0) !>(bytes.result-pool.state.cancelled))
    (expect-eq !>(0) !>(pending-count.state.cancelled))
    (expect-eq !>(~) !>(operations.state.stopped))
    (expect-eq !>(`action`[state.stopped ~ ~]) !>(late))
  ==
::
++  test-outbound-publication-and-late-response
  =/  sent=action  publishing
  =/  done
    (~(receive-stored service [clock %routing limits state.sent builtin]) 0v2 [%accepted ~])
  =/  late
    (~(receive-stored service [clock %routing limits state.done builtin]) 0v2 [%rejected %invalid])
  ;:  weld
    (expect-eq !>(`(list response)`~[[~nec [%store 0v2 %test (record-key:records body:value) (jam value)]]]) !>(responses.sent))
    (expect-eq !>(1) !>(pending-count.state.sent))
    (expect-eq !>(0) !>(pending-count.state.done))
    (expect !>(?=(~ operations.state.done)))
    (expect-eq !>(1) !>((lent (replies cards.done))))
    (expect-eq !>(`action`[state.done ~ ~]) !>(late))
  ==
::
++  test-query-waits-for-verification-and-deduplicates
  =/  sent=action  querying
  =/  received
    (~(receive-records service [clock %routing limits state.sent builtin]) 0v2 2 (jam `(list record:sr)`~[value value]))
  =/  approved
    (~(receive-result service [clock %routing limits state.received builtin]) 0v1 %valid)
  =/  done  ~(pump service [clock %routing limits state.approved builtin])
  =/  reply=reply  (snag 0 (replies cards.done))
  ?>  ?=(%done -.result.reply)
  ;:  weld
    (expect-eq !>(1) !>(pending-count.state.received))
    (expect-eq !>(1) !>(count.admissions.state.received))
    (expect-eq !>(0) !>(pending-count.state.done))
    (expect-eq !>(0) !>(count.admissions.state.done))
    (expect-eq !>(`(list record:sr)`~[value]) !>(records.result.reply))
    (expect !>(?=(~ jobs.state.done)))
    (expect !>(?=(~ operations.state.done)))
  ==
::
++  test-query-rejects-invalid-record-and-wrong-peer
  =/  sent=action  querying
  =/  bol=bowl:gall  clock
  =/  wrong
    (~(receive-records service [bol(src ~bud) %routing limits state.sent builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  =/  received
    (~(receive-records service [clock %routing limits state.sent builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  =/  invalid
    (~(receive-result service [clock %routing limits state.received builtin]) 0v1 %invalid)
  =/  done  ~(pump service [clock %routing limits state.invalid builtin])
  =/  reply=reply  (snag 0 (replies cards.done))
  ?>  ?=(%done -.result.reply)
  ;:  weld
    (expect-eq !>(`action`[state.sent ~ ~]) !>(wrong))
    (expect !>(?=(~ records.result.reply)))
    (expect-eq !>(`failure`%invalid) !>((~(got by rejected.result.reply) ~nec)))
    (expect !>(?=(~ operations.state.done)))
  ==
::
++  test-outbound-timeout-and-late-verifier
  =/  received
    (~(receive-records service [clock %routing limits state:querying builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  =/  bol=bowl:gall  clock
  =/  done
    ~(reconcile service [bol(now ~2026.11.9..00.00.30) %routing limits state.received builtin])
  =/  late
    (~(receive-result service [clock %routing limits state.done builtin]) 0v1 %valid)
  ;:  weld
    (expect-eq !>(0) !>(pending-count.state.done))
    (expect-eq !>(0) !>(count.admissions.state.done))
    (expect !>(?=(~ jobs.state.done)))
    (expect !>(?=(~ operations.state.done)))
    (expect-eq !>(1) !>((lent (replies cards.done))))
    (expect-eq !>(`action`[state.done ~ ~]) !>(late))
  ==
::
++  test-lookup-timeout-nack-and-global-budget
  =/  sent
    (~(start service [clock %routing limits client builtin]) %sink /find [%find [%pointer [%test 42] %example /page]])
  =/  failed
    (~(fail-lookup service [clock %routing limits state.sent builtin]) 0v1)
  =/  bol=bowl:gall  clock
  =/  timed
    ~(reconcile service [bol(now ~2026.11.9..00.00.30) %routing limits state.sent builtin])
  =/  cfg=limits:ss  limits
  =.  cfg  cfg(global-concurrency 1)
  =/  first
    (~(receive-lookup service [clock %routing cfg state.sent builtin]) 0v1 (record-key:records body:value) ~[peer])
  =/  second
    (~(start service [clock %routing cfg state.first builtin]) %sink /second [%find [%pointer [%test 42] %example /page]])
  =/  blocked
    (~(receive-lookup service [clock %routing cfg state.second builtin]) 0v3 (record-key:records body:value) ~[peer])
  =/  resumed
    (~(receive-records service [clock %routing cfg state.blocked builtin]) 0v2 0 (jam ~))
  ;:  weld
    (expect !>(?=(~ operations.state.failed)))
    (expect-eq !>(1) !>((lent (replies cards.failed))))
    (expect !>(?=(~ operations.state.timed)))
    (expect-eq !>(1) !>((lent (replies cards.timed))))
    (expect-eq !>(1) !>(pending-count.state.blocked))
    (expect !>(?=(~ responses.blocked)))
    (expect-eq !>(1) !>(pending-count.state.resumed))
    (expect-eq !>(1) !>((lent responses.resumed)))
    (expect-eq !>(1) !>(~(wyt by operations.state.resumed)))
  ==
::
++  test-admit-store-query
  =/  sent=action  started
  =/  done=action  approved
  =/  found=action
    (~(receive-query service [clock %routing limits state.done builtin]) 0v8 [%pointer [%test 42] %example /page])
  ;:  weld
    (expect-eq !>(1) !>(count.admissions.state.sent))
    (expect-eq !>(0) !>(count.state.sent))
    (expect !>(?=(~ responses.sent)))
    (expect-eq !>(1) !>(count.state.done))
    (expect-eq !>(0) !>(count.admissions.state.done))
    (expect !>(?=(~ destinations.state.done)))
    (expect !>(?=(~ owners.state.done)))
    (expect-eq !>(`(list response)`~[[~nec [%stored 0v7 [%accepted ~]]]]) !>(responses.done))
    (expect-eq !>(`(list response)`~[[~nec [%records 0v8 1 (jam `(list record:sr)`~[value])]]]) !>(responses.found))
  ==
::
++  test-wire-id-wrap-and-live-collision
  =/  initial=state  client
  =.  next.initial  (dec (bex 64))
  =/  sent
    (~(start service [clock %routing limits initial builtin]) %sink /wrap [%find [%pointer [%test 42] %example /page]])
  =/  dispatched
    (~(receive-lookup service [clock %routing limits state.sent builtin]) (dec (bex 64)) (record-key:records body:value) ~[peer])
  =/  state=state  state.dispatched
  =.  next.state  (dec (bex 65))
  =/  sent
    (~(start service [clock %routing limits state builtin]) %sink /collision [%find [%pointer [%test 42] %example /page]])
  =/  second
    (~(receive-lookup service [clock %routing limits state.sent builtin]) (dec (bex 65)) (record-key:records body:value) ~[peer])
  ;:  weld
    (expect !>((~(has by pending.state.dispatched) 0v0)))
    (expect !>((~(has by pending.state.second) 0v1)))
    (expect-eq !>(2) !>(pending-count.state.second))
  ==
::
++  test-breach-retires-request-and-stale-proof
  =/  received
    (~(receive-records service [clock %routing limits state:querying builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  =/  breached
    (~(peer-breach service [clock %routing limits state.received builtin]) ~nec)
  =/  done  ~(pump service [clock %routing limits state.breached builtin])
  =/  late
    (~(receive-result service [clock %routing limits state.done builtin]) 0v1 %valid)
  =/  reply=reply  (snag 0 (replies cards.done))
  ?>  ?=(%done -.result.reply)
  ;:  weld
    (expect !>(?=(~ records.result.reply)))
    (expect !>((~(has in timed-out.result.reply) ~nec)))
    (expect-eq !>(0) !>(pending-count.state.late))
    (expect-eq !>(0) !>(count.admissions.state.late))
    (expect !>(?=(~ operations.state.late)))
    (expect !>(?=(~ (replies cards.late))))
  ==
::
++  test-bounded-client-operations
  =/  state=state  client
  =/  n=@ud  0
  |-
  ?:  =(n 65)
    (expect-eq !>(64) !>(~(wyt by operations.state)))
  =/  sent
    (~(start service [clock %routing limits state builtin]) %sink /bounded [%find [%pointer [%test 42] %example /page]])
  $(n +(n), state state.sent)
::
++  test-malformed-response-and-kind-mismatch
  =/  sent=action  querying
  =/  wrong
    (~(receive-stored service [clock %routing limits state.sent builtin]) 0v2 [%accepted ~])
  =/  malformed
    (~(receive-records service [clock %routing limits state.sent builtin]) 0v2 65 0)
  =/  done  ~(pump service [clock %routing limits state.malformed builtin])
  =/  reply=reply  (snag 0 (replies cards.done))
  ?>  ?=(%done -.result.reply)
  ;:  weld
    (expect-eq !>(`action`[state.sent ~ ~]) !>(wrong))
    (expect !>(?=(~ records.result.reply)))
    (expect-eq !>(`failure`%invalid) !>((~(got by rejected.result.reply) ~nec)))
    (expect-eq !>(0) !>(pending-count.state.done))
  ==
::
++  test-newest-revision-and-conflicting-bodies
  =/  old=record:sr  value
  ?>  ?=(%pointer -.body.old)
  =/  newer=record:sr  old(revision.value.body 2)
  ?>  ?=(%pointer -.body.newer)
  =/  same=record:sr  newer(evidence 123)
  =/  fork=record:sr  newer(target.value.body [%content 0v43])
  =/  selected=(list record:sr)  (select:service ~[old newer fork same])
  ;:  weld
    (expect-eq !>(2) !>((lent selected)))
    (expect !>((levy selected |=(rec=record:sr =((revision:service body.rec) 2)))))
  ==
::
++  select-reference
  |=  values=(list record:sr)
  ^-  (list record:sr)
  =|  out=(list record:sr)
  |-
  ?~  values  (sort out dor)
  =/  rec  i.values
  =/  same
    (skim out |=(other=record:sr =((identity:service body.rec) (identity:service body.other))))
  ?:  (lien same |=(other=record:sr |((gth (revision:service body.other) (revision:service body.rec)) =(body.other body.rec))))
    $(values t.values)
  =.  out
    (skip out |=(other=record:sr &(=((identity:service body.rec) (identity:service body.other)) (lth (revision:service body.other) (revision:service body.rec)))))
  $(values t.values, out [rec out])
::
++  test-selection-matches-reference-across-kinds-and-orders
  =|  values=(list record:sr)
  =/  step  0
  |-
  ?:  =(step 384)
    ;:  weld
      (expect-eq !>((select-reference values)) !>((select:service values)))
      (expect-eq !>((select-reference (flop values))) !>((select:service (flop values))))
      (expect-eq !>((select-reference (sort values dor))) !>((select:service (sort values dor))))
      (expect-eq !>(`(list record:sr)`~) !>((select:service ~)))
    ==
  =/  publisher=identity:cs  [?:(=(0 (mod step 2)) %test %urbit) (mod (div step 4) 7)]
  =/  rev  (mod (div step 28) 3)
  =/  digest  (mod (div step 84) 2)
  =/  body=body:sr
    ?-  (mod step 4)
      %0  [%pointer publisher %example /page rev `~2027.1.1 [%content digest]]
      %1  [%provider publisher 0v42 rev ~2027.1.1 [%serve ~[[%custom %test digest]]]]
      %2  [%catalog publisher /foo rev ~2027.1.1 | [%test digest 1]]
      *  [%edge publisher /foo %bar /foo/bar rev ~2027.1.1 | [%test digest 1]]
    ==
  $(step +(step), values [[body step] values])
::
++  test-selection-keeps-first-evidence-and-withdrawals
  =/  serve=record:sr
    [[%provider [%test 42] 0v42 1 ~2027.1.1 [%serve ~[[%custom %test 1]]]] 1]
  =/  withdrawn=record:sr
    [[%provider [%test 42] 0v42 2 ~2027.1.1 [%withdraw ~]] 2]
  =/  fork=record:sr
    [[%provider [%test 42] 0v42 2 ~2027.1.1 [%serve ~[[%custom %test 1]]]] 3]
  ;:  weld
    (expect-eq !>(~[withdrawn]) !>((select:service ~[serve withdrawn withdrawn(evidence 999)])))
    (expect-eq !>((sort ~[withdrawn fork] dor)) !>((select:service ~[serve fork withdrawn fork(evidence 999)])))
    (expect-eq !>(~[withdrawn(evidence 999)]) !>((select:service ~[withdrawn(evidence 999) withdrawn serve])))
  ==
::
++  test-authenticated-evidence-refresh-replaces-same-body
  =/  original=record:sr  value
  =/  refreshed=record:sr  original(evidence 123)
  =/  replaced
    (~(put service [clock %routing limits state:approved builtin]) refreshed (fingerprint:records refreshed) 0v2)
  =/  entries  (~(got by replicas.+.replaced) [%test (record-key:records body.refreshed)])
  ?>  ?=(^ entries)
  ;:  weld
    (expect-eq !>(`status`[%accepted ~]) !>(-.replaced))
    (expect-eq !>(1) !>((lent entries)))
    (expect-eq !>(refreshed) !>(value.i.entries))
    (expect-eq !>(body:value) !>(body.value.i.entries))
    (expect-eq !>(1) !>(count.+.replaced))
    (expect-eq !>(0v2) !>(checked.i.entries))
  ==
::
++  test-duplicate-and-late-replies
  =/  sent=action  started
  =/  duplicate
    (~(receive-store service [clock %routing limits state.sent builtin]) 0v7 %test (record-key:records body:value) (jam value))
  =/  late
    (~(receive-result service [clock %routing limits state:approved builtin]) 0v1 %invalid)
  ;:  weld
    (expect-eq !>(`action`[state.sent ~ ~]) !>(duplicate))
    (expect-eq !>(`action`[state:approved ~ ~]) !>(late))
  ==
::
++  test-failures-clean-up-without-storing
  =/  results=(list ?(%invalid %unavailable %busy))  ~[%invalid %unavailable %busy]
  =/  checks=tang  ~
  |-
  ?~  results  checks
  =/  failed
    (~(receive-result service [clock %routing limits state:started builtin]) 0v1 i.results)
  %=  $
    results  t.results
    checks
      ;:  weld
        checks
        (expect-eq !>(0) !>(count.state.failed))
        (expect-eq !>(0) !>(count.admissions.state.failed))
        (expect !>(?=(~ owners.state.failed)))
        (expect-eq !>(`(list response)`~[[~nec [%stored 0v7 [%rejected i.results]]]]) !>(responses.failed))
      ==
  ==
::
++  test-capacity-and-renewal
  =/  full=limits:ss  limits
  =.  full  full(max-keys 1)
  =/  first=record:sr  value
  ?>  ?=(%pointer -.body.first)
  =/  other=record:sr  first(name.value.body /other)
  =/  denied
    (~(put service [clock %routing full state:approved builtin]) other (fingerprint:records other) 0v1)
  =/  renewed
    (~(put service [clock %routing full state:approved builtin]) value (fingerprint:records value) 0v1)
  ;:  weld
    (expect-eq !>(`status`[%rejected %capacity]) !>(-.denied))
    (expect-eq !>(state:approved) !>(+.denied))
    (expect-eq !>(`status`[%accepted ~]) !>(-.renewed))
    (expect-eq !>(1) !>(count.+.renewed))
    (expect-eq !>(state:approved) !>(+.renewed))
  ==
::
++  test-expiry-and-pruning
  =/  bol=bowl:gall  clock
  =/  later=bowl:gall  bol(now ~2026.11.10)
  =/  found
    (~(receive-query service [later %routing limits state:approved builtin]) 0v8 [%pointer [%test 42] %example /page])
  =/  pruned=state  ~(prune service [later %routing limits state:approved builtin])
  =/  timed
    ~(reconcile service [bol(now ~2026.11.9..00.00.30) %routing limits state:started builtin])
  ;:  weld
    (expect-eq !>(`(list response)`~[[~nec [%records 0v8 0 (jam ~)]]]) !>(responses.found))
    (expect-eq !>(0) !>(count.pruned))
    (expect !>(?=(~ replicas.pruned)))
    (expect-eq !>(`(list response)`~[[~nec [%stored 0v7 [%rejected %timeout]]]]) !>(responses.timed))
    (expect-eq !>(0) !>(count.admissions.state.timed))
  ==
::
++  test-leave-versus-verifier-outage
  =/  registration=registration:cs
    (~(got by entries.registry.snapshot:ready) %test)
  =/  removed=state  state:approved
  =.  entries.registry.snapshot.removed
    (~(put by entries.registry.snapshot.removed) %test registration(verifier ~))
  =/  left=state  removed
  =.  entries.registry.snapshot.left
    (~(put by entries.registry.snapshot.left) %test registration(joined |))
  =/  queried=action
    (~(receive-query service [clock %routing limits left builtin]) 0v8 [%pointer [%test 42] %example /page])
  ;:  weld
    (expect-eq !>(1) !>(count:~(prune service [clock %routing limits removed builtin])))
    (expect-eq !>(0) !>(count:~(prune service [clock %routing limits left builtin])))
    (expect !>(?=(~ responses.queried)))
  ==
::
++  test-context-and-input-bounds
  =/  wrong
    (~(receive-store service [clock %discovery limits ready builtin]) 0v7 %test (record-key:records body:value) (jam value))
  =/  malformed
    (~(receive-store service [clock %routing limits ready builtin]) 0v7 %test 0x0 0)
  =/  oversized
    (~(receive-store service [clock %routing limits ready builtin]) 0v7 %test 0x0 (bex 524.288))
  ;:  weld
    (expect-eq !>(`(list response)`~[[~nec [%stored 0v7 [%rejected %wrong-context]]]]) !>(responses.wrong))
    (expect-eq !>(`(list response)`~[[~nec [%stored 0v7 [%rejected %invalid]]]]) !>(responses.malformed))
    (expect-eq !>(`(list response)`~[[~nec [%stored 0v7 [%rejected %too-large]]]]) !>(responses.oversized))
    (expect-eq !>(`action`[ready ~ ~]) !>((~(receive-store service [clock %routing limits ready builtin]) (bex 64) %test 0x0 0)))
  ==
::
++  test-breach-and-registry-disconnection
  =/  pending=state  state:started
  =.  destinations.pending
    (~(put by destinations.pending) 0v1 [~nec 0v7 `1])
  =/  breached
    (~(receive-result service [clock %routing limits pending builtin]) 0v1 %valid)
  =/  offline=state  state:started
  =.  ready.offline  |
  =/  rejected
    (~(receive-result service [clock %routing limits offline builtin]) 0v1 %valid)
  ;:  weld
    (expect-eq !>(0) !>(count.state.breached))
    (expect-eq !>(0) !>(count.admissions.state.breached))
    (expect !>(?=(~ responses.breached)))
    (expect !>(?=(~ owners.state.breached)))
    (expect-eq !>(0) !>(count.state.rejected))
    (expect-eq !>(`(list response)`~[[~nec [%stored 0v7 [%rejected %unavailable]]]]) !>(responses.rejected))
  ==
::
++  test-discovery-store-and-query
  =/  rec=record:sr
    [[%catalog [%test 42] /foo/bar 1 ~2027.1.1 | [%gmi 0v42 1]] ~]
  =/  sent
    (~(receive-store service [clock %discovery limits ready builtin]) 0v7 %test (record-key:records body.rec) (jam rec))
  =/  done
    (~(receive-result service [clock %discovery limits state.sent builtin]) 0v1 %valid)
  =/  found
    (~(receive-query service [clock %discovery limits state.done builtin]) 0v8 [%topic %test /foo/bar])
  ;:  weld
    (expect-eq !>(1) !>(count.admissions.state.sent))
    (expect-eq !>(1) !>(count.state.done))
    (expect-eq !>(`(list response)`~[[~nec [%records 0v8 1 (jam `(list record:sr)`~[rec])]]]) !>(responses.found))
  ==
::
++  test-revision-and-conflict-bounds
  =/  first=record:sr  value
  ?>  ?=(%pointer -.body.first)
  =/  second=record:sr  first(target.value.body [%content 0v43])
  =/  third=record:sr  first(target.value.body [%content 0v44])
  =/  two
    (~(put service [clock %routing limits state:approved builtin]) second (fingerprint:records second) 0v1)
  =/  three
    (~(put service [clock %routing limits +.two builtin]) third (fingerprint:records third) 0v1)
  =/  newer=record:sr  first(revision.value.body 2)
  =/  replaced
    (~(put service [clock %routing limits +.two builtin]) newer (fingerprint:records newer) 0v1)
  =/  stale
    (~(put service [clock %routing limits +.replaced builtin]) first (fingerprint:records first) 0v1)
  ;:  weld
    (expect-eq !>(`status`[%accepted ~]) !>(-.two))
    (expect-eq !>(`status`[%rejected %conflict-cap]) !>(-.three))
    (expect-eq !>(`status`[%accepted ~]) !>(-.replaced))
    (expect-eq !>(`status`[%rejected %stale]) !>(-.stale))
  ==
::
++  test-revision-churn-retains-one-record
  =/  first=record:sr  value
  ?>  ?=(%pointer -.body.first)
  =/  state=state:ss  state:approved
  =/  revision=@ud  2
  |-
  ?:  =(revision 258)
    ;:  weld
      (expect-eq !>(1) !>(count.state))
      (expect-eq !>(1) !>((lent (~(got by replicas.state) [%test (record-key:records body.first)]))))
      (expect !>(?=(~ jobs.state)))
      (expect !>(?=(~ destinations.state)))
      (expect-eq !>(0) !>(count.admissions.state))
    ==
  =/  rec=record:sr  first(revision.value.body revision)
  =^  status  state
    (~(put service [clock %routing limits state builtin]) rec (fingerprint:records rec) 0v1)
  ?>  ?=(%accepted -.status)
  $(revision +(revision))
::
++  test-capacity-prune-recounts-expired-keys
  =/  first=record:sr  value
  ?>  ?=(%pointer -.body.first)
  =/  cfg=limits:ss  limits
  =.  cfg  cfg(max-keys 64)
  =/  state=state:ss  ready
  =/  index=@ud  0
  |-
  ?:  =(index 64)
    =/  bol=bowl:gall  clock
    =/  rec=record:sr  first(name.value.body /replacement)
    =/  added
      (~(put service [bol(now ~2026.11.10) %routing cfg state builtin]) rec (fingerprint:records rec) 0v1)
    ;:  weld
      (expect-eq !>(64) !>(count.state))
      (expect-eq !>(`status`[%accepted ~]) !>(-.added))
      (expect-eq !>(1) !>(count.+.added))
      (expect-eq !>(1) !>(~(wyt by replicas.+.added)))
    ==
  =/  rec=record:sr  first(name.value.body /(scot %ud index))
  =^  status  state
    (~(put service [clock %routing cfg state builtin]) rec (fingerprint:records rec) 0v1)
  ?>  ?=(%accepted -.status)
  $(index +(index))
::
++  test-withdrawals-survive-ordinary-lease
  =/  values=(list record:sr)
    :~  [[%provider [%test 42] 0v42 2 ~2026.11.12 [%withdraw ~]] ~]
        [[%catalog [%test 42] /foo 2 ~2026.11.12 & [%gmi 0v42 1]] ~]
        [[%edge [%test 42] /foo %bar /foo/bar 2 ~2026.11.12 & [%gmi 0v42 1]] ~]
    ==
  =/  state=state:ss  ready
  |-
  ?~  values
    =/  bol=bowl:gall  clock
    =/  retained=state:ss
      ~(prune service [bol(now ~2026.11.11) %routing limits state builtin])
    =/  expired=state:ss
      ~(prune service [bol(now ~2026.11.12) %routing limits retained builtin])
    ;:  weld
      (expect-eq !>(2) !>(count.retained))
      (expect-eq !>(0) !>(count.expired))
      (expect !>(?=(~ replicas.expired)))
    ==
  =^  status  state
    (~(put service [clock %routing limits state builtin]) i.values (fingerprint:records i.values) 0v1)
  ?>  ?=(%accepted -.status)
  $(values t.values)
::
++  rechecking
  |=  mode=?(%normal %quarantine)
  ^-  action
  (~(begin-recheck service [clock %routing limits state:approved builtin]) %test [%all ~] mode)
::
++  test-recheck-valid-preserves-lease
  =/  sent=action  (rechecking %normal)
  =/  done=action
    (~(receive-result service [clock %routing limits state.sent builtin]) 0v2 %valid)
  ?>  ?=(^ last-recheck.state.done)
  ?>  ?=(^ recheck.state.sent)
  ?>  ?=(^ replicas.state.done)
  ?>  ?=(^ q.n.replicas.state.done)
  =/  initial=state:ss  state:approved
  ?>  ?=(^ replicas.initial)
  ?>  ?=(^ q.n.replicas.initial)
  =/  before=entry  i.q.n.replicas.initial
  =/  after=entry  i.q.n.replicas.state.done
  ;:  weld
    (expect !>(?=(^ pending.u.recheck.state.sent)))
    (expect-eq !>(1) !>((lent (~(visible service [clock %routing limits state.sent builtin]) ~[before]))))
    (expect-eq !>(until.before) !>(until.after))
    (expect-eq !>(0v2) !>(checked.after))
    (expect !>(?=(~ recheck.state.done)))
    (expect-eq !>(%complete) !>(status.u.last-recheck.state.done))
    (expect-eq !>(1) !>(valid.progress.u.last-recheck.state.done))
  ==
::
++  test-recheck-quarantine-and-invalid
  =/  sent=action  (rechecking %quarantine)
  =/  query=action
    (~(receive-query service [clock %routing limits state.sent builtin]) 0v9 [%pointer [%test 42] %example /page])
  =/  done=action
    (~(receive-result service [clock %routing limits state.sent builtin]) 0v2 %invalid)
  ?>  ?=(^ last-recheck.state.done)
  ;:  weld
    (expect-eq !>(`(list response)`~[[~nec [%records 0v9 0 (jam *(list record:sr))]]]) !>(responses.query))
    (expect-eq !>(0) !>(count.state.done))
    (expect !>(?=(~ replicas.state.done)))
    (expect !>(?=(~ quarantine.state.done)))
    (expect-eq !>(1) !>(invalid.progress.u.last-recheck.state.done))
  ==
::
++  test-recheck-unavailable-and-retry
  =/  sent=action  (rechecking %quarantine)
  =/  failed=action
    (~(receive-result service [clock %routing limits state.sent builtin]) 0v2 %unavailable)
  =/  retry=action
    (~(begin-recheck service [clock %routing limits state.failed builtin]) %test [%all ~] %normal)
  =/  done=action
    (~(receive-result service [clock %routing limits state.retry builtin]) 0v3 %valid)
  ?>  ?=(^ last-recheck.state.done)
  ?>  ?=(^ last-recheck.state.failed)
  ;:  weld
    (expect-eq !>(replicas.state:approved) !>(replicas.state.failed))
    (expect !>(?=(^ quarantine.state.failed)))
    (expect-eq !>(1) !>(unavailable.progress.u.last-recheck.state.failed))
    (expect !>(?=(~ quarantine.state.done)))
    (expect-eq !>(1) !>(valid.progress.u.last-recheck.state.done))
  ==
::
++  test-recheck-stale-reply-after-renewal
  =/  sent=action  (rechecking %normal)
  =/  renewed
    (~(put service [clock %routing limits state.sent builtin]) value (fingerprint:records value) 0v4)
  =/  done=action
    (~(receive-result service [clock %routing limits +.renewed builtin]) 0v2 %invalid)
  ?>  ?=(^ last-recheck.state.done)
  ;:  weld
    (expect-eq !>(replicas.+.renewed) !>(replicas.state.done))
    (expect-eq !>(1) !>(skipped.progress.u.last-recheck.state.done))
    (expect-eq !>(0) !>(invalid.progress.u.last-recheck.state.done))
  ==
::
++  test-recheck-generation-change
  =/  sent=action  (rechecking %quarantine)
  =/  state=state:ss  state.sent
  =.  snapshot.state
    [3 [3 (~(put by entries.registry.snapshot.state) %test [3 `%replacement & ~])]]
  =/  done=action
    (~(receive-result service [clock %routing limits state builtin]) 0v2 %invalid)
  ?>  ?=(^ last-recheck.state.done)
  ;:  weld
    (expect-eq !>(replicas.state:approved) !>(replicas.state.done))
    (expect !>(?=(^ quarantine.state.done)))
    (expect-eq !>(%interrupted) !>(status.u.last-recheck.state.done))
  ==
::
++  test-recheck-publisher-scope
  =/  done=action
    (~(begin-recheck service [clock %routing limits state:approved builtin]) %test [%publisher 43] %quarantine)
  ?>  ?=(^ last-recheck.state.done)
  ;:  weld
    (expect-eq !>(replicas.state:approved) !>(replicas.state.done))
    (expect-eq !>(0) !>(examined.progress.u.last-recheck.state.done))
    (expect !>(?=(~ quarantine.state.done)))
    (expect-eq !>(%complete) !>(status.u.last-recheck.state.done))
  ==
::
++  test-recheck-timeout-preserves-quarantine
  =/  sent=action  (rechecking %quarantine)
  =/  bol=bowl:gall  clock
  =/  done=action
    ~(reconcile service [bol(now (add now.bol ~h1)) %routing limits state.sent builtin])
  ?>  ?=(^ last-recheck.state.done)
  ;:  weld
    (expect-eq !>(replicas.state:approved) !>(replicas.state.done))
    (expect !>(?=(^ quarantine.state.done)))
    (expect !>(?=(~ recheck.state.done)))
    (expect-eq !>(%timeout) !>(status.u.last-recheck.state.done))
  ==
::
++  test-recheck-quarantine-rejects-earlier-admission
  =/  sent=action  (rechecking %quarantine)
  =/  denied
    (~(put service [clock %routing limits state.sent builtin]) value (fingerprint:records value) 0v1)
  ;:  weld
    (expect-eq !>(`status`[%rejected %unavailable]) !>(-.denied))
    (expect-eq !>(replicas.state.sent) !>(replicas.+.denied))
    (expect-fail |.((~(begin-recheck service [clock %routing limits state.sent builtin]) %test [%all ~] %normal)))
  ==
::
++  test-recheck-bounded-scan-and-resume
  =/  state=state:ss  ready
  =.  next.state  0v2
  =/  index=@ud  0
  |-
  ?:  =(32 index)
    =/  sent=action
      (~(begin-recheck service [clock %routing limits state builtin]) %test [%publisher 99] %quarantine)
    ?>  ?=(^ recheck.state.sent)
    ?>  ?=(^ resume.u.recheck.state.sent)
    =/  bol=bowl:gall  clock
    =/  next=action
      ~(reconcile service [bol(now u.resume.u.recheck.state.sent) %routing limits state.sent builtin])
    ?>  ?=(^ recheck.state.next)
    ?>  ?=(^ resume.u.recheck.state.next)
    =/  done=action
      ~(reconcile service [bol(now u.resume.u.recheck.state.next) %routing limits state.next builtin])
    ?>  ?=(^ last-recheck.state.done)
    ;:  weld
      (expect !>(?=(~ pending.u.recheck.state.sent)))
      (expect !>(?=(~ recheck.state.done)))
      (expect-eq !>(replicas.state) !>(replicas.state.done))
      (expect-eq !>(%complete) !>(status.u.last-recheck.state.done))
    ==
  =/  rec=record:sr
    [[%pointer [%test 42] %example /(scot %ud index) 1 `~2027.1.1 [%content 0v42]] ~]
  =.  replicas.state
    (~(put by replicas.state) [%test (record-key:records body.rec)] ~[[rec (fingerprint:records rec) ~2026.11.10 0v1]])
  $(index +(index), state state(count +(count.state)))
::
++  test-recheck-quarantine-scope-cap
  =/  state=state:ss  ready
  =/  index=@ud  0
  |-
  ?:  =(64 index)
    (expect-fail |.((~(begin-recheck service [clock %routing limits state builtin]) %test [%publisher 65] %quarantine)))
  =.  quarantine.state
    (~(put by quarantine.state) [%test [%publisher index]] 0v1)
  $(index +(index))
::
++  test-recheck-one-proof-at-a-time
  =/  state=state:ss  state:approved
  =/  rec=record:sr
    [[%pointer [%test 43] %example /other 1 `~2027.1.1 [%content 0v42]] ~]
  =^  status  state
    (~(put service [clock %routing limits state builtin]) rec (fingerprint:records rec) 0v1)
  =/  sent=action
    (~(begin-recheck service [clock %routing limits state builtin]) %test [%all ~] %normal)
  =/  next=action
    (~(receive-result service [clock %routing limits state.sent builtin]) 0v2 %valid)
  =/  done=action
    (~(receive-result service [clock %routing limits state.next builtin]) 0v3 %valid)
  ?>  ?=(^ last-recheck.state.done)
  ;:  weld
    (expect-eq !>(1) !>(count.admissions.state.sent))
    (expect-eq !>(1) !>(count.admissions.state.next))
    (expect-eq !>(0) !>(count.admissions.state.done))
    (expect-eq !>(2) !>(valid.progress.u.last-recheck.state.done))
  ==
::
++  test-recheck-retires-older-store-proof
  =/  incoming=action
    (~(receive-store service [clock %routing limits state:approved builtin]) 0v8 %test (record-key:records body:value) (jam value))
  =/  checking=action
    (~(begin-recheck service [clock %routing limits state.incoming builtin]) %test [%all ~] %normal)
  =/  removed=action
    (~(receive-result service [clock %routing limits state.checking builtin]) 0v3 %invalid)
  =/  late=action
    (~(receive-result service [clock %routing limits state.removed builtin]) 0v2 %valid)
  ;:  weld
    (expect-eq !>(`(list response)`~[[~nec [%stored 0v8 [%rejected %unavailable]]]]) !>(responses.checking))
    (expect-eq !>(0) !>(count.state.removed))
    (expect-eq !>(state.removed) !>(state.late))
  ==
::
++  test-response-validates-oversized-tail-before-retention
  =/  huge=record:sr  value
  =.  evidence.huge  (bex 600.000)
  =/  rejected
    (~(receive-records service [clock %routing limits state:querying builtin]) 0v2 2 (jam `(list record:sr)`~[value huge]))
  ;:  weld
    (expect-eq !>(0) !>(count.admissions.state.rejected))
    (expect-eq !>(0) !>(pending-count.state.rejected))
    (expect-eq !>(0) !>(~(wyt by jobs.state.rejected)))
    (expect-eq !>(`failure`%too-large) !>((~(got by rejected:(~(got by operations.state.rejected) 0v1)) ~nec)))
  ==
::
++  test-response-retains-decoded-remainder-and-releases-on-timeout
  =/  payload  (jam `(list record:sr)`~[value value])
  =/  received
    (~(receive-records service [clock %routing limits state:querying builtin]) 0v2 2 payload)
  =/  pen  (~(got by pending.state.received) 0v2)
  ?>  ?=(^ values.pen)
  ?>  ?=(^ remaining.u.values.pen)
  =/  bol  clock
  =/  expired
    ~(reconcile service [bol(now (add now.bol ~m1)) %routing limits state.received builtin])
  ;:  weld
    (expect-eq !>(value) !>(value.record.i.remaining.u.values.pen))
    (expect !>((gth bytes.retained.u.values.pen 0)))
    (expect-eq !>(1) !>((lent remaining.u.values.pen)))
    (expect-eq !>(0) !>(~(pending-bytes service [bol %routing limits state.expired builtin])))
  ==
::
++  test-response-count-and-pending-byte-cap
  =/  lying
    (~(receive-records service [clock %routing limits state:querying builtin]) 0v2 1 (jam `(list record:sr)`~[value value]))
  =/  state  state:querying
  =.  pending-bytes.resources.state  1
  =/  full
    (~(receive-records service [clock %routing limits state builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  ;:  weld
    (expect-eq !>(0) !>(pending-count.state.lying))
    (expect-eq !>(0) !>(count.admissions.state.lying))
    (expect-eq !>(0) !>(pending-count.state.full))
    (expect-eq !>(`failure`%busy) !>((~(got by rejected:(~(got by operations.state.full) 0v1)) ~nec)))
  ==
::
++  test-decoded-batch-survives-callbacks-and-shares-evidence
  =/  one  value
  =.  evidence.one  (sub (bex 65.536) 1)
  ?>  ?=(%pointer -.body.one)
  =/  two  one
  =.  revision.value.body.two  2
  =/  three  one
  =.  revision.value.body.three  3
  =/  received
    (~(receive-records service [clock %routing limits state:querying builtin]) 0v2 3 (jam `(list record:sr)`~[one two three]))
  =/  pen  (~(got by pending.state.received) 0v2)
  ?>  ?=(^ values.pen)
  =/  batch
    :*  (jam `(list record:sr)`~[one two three])
        1
        (turn `(list record:sr)`~[two three] |=(rec=record:sr [(met 3 (jam rec)) (fingerprint:records rec)]))
    ==
  =/  old=state-v1
    state.received(pending (~(put by *(map @uv pending-request-v1)) 0v2 [operation.pen ship.pen deadline.pen delivery.pen rift.pen `batch]))
  =/  restored  (upgrade:migrate old)
  =/  first
    (~(receive-result service [clock %routing limits restored builtin]) 0v1 %valid)
  =/  middle  (~(got by pending.state.first) 0v2)
  ?>  ?=(^ values.middle)
  =/  second
    (~(receive-result service [clock %routing limits state.first builtin]) 0v2 %valid)
  =/  last  (~(got by pending.state.second) 0v2)
  ?>  ?=(^ values.last)
  =/  third
    (~(receive-result service [clock %routing limits state.second builtin]) 0v3 %valid)
  =/  done  ~(pump service [clock %routing limits state.third builtin])
  ;:  weld
    (expect-eq !>(state.received) !>(restored))
    (expect-eq !>(2) !>((lent remaining.u.values.pen)))
    (expect-eq !>(1) !>(~(wyt by atoms.retained.u.values.pen)))
    (expect-eq !>(1) !>((lent remaining.u.values.middle)))
    (expect !>((lth bytes.retained.u.values.middle bytes.retained.u.values.pen)))
    (expect-eq !>(0) !>(bytes.retained.u.values.last))
    (expect-eq !>(~) !>(remaining.u.values.last))
    (expect-eq !>(0) !>(~(pending-bytes service [clock %routing limits state.done builtin])))
    (expect-eq !>(0) !>(bytes.result-pool.state.done))
    (expect-eq !>(1) !>((lent (replies cards.done))))
  ==
::
++  test-v1-transition-preserves-awaiting-response
  =/  current  state:querying
  =/  old=state-v1
    %=  current
      pending
      %-  ~(run by pending.current)
      |=  pen=pending-request
      ^-  pending-request-v1
      ?>  ?=(~ values.pen)
      [operation.pen ship.pen deadline.pen delivery.pen rift.pen ~]
    ==
  (expect-eq !>(current) !>((upgrade:migrate old)))
::
++  test-compressed-batch-cannot-bypass-decoded-budget
  =/  payload  (jam (reap 64 value))
  =/  state  state:querying
  =.  pending-bytes.resources.state  (mul 2 (met 3 payload))
  =/  received
    (~(receive-records service [clock %routing limits state builtin]) 0v2 64 payload)
  ;:  weld
    (expect-eq !>(0) !>(pending-count.state.received))
    (expect-eq !>(0) !>(count.admissions.state.received))
    (expect-eq !>(0) !>(~(pending-bytes service [clock %routing limits state.received builtin])))
    (expect-eq !>(`failure`%busy) !>((~(got by rejected:(~(got by operations.state.received) 0v1)) ~nec)))
  ==
::
++  test-result-byte-cap-truncates-and-cleans-up
  =/  state  state:querying
  =.  lookup-bytes.resources.state  1
  =/  received
    (~(receive-records service [clock %routing limits state builtin]) 0v2 1 (jam `(list record:sr)`~[value]))
  =/  verified
    (~(receive-result service [clock %routing limits state.received builtin]) 0v1 %valid)
  =/  replies  (replies cards.verified)
  ?>  ?=(^ replies)
  ?>  ?=(%done -.result.i.replies)
  ;:  weld
    (expect !>(truncated.result.i.replies))
    (expect-eq !>(0) !>(~(wyt by operations.state.verified)))
    (expect-eq !>(0) !>(pending-count.state.verified))
    (expect-eq !>(0) !>(bytes.result-pool.state.verified))
    (expect-eq !>(0) !>(count.admissions.state.verified))
  ==
::
++  test-replica-pool-sharing-capacity-and-prune
  =/  a=record:sr  value
  =.  evidence.a  (bex 600.000)
  ?>  ?=(%pointer -.body.a)
  =/  b=record:sr  a(name.value.body /other)
  =/  first  (~(put service [clock %routing limits ready builtin]) a (fingerprint:records a) 0v1)
  =/  second  (~(put service [clock %routing limits +.first builtin]) b (fingerprint:records b) 0v2)
  =/  state  +.second
  =.  replica-bytes.resources.state  1
  =/  renewed  (~(put service [clock %routing limits state builtin]) a (fingerprint:records a) 0v3)
  =/  c=record:sr  a(name.value.body /third)
  =/  full  (~(put service [clock %routing limits state builtin]) c (fingerprint:records c) 0v4)
  =/  bol  clock
  =/  expired  ~(prune service [bol(now ~2027.2.1) %routing limits state builtin])
  ;:  weld
    (expect-eq !>(2) !>(count.+.second))
    (expect-eq !>(1) !>(~(wyt by atoms.replica-pool.+.second)))
    (expect !>((lth bytes.replica-pool.+.second (mul 2 bytes.replica-pool.+.first))))
    (expect-eq !>(`status`[%accepted ~]) !>(-.renewed))
    (expect-eq !>(`status`[%rejected %capacity]) !>(-.full))
    (expect-eq !>(state) !>(+.full))
    (expect-eq !>(0) !>(bytes.replica-pool.expired))
    (expect-eq !>(0) !>(~(wyt by replica-charges.expired)))
  ==
::
::  revisions reuse keys while alternating shared and distinct proof atoms.
++  test-replica-accounting-churn
  =/  state=state  ready
  =.  replica-bytes.resources.state  22.000
  =/  step  0
  |-  ^-  tang
  ~|  [%replica-accounting step]
  =.  state  (check-accounting state)
  ?:  =(128 step)
    =/  bol  clock
    =/  drained  (check-accounting ~(prune service [bol(now ~2027.2.1) %routing limits state builtin]))
    (expect-eq !>(0) !>(bytes.replica-pool.drained))
  =/  rec=record:sr  value
  ?>  ?=(%pointer -.body.rec)
  =.  rec
    rec(name.value.body /(scot %ud (mod step 8)), revision.value.body +(step), evidence (add (bex 40.000) (mod step 3)))
  =/  added  (~(put service [clock %routing limits state builtin]) rec (fingerprint:records rec) +(step))
  ?>  =([%accepted ~] -.added)
  =.  state  (check-accounting +.added)
  ::  failed replacement must restore both the old record and its receipt.
  =/  oversized=record:sr  rec(evidence (bex 240.000))
  =/  denied  (~(put service [clock %routing limits state builtin]) oversized (fingerprint:records oversized) +(step))
  ?>  =([%rejected %capacity] -.denied)
  ?>  =(state +.denied)
  ::  prune between bursts, then reuse the emptied keys and shared atoms.
  =?  state  =(15 (mod step 16))
    =/  bol  clock
    ~(prune service [bol(now ~2027.2.1) %routing limits state builtin])
  $(step +(step))
++  test-concurrent-result-accounting-and-timeout
  =/  state=state  client
  =/  other  (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~bud)
  =/  cycle  0
  |-  ^-  tang
  ~|  [%result-accounting cycle]
  ?>  =(0 bytes.result-pool.state)
  ?:  =(24 cycle)  ~
  =.  state
    =/  item  0
    |-
    ?:  =(4 item)  state
    =/  id  next.state
    =/  started  (~(start service [clock %routing limits state builtin]) %sink /(scot %ud item) [%find [%pointer [%test 42] %example /page]])
    =/  sent  (~(receive-lookup service [clock %routing limits state.started builtin]) id (record-key:records body:value) ~[peer other])
    =.  state  (check-accounting state.sent)
    =/  request
      (snag 0 (skim ~(tap by pending.state) |=([request=@uv pen=pending-request] &(=(operation.pen id) =(~nec ship.pen)))))
    =/  rec=record:sr  value
    =.  evidence.rec  (bex 40.000)
    =/  token  next.admissions.state
    =/  received  (~(receive-records service [clock %routing limits state builtin]) p.request 2 (jam `(list record:sr)`~[rec rec]))
    =.  state  (check-accounting state.received)
    =/  verified  (~(receive-result service [clock %routing limits state builtin]) token ?:(=(3 item) %invalid %valid))
    =/  pumped  ~(pump service [clock %routing limits state.verified builtin])
    =.  state  (check-accounting state.pumped)
    ?>  =(1 ~(wyt by atoms.result-pool.state))
    $(item +(item))
  ?>  =(4 ~(wyt by operations.state))
  ?>  =(3 uses:(~(got by atoms.result-pool.state) (bex 40.000)))
  ::  complete two owners while the others still retain the shared evidence.
  =.  state
    =/  left  2
    |-
    ?:  =(0 left)  state
    =/  request
      (snag 0 (skim ~(tap by pending.state) |=([request=@uv pen=pending-request] &(=(~bud ship.pen) (gth ~(wyt by records:(~(got by operations.state) operation.pen)) 0)))))
    =/  bol  clock
    =/  finished  (~(receive-records service [bol(src ~bud) %routing limits state builtin]) p.request 0 (jam ~))
    ?>  =(1 (lent (replies cards.finished)))
    $(left (dec left), state (check-accounting state.finished))
  ?>  =(2 ~(wyt by operations.state))
  =/  bol  clock
  =/  expired  ~(reconcile service [bol(now (add now.bol ~m1)) %routing limits state builtin])
  =.  state  (check-accounting state.expired)
  ?>  =(0 pending-count.state)
  ?>  =(0 count.admissions.state)
  ?>  =(0 ~(pending-bytes service [clock %routing limits state builtin]))
  ?>  =(0 ~(wyt by operations.state))
  =/  late  (~(receive-result service [clock %routing limits state builtin]) (dec next.admissions.state) %valid)
  ?>  =(state state.late)
  $(cycle +(cycle))
++  check-accounting
  |=  state=state
  ^-  state:ss
  =/  entries=(list entry:ss)  (zing ~(val by replicas.state))
  ?>  =((lent entries) ~(wyt by replica-charges.state))
  ?>  (levy entries |=(item=entry:ss =((receipt:oracle value.item) (~(got by replica-charges.state) fingerprint.item))))
  ?>  =((rebuild:oracle (turn entries |=(item=entry:ss value.item))) replica-pool.state)
  =/  ops  ~(val by operations.state)
  ?>  %+  levy  ops
      |=  op=operation
      ?&  =(~(wyt by records.op) ~(wyt by charges.op))
          =(retained.op (rebuild:oracle ~(val by records.op)))
          (levy ~(tap by records.op) |=([fingerprint=@uvI value=record:sr] =((receipt:oracle value) (~(got by charges.op) fingerprint))))
      ==
  ?>  =((rebuild:oracle (zing (turn ops |=(op=operation ~(val by records.op))))) result-pool.state)
  state
--
