/-  *kademlia-agent, k=kademlia, ip=peer-introduction-policy, pi=peer-introduction
/+  *test, logic=kademlia-agent-logic, intro=kademlia-introduction, kad=kademlia
/+  overlays=scheme-routing, codec=peer-introduction
|%
++  now  ~2026.11.25
++  cfg  cfg:logic
++  initial
  ^-  agent-state
  ~(init logic [~zod now ~zod *agent-state])
++  configured
  ^-  agent-state
  =/  a
    (~(configure intro [~zod now cfg initial]) [%adapter %groundwire-1 `%bridge])
  =/  b
    (~(configure intro [~zod now cfg state.a]) [%require %urbit (silt ~[%groundwire-1])])
  =/  c
    (~(configure intro [~zod now cfg state.b]) [%seed %urbit ~marnec `(my ~[[%groundwire-1 42]])])
  state.c
++  started
  ^-  agent-state
  =/  result  (~(start logic [~zod now ~zod configured]) 0v1 0x42)
  state.+.result
++  signal
  |=  [state=agent-state result=result:pi]
  (~(sign intro [~zod now cfg state]) /peer-introduction/bridge/groundwire-1/0v1/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 result])])
++  serving
  ^-  agent-state
  =/  state  ~(init logic [~marnec now ~marnec *agent-state])
  =.  policy.introductions.state  policy.introductions:configured
  =.  routing.state
    (~(heard overlays [cfg (~(ship-to-node kad cfg) ~marnec) now registry.state routing.state]) %urbit (~(ship-to-node kad cfg) ~marbud) &)
  state
++  exporting
  ^-  agent-state
  +:(~(receive-scheme-find logic [~marnec now ~zod serving]) %urbit | 0v1 0x42)
++  export-reply
  |=  [state=agent-state result=result:pi]
  (~(export-sign logic [~marnec now ~marnec state]) /peer-export/bridge/groundwire-1/0v1 [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 result])])
++  nodes-message
  |=  cards=(list card:agent:gall)
  ^-  peer-message
  ?~  cards  !!
  ?.  ?=([%pass * %agent * %poke %kademlia-message-3 *] i.cards)
    $(cards t.cards)
  =/  sent=[%pass wire note=note:agent:gall]  i.cards
  ?>  ?=([%agent * %poke *] note.sent)
  !<(peer-message q.cage.task.note.sent)
++  test-exported-response-reaches-candidate-import
  =/  sent  (export-reply exporting [%exported [%groundwire-1 99]])
  =/  message  (nodes-message -.sent)
  ?>  ?=(%nodes -.message)
  =/  settled  (signal started [%ready ~])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  =/  received
    (~(receive-scheme-nodes logic [~zod now ~marnec state.+.advanced]) %urbit id.message count.message packed.message)
  =/  job  (~(got by pending.introductions.state.+.received) 0v2)
  ;:  weld
    (expect-eq !>(~) !>(jobs.exports.exports.+.sent))
    (expect-eq !>(1) !>(count.message))
    (expect-eq !>(~marbud) !>(target.job))
    (expect-eq !>(%introduce) !>(phase.job))
    (expect !>((lien -.received |=(card=card:agent:gall =(card `card:agent:gall`[%pass /peer-introduction/bridge/groundwire-1/0v2/introduce %agent [~zod %bridge] %poke %peer-introduction-request-1 !>(`command:pi`[%kademlia [%introduce 0v2 ~marbud [%groundwire-1 99] (add now ~m5)]])])))))
    (expect-eq !>(~) !>(pending.state.+.received))
    (expect-eq !>(~) !>(evidence:(~(got by gates.state.+.received) 0v1)))
  ==
++  test-export-failure-omits-peer
  =/  sent  (export-reply exporting [%failed %unresolved])
  =/  message  (nodes-message -.sent)
  ?>  ?=(%nodes -.message)
  (expect-eq !>(0) !>(count.message))
++  test-export-reset-and-late-reply
  =/  reset  ~(reset-state logic [~marnec now ~marnec exporting])
  =/  late  (export-reply +.reset [%exported [%groundwire-1 99]])
  ;:  weld
    (expect-eq !>(~) !>(jobs.exports.exports.+.reset))
    (expect-eq !>([~ +.reset]) !>(late))
  ==
