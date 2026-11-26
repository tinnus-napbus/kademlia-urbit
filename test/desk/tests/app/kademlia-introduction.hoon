/-  *kademlia-agent, ip=peer-introduction-policy, pi=peer-introduction
/+  *test, *test-jael
/=  agent  /app/kademlia
|%
++  test-admin-policy-cas-and-access
  %-  with-jael
  |.
  =/  app  +:on-init:~(. agent bowl)
  =/  req=[expected=@ud change=command:ip]
    [1 [%adapter %groundwire-1 `%groundwire-introduction]]
  =/  out  (on-poke:app %peer-introduction-admin-1 !>(req))
  =/  host  bowl
  =/  remote  ~(. +.out host(src ~nec))
  ;:  weld
    (expect-fail |.((on-poke:+.out %peer-introduction-admin-1 !>(req))))
    (expect-fail |.((on-poke:remote %peer-introduction-admin-1 !>(req))))
    (expect-eq !>(~) !>((on-peek:remote /x/admin/v1/introductions/summary)))
    (expect !>(?=(^ (on-peek:+.out /x/admin/v1/introductions/adapters/start/50))))
    (expect !>(?=(^ (on-peek:+.out /x/admin/v1/introductions/requirements/start/50))))
    (expect !>(?=(^ (on-peek:+.out /x/admin/v1/introductions/pending/start/50))))
    (expect !>(?=(^ (on-peek:+.out /x/admin/v1/introductions/failures/start/50))))
  ==
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %kademlia, now ~2026.11.25)
++  configured
  ^-  agent:gall
  =/  a  on-init:~(. agent bowl)
  =/  b  (on-poke:+.a %peer-introduction-policy-1 !>(`command:ip`[%adapter %groundwire-1 `%test-verifier]))
  =/  c  (on-poke:+.b %peer-introduction-policy-1 !>(`command:ip`[%require %urbit (silt ~[%groundwire-1])]))
  =/  d  (on-poke:+.c %peer-introduction-policy-1 !>(`command:ip`[%seed %urbit ~marnec `(my ~[[%groundwire-1 42]])]))
  +.d
++  saved
  |=  app=agent:gall
  !<(kademlia-saved-state on-save:app)
++  test-agent-introduction-network-and-callback
  %-  with-jael
  |.
  =/  started  (on-poke:configured %kademlia-command !>(`command`[%find-for 0x42 %sink /result]))
  =/  before  (saved +.started)
  =/  ready
    (on-agent:+.started /peer-introduction/test-verifier/groundwire-1/0v1/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%ready ~]])])
  =/  midway  (saved +.ready)
  =/  host  bowl
  =/  remote  ~(. +.ready host(src ~marnec))
  =/  response
    (on-poke:remote %kademlia-message-3 !>(`peer-message`[%nodes %kademlia-v3 %urbit 0v1 0 0]))
  =/  after  (saved +.response)
  ;:  weld
    (expect-eq !>(~) !>(pending.state.before))
    (expect-eq !>(1) !>(~(wyt by pending.state.midway)))
    (expect-eq !>(~) !>(active.state.after))
    (expect-eq !>(~) !>(callbacks.state.after))
    (expect-eq !>(~) !>(gates.state.after))
    (expect !>((lien -.response |=(card=card:agent:gall ?=([%pass * %agent [* %sink] %poke %kademlia-result *] card)))))
  ==
++  test-agent-timeout-completes-and-diagnoses
  %-  with-jael
  |.
  =/  started  (on-poke:configured %kademlia-command !>(`command`[%find 0v1 0x42]))
  =/  host  bowl
  =/  later  ~(. +.started host(now ~2026.11.25..00.05.00))
  =/  result
    (on-arvo:later /introduction-timeout/(scot %da ~2026.11.25..00.05.00) [%behn %wake ~])
  =/  after  (saved +.result)
  ;:  weld
    (expect-eq !>(~) !>(active.state.after))
    (expect-eq !>(1) !>(~(wyt by completed.state.after)))
    (expect !>(?=(^ (on-peek:+.result /x/lookup/0v1/introductions))))
    (expect-eq !>(~) !>(pending.state.after))
  ==
++  test-agent-reload-preserves-pending-worker
  %-  with-jael
  |.
  =/  started  (on-poke:configured %kademlia-command !>(`command`[%find 0v1 0x42]))
  =/  loaded  (on-load:+.started on-save:+.started)
  =/  before  (saved +.started)
  =/  after  (saved +.loaded)
  ;:  weld
    (expect-eq !>(introducing.state.before) !>(introducing.state.after))
    (expect-eq !>(pending.introductions.state.before) !>(pending.introductions.state.after))
    (expect-eq !>(~) !>(pending.state.after))
    (expect !>(!(lien -.loaded |=(card=card:agent:gall ?=([%pass * %agent * %poke %peer-introduction-request-1 *] card)))))
  ==
++  test-policy-is-local
  %-  with-jael
  |.
  =/  host  bowl
  =/  remote  ~(. configured host(src ~nec))
  ;:  weld
    (expect-fail |.((on-poke:remote %peer-introduction-policy-1 !>(`command:ip`[%adapter %groundwire-1 `%other]))))
    (expect-eq !>(~) !>((on-peek:remote /x/introductions/v1)))
    (expect-eq !>(~) !>((on-peek:remote /x/lookup/0v1/introductions)))
  ==
--
