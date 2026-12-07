/-  gw=groundwire-introduction, pi=peer-introduction, iq=introduction-queue
/+  *test
/=  adapter  /app/groundwire-introduction
|%
++  test-reload-retires-worker-watch
  =/  reloaded  (on-load:connected on-save:connected)
  %+  expect-eq
    !>(`card:agent:gall`[%pass /worker %agent [~zod %gw-btc] %leave ~])
  !>((snag 0 -.reloaded))
++  test-admin-cas-and-local-only
  =/  before  (saved started)
  =/  req=[expected=config:iq value=config:iq]
    [config.before config.before(max-targets 1, timeout ~s2)]
  =/  out  (on-poke:started %groundwire-introduction-admin-1 !>(req))
  =/  host  bowl
  =/  remote  ~(. +.out host(src ~nec))
  ;:  weld
    (expect-eq !>(queue.before) !>(queue:(saved +.out)))
    (expect-eq !>(value.req) !>(config:(saved +.out)))
    (expect-fail |.((on-poke:+.out %groundwire-introduction-admin-1 !>(req))))
    (expect-fail |.((on-poke:remote %groundwire-introduction-admin-1 !>(req))))
    (expect-eq !>(~) !>((on-peek:remote /x/admin/v1/summary)))
    (expect !>(?=(^ (on-peek:+.out /x/admin/v1/pending/start/50))))
  ==
++  test-unavailable-is-counted
  =/  out  (on-poke:initial %peer-introduction-request-1 request)
  =/  state  (saved +.out)
  ;:  weld
    (expect-eq !>(1) !>((~(got by failures.state) %busy)))
    (expect-eq !>(`[~2026.11.1 %busy]) !>(last-failure.state))
  ==
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %groundwire-introduction, now ~2026.11.1, eny `@uvJ`7)
++  initial
  ^-  agent:gall
  =/  result  on-init:~(. adapter bowl)
  +.result
++  connected
  ^-  agent:gall
  +:(on-agent:initial /worker [%watch-ack ~])
++  request
  !>
  ^-  command:pi
  [%client [%introduce 0v1 ~marnec [%groundwire-1 (jam `bundle:gw`[%contact-bundle-1 ~marnec ~[[~marnec 42]] `~zod])] ~2026.11.1..00.01.00]]
++  started
  ^-  agent:gall
  +:(on-poke:connected %peer-introduction-request-1 request)
++  saved
  |=  app=agent:gall
  =/  loaded  !<(state-v1:gw on-save:app)
  state.loaded
::
::  only jael is mocked; the actual agent handles status/timer events.
++  with-point
  |=  [point=(unit point:gw) test=(trap tang)]
  ^-  tang
  =/  result
    %+  mock  [test %9 2 %0 1]
    |=  [ref=* desk=*]
    ^-  (unit (unit))
    ?.  ?=([%j @ %pynt @ @ ~] desk)  ~
    ``point
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-scry p.result] !!)
    %2  p.result
  ==
