/-  *content-client
/+  wrapper=content-client, helpers=content-client-helpers, default-agent, cr=content-routing, *test
|%
++  bowl
  ^-  bowl:gall
  %*  .  *bowl:gall
    our  ~zod
    src  ~zod
    dap  %example
    sap  /gall/content-routing
    now  ~2026.10.20
  ==
::
++  inner
  ^-  agent:gall
  =|  received=(list content-client-result-1)
  |_  =bowl:gall
  +*  this  .
      def  ~(. (default-agent this %|) bowl)
  ++  on-init  `this
  ++  on-save  !>(received)
  ++  on-load
    |=  old=vase
    `this(received !<((list content-client-result-1) old))
  ++  on-poke
    |=  [=mark =vase]
    [~[(request-1:helpers bowl /test !<(content-client-request-1 vase))] this]
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ?>  ?=([%fact %content-client-result-1 *] sign)
    `this(received [!<(content-client-result-1 q.cage.sign) received])
  ++  on-peek  on-peek:def
  ++  on-arvo  on-arvo:def
  ++  on-watch
    |=  =path
    [~[[%give %fact ~ %noun !>([%watched path])]] this]
  ++  on-leave
    |=  =path
    [~[[%pass /left %agent [our.bowl dap.bowl] %poke %noun !>(path)]] this]
  ++  on-fail  on-fail:def
  --
::
++  ready
  ^-  (quip card:agent:gall agent:gall)
  =/  out  on-init:~(. (agent:wrapper inner) bowl)
  (on-arvo:+.out /~/content-client/dependency [%clay %tire %& (~(put by *rock:tire:clay) %kademlia [%live ~])])
::
++  test-groundwire-callbacks-survive-reload
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request-1`[%scheme %groundwire [%put [%noun 42] ~]]))
  =/  loaded  (on-load:+.started on-save:+.started)
  =/  committed
    (on-poke:+.loaded %scheme-metadata-reply-1 !>(`reply:ms`[/~/content-client/local/0v1 [%committed 3]]))
  =/  replicated
    (on-poke:+.committed %scheme-metadata-reply-1 !>(`reply:ms`[/~/content-client/local/0v1 [%replication 3 ~]]))
  =/  final=saved:wrapper  !<(saved:wrapper on-save:+.replicated)
  =/  remote=bowl:gall  bowl
  ;:  weld
    (expect-eq !>(`(list content-client-result-1)`~[[%replication-scheme %groundwire 3 ~] [%put (digest-cask:cr [%noun 42]) 3]]) inner.final)
    (expect !>(?=(~ local-operations.state.final)))
    (expect !>(?=(~ wires.final)))
    (expect !>((lien -.started |=(c=card:agent:gall ?=([%pass * %agent * %poke %scheme-metadata-command-1 *] c)))))
    (expect-fail |.((on-poke:~(. +.started remote(src ~nec)) %scheme-metadata-reply-1 !>(`reply:ms`[/~/content-client/local/0v1 [%committed 3]]))))
  ==
::
++  test-groundwire-get-reply-and-scry-after-reload
  =/  initialized  ready
  =/  content  (digest-cask:cr [%noun 42])
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request-1`[%scheme %groundwire [%get [%content content]]]))
  =/  loaded  (on-load:+.started on-save:+.started)
  =/  provider=record:sr
    [[%provider [%groundwire ~nec] content 1 ~2027.1.1 [%serve ~[[%scry ~nec /page]]]] 42]
  =/  found
    (on-poke:+.loaded %scheme-record-reply-1 !>(`reply:ss:ms`[/~/content-client/scheme/0v1/0v1 [%done ~ ~ ~ ~[provider] |]]))
  =/  done
    (on-arvo:+.found /~/content-client/scry/0v1 [%ames %sage [~nec /page] [%noun 42]])
  =/  final=saved:wrapper  !<(saved:wrapper on-save:+.done)
  =/  remote=bowl:gall  bowl
  ;:  weld
    (expect-eq !>(`(list content-client-result-1)`~[[%get content [%noun 42] `[%scry ~nec /page]]]) inner.final)
    (expect !>(?=(~ wires.final)))
    (expect !>(?=(~ active.state.final)))
    (expect-fail |.((on-poke:~(. +.loaded remote(src ~nec)) %scheme-record-reply-1 !>(`reply:ss:ms`[/~/content-client/scheme/0v1/0v1 [%done ~ ~ ~ ~[provider] |]]))))
  ==
::
++  test-subscriptions-delegate-to-inner-agent
  =/  initialized  ready
  %-  zing
  %+  turn  `(list path)`~[/events /~/content-client/v1/publications]
  |=  =path
  =/  watched  (on-watch:+.initialized path)
  =/  left  (on-leave:+.watched path)
  ;:  weld
    (expect-eq !>(`(list card:agent:gall)`~[[%give %fact ~ %noun !>([%watched path])]]) !>(-.watched))
    (expect-eq !>(`(list card:agent:gall)`~[[%pass /left %agent [~zod %example] %poke %noun !>(path)]]) !>(-.left))
  ==
