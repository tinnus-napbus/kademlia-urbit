/-  *peer-introduction-coordinator, ic=peer-introduction-coordinator
/-  pi=peer-introduction, ip=peer-introduction-policy
/+  *test, coordinator=peer-introduction-coordinator, schemes=content-scheme
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %kademlia, now ~2026.11.1)
++  configured
  ^-  state:ic
  =/  first
    (~(configure coordinator [bowl *state:ic]) default-registry:schemes [%adapter %groundwire-1 `%bridge])
  +:(~(configure coordinator [bowl +.first]) default-registry:schemes [%require %urbit (silt ~[%groundwire-1])])
++  request
  ^-  request:ic
  [[%client 0v1] %urbit ~marnec ~[[%groundwire-1 42]] ~2026.11.1..00.01.00]
++  submitted
  ^-  [(list card:agent:gall) state:ic]
  (~(submit coordinator [bowl configured]) default-registry:schemes request)
++  in-progress
  ^-  state:ic
  =/  sent  submitted
  +.sent
++  notices
  |=  cards=(list card:agent:gall)
  ^-  (list reply:ic)
  %+  murn  cards
  |=  card=card:agent:gall
  ^-  (unit reply:ic)
  ?.  ?=([%give %fact * %peer-introduction-result-1 *] card)  ~
  =/  fact=[%give %fact paths=(list path) cage=cage]  card
  `!<(reply:ic q.cage.fact)
++  test-dispatch-watch-before-poke
  =/  result  submitted
  ?>  ?=([^ [^ *]] -.result)
  ;:  weld
    (expect-eq !>(3) !>((lent -.result)))
    (expect !>(?=([%pass * %agent * %watch *] i.-.result)))
    (expect !>(?=([%pass * %agent * %poke *] i.t.-.result)))
    (expect-eq !>(1) !>(~(wyt by pending.+.result)))
  ==
++  test-import-completion
  =/  result
    (~(sign coordinator [bowl in-progress]) /peer-introduction/bridge/groundwire-1/0v1/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%ready ~]])])
  (expect-eq !>(~) !>(pending.+.result))
++  test-wrong-adapter-ignored
  =/  result
    (~(sign coordinator [bowl in-progress]) /peer-introduction/other/groundwire-1/0v1/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%ready ~]])])
  (expect-eq !>(in-progress) !>(+.result))
++  test-wrong-phase-ignored
  =/  result
    (~(sign coordinator [bowl in-progress]) /peer-introduction/bridge/groundwire-1/0v1/export [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%ready ~]])])
  (expect-eq !>(in-progress) !>(+.result))
++  test-wrong-reply-id-ignored
  =/  result
    (~(sign coordinator [bowl in-progress]) /peer-introduction/bridge/groundwire-1/0v1/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v2 [%ready ~]])])
  (expect-eq !>(in-progress) !>(+.result))
++  test-nack-cleans-up
  =/  sent  submitted
  =/  result
    (~(sign coordinator [bowl +.sent]) /peer-introduction/bridge/groundwire-1/0v1/introduce [%watch-ack `~])
  (expect-eq !>(~) !>(pending.+.result))
++  test-policy-change-cancels-pending
  =/  result
    (~(configure coordinator [bowl in-progress]) default-registry:schemes [%adapter %groundwire-1 `%new-bridge])
  ;:  weld
    (expect-eq !>(~) !>(pending.+.result))
    (expect-eq !>(0v2) !>(next.+.result))
    (expect-eq !>(`%new-bridge) !>((~(get by adapters.policy.+.result) %groundwire-1)))
  ==
++  test-cancel-is-caller-scoped
  =/  untouched  (~(cancel coordinator [bowl in-progress]) [%other 0v1])
  =/  cancelled  (~(cancel coordinator [bowl +.untouched]) [%client 0v1])
  ;:  weld
    (expect-eq !>(in-progress) !>(+.untouched))
    (expect-eq !>(~) !>(pending.+.cancelled))
  ==
++  test-export-then-import
  =/  req  request
  =/  exported  (~(submit coordinator [bowl configured]) default-registry:schemes req(evidence ~))
  =/  imported
    (~(sign coordinator [bowl +.exported]) /peer-introduction/bridge/groundwire-1/0v1/export [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%exported [%groundwire-1 43]]])])
  (expect-eq !>(%introduce) !>(phase:(~(got by pending.+.imported) 0v1)))
++  test-ordinary-export-ready
  =/  req  request
  =/  exported  (~(submit coordinator [bowl configured]) default-registry:schemes req(evidence ~))
  =/  result
    (~(sign coordinator [bowl +.exported]) /peer-introduction/bridge/groundwire-1/0v1/export [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%ordinary ~]])])
  (expect-eq !>(~) !>(pending.+.result))
++  test-expired-reply-is-not-success
  =/  now  bowl
  =/  result
    (~(sign coordinator [now(now ~2026.11.1..00.02.00) in-progress]) /peer-introduction/bridge/groundwire-1/0v1/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%ready ~]])])
  (expect-eq !>(`(list reply:ic)`~[[0v1 [%failed %timeout]]]) !>((notices -.result)))
++  test-expire-clears-jobs-and-timer
  =/  host  bowl
  =/  result  ~(expire coordinator [host(now ~2026.11.1..00.02.00) in-progress])
  ;:  weld
    (expect-eq !>(~) !>(pending.+.result))
    (expect-eq !>(~) !>(wake.+.result))
  ==
++  test-batch-expiry-schedules-only-final-deadline
  =/  req  request
  =/  second
    (~(submit coordinator [bowl in-progress]) default-registry:schemes req(recipient [%client 0v2], deadline ~2026.11.1..00.02.00))
  =/  third
    (~(submit coordinator [bowl +.second]) default-registry:schemes req(recipient [%client 0v3], deadline ~2026.11.1..00.03.00))
  =/  host  bowl
  =/  expired  ~(expire coordinator [host(now ~2026.11.1..00.02.30) +.third])
  =/  timers
    (skim -.expired |=(card=card:agent:gall ?=([%pass * %arvo %b *] card)))
  =/  reset  ~(reset coordinator [host(now ~2026.11.1..00.02.30) +.third])
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by pending.+.expired)))
    (expect-eq !>(`~2026.11.1..00.03.00) !>(wake.+.expired))
    (expect-eq !>(2) !>((lent (notices -.expired))))
    (expect-eq !>(2) !>((lent timers)))
    (expect-eq !>(3) !>((lent (notices -.reset))))
    (expect-eq !>(~) !>(pending.+.reset))
    (expect-eq !>(~) !>(wake.+.reset))
    (expect-eq !>(0v4) !>(next.+.reset))
  ==
