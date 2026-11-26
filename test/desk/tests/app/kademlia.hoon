/-  *kademlia, *kademlia-agent, *bounded-poke
/-  cs=content-scheme, sc=scheme-coordinator
/+  kad=kademlia, *test, *test-jael
/=  agent  /app/kademlia
|%
++  test-custom-overlay-lifecycle-and-pending-reload
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.11.9))
  =/  registered
    (on-poke:+.initialized %scheme-registry-command-1 !>(`registry-command:cs`[%register %test %test-verifier]))
  =/  seeded
    (on-poke:+.registered %scheme-registry-command-1 !>(`registry-command:cs`[%set-seeds %test (silt ~[~nec])]))
  =/  joined
    (on-poke:+.seeded %scheme-registry-command-1 !>(`registry-command:cs`[%join %test]))
  =/  started
    (on-poke:+.joined %kademlia-command !>(`command`[%find-scheme-for %test 0x42 %sink /custom]))
  =/  saved=kademlia-saved-state  !<(kademlia-saved-state on-save:+.started)
  =/  loaded  (on-load:+.started on-save:+.started)
  =/  after-load=kademlia-saved-state  !<(kademlia-saved-state on-save:+.loaded)
  =/  left
    (on-poke:+.loaded %scheme-registry-command-1 !>(`registry-command:cs`[%leave %test]))
  =/  after=kademlia-saved-state  !<(kademlia-saved-state on-save:+.left)
  =/  failed  (on-arvo:+.left /timeout/0v1 [%behn %wake ~])
  =/  final=kademlia-saved-state  !<(kademlia-saved-state on-save:+.failed)
  ;:  weld
    (expect-eq !>(registry.snapshot.schemes.saved) !>(registry.state.saved))
    (expect-eq !>(state.saved) !>(state.after-load))
    (expect !>((~(has by overlays.routing.state.saved) %test)))
    (expect !>(!(~(has by overlays.routing.state.after) %test)))
    (expect-eq !>((silt ~[~nec])) !>(seeds:(~(got by entries.registry.state.after) %test)))
    (expect-eq !>(~) !>(contexts.state.final))
    (expect-eq !>(~) !>(callbacks.state.final))
    (expect-eq !>(~) !>(completed.state.final))
    (expect !>((lien -.failed |=(c=card:agent:gall =(c [%pass /callback/0v1 %agent [~zod %sink] %poke %kademlia-result !>(`lookup-notice`[/custom 0x42 ~])])))))
    (expect !>(?=(^ (on-peek:+.loaded /x/schemes/v1/test/table))))
    (expect-eq !>(~) !>((on-peek:+.left /x/schemes/v1/test/table)))
  ==
::
++  test-custom-overlay-peer-admission-and-access
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.11.9))
  =/  registered
    (on-poke:+.initialized %scheme-registry-command-1 !>(`registry-command:cs`[%register %test %test-verifier]))
  =/  joined
    (on-poke:+.registered %scheme-registry-command-1 !>(`registry-command:cs`[%join %test]))
  =/  remote=agent:gall
    +:(on-load:~(. agent (bowl ~zod ~nec ~2026.11.9)) on-save:+.joined)
  =/  client-request
    (on-poke:remote %kademlia-message-3 !>(`peer-message`[%find-node %kademlia-v3 %test | 0v1 0x42]))
  =/  member-request
    (on-poke:+.client-request %kademlia-message-3 !>(`peer-message`[%find-node %kademlia-v3 %test & 0v2 0x42]))
  =/  before=kademlia-saved-state  !<(kademlia-saved-state on-save:+.client-request)
  =/  after=kademlia-saved-state  !<(kademlia-saved-state on-save:+.member-request)
  ;:  weld
    (expect-eq !>(0) !>((lent (~(contacts kad [20 20 3 12 %kademlia-urbit-v1]) routing:(~(got by overlays.routing.state.before) %test)))))
    (expect-eq !>(1) !>((lent (~(contacts kad [20 20 3 12 %kademlia-urbit-v1]) routing:(~(got by overlays.routing.state.after) %test)))))
    (expect-eq !>(0) !>((lent (~(contacts kad [20 20 3 12 %kademlia-urbit-v1]) routing:(~(got by overlays.routing.state.after) %urbit)))))
    (expect-eq !>(~) !>((on-peek:remote /x/schemes/v1/test/table)))
    (expect-fail |.((on-poke:remote %kademlia-command !>(`command`[%find-scheme %test 0v3 0x42]))))
    (expect-fail |.((on-poke:remote %kademlia-message !>(0))))
  ==
