/-  *peer-discovery-export-agent, ea=peer-discovery-export-agent
/-  de=peer-discovery-export, pi=peer-introduction, ip=peer-introduction-policy
/+  *test, agent=peer-discovery-export-agent
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %kademlia, now ~2026.11.25)
++  policy
  ^-  policy:ip
  [1 (my ~[[%groundwire-1 %bridge]]) (my ~[[%urbit (silt ~[%groundwire-1])]]) ~]
++  request
  ^-  request:de
  [~nec 0v5 %urbit ~[[0x1 ~marnec]] ~2026.11.25..00.01.00]
++  sent
  ^-  update
  (~(submit agent [bowl *state:ea]) policy request)
++  started
  ^-  state:ea
  =/  result  sent
  state.result
++  test-watch-before-poke-and-separate-namespace
  =/  result  sent
  ?>  ?=([^ [^ *]] cards.result)
  ;:  weld
    (expect-eq !>(`card:agent:gall`[%pass /peer-export/bridge/groundwire-1/0v1 %agent [~zod %bridge] %watch /peer-introduction/v1/kademlia--discovery-export/0v1]) !>(i.cards.result))
    (expect-eq !>(`card:agent:gall`[%pass /peer-export/bridge/groundwire-1/0v1 %agent [~zod %bridge] %poke %peer-introduction-request-1 !>(`command:pi`[%kademlia--discovery-export [%export 0v1 ~marnec ~2026.11.25..00.01.00]])]) !>(i.t.cards.result))
  ==
++  test-authenticated-reply-completes
  =/  result
    (~(sign agent [bowl started]) /peer-export/bridge/groundwire-1/0v1 [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%exported [%groundwire-1 42]]])])
  ;:  weld
    (expect-eq !>(~) !>(jobs.exports.state.result))
    (expect-eq !>(~) !>(wake.state.result))
    (expect-eq !>(`(list response:de)`~[[~nec 0v5 %urbit ~[[0x1 ~[[%groundwire-1 42]]]]]]) !>(responses.result))
  ==
++  test-wrong-agent-ignored
  =/  result
    (~(sign agent [bowl started]) /peer-export/other/groundwire-1/0v1 [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%ordinary ~]])])
  (expect-eq !>(`update`[~ ~ started]) !>(result))
++  test-wrong-reply-id-ignored
  =/  result
    (~(sign agent [bowl started]) /peer-export/bridge/groundwire-1/0v1 [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v2 [%ordinary ~]])])
  (expect-eq !>(`update`[~ ~ started]) !>(result))
++  test-wrong-mark-ignored
  =/  result  (~(sign agent [bowl started]) /peer-export/bridge/groundwire-1/0v1 [%fact %noun !>(42)])
  (expect-eq !>(`update`[~ ~ started]) !>(result))
++  test-nack-omits-peer
  =/  result  (~(sign agent [bowl started]) /peer-export/bridge/groundwire-1/0v1 [%watch-ack `~])
  (expect-eq !>(`(list response:de)`~[[~nec 0v5 %urbit ~]]) !>(responses.result))
++  test-offline-adapter-never-poked
  =/  offline  agent(available |=(sample=[our=@p now=@da agent=@tas] |))
  =/  result  (~(submit offline [bowl *state:ea]) policy request)
  ;:  weld
    (expect-eq !>(~) !>(jobs.exports.state.result))
    (expect-eq !>(`(list response:de)`~[[~nec 0v5 %urbit ~]]) !>(responses.result))
    (expect !>(!(lien cards.result |=(card=card:agent:gall ?=([%pass * %agent * %poke *] card)))))
  ==
++  test-expiry-and-stale-timer
  =/  early  (~(timeout agent [bowl started]) ~2026.11.25..00.00.30)
  =/  host  bowl
  =/  expired  (~(timeout agent [host(now ~2026.11.25..00.01.00) started]) ~2026.11.25..00.01.00)
  ;:  weld
    (expect-eq !>(`update`[~ ~ started]) !>(early))
    (expect-eq !>(~) !>(jobs.exports.state.expired))
    (expect-eq !>(~) !>(wake.state.expired))
  ==
++  test-restore-does-not-resend
  =/  result  ~(restore agent [bowl started])
  ;:  weld
    (expect-eq !>(started) !>(state.result))
    (expect-eq !>(1) !>((lent cards.result)))
    (expect !>(!(lien cards.result |=(card=card:agent:gall ?=([%pass * %agent * %poke *] card)))))
  ==
++  test-cancel-drops-unfinished-response
  =/  result  ~(cancel agent [bowl started])
  ;:  weld
    (expect-eq !>(~) !>(jobs.exports.state.result))
    (expect-eq !>(~) !>(responses.result))
    (expect-eq !>(0v2) !>(next.exports.state.result))
  ==
--