++  completed
  ^-  agent:gall
  =/  status=(unit status:gw)  `[0v7 ~marnec 1 0 [%complete ~] ~]
  +:(on-agent:started /worker [%fact %contact-import-status-1 !>(status)])
++  test-completion-waits-for-jael
  %+  with-point  ~
  |.
  =/  state  (saved completed)
  ;:  weld
    (expect-eq !>(`[0v7 ~marnec]) !>(active.queue.state))
    (expect-eq !>(`~2026.11.1..00.00.10) !>(checking.state))
  ==
++  test-ready-completes
  %+  with-point
    `[0 1 (~(put by *(map @ud [suite=@ud pass=@])) 1 [1 42]) ~ `[%if 1 1]]
  |.
  (expect-eq !>(~) !>(active.queue:(saved completed)))
++  test-jael-readiness-timeout
  %+  with-point  ~
  |.
  =/  host  bowl
  =/  waiting  ~(. completed host(now ~2026.11.1..00.00.10))
  =/  result  (on-arvo:waiting /timer/(scot %da ~2026.11.1..00.00.10) [%behn %wake ~])
  (expect-eq !>(~) !>(active.queue:(saved +.result)))
++  test-caller-timeout-keeps-import-slot
  =/  host  bowl
  =/  waiting  ~(. started host(now ~2026.11.1..00.01.00))
  =/  result  (on-arvo:waiting /timer/(scot %da ~2026.11.1..00.01.00) [%behn %wake ~])
  =/  state  (saved +.result)
  ;:  weld
    (expect-eq !>(`[0v7 ~marnec]) !>(active.queue.state))
    (expect-eq !>(~) !>(waiters:(~(got by jobs.queue.state) ~marnec)))
    (expect-eq !>(1) !>((lent -.result)))
  ==
++  test-kick-reconnects
  =/  result  (on-agent:connected /worker [%kick ~])
  ;:  weld
    (expect-eq !>(|) !>(connected:(saved +.result)))
    (expect-eq !>(1) !>((lent -.result)))
  ==
++  test-initial-disconnected
  (expect-eq !>(|) !>(connected:(saved initial)))
++  test-watch-before-poke
  =/  result  (on-poke:initial %peer-introduction-request-1 request)
  ;:  weld
    (expect-eq !>(~) !>(active.queue:(saved +.result)))
    (expect-eq !>(1) !>((lent -.result)))
  ==
++  test-import-dispatch
  =/  result  (on-poke:connected %peer-introduction-request-1 request)
  =/  state  (saved +.result)
  ;:  weld
    (expect-eq !>(`[0v7 ~marnec]) !>(active.queue.state))
    (expect-eq !>(2) !>((lent -.result)))
  ==
++  test-invalid-bundle-does-not-reach-worker
  =/  req  !<(command:pi request)
  ?>  ?=(%introduce -.request.req)
  =.  evidence.request.req  [%groundwire-1 0]
  =/  result  (on-poke:connected %peer-introduction-request-1 !>(req))
  =/  state  (saved +.result)
  ;:  weld
    (expect-eq !>(~) !>(active.queue.state))
    (expect-eq !>(~) !>(jobs.queue.state))
    (expect-eq !>(1) !>((~(got by failures.state) %invalid)))
    (expect-eq !>(1) !>((lent -.result)))
  ==
++  test-invalid-queued-bundle-drains-before-next-import
  =/  req  !<(command:pi request)
  ?>  ?=(%introduce -.request.req)
  =.  request.req
    request.req(id 0v2, target ~marbud, evidence [%groundwire-1 0])
  =/  queued  (on-poke:started %peer-introduction-request-1 !>(req))
  =.  request.req
    request.req(id 0v3, target ~mardev, evidence [%groundwire-1 (jam `bundle:gw`[%contact-bundle-1 ~mardev ~[[~mardev 42]] `~zod])])
  =/  next  (on-poke:+.queued %peer-introduction-request-1 !>(req))
  =/  done  (on-agent:+.next /import/0v7 [%poke-ack `~])
  =/  state  (saved +.done)
  ;:  weld
    (expect-eq !>(`[0v9 ~mardev]) !>(active.queue.state))
    (expect-eq !>(1) !>(~(wyt by jobs.queue.state)))
    (expect-eq !>(1) !>((~(got by failures.state) %invalid)))
    (expect-eq !>(1) !>((~(got by failures.state) %busy)))
  ==
++  test-stale-result-ignored
  =/  status=(unit status:gw)  `[0v6 ~marnec 1 0 [%complete ~] ~]
  =/  result  (on-agent:started /worker [%fact %contact-import-status-1 !>(status)])
  (expect-eq !>((saved started)) !>((saved +.result)))
++  test-nack-drains
  =/  result  (on-agent:started /import/0v7 [%poke-ack `~])
  (expect-eq !>(~) !>(active.queue:(saved +.result)))