++  test-duplicate-token-nacks
  (expect-fail |.((~(submit coordinator [bowl in-progress]) default-registry:schemes request)))
++  test-two-callers-can-share-token
  =/  req  request
  =/  result
    (~(submit coordinator [bowl in-progress]) default-registry:schemes req(recipient [%other 0v1]))
  (expect-eq !>(2) !>(~(wyt by pending.+.result)))
++  test-missing-adapter-agent
  =/  offline  coordinator(available |=(sample=[our=@p now=@da agent=@tas] |))
  =/  result  (~(submit offline [bowl configured]) default-registry:schemes request)
  ;:  weld
    (expect-eq !>(~) !>(pending.+.result))
    (expect-eq !>(1) !>((lent -.result)))
    (expect-eq !>(`(list reply:ic)`~[[0v1 [%failed %unresolved]]]) !>((notices -.result)))
  ==
++  test-job-count-bounded
  =/  req  request
  =/  state  configured
  =/  count=@uv  0v1
  =.  state
    |-
    ?:  =(count 0v11)  state
    =/  next  (~(submit coordinator [bowl state]) default-registry:schemes req(recipient [%client count]))
    $(state +.next, count +(count))
  =/  result  (~(submit coordinator [bowl state]) default-registry:schemes req(recipient [%client 0v11]))
  ;:  weld
    (expect-eq !>(32) !>(~(wyt by pending.+.result)))
    (expect-eq !>(`(list reply:ic)`~[[0v11 [%failed %busy]]]) !>((notices -.result)))
  ==
++  test-reset-preserves-counter
  =/  result  ~(reset coordinator [bowl in-progress])
  ;:  weld
    (expect-eq !>(0v2) !>(next.+.result))
    (expect-eq !>(~) !>(pending.+.result))
    (expect-eq !>(~) !>(adapters.policy.+.result))
  ==
++  test-restore-renews-timer-not-import
  =/  result  ~(restore coordinator [bowl in-progress])
  ;:  weld
    (expect-eq !>(in-progress) !>(+.result))
    (expect-eq !>(1) !>((lent -.result)))
    (expect-eq !>(`(list card:agent:gall)`~[[%pass /introduction-timeout/(scot %da ~2026.11.1..00.01.00) %arvo %b %wait ~2026.11.1..00.01.00]]) !>(-.result))
  ==
++  test-multiple-protocols-same-agent
  =/  config
    (~(configure coordinator [bowl configured]) default-registry:schemes [%adapter %second `%bridge])
  =/  required
    (~(configure coordinator [bowl +.config]) default-registry:schemes [%require %urbit (silt `(list @tas)`~[%groundwire-1 %second])])
  =/  sent  (~(submit coordinator [bowl +.required]) default-registry:schemes request)
  =/  first  (~(got by pending.+.sent) 0v1)
  =/  done
    (~(sign coordinator [bowl +.sent]) (~(worker-wire coordinator [bowl +.sent]) 0v1 first) [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 ?:(=(%export phase.first) [%ordinary ~] [%ready ~])])])
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by pending.+.done)))
    (expect-eq !>(~) !>((notices -.done)))
  ==
--
