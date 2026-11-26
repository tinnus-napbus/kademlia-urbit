/-  *kademlia-agent, *kademlia, *bounded-poke, cs=content-scheme
/+  logic=kademlia-agent-logic, schemes=content-scheme, *test
|%
++  now  ~2026.11.9
++  initial
  ~(init logic [~zod now ~zod *agent-state])
++  registry
  ^-  registry:cs
  :-  3
  %-  malt
  ^-  (list [scheme:cs registration:cs])
  :~  [%urbit [1 ~ & ~]]
      [%test [2 `%verifier & (silt ~[~nec])]]
      [%other [3 `%verifier & (silt ~[~nec])]]
  ==
++  configured
  (~(sync-registry logic [~zod now ~zod initial]) registry)
++  two-lookups
  ^-  agent-state
  =/  first  (~(start-scheme logic [~zod now ~zod configured]) %test 0v1 0x42)
  state:+:(~(start-scheme logic [~zod now ~zod state.+.first]) %other 0v2 0x42)
::
++  message
  |=  note=note:agent:gall
  ^-  peer-message
  ?>  ?=([%agent * %poke %kademlia-message-3 *] note)
  !<(peer-message q.cage.task.note)
::
++  sent-message
  |=  cards=(list card:agent:gall)
  ^-  peer-message
  ?~  cards  !!
  ?:  ?=([%pass * %agent * %poke %kademlia-message-3 *] i.cards)
    (message q.i.cards)
  $(cards t.cards)
::
++  test-shared-delivery-gate-and-request-id-space
  =/  state=agent-state  two-lookups
  =/  peer=peer-delivery  (~(got by peers.outbound.state) ~nec)
  ?>  ?=(^ active.peer)
  =/  request=peer-message
    (sent-message -:(~(start-scheme logic [~zod now ~zod configured]) %test 0v1 0x42))
  ?>  ?=(^ requests.peer)
  =/  queued=peer-message  (message note.i.requests.peer)
  ;:  weld
    (expect-eq !>(2) !>(~(wyt by pending.state)))
    (expect-eq !>(1) !>(~(wyt by peers.outbound.state)))
    (expect-eq !>(1) !>((lent requests.peer)))
    (expect-eq !>(`peer-message`[%find-node %kademlia-v3 %test & 0v1 0x42]) !>(request))
    (expect-eq !>(`peer-message`[%find-node %kademlia-v3 %other & 0v2 0x42]) !>(queued))
    (expect-eq !>(%test) !>(scheme:(~(got by contexts.state) 0v1)))
    (expect-eq !>(%other) !>(scheme:(~(got by contexts.state) 0v2)))
  ==
::
++  test-wrong-scheme-and-sender-cannot-settle-request
  =/  state=agent-state  two-lookups
  =/  wrong-scheme
    (~(receive-scheme-nodes logic [~zod now ~nec state]) %other 0v1 0 (jam [~ ~]))
  =/  wrong-sender
    (~(receive-scheme-nodes logic [~zod now ~bud state]) %test 0v1 0 (jam [~ ~]))
  =/  answered
    (~(receive-scheme-nodes logic [~zod now ~nec state]) %test 0v1 0 (jam [~ ~]))
  ;:  weld
    (expect-eq !>([~ ~ state]) !>(wrong-scheme))
    (expect-eq !>([~ ~ state]) !>(wrong-sender))
    (expect-eq !>(`(unit lookup-id)`[~ 0v1]) !>(completion.+.answered))
    (expect !>(!(~(has by contexts.state.+.answered) 0v1)))
    (expect !>((~(has by contexts.state.+.answered) 0v2)))
    (expect-eq !>(1) !>(~(wyt by pending.state.+.answered)))
  ==
::
++  test-leave-rejoin-and-late-answer
  =/  started  (~(start-scheme logic [~zod now ~zod configured]) %test 0v1 0x42)
  =/  left=registry-result:cs  (change:schemes registry [%leave %test])
  ?>  ?=(%ok -.left)
  =/  state=agent-state
    (~(sync-registry logic [~zod now ~zod state.+.started]) value.left)
  =.  state  (~(sync-registry logic [~zod now ~zod state]) registry)
  =/  answered  (~(receive-scheme-nodes logic [~zod now ~nec state]) %test 0v1 0 (jam [~ ~]))
  ;:  weld
    (expect-eq !>(routing.state) !>(routing.state.+.answered))
    (expect-eq !>(`(unit lookup-id)`[~ 0v1]) !>(completion.+.answered))
    (expect-eq !>(~) !>(contexts.state.+.answered))
  ==