++  test-export-reload-renews-timer-without-poke
  =/  restored  ~(export-restore logic [~marnec now ~marnec exporting])
  ;:  weld
    (expect-eq !>(exporting) !>(+.restored))
    (expect-eq !>(1) !>((lent -.restored)))
    (expect !>(!(lien -.restored |=(card=card:agent:gall ?=([%pass * %agent * %poke *] card)))))
  ==
++  test-outbound-response-budget-includes-active-pokes
  =/  state  initial
  =^  cards  state  (~(receive-scheme-find logic [~zod now ~nec state]) %urbit | 0v1 0x42)
  =.  total.limits.outbound.state  response-bytes.outbound.state
  =/  ships  (gulf 256 272)
  =.  state
    |-
    ?~  ships  state
    =^  cards  state  (~(receive-scheme-find logic [~zod now `@p`i.ships state]) %urbit | 0v1 0x42)
    $(ships t.ships)
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by response-charges.outbound.state)))
    (expect-eq !>(17) !>(overflow-dropped.outbound.state))
  ==
++  test-retained-evidence-budget-and-cleanup
  =/  peers=(list contact:pi)
    (turn (gulf 1 5) |=(n=@ud `contact:pi`[`@ux`n ~[[%groundwire-1 (bex 8.388.607)]]]))
  =/  state  started
  =^  ids  state  (~(admit-peers logic [~zod now ~zod state]) 0v1 peers)
  =^  cards  state  (~(cancel intro [~zod now cfg state]) 0v1)
  ;:  weld
    (expect-eq !>(4) !>((lent ids)))
    (expect-eq !>(~) !>(evidence:(~(got by gates.state) 0v1)))
  ==
++  test-wrong-sender-cannot-admit-evidence
  =/  settled  (signal started [%ready ~])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  =/  packed  (need (encode:codec default-limits:codec ~[[0x1 ~[[%groundwire-1 99]]]]))
  =/  ignored  (~(receive-scheme-nodes logic [~zod now ~wes state.+.advanced]) %urbit 0v1 1 packed)
  (expect-eq !>([~ ~ state.+.advanced]) !>(ignored))
++  test-seed-evidence-gates-dispatch
  =/  state  started
  ;:  weld
    (expect-eq !>(~) !>(pending.state))
    (expect-eq !>(0) !>(in-flight:(~(got by active.state) 0v1)))
    (expect-eq !>(1) !>(~(wyt by introducing.state)))
    (expect-eq !>(1) !>(~(wyt by pending.introductions.state)))
  ==
++  test-ready-dispatches-network-request
  =/  settled  (signal started [%ready ~])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by pending.state.+.advanced)))
    (expect-eq !>(1) !>(in-flight:(~(got by active.state.+.advanced) 0v1)))
    (expect-eq !>(~) !>(introducing.state.+.advanced))
    (expect-eq !>(~) !>(completion.+.advanced))
  ==
++  test-rejection-does-not-penalize-routing
  =/  before  started
  =/  settled  (signal before [%failed %unresolved])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  ;:  weld
    (expect-eq !>(routing.before) !>(routing.state.+.advanced))
    (expect-eq !>(`0v1) !>(completion.+.advanced))
    (expect-eq !>(~) !>(pending.state.+.advanced))
    (expect-eq !>(~) !>(contacts:(~(got by completed.state.+.advanced) 0v1)))
    (expect-eq !>(1) !>(~(wyt by failed:(~(got by gates.state.+.advanced) 0v1))))
  ==
++  test-late-introduction-cannot-reopen
  =/  settled  (signal started [%failed %timeout])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  =/  late  (signal state.+.advanced [%ready ~])
  (expect-eq !>(state.+.advanced) !>(state.late))
++  test-missing-adapter-completes-without-network
  =/  absent  logic(introduction-available |=(s=[our=@p now=@da agent=@tas] |))
  =/  result  (~(start absent [~zod now ~zod configured]) 0v1 0x42)
  ;:  weld
    (expect-eq !>(`0v1) !>(completion.+.result))
    (expect-eq !>(~) !>(pending.state.+.result))
    (expect-eq !>(~) !>(introducing.state.+.result))
  ==