::
++  test-scheme-registry-persistence-and-watch
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.10.1))
  =/  configured
    (on-poke:+.initialized %scheme-registry-command-1 !>(`registry-command:cs`[%register %test %test-verifier]))
  =/  saved=kademlia-saved-state  !<(kademlia-saved-state on-save:+.configured)
  =/  loaded  (on-load:+.configured on-save:+.configured)
  =/  restored=kademlia-saved-state  !<(kademlia-saved-state on-save:+.loaded)
  =/  watched  (on-watch:+.loaded /schemes/v1)
  =/  peek=(unit (unit cage))  (on-peek:+.loaded /x/schemes/v1)
  =/  snapshot=snapshot:sc  !<(snapshot:sc q:(need (need peek)))
  ;:  weld
    (expect-eq !>(schemes.saved) !>(schemes.restored))
    (expect-eq !>(snapshot.schemes.saved) !>(snapshot))
    (expect-eq !>(`registration:cs`[2 `%test-verifier | ~]) !>((~(got by entries.registry.snapshot) %test)))
    (expect !>((lien -.watched |=(c=card:agent:gall =(c [%give %fact ~[/schemes/v1] %scheme-registry-1 !>(snapshot)])))))
  ==
::
++  test-scheme-interfaces-reject-remote-callers
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~nec ~2026.10.1))
  ;:  weld
    (expect-fail |.((on-poke:+.initialized %scheme-registry-command-1 !>(`registry-command:cs`[%register %test %test-verifier]))))
    (expect-fail |.((on-poke:+.initialized %scheme-verification-request-1 !>(`request:sc`[%sink 0v1 ~2027.1.1 [[%test 42] 0v123 456]]))))
    (expect-fail |.((on-watch:+.initialized /schemes/v1)))
    (expect-eq !>(~) !>((on-peek:+.initialized /x/schemes/v1)))
    (expect-eq !>(~) !>((on-peek:+.initialized /x/schemes/v1/verification)))
  ==
::
++  test-scheme-verification-agent-flow-and-reload
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.10.1))
  =/  configured
    (on-poke:+.initialized %scheme-registry-command-1 !>(`registry-command:cs`[%register %test %test-verifier]))
  =/  started
    (on-poke:+.configured %scheme-verification-request-1 !>(`request:sc`[%sink 0v1 ~2027.1.1 [[%test 42] 0v123 456]]))
  =/  saved=kademlia-saved-state  !<(kademlia-saved-state on-save:+.started)
  =/  loaded  (on-load:+.started on-save:+.started)
  =/  done
    (on-agent:+.loaded /scheme-verify/test-verifier/0v1/2 [%fact %scheme-verifier-result-1 !>(`verifier-result:sc`[0v1 2 %valid])])
  =/  after=kademlia-saved-state  !<(kademlia-saved-state on-save:+.done)
  ;:  weld
    (expect-eq !>(1) !>(count.verification.schemes.saved))
    (expect-eq !>(0) !>(count.verification.schemes.after))
    (expect !>((lien -.done |=(c=card:agent:gall =(c [%pass /scheme-result/0v1 %agent [~zod %sink] %poke %scheme-verification-result-1 !>(`result:sc`[0v1 %valid])])))))
    (expect-fail |.((on-poke:+.loaded %scheme-verifier-result-1 !>(`verifier-result:sc`[0v1 2 %valid]))))
  ==
::
++  test-scheme-seeds-and-reset-stay-consistent
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.10.1))
  =/  seeded
    (on-poke:+.initialized %scheme-registry-command-1 !>(`registry-command:cs`[%set-seeds %urbit (silt ~[~nec])]))
  =/  saved=kademlia-saved-state  !<(kademlia-saved-state on-save:+.seeded)
  =/  reset  (on-poke:+.seeded %kademlia-command !>(`command`[%reset ~]))
  =/  after=kademlia-saved-state  !<(kademlia-saved-state on-save:+.reset)
  ;:  weld
    (expect-eq !>(1) !>(~(wyt in seeds:(~(got by entries.registry.state.saved) %urbit))))
    (expect-eq !>((silt ~[~nec])) !>(seeds:(~(got by entries.registry.snapshot.schemes.saved) %urbit)))
    (expect-eq !>(0) !>(~(wyt in seeds:(~(got by entries.registry.state.after) %urbit))))
    (expect-eq !>(~) !>(seeds:(~(got by entries.registry.snapshot.schemes.after) %urbit)))
  ==
::
++  test-missing-scheme-verifier-fails-without-pending-work
  %-  with-jael
  |.
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.10.1))
  =/  configured
    (on-poke:+.initialized %scheme-registry-command-1 !>(`registry-command:cs`[%register %test %missing-verifier]))
  =/  rejected
    (on-poke:+.configured %scheme-verification-request-1 !>(`request:sc`[%sink 0v1 ~2027.1.1 [[%test 42] 0v123 456]]))
  =/  saved=kademlia-saved-state  !<(kademlia-saved-state on-save:+.rejected)
  ;:  weld
    (expect-eq !>(0) !>(count.verification.schemes.saved))
    (expect !>((lien -.rejected |=(c=card:agent:gall =(c [%pass /scheme-result/0v1 %agent [~zod %sink] %poke %scheme-verification-result-1 !>(`result:sc`[0v1 %unavailable])])))))
  ==
::
++  run-lookups
  |=  [callback=? forget=?]
  ^-  agent:gall
  =/  out  on-init:~(. agent (bowl ~zod ~zod ~2026.10.1))
  =/  app=agent:gall  +.out
  =/  n=@uv  0v1
  |-
  ?:  =(n 1.025)  app
  =/  started
    %+  on-poke:app  %kademlia-command
    !>  ^-  command
    ?:  callback  [%find-for 0x42 %sink /result]
    [%find n 0x42]
  =.  app  +.started
  =?  app  forget
    +:(on-poke:app %kademlia-command !>(`command`[%forget n]))
  $(n +(n))
::
++  test-many-explicit-results-survive-reload-until-forgotten
  %-  with-jael
  |.
  =/  app=agent:gall  (run-lookups | |)
  =/  before=agent-state  (get-state on-save:app)
  ?>  =(1.024 ~(wyt by completed.before))
  =/  loaded  (on-load:app on-save:app)
  ?>  =(before (get-state on-save:+.loaded))
  =.  app  +.loaded
  =/  n=@uv  0v1
  |-
  ?:  =(n 1.025)
    =/  after=agent-state  (get-state on-save:app)
    ;:  weld
      (expect-eq !>(0) !>(~(wyt by completed.after)))
      (expect-eq !>(0) !>(~(wyt by active.after)))
      (expect-eq !>(0) !>(~(wyt by callbacks.after)))
      (expect-eq !>(0) !>(~(wyt by pending.after)))
    ==
  =/  forgotten  (on-poke:app %kademlia-command !>(`command`[%forget n]))
  $(n +(n), app +.forgotten)
::
++  test-many-callback-results-are-disposable
  %-  with-jael
  |.
  =/  app=agent:gall  (run-lookups & |)
  =/  state=agent-state  (get-state on-save:app)
  =/  loaded  (on-load:app on-save:app)
  ;:  weld
    (expect-eq !>(0) !>(~(wyt by completed.state)))
    (expect-eq !>(0) !>(~(wyt by callbacks.state)))
    (expect-eq !>(0) !>(~(wyt by active.state)))
    (expect-eq !>(0) !>(~(wyt by pending.state)))
    (expect-eq !>(state) !>((get-state on-save:+.loaded)))
    (expect-eq !>(0v101) !>(next-lookup.state))
  ==
::
++  test-many-explicit-forgets-do-not-accumulate-results
  %-  with-jael
  |.
  =/  app=agent:gall  (run-lookups | &)
  (expect-eq !>(0) !>(~(wyt by completed:(get-state on-save:app))))
::
++  bowl
  |=  [our=@p src=@p now=@da]
  ^-  bowl:gall
  %*  .  *bowl:gall
    our  our
    src  src
    dap  %kademlia
    now  now
  ==
::
++  get-state
  |=  saved=vase
  ^-  agent-state
  =/  app=kademlia-saved-state  !<(kademlia-saved-state saved)
  state.app
::
++  test-init
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  out  on-init:~(. agent bol)
  =/  saved=agent-state  (get-state on-save:+.out)
  =/  delivery-peek=(unit (unit cage))  (on-peek:+.out /x/delivery)
  =/  delivery=delivery-summary
    !<(delivery-summary q:(need (need delivery-peek)))
  ;:  weld
    %+  expect-eq  !>(4)
    !>((lent -.out))
    %+  expect-eq  !>(0v1)
    !>(next-request.saved)
    %+  expect-eq  !>(~m5)
    !>(request-timeout.settings.saved)
    %+  expect-eq  !>(~h1)
    !>(refresh-interval.settings.saved)
    %+  expect-eq  !>(`(unit @da)`[~ (add ~h1 now.bol)])
    !>(refresh-at.saved)
    %+  expect-eq  !>(*delivery-summary)
    !>(delivery)
  ==
::
++  test-load-recreates-refresh-wake
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  saved=kademlia-saved-state  !<(kademlia-saved-state on-save:+.initialized)
  =/  loaded  (on-load:~(. agent bol) !>(saved))
  =/  restored=agent-state  (get-state on-save:+.loaded)
  ;:  weld
    %+  expect-eq  !>(4)
    !>((lent -.loaded))
    %+  expect-eq  !>(state.saved)
    !>(restored)
  ==
::
++  test-local-timeout-command-and-scry
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  command=command  [%set-request-timeout ~m1]
  =/  out  (on-poke:+.initialized %kademlia-command !>(command))
  =/  saved=agent-state  (get-state on-save:+.out)
  =/  peek=(unit (unit cage))  (on-peek:+.out /x/settings)
  =/  result=cage  (need (need peek))
  =/  got=settings  !<(settings q.result)
  ;:  weld
    %+  expect-eq  !>(~m1)
    !>(request-timeout.settings.saved)
    %+  expect-eq  !>(settings.saved)
    !>(got)
  ==
::
++  test-verbosity-command-scry-and-load
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  initial=kademlia-saved-state
    !<(kademlia-saved-state on-save:+.initialized)
  =/  command=command  [%set-verbosity %debug]
  =/  changed  (on-poke:+.initialized %kademlia-command !>(command))
  =/  saved=kademlia-saved-state  !<(kademlia-saved-state on-save:+.changed)
  =/  peek=(unit (unit cage))  (on-peek:+.changed /x/verbosity)
  =/  got=verbosity  !<(verbosity q:(need (need peek)))
  =/  loaded  (on-load:~(. agent bol) !>(saved))
  =/  restored=kademlia-saved-state  !<(kademlia-saved-state on-save:+.loaded)
  ;:  weld
    %+  expect-eq  !>(%off)
    !>(verbosity.initial)
    %+  expect-eq  !>(%debug)
    !>(got)
    %+  expect-eq  !>(%debug)
    !>(verbosity.restored)
  ==
::
++  test-local-refresh-command-and-scry
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  command=command  [%set-refresh-interval ~m30]
  =/  out  (on-poke:+.initialized %kademlia-command !>(command))
  =/  saved=agent-state  (get-state on-save:+.out)
  =/  peek=(unit (unit cage))  (on-peek:+.out /x/settings)
  =/  result=cage  (need (need peek))
  =/  got=settings  !<(settings q.result)
  ;:  weld
    %+  expect-eq  !>(~m30)
    !>(refresh-interval.settings.saved)
    %+  expect-eq  !>(settings.saved)
    !>(got)
  ==
::
++  test-local-seed-command-and-scry
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  command=command  [%set-seeds [~nec ~nec ~zod ~]]
  =/  out  (on-poke:+.initialized %kademlia-command !>(command))
  =/  saved=agent-state  (get-state on-save:+.out)
  =/  peek=(unit (unit cage))  (on-peek:+.out /x/seeds)
  =/  result=cage  (need (need peek))
  =/  seeds=(list node-id)  !<((list node-id) q.result)
  ;:  weld
    %+  expect-eq  !>(1)
    !>((lent ~(tap in seeds:(~(got by entries.registry.saved) %urbit))))
    %+  expect-eq  !>(1)
    !>((lent seeds))
  ==
::
++  test-remote-command-rejected
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~nec ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  command=command  [%set-seeds [~bud ~]]
  %-  expect-fail
  |.  (on-poke:+.initialized %kademlia-command !>(command))
::
++  test-empty-find-result-scry
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  command=command  [%find 0v22 0x1234]
  =/  out  (on-poke:+.initialized %kademlia-command !>(command))
  =/  path=path  /x/lookup/(scot %uv 0v22)
  =/  peek=(unit (unit cage))  (on-peek:+.out path)
  =/  result=cage  (need (need peek))
  =/  view=lookup-view  !<(lookup-view q.result)
  ?>  ?=(%complete -.view)
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent -.out))
    %+  expect-eq  !>(0x1234)
    !>(target.result.view)
    %+  expect-eq  !>(`(list node-id)`~)
    !>(contacts.result.view)
  ==
::
++  test-lookup-prefix-scry
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  peek=(unit (unit cage))  (on-peek:+.initialized /x/lookup)
  %+  expect-eq  !>(`(unit (unit cage))`[~ ~])
  !>(peek)
::
++  test-root-prefix-scry
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  peek=(unit (unit cage))  (on-peek:+.initialized /x)
  %+  expect-eq  !>(`(unit (unit cage))`[~ ~])
  !>(peek)
::
++  test-peer-find-node
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~nec ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  message=peer-message  [%find-node %kademlia-v3 %urbit & 0v7 0x1234]
  =/  out  (on-poke:+.initialized %kademlia-message-3 !>(message))
  =/  saved=agent-state  (get-state on-save:+.out)
  ;:  weld
    %+  expect-eq  !>(3)
    !>((lent -.out))
    %+  expect-eq  !>(1)
    !>((lent (~(contacts kad [20 20 3 12 %kademlia-urbit-v1]) routing:(~(got by overlays.routing.saved) %urbit))))
  ==
::
++  test-delivery-ack-releases-peer-gate
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~nec ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  message=peer-message  [%find-node %kademlia-v3 %urbit & 0v7 0x1234]
  =/  sent  (on-poke:+.initialized %kademlia-message-3 !>(message))
  =/  before=agent-state  (get-state on-save:+.sent)
  =/  acknowledged
    (on-agent:+.sent /delivery/~nec/0 `sign:agent:gall`[%poke-ack ~])
  =/  after=agent-state  (get-state on-save:+.acknowledged)
  ;:  weld
    %+  expect-eq  !>(1)
    !>(~(wyt by peers.outbound.before))
    %+  expect-eq  !>(0)
    !>(~(wyt by peers.outbound.after))
  ==
::
++  test-oversized-local-lookup-id-nacks
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  command=command  [%find ;;(@uv (pow 2 64)) 0x1234]
  %-  expect-fail
  |.  (on-poke:+.initialized %kademlia-command !>(command))
::
++  test-oversized-peer-request-id-is-ignored
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~nec ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  before=agent-state  (get-state on-save:+.initialized)
  =/  message=peer-message
    [%find-node %kademlia-v3 %urbit & ;;(@uv (pow 2 64)) 0x1234]
  =/  out  (on-poke:+.initialized %kademlia-message-3 !>(message))
  =/  after=agent-state  (get-state on-save:+.out)
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent -.out))
    %+  expect-eq  !>(before)
    !>(after)
  ==
::
++  test-wrong-protocol-ignored
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~nec ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  before=agent-state  (get-state on-save:+.initialized)
  =/  message=peer-message  [%find-node %other %urbit & 0v7 0x1234]
  =/  out  (on-poke:+.initialized %kademlia-message-3 !>(message))
  =/  after=agent-state  (get-state on-save:+.out)
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent -.out))
    %+  expect-eq  !>(before)
    !>(after)
  ==
::
++  test-reset-restores-empty-default-state
  %-  with-jael
  |.
  =/  bol=bowl:gall  (bowl ~zod ~zod ~2026.8.4)
  =/  initialized  on-init:~(. agent bol)
  =/  seeded
    (on-poke:+.initialized %kademlia-command !>(`command`[%set-seeds ~[~nec]]))
  =/  changed
    (on-poke:+.seeded %kademlia-command !>(`command`[%set-request-timeout ~s1]))
  =/  reset
    (on-poke:+.changed %kademlia-command !>(`command`[%reset ~]))
  =/  state=agent-state  (get-state on-save:+.reset)
  ;:  weld
    %+  expect-eq  !>(0)
    !>((lent ~(tap in seeds:(~(got by entries.registry.state) %urbit))))
    %+  expect-eq  !>(~m5)
    !>(request-timeout.settings.state)
    %+  expect-eq  !>(0)
    !>((lent (~(contacts kad [20 20 3 12 %kademlia-urbit-v1]) routing:(~(got by overlays.routing.state) %urbit))))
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
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.10.1))
  ?>  (lien -.initialized |=(c=card:agent:gall =(c [%pass /peer-keys %arvo %j %public-keys ~])))
  =/  reloaded  (on-load:+.initialized on-save:+.initialized)
  ?>  (lien -.reloaded |=(c=card:agent:gall =(c [%pass /peer-keys %arvo %j %public-keys ~])))
  =/  seeded
    (on-poke:+.initialized %kademlia-command !>(`command`[%set-seeds ~[~nec]]))
  =/  started
    (on-poke:+.seeded %kademlia-command !>(`command`[%find 0v1 0x42]))
  =/  before=agent-state  (get-state on-save:+.started)
  ?>  =(1 ~(wyt by pending.before))
  =/  full  (on-arvo:+.started /peer-keys [%jael %public-keys %full ~])
  ?>  =(on-save:+.started on-save:+.full)
  =/  changed  (on-arvo:+.full /peer-keys [%jael %public-keys %diff ~nec %keys [1 1 1] [2 1 2]])
  ?>  =(on-save:+.full on-save:+.changed)
  =/  unrelated  (on-arvo:+.full /peer-keys [%jael %public-keys %breach ~bud])
  ?>  =(on-save:+.full on-save:+.unrelated)
  =/  acked
    ?:  acknowledge  (on-agent:+.unrelated /delivery/~nec/0 [%poke-ack ~])
    unrelated
  ?>  =(1 ~(wyt by pending:(get-state on-save:+.acked)))
  =/  breached  (on-arvo:+.acked /peer-keys [%jael %public-keys %breach ~nec])
  =/  after=agent-state  (get-state on-save:+.breached)
  =/  repeated  (on-arvo:+.breached /peer-keys [%jael %public-keys %breach ~nec])
  =/  late  (on-agent:+.repeated /delivery/~nec/0 [%poke-ack `~])
  ;:  weld
    (expect !>(?=(~ pending.after)))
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
  =/  initialized  on-init:~(. agent (bowl ~zod ~zod ~2026.10.1))
  =/  seeded
    (on-poke:+.initialized %kademlia-command !>(`command`[%set-seeds ~[~nec]]))
  =/  started
    (on-poke:+.seeded %kademlia-command !>(`command`[%find 0v1 0x42]))
  =/  waiting
    ?:  acknowledge  (on-agent:+.started /delivery/~nec/0 [%poke-ack ~])
    started
  =/  before=agent-state  (get-state on-save:+.waiting)
  ?>  =(1 ~(wyt by pending.before))
  ?>  =(`0 rift:(~(got by pending.before) 0v1))
  ?>  |(acknowledge =(`0 rift:(~(got by peers.outbound.before) ~nec)))
  %+  with-jael-rift  current
  |.
  =/  loaded  (on-load:+.waiting on-save:+.waiting)
  =/  after=agent-state  (get-state on-save:+.loaded)
  ?:  =(current `0)  (expect-eq !>(before) !>(after))
  =/  repeated  (on-load:+.loaded on-save:+.loaded)
  =/  late  (on-agent:+.repeated /delivery/~nec/0 [%poke-ack ~])
  ;:  weld
    (expect !>(?=(~ pending.after)))
    (expect !>(?=(~ active.after)))
    (expect !>(?=(~ peers.outbound.after)))
    (expect-eq !>(next-id.outbound.before) !>(next-id.outbound.after))
    (expect-eq !>(on-save:+.loaded) !>(on-save:+.repeated))
    (expect-eq !>(on-save:+.repeated) !>(on-save:+.late))
  ==
--
