/-  *peer-discovery-export, de=peer-discovery-export, ip=peer-introduction-policy, pi=peer-introduction
/+  *test, exporter=peer-discovery-export
|%
++  now  ~2026.11.25
++  policy
  ^-  policy:ip
  [1 (my ~[[%groundwire-1 %bridge]]) (my ~[[%urbit (silt ~[%groundwire-1])]]) ~]
++  request
  ^-  request:de
  [~nec 0v5 %urbit ~[[0x1 ~marnec] [0x2 ~marbud]] ~2026.11.25..00.01.00]
++  submitted
  ^-  action
  (submit:exporter now policy *state:de request)
++  started
  ^-  state:de
  =/  result  submitted
  state.result
++  reply
  |=  [state=state:de token=@uv result=result:pi]
  (reply:exporter now state token %bridge %groundwire-1 result)
++  responses
  |=  effects=(list effect)
  ^-  (list response)
  (murn effects |=(effect=effect ?:(?=(%respond -.effect) `response.effect ~)))
++  test-first-export
  =/  sent  submitted
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by jobs.state.sent)))
    (expect-eq !>(`(list effect)`~[[%export 0v1 %bridge %groundwire-1 ~marnec ~2026.11.25..00.01.00]]) !>(effects.sent))
  ==
++  test-exported-peer-and-ordinary-peer
  =/  first  (reply started 0v1 [%exported [%groundwire-1 42]])
  =/  second  (reply state.first 0v2 [%ordinary ~])
  ;:  weld
    (expect-eq !>(~) !>(jobs.state.second))
    (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~[[0x1 ~[[%groundwire-1 42]]] [0x2 ~]]]]) !>((responses effects.second)))
  ==
++  test-failed-peer-is-omitted
  =/  first  (reply started 0v1 [%failed %missing])
  =/  second  (reply state.first 0v2 [%ordinary ~])
  (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~[[0x2 ~]]]]) !>((responses effects.second)))
++  test-wrong-agent-ignored
  =/  result  (reply:exporter now started 0v1 %other %groundwire-1 [%ordinary ~])
  (expect-eq !>(`action`[started ~]) !>(result))
++  test-wrong-protocol-ignored
  =/  result  (reply:exporter now started 0v1 %bridge %other [%ordinary ~])
  (expect-eq !>(`action`[started ~]) !>(result))
++  test-old-token-cannot-accept-next-peer
  =/  first  (reply started 0v1 [%ordinary ~])
  =/  stale  (reply state.first 0v1 [%ordinary ~])
  (expect-eq !>(`action`[state.first ~]) !>(stale))
++  test-expiry-releases-and-keeps-complete-peers
  =/  first  (reply started 0v1 [%ordinary ~])
  =/  expired  (expire:exporter ~2026.11.25..00.01.00 state.first)
  ;:  weld
    (expect-eq !>(~) !>(jobs.state.expired))
    (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~[[0x1 ~]]]]) !>((responses effects.expired)))
    (expect-eq !>(2) !>((lent effects.expired)))
  ==
++  test-late-reply-is-not-included
  =/  late  (reply:exporter ~2026.11.25..00.01.00 started 0v1 %bridge %groundwire-1 [%ordinary ~])
  (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~]]) !>((responses effects.late)))
++  test-reset-preserves-token
  =/  reset  (cancel:exporter started)
  ;:  weld
    (expect-eq !>(~) !>(jobs.state.reset))
    (expect-eq !>(0v2) !>(next.state.reset))
    (expect-eq !>(`(list effect)`~[[%release 0v1 %bridge %groundwire-1]]) !>(effects.reset))
  ==
++  test-duplicate-request-does-not-grow
  =/  repeated  (submit:exporter now policy started request)
  (expect-eq !>(`action`[started ~]) !>(repeated))
++  test-job-limit
  =/  req  request
  =/  state=state:de  *state:de
  =/  id=@uv  0v0
  |-
  ?:  =(id 0vg)
    =/  rejected  (submit:exporter now policy state req(id id))
    (expect-eq !>(`action`[state ~]) !>(rejected))
  =/  next  (submit:exporter now policy state req(id id))
  $(id +(id), state state.next)
++  test-no-requirements-needs-no-exports
  =/  result  (submit:exporter now *policy:ip *state:de request)
  ;:  weld
    (expect-eq !>(~) !>(jobs.state.result))
    (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~[[0x1 ~] [0x2 ~]]]]) !>((responses effects.result)))
  ==
++  test-missing-adapter-never-advertises-bare-peer
  =/  config  policy
  =/  result  (submit:exporter now config(adapters ~) *state:de request)
  (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~]]) !>((responses effects.result)))
++  test-oversized-proof-is-omitted
  =/  first  (reply started 0v1 [%exported [%groundwire-1 (bex 8.388.608)]])
  =/  second  (reply state.first 0v2 [%ordinary ~])
  (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~[[0x2 ~]]]]) !>((responses effects.second)))
++  test-protocol-in-proof-must-match
  =/  first  (reply started 0v1 [%exported [%other 42]])
  =/  second  (reply state.first 0v2 [%ordinary ~])
  (expect-eq !>(`(list response)`~[[~nec 0v5 %urbit ~[[0x2 ~]]]]) !>((responses effects.second)))
++  test-aggregate-payload-bound
  =/  req  request
  =.  candidates.req  ~[[0x1 ~marnec] [0x2 ~marbud] [0x3 ~marwes] [0x4 ~mardev] [0x5 ~marnut]]
  =/  sent  (submit:exporter now policy *state:de req)
  =/  state  state.sent
  =/  token=@uv  0v1
  =/  proof=@  (bex 8.388.607)
  |-
  =/  result  (reply state token [%exported [%groundwire-1 proof]])
  ?:  =(token 0v5)
    =/  completed  (responses effects.result)
    ?>  ?=(^ completed)
    ;:  weld
      (expect-eq !>(4) !>((lent contacts.i.completed)))
      (expect-eq !>(~) !>(jobs.state.result))
    ==
  $(token +(token), state state.result)
++  test-partial-peer-failure-reclaims-proof
  =/  config  policy
  =.  adapters.config  (~(put by adapters.config) %second %bridge)
  =.  required.config  (my ~[[%urbit (silt `(list @tas)`~[%groundwire-1 %second])]])
  =/  sent  (submit:exporter now config *state:de request)
  =/  first  (~(got by jobs.state.sent) 0v1)
  ?>  ?=(^ todo.first)
  =/  accepted
    (reply:exporter now state.sent 0v1 %bridge protocol.i.todo.first [%exported [protocol.i.todo.first 42]])
  =/  second  (~(got by jobs.state.accepted) 0v2)
  ?>  ?=(^ todo.second)
  =/  failed
    (reply:exporter now state.accepted 0v2 %bridge protocol.i.todo.second [%failed %missing])
  =/  next  (~(got by jobs.state.failed) 0v3)
  ;:  weld
    (expect-eq !>(0) !>(bytes.next))
    (expect-eq !>(~) !>(proofs.next))
    (expect-eq !>(~) !>(contacts.next))
    (expect-eq !>(~[[0x2 ~marbud]]) !>(candidates.request.next))
  ==
--