++  test-ready-peer-does-not-wait-for-other-introduction
  =/  config  (~(set-seeds logic [~zod now ~zod configured]) ~[~marbud])
  =/  begin  (~(start logic [~zod now ~zod config]) 0v1 0x42)
  =/  state  state.+.begin
  =/  keys  ~(tap in ~(key by pending.introductions.state))
  ?>  ?=(^ keys)
  =/  job  (~(got by pending.introductions.state) i.keys)
  =/  settled
    (~(sign intro [~zod now cfg state]) /peer-introduction/bridge/groundwire-1/(scot %uv i.keys)/[phase.job] [%fact %peer-introduction-reply-1 !>(`reply:pi`[i.keys ?:(=(%export phase.job) [%ordinary ~] [%ready ~])])])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by pending.state.+.advanced)))
    (expect-eq !>(1) !>(~(wyt by introducing.state.+.advanced)))
  ==
++  test-forget-removes-diagnostics
  =/  settled  (signal started [%failed %timeout])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  =/  forgotten  (~(forget logic [~zod now ~zod state.+.advanced]) 0v1)
  (expect-eq !>(~) !>(gates.forgotten))
++  test-reset-cancels-introductions
  =/  result  ~(reset-state logic [~zod now ~zod started])
  ;:  weld
    (expect-eq !>(~) !>(introducing.+.result))
    (expect-eq !>(~) !>(pending.introductions.+.result))
    (expect-eq !>(~) !>(gates.+.result))
    (expect-eq !>(0v2) !>(next-introduction.+.result))
  ==
++  test-immediate-failures-advance-past-frontier
  =/  absent  logic(introduction-available |=(s=[our=@p now=@da agent=@tas] |))
  =/  seeds  (turn (gulf 256 280) |=(n=@ud `@p`n))
  =/  base  (~(set-seeds logic [~zod now ~zod configured]) seeds)
  =/  result  (~(start absent [~zod now ~zod base]) 0v1 0x42)
  ;:  weld
    (expect-eq !>(`0v1) !>(completion.+.result))
    (expect-eq !>(~) !>(active.state.+.result))
    (expect-eq !>(~) !>(introducing.state.+.result))
  ==
++  test-learned-peer-is-gated
  =/  settled  (signal started [%ready ~])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  =/  id  (~(ship-to-node kad cfg) ~marbud)
  =/  payload  (~(pack-nodes logic [~zod now ~zod state.+.advanced]) ~[id])
  =/  received
    (~(receive-nodes logic [~zod now ~marnec state.+.advanced]) 0v1 count.payload packed.payload)
  ;:  weld
    (expect-eq !>(~) !>(pending.state.+.received))
    (expect-eq !>(1) !>(~(wyt by introducing.state.+.received)))
    (expect-eq !>(~) !>(completion.+.received))
  ==
++  test-breach-removes-unused-approval
  =/  settled  (signal started [%ready ~])
  =/  breached  (~(peer-breach logic [~zod now ~zod state.settled]) ~marnec)
  (expect-eq !>(~) !>(approved:(~(got by gates.state.breached) 0v1)))
++  test-reload-rechecks-unused-approval
  =/  settled  (signal started [%ready ~])
  =/  restored  ~(restore intro [~zod now cfg state.settled])
  =/  advanced
    (~(advance logic [~zod now ~zod state.restored]) 0v1 (~(got by active.state.restored) 0v1))
  ;:  weld
    (expect-eq !>(~) !>(pending.state.+.advanced))
    (expect-eq !>(1) !>(~(wyt by introducing.state.+.advanced)))
  ==
++  test-maintenance-completion-cleans-diagnostics
  =/  state  started
  =/  settled  (signal state(maintenance `0v1) [%failed %timeout])
  =/  advanced
    (~(advance logic [~zod now ~zod state.settled]) 0v1 (~(got by active.state.settled) 0v1))
  =/  continued  (~(continue-refresh logic [~zod now ~zod state.+.advanced]) 0v1 42)
  (expect-eq !>(~) !>(gates.+.continued))
--
