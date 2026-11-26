/-  ka=kademlia-agent, cr=content-routing-agent, cd=content-discovery-agent
/-  rb=record-budget
/+  *test, *test-jael
/=  kad  /app/kademlia
/=  routing  /app/content-routing
/=  discovery  /app/content-discovery
|%
++  bowl
  |=  [app=@tas source=@p]
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src source, dap app, sap /gall/kademlia, now ~2026.10.1)
::
++  boundary
  |=  [app=agent:gall name=@tas command=cage paths=(list path)]
  ^-  tang
  =/  remote  on-init:~(. app (bowl name ~nec))
  =/  local  on-init:~(. app (bowl name ~zod))
  ;:  weld
    (expect-fail |.((on-poke:+.remote command)))
    (expect-fail |.((on-poke:+.remote %verb !>(%loud))))
    (expect-fail |.((on-poke:+.remote %dbug !>([%bowl ~]))))
    (expect-fail |.((on-watch:+.remote /verb/events)))
    (expect-fail |.((on-watch:+.remote /verb/events-plus)))
    (expect-fail |.((on-watch:+.remote /arbitrary)))
    (expect !>(?=(^ (on-poke:+.local command))))
    (expect !>(?=(^ (on-poke:+.local %verb !>(%loud)))))
    (expect !>(?=(^ (on-watch:+.local /verb/events-plus))))
    (expect-eq !>(~) !>((on-peek:+.remote /x/dbug/state)))
    (expect-eq !>(~) !>((on-peek:+.remote /x/dbug/subscriptions)))
    (expect-eq !>(~) !>((on-peek:+.remote /u/dbug)))
    %+  roll  paths
    |=  [path=path out=tang]
    ;:  weld
      out
      (expect-eq !>(~) !>((on-peek:+.remote path)))
      (expect !>(?=(^ (on-peek:+.local path))))
    ==
  ==
::
++  test-kademlia-boundary
  %-  with-jael
  |.
  %+  boundary  kad
  :*  %kademlia
      [%kademlia-command !>(`command:ka`[%set-verbosity %debug])]
      ~[/x/summary /x/table /x/seeds /x/settings /x/delivery /x/verbosity /x/admin/v1/summary]
  ==
::
++  test-routing-boundary
  %-  with-jael
  |.
  %+  boundary  routing
  :*  %content-routing
      [%content-routing-command !>(`content-command:cr`[%set-verbosity %debug])]
      ~[/x/settings /x/delivery /x/verbosity /x/records/0x1 /x/admin/v1/summary /x/schemes/v1/recheck /x/admin/v1/scheme/example/replicas/start/50]
  ==
::
++  test-record-budget-policy-is-local-only
  %-  with-jael
  |.
  =/  a  on-init:~(. routing (bowl %content-routing ~nec))
  =/  b  on-init:~(. discovery (bowl %content-discovery ~nec))
  =/  c  on-init:~(. kad (bowl %kademlia ~nec))
  ;:  weld
    (expect-fail |.((on-poke:+.a %scheme-record-budget-1 !>(`command:rb`[%test ~]))))
    (expect-fail |.((on-poke:+.b %scheme-record-budget-1 !>(`command:rb`[%test ~]))))
    (expect-eq !>(~) !>((on-peek:+.a /x/schemes/v1/budgets)))
    (expect-eq !>(~) !>((on-peek:+.b /x/schemes/v1/budgets)))
    (expect-fail |.((on-poke:+.c %scheme-record-budget-1 !>(`command:rb`[%test ~]))))
    (expect-eq !>(~) !>((on-peek:+.c /x/schemes/v1/budgets)))
    (expect-eq !>(~) !>((on-peek:+.c /x/admin/v1/verification-usage)))
    (expect-eq !>(~) !>((on-peek:+.a /x/admin/v1/scheme/test/budget)))
  ==
::
++  test-discovery-boundary
  %-  with-jael
  |.
  %+  boundary  discovery
  :*  %content-discovery
      [%content-discovery-command !>(`discovery-command:cd`[%set-verbosity %debug])]
      ~[/x/settings /x/delivery /x/verbosity /x/admin/v1/summary /x/schemes/v1/recheck /x/admin/v1/scheme/example/replicas/start/50]
  ==
::
++  test-peer-protocols-still-public
  %-  with-jael
  |.
  =/  a  on-init:~(. kad (bowl %kademlia ~nec))
  =/  b  on-init:~(. routing (bowl %content-routing ~nec))
  =/  c  on-init:~(. discovery (bowl %content-discovery ~nec))
  ;:  weld
    (expect-fail |.((on-poke:+.b %scheme-recheck-1 !>([%urbit [%all ~] %normal]))))
    (expect-fail |.((on-poke:+.c %scheme-recheck-1 !>([%urbit [%all ~] %normal]))))
    (expect !>(?=(^ (on-poke:+.a %kademlia-message-3 !>(`peer-message:ka`[%find-node %kademlia-v3 %urbit & 0v1 0x1])))))
    (expect !>(?=(^ (on-poke:+.b %content-routing-message !>(`content-message:cr`[%scheme-v1 %content-routing-v2 [%query 0v1 [%providers %urbit 0v1]]])))))
    (expect !>(?=(^ (on-poke:+.c %content-discovery-message !>(`discovery-message:cd`[%scheme-v1 %content-discovery-v2 [%query 0v1 [%topic %urbit /test]]])))))
  ==
::
++  test-lookup-callback-source
  %-  with-jael
  |.
  =/  notice  !>(`lookup-notice:ka`[/operation/0v1 [0x1 ~]])
  =/  other  %*(. (bowl %content-routing ~zod) sap /gall/other)
  =/  a  on-init:~(. routing other)
  =/  b  on-init:~(. discovery other(dap %content-discovery))
  =/  remote-a  on-init:~(. routing other(src ~nec))
  =/  remote-b  on-init:~(. discovery other(src ~nec, dap %content-discovery))
  ;:  weld
    (expect !>(?=(^ (on-poke:+.a %kademlia-result notice))))
    (expect !>(?=(^ (on-poke:+.b %kademlia-result notice))))
    (expect-fail |.((on-poke:+.remote-a %kademlia-result notice)))
    (expect-fail |.((on-poke:+.remote-b %kademlia-result notice)))
  ==
::
++  test-reload-revokes-old-remote-watches
  %-  with-jael
  |.
  =/  clock  (bowl %kademlia ~zod)
  =.  sup.clock
    %-  my
    :~  [~[/remote] ~nec /verb/events-plus]
        [~[/local] ~zod /verb/events-plus]
    ==
  =/  initial  on-init:~(. kad clock)
  =/  loaded  (on-load:+.initial on-save:+.initial)
  =/  kicks
    (skim -.loaded |=(card=card:agent:gall ?=([%give %kick *] card)))
  (expect-eq !>(`(list card:agent:gall)`~[[%give %kick ~[/verb/events-plus] `~nec]]) !>(kicks))
--