::
++  test-client-only-roundtrip-and-nonparticipant-silence
  =/  left=registry-result:cs  (change:schemes registry [%leave %test])
  ?>  ?=(%ok -.left)
  =/  state=agent-state  (~(sync-registry logic [~zod now ~zod configured]) value.left)
  =/  started  (~(start-scheme logic [~zod now ~zod state]) %test 0v1 0x42)
  =/  peer=peer-delivery  (~(got by peers.outbound.state.+.started) ~nec)
  ?>  ?=(^ active.peer)
  =/  sent=peer-message  (sent-message -.started)
  =/  server=agent-state  ~(init logic [~nec now ~nec *agent-state])
  =.  server  (~(sync-registry logic [~nec now ~nec server]) registry)
  =/  response  (~(receive-scheme-find logic [~nec now ~zod server]) %test | 0v1 0x42)
  =/  replied=peer-delivery  (~(got by peers.outbound.+.response) ~zod)
  ?>  ?=(^ active.replied)
  =/  reply=peer-message  (sent-message -.response)
  ?>  ?=(%nodes -.reply)
  =/  answered
    (~(receive-scheme-nodes logic [~zod now ~nec state.+.started]) scheme.reply id.reply count.reply packed.reply)
  ;:  weld
    (expect-eq !>(`peer-message`[%find-node %kademlia-v3 %test | 0v1 0x42]) !>(sent))
    (expect-eq !>(routing.server) !>(routing.+.response))
    (expect-eq !>(routing.state) !>(routing.state.+.answered))
    (expect-eq !>(`(unit lookup-id)`[~ 0v1]) !>(completion.+.answered))
    (expect-eq !>([~ state]) !>((~(receive-scheme-find logic [~zod now ~nec state]) %test & 0v4 0x42)))
    (expect-eq !>([~ state]) !>((~(receive-scheme-find logic [~zod now ~nec state]) %unknown & 0v4 0x42)))
  ==
::
++  test-breach-drains-all-schemes
  =/  state=agent-state  two-lookups
  =/  breached  (~(peer-breach logic [~zod now ~zod state]) ~nec)
  =.  state  state.breached
  =/  first  (~(fail-request logic [~zod now ~zod state]) 0v1 &)
  =/  second  (~(fail-request logic [~zod now ~zod state.+.first]) 0v2 &)
  ;:  weld
    (expect-eq !>(2) !>((lent requests.breached)))
    (expect-eq !>(~) !>(peers.outbound.state.+.second))
    (expect-eq !>(~) !>(pending.state.+.second))
    (expect-eq !>(~) !>(contexts.state.+.second))
    (expect-eq !>(2) !>(~(wyt by completed.state.+.second)))
  ==
::
++  test-one-refresh-lookup-across-schemes
  =/  boot  ~(bootstrap logic [~zod now ~zod configured])
  =/  fired  (~(run-refresh logic [~zod +(now) ~zod +.boot]) +(now) 0)
  =/  id=lookup-id  (need maintenance.+.fired)
  =/  context  (~(got by contexts.+.fired) id)
  =/  pending  (head ~(tap by pending.+.fired))
  =/  answered
    (~(receive-scheme-nodes logic [~zod +(now) ~nec +.fired]) scheme.context p.pending 0 (jam [~ ~]))
  =/  continued
    (~(continue-refresh logic [~zod +(now) ~zod state.+.answered]) id 0)
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by active.+.fired)))
    (expect-eq !>(1) !>(~(wyt by active.+.continued)))
    (expect !>(!=(scheme.context scheme:(~(got by contexts.+.continued) (need maintenance.+.continued)))))
    (expect-eq !>(~) !>(refresh-at.+.continued))
  ==
::
++  test-leaving-every-scheme-cancels-global-refresh
  =/  left=registry:cs  registry
  =.  entries.left
    %-  ~(run by entries.left)
    |=(entry=registration:cs entry(joined |))
  =/  state=agent-state  (~(sync-registry logic [~zod now ~zod configured]) left)
  =/  boot  ~(bootstrap logic [~zod now ~zod state])
  ;:  weld
    (expect-eq !>(~) !>(refresh-at.+.boot))
    (expect-eq !>(~) !>(overlays.routing.+.boot))
    (expect-eq !>(1) !>((lent -.boot)))
    (expect-eq !>([~ +.boot]) !>((~(run-refresh logic [~zod now ~zod +.boot]) +(now) 0)))
  ==
--
