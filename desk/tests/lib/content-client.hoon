/-  *content-client, cra=content-routing-agent
/+  store=content-client, client=content-client-helpers, default-agent, cr=content-routing, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.1)
::
++  inner
  ^-  agent:gall
  =|  received=(list [wire content-client-result])
  |_  =bowl:gall
  +*  this  .
      def   ~(. (default-agent this %|) bowl)
  ++  on-init  `this
  ++  on-save  !>(received)
  ++  on-load
    |=  old=vase
    `this(received !<((list [wire content-client-result]) old))
  ++  on-poke
    |=  [=mark =vase]
    =/  request=content-client-request  !<(content-client-request vase)
    [[(request:client bowl ?:(=(mark %chain) /chain /test) request) ~] this]
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ?>  ?=(%fact -.sign)
    =/  result=content-client-result  !<(content-client-result q.cage.sign)
    =.  received  [[wire result] received]
    ?.  &(=(wire /chain) ?=(%publication -.result))  `this
    ?.  =(%replicated stage.value.result)  `this
    [~[(request:client bowl /test [%get [%content (digest-cask:cr [%noun 42])]])] this]
  ++  on-peek
    |=  =path
    ``noun+!>(received)
  ++  on-arvo  on-arvo:def
  ++  on-watch  on-watch:def
  ++  on-leave  on-leave:def
  ++  on-fail  on-fail:def
  --
::
++  reserve
  |=  app=agent:gall
  ^-  (quip card:agent:gall agent:gall)
  =/  first
    (on-poke:app %publication-ownership !>(`ownership-notice`[/~/content-client/publication/1 [[%example 0v1] 1] ~]))
  (on-poke:+.first %publication-ownership !>(`ownership-notice`[/~/content-client/publication/2 [[%example 0v1] 1] ~]))
::
++  test-progress-keeps-wire-until-terminal-result
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  accepted=saved:store  !<(saved:store on-save:+.started)
  =/  committed  (reserve +.started)
  =/  handed
    (on-poke:+.committed %content-routing-reply !>(`client-reply:cra`[/~/content-client/publication/3 [%accepted `7]]))
  =/  pending=saved:store  !<(saved:store on-save:+.handed)
  =/  reply=client-reply:cra
    [/~/content-client/publication/3 [%done `7 [%published [0x1 (silt ~[0x1]) ~ ~]]]]
  =/  finished  (on-poke:+.handed %content-routing-reply !>(reply))
  =/  final=saved:store  !<(saved:store on-save:+.finished)
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) inner.final)
  =/  repeated  (on-poke:+.finished %content-routing-reply !>(reply))
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by wires.accepted)))
    (expect-eq !>(1) !>(~(wyt by wires.pending)))
    (expect !>(?=(~ wires.final)))
    (expect-eq !>(4) !>((lent received)))
    (expect !>((levy received |=([=wire result=content-client-result] =(wire /test)))))
    (expect-eq on-save:+.finished on-save:+.repeated)
  ==
::
++  test-callback-can-start-another-operation
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %chain !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  committed  (reserve +.started)
  =/  finished
    (on-poke:+.committed %content-routing-reply !>(`client-reply:cra`[/~/content-client/publication/3 [%done `1 [%published [0x1 (silt ~[0x1]) ~ ~]]]]))
  =/  saved=saved:store  !<(saved:store on-save:+.finished)
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) inner.saved)
  ?>  ?=(^ received)
  ;:  weld
    (expect-eq !>(5) !>((lent received)))
    (expect-eq !>(/test) !>(-.i.received))
    (expect !>(?=(%get -.+.i.received)))
    (expect !>(?=(~ wires.saved)))
  ==
::
++  test-pending-callback-survives-load
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  loaded
    (on-load:~(. (agent:store inner) bowl) on-save:+.started)
  =/  committed  (reserve +.loaded)
  =/  finished
    (on-poke:+.committed %content-routing-reply !>(`client-reply:cra`[/~/content-client/publication/3 [%done `1 [%published [0x1 (silt ~[0x1]) ~ ~]]]]))
  =/  saved=saved:store  !<(saved:store on-save:+.finished)
  ;:  weld
    (expect-eq on-save:+.started on-save:+.loaded)
    (expect !>(?=(~ wires.saved)))
    (expect !>(?=(^ (on-peek:+.finished /x/~/content-client/publication/0v1))))
    (expect !>(?=(^ (on-peek:+.finished /x/~/content-client/content/(scot %uv (digest-cask:cr [%noun 42]))))))
  ==
::
++  test-invalid-request-releases-wire
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  rejected
    (on-poke:+.initialized %noun !>(`content-client-request`[%remove 0v99 %delete]))
  =/  saved=saved:store  !<(saved:store on-save:+.rejected)
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) inner.saved)
  ;:  weld
    (expect !>(?=(~ wires.saved)))
    (expect-eq !>(`(list [wire content-client-result])`~[[/test [%failed %unknown]]]) !>(received))
  ==
::
++  test-settings-do-not-produce-callbacks
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  configured
    (on-poke:+.initialized %noun !>(`content-client-request`[%set-config [~s5 ~h6 1.024]]))
  =/  verbose
    (on-poke:+.configured %noun !>(`content-client-request`[%set-verbosity %debug]))
  =/  saved=saved:store  !<(saved:store on-save:+.verbose)
  ;:  weld
    (expect !>(?=(~ wires.saved)))
    (expect !>(?=(~ -.configured)))
    (expect !>(?=(~ -.verbose)))
    (expect-eq !>(`content-client-config`[~s5 ~h6 1.024]) q:(need (need (on-peek:+.verbose /x/~/content-client/settings))))
    (expect-eq !>(`content-client-verbosity`%debug) q:(need (need (on-peek:+.verbose /x/~/content-client/verbosity))))
  ==
--