::
++  test-operation-scry-and-retired-diagnostics
  =/  initialized  ready
  =/  put
    (on-poke:+.initialized %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
  =/  saved=saved:wrapper  !<(saved:wrapper on-save:+.put)
  =/  operations  (on-peek:+.put /x/~/content-client/v1/operations)
  =/  inventory  (on-peek:+.put /x/~/content-client/v1/inventory)
  =/  content  (digest-cask:cr [%noun 42])
  =/  retained  (~(got by local-content.state.saved) content)
  =/  expected  (~(put by *(map digest [expires=@da page=published-page])) content [expires.retained page.retained])
  ;:  weld
    (expect-eq !>(``noun+!>(local-operations.state.saved)) !>(operations))
    (expect-eq !>(expected) q:(need (need inventory)))
    (expect-eq !>(~) !>((on-peek:+.put /x/~/content-client/v1/publications)))
    (expect-eq !>(~) !>((on-peek:+.put /x/~/content-client/v1/publication/0v1)))
  ==
::
++  test-old-subscriber-does-not-generate-diagnostic-facts
  =/  initialized  ready
  =/  subscribed=bowl:gall  bowl
  =.  sup.subscribed
    (~(put by *bitt:gall) ~[/old] [~zod /~/content-client/v1/publications])
  =/  put
    (on-poke:~(. +.initialized subscribed) %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
  =/  committed
    (on-poke:+.put %content-routing-local-reply-1 !>(`local-reply:cra`[/~/content-client/local/0v1 [%committed 3]]))
  ;:  weld
    (expect !>((levy -.put |=(card=card:agent:gall !?=([%give %fact *] card)))))
    (expect-eq !>(`(list card:agent:gall)`~) !>(-.committed))
  ==
::
++  test-ack-is-not-commit-and-reload-does-not-replay
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
  =/  acked  (on-agent:+.started /~/content-client/local/0v1 [%poke-ack ~])
  =/  before=saved:wrapper  !<(saved:wrapper on-save:+.acked)
  =/  loaded  (on-load:+.acked on-save:+.acked)
  =/  committed
    (on-poke:+.loaded %content-routing-local-reply-1 !>(`local-reply:cra`[/~/content-client/local/0v1 [%committed 3]]))
  =/  after=saved:wrapper  !<(saved:wrapper on-save:+.committed)
  =/  replicated
    (on-poke:+.committed %content-routing-local-reply-1 !>(`local-reply:cra`[/~/content-client/local/0v1 [%replication 3 [%published [0x1 ~ ~ ~]]]]))
  =/  final=saved:wrapper  !<(saved:wrapper on-save:+.replicated)
  ;:  weld
    (expect-eq !>(`(list content-client-result-1)`~) inner.before)
    (expect-eq !>(`(list content-client-result-1)`~[[%put (digest-cask:cr [%noun 42]) 3]]) inner.after)
    (expect-eq !>(1) !>((lent -.loaded)))
    (expect-eq !>(1) !>(~(wyt by wires.after)))
    (expect !>(?=(~ wires.final)))
    (expect !>(?=(~ local-operations.state.final)))
  ==
::
++  test-v1-get-result-is-typed-as-v1
  =/  initialized  ready
  =/  put
    (on-poke:+.initialized %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
  =/  got
    (on-poke:+.put %noun !>(`content-client-request-1`[%get [%content (digest-cask:cr [%noun 42])]]))
  =/  saved=saved:wrapper  !<(saved:wrapper on-save:+.got)
  =/  received=(list content-client-result-1)  !<((list content-client-result-1) inner.saved)
  ?>  ?=(^ received)
  ;:  weld
    (expect !>(?=(%get -.i.received)))
    (expect-eq !>(1) !>(~(wyt by wires.saved)))
  ==
::
++  test-v1-nack-keeps-content-and-completes-once
  =/  initialized  ready
  =/  put
    (on-poke:+.initialized %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
  =/  failed  (on-agent:+.put /~/content-client/local/0v1 [%poke-ack `~])
  =/  late
    (on-poke:+.failed %content-routing-local-reply-1 !>(`local-reply:cra`[/~/content-client/local/0v1 [%committed 3]]))
  =/  saved=saved:wrapper  !<(saved:wrapper on-save:+.late)
  ;:  weld
    (expect-eq !>(`(list content-client-result-1)`~[[%failed %dependency-failed]]) inner.saved)
    (expect-eq !>(1) !>(~(wyt by local-content.state.saved)))
    (expect !>(?=(~ local-operations.state.saved)))
    (expect !>(?=(~ wires.saved)))
  ==
--
