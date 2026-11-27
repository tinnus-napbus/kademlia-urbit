/-  ms=scheme-metadata-service, sc=scheme-coordinator, cs=content-scheme
/+  *test
/=  fixtures  /tests/lib/scheme-metadata-service
/=  routing  /app/content-routing
/=  discovery  /app/content-discovery
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, now ~2026.1.1, sap /gall/browser)
::
++  test-remote-cannot-mutate-or-inspect-routing-metadata
  =/  host=bowl:gall  bowl
  =/  app  ~(. routing host(src ~nec, dap %content-routing))
  =/  command=command:ms  [/reply [%groundwire [%read-name %gemtext /index]]]
  ;:  weld
    (expect-fail |.((on-poke:app %scheme-metadata-command-1 !>(command))))
    (expect-eq !>(~) !>((on-peek:app /x/metadata/v1)))
  ==
::
++  test-remote-cannot-mutate-or-inspect-discovery-metadata
  =/  host=bowl:gall  bowl
  =/  app  ~(. discovery host(src ~nec, dap %content-discovery))
  =/  command=command:ms  [/reply [%groundwire [%read-topic /foo]]]
  ;:  weld
    (expect-fail |.((on-poke:app %scheme-metadata-command-1 !>(command))))
    (expect-eq !>(~) !>((on-peek:app /x/metadata/v1)))
  ==
::
++  test-unregistered-routing-reports-unsupported-to-caller
  =/  host=bowl:gall  bowl
  =/  app  ~(. routing host(dap %content-routing))
  =/  synced  (on-agent:app /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[1 [1 ~]])])
  =/  app  +.synced
  =/  command=command:ms  [/caller [%groundwire [%read-name %gemtext /index]]]
  =/  out  (on-poke:app %scheme-metadata-command-1 !>(command))
  =/  card
    %+  snag  0
    (skim -.out |=(c=card:agent:gall ?=([%pass * %agent * %poke %scheme-metadata-reply-1 *] c)))
  ?>  ?=([%pass * %agent * %poke %scheme-metadata-reply-1 *] card)
  ;:  weld
    (expect-eq !>([~zod %browser]) !>(+>+<.card))
    (expect-eq !>(`reply:ms`[/caller [%failed %unsupported]]) !>(!<(reply:ms +>+>+>.card)))
  ==
::
++  test-unregistered-discovery-reports-unsupported-to-caller
  =/  host=bowl:gall  bowl
  =/  app  ~(. discovery host(dap %content-discovery))
  =/  synced  (on-agent:app /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[1 [1 ~]])])
  =/  app  +.synced
  =/  command=command:ms  [/caller [%groundwire [%read-topic /foo]]]
  =/  out  (on-poke:app %scheme-metadata-command-1 !>(command))
  =/  card
    %+  snag  0
    (skim -.out |=(c=card:agent:gall ?=([%pass * %agent * %poke %scheme-metadata-reply-1 *] c)))
  ?>  ?=([%pass * %agent * %poke %scheme-metadata-reply-1 *] card)
  ;:  weld
    (expect-eq !>([~zod %browser]) !>(+>+<.card))
    (expect-eq !>(`reply:ms`[/caller [%failed %unsupported]]) !>(!<(reply:ms +>+>+>.card)))
  ==
::
++  test-routing-commits-and-reload-retains-outstanding-work
  %^  with-groundwire:fixtures  &
    [%bundle [%contact-bundle-1 ~zod ~ `~zod]]
  |.
  =/  host=bowl:gall  bowl
  =/  initialized  on-init:~(. routing host(dap %content-routing))
  =/  app  +.initialized
  =/  snapshot=snapshot:sc
    [1 [1 (~(put by *(map scheme:cs registration:cs)) %groundwire [1 `%groundwire-verifier & ~])]]
  =/  registered  (on-agent:app /scheme-registry [%fact %scheme-registry-1 !>(snapshot)])
  =/  command=command:ms
    [/caller [%groundwire [%write-name %gemtext /index [%set [%cas 0] ~ [%content 0v42]]]]]
  =/  committed  (on-poke:+.registered %scheme-metadata-command-1 !>(command))
  =/  saved  on-save:+.committed
  =/  loaded  (on-load:+.committed saved)
  =/  peek  (need (need (on-peek:+.loaded /x/metadata/v1)))
  =/  state=state:ms  !<(state:ms q.peek)
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by names.metadata.state)))
    (expect-eq !>(1) !>(~(wyt by tasks.state)))
    (expect-eq !>(1) !>(~(wyt by origins.state)))
    (expect !>((lien -.loaded |=(card=card:agent:gall ?=([%pass [%scheme-metadata @ ~] %arvo %b %wait @] card)))))
  ==
--