++  test-rejected-drains
  =/  status=(unit status:gw)  `[0v7 ~marnec 0 0 [%rejected ~marnec %invalid] ~]
  =/  result  (on-agent:started /worker [%fact %contact-import-status-1 !>(status)])
  (expect-eq !>(~) !>(active.queue:(saved +.result)))
++  test-cancel-keeps-worker
  =/  result  (on-poke:started %peer-introduction-request-1 !>(`command:pi`[%client [%cancel 0v1]]))
  =/  state  (saved +.result)
  ;:  weld
    (expect-eq !>(`[0v7 ~marnec]) !>(active.queue.state))
    (expect-eq !>(~) !>(waiters:(~(got by jobs.queue.state) ~marnec)))
    (expect-eq !>(~) !>(wake.state))
  ==
++  test-reload-missing-import
  =/  restored  +:(on-load:initial on-save:started)
  =/  result  (on-agent:restored /worker [%fact %contact-import-status-1 !>(*(unit status:gw))])
  (expect-eq !>(~) !>(active.queue:(saved +.result)))
++  test-remote-denied
  =/  host  bowl
  =/  remote  ~(. adapter host(src ~nec))
  ;:  weld
    (expect-fail |.((on-poke:remote %peer-introduction-request-1 request)))
    (expect-fail |.((on-watch:remote /peer-introduction/v1/client/0v1)))
    (expect-eq !>(~) !>((on-peek:remote /x/status)))
  ==
++  test-replies-cannot-be-poked
  (expect-fail |.((on-poke:started %contact-import-reply-1 !>(~))))
++  test-unavailable-worker-recovers
  =/  unavailable  +:(on-agent:initial /worker [%watch-ack `~])
  =/  denied  (on-poke:unavailable %peer-introduction-request-1 request)
  =/  available  +:(on-agent:+.denied /worker [%watch-ack ~])
  =/  retried  (on-poke:available %peer-introduction-request-1 request)
  ;:  weld
    (expect-eq !>(~) !>(jobs.queue:(saved +.denied)))
    (expect-eq !>(~[[%give %fact ~[/peer-introduction/v1/client/0v1] %peer-introduction-reply-1 !>(`reply:pi`[0v1 [%failed %busy]])]]) !>(-.denied))
    (expect-eq !>(`[0v7 ~marnec]) !>(active.queue:(saved +.retried)))
  ==
++  test-timeout-then-late-completion-and-fresh-request
  %+  with-point
    `[0 1 (~(put by *(map @ud [suite=@ud pass=@])) 1 [1 42]) ~ `[%if 1 1]]
  |.
  =/  host  bowl
  =/  app  ~(. started host(now ~2026.11.1..00.01.00))
  =/  expired  (on-arvo:app /timer/(scot %da ~2026.11.1..00.01.00) [%behn %wake ~])
  =/  status=(unit status:gw)  `[0v7 ~marnec 1 0 [%complete ~] ~]
  =/  late  (on-agent:+.expired /worker [%fact %contact-import-status-1 !>(status)])
  =/  req  !<(command:pi request)
  ?>  ?=(%introduce -.request.req)
  =.  request.req  request.req(id 0v2, deadline ~2026.11.1..00.02.00)
  =/  retried  (on-poke:+.late %peer-introduction-request-1 !>(req))
  =/  stale  (on-agent:+.retried /worker [%fact %contact-import-status-1 !>(status)])
  ;:  weld
    (expect !>((lien -.expired |=(card=card:agent:gall ?=([%give %fact * %peer-introduction-reply-1 *] card)))))
    (expect-eq !>(~) !>(-.late))
    (expect-eq !>(~) !>(active.queue:(saved +.late)))
    (expect-eq !>(`[0v8 ~marnec]) !>(active.queue:(saved +.retried)))
    (expect-eq !>(~) !>(-.stale))
    (expect-eq !>((saved +.retried)) !>((saved +.stale)))
  ==
--
