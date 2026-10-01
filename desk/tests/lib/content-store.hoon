/-  *content-store, cra=content-routing-agent
/+  store=content-store, client=content-store-client, default-agent, cr=content-routing, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.1)
::
++  inner
  ^-  agent:gall
  =|  received=(list [wire content-store-result])
  |_  =bowl:gall
  +*  this  .
      def   ~(. (default-agent this %|) bowl)
  ++  on-init  `this
  ++  on-save  !>(received)
  ++  on-load
    |=  old=vase
    `this(received !<((list [wire content-store-result]) old))
  ++  on-poke
    |=  [=mark =vase]
    =/  request=content-store-request  !<(content-store-request vase)
    [[(request:client bowl ?:(=(mark %chain) /chain /test) request) ~] this]
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ?>  ?=(%fact -.sign)
    =/  result=content-store-result  !<(content-store-result q.cage.sign)
    =.  received  [[wire result] received]
    ?.  &(=(wire /chain) ?=(%put -.result))  `this
    [~[(request:client bowl /test [%get [%content content.value.result]])] this]
  ++  on-peek
    |=  =path
    ``noun+!>(received)
  ++  on-arvo  on-arvo:def
  ++  on-watch  on-watch:def
  ++  on-leave  on-leave:def
  ++  on-fail  on-fail:def
  --
::
++  test-request-and-immediate-reply
  =/  wrapped  (agent:store inner)
  =/  initialized  on-init:~(. wrapped bowl)
  =/  put=content-store-request  [%put [%noun 42] [~ ~] ~]
  =/  published  (on-poke:+.initialized %noun !>(put))
  =/  commands=(list card:agent:gall)  -.published
  =/  got
    (on-poke:+.published %noun !>(`content-store-request`[%get [%content (digest-cask:cr [%noun 42])]]))
  =/  received=(list [wire content-store-result])
    !<((list [wire content-store-result]) q:(need (need (on-peek:+.got /x/inner))))
  ?>  ?=(^ received)
  ;:  weld
    (expect !>(?=(^ commands)))
    (expect !>(?=(~ -.got)))
    (expect !>(?=(^ received)))
    (expect-eq !>(/test) !>(-.i.received))
    (expect !>(?=(%get -.+.i.received)))
  ==
::
++  test-lower-completion-and-cleanup
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %noun !>(`content-store-request`[%put [%noun 42] [~ ~] ~]))
  =/  reply=client-reply:cra
    [/~/content-store/put/provider/0v1/0v1 [%done `7 [%published [0x1 (~(put in *(set @ux)) 0x1) ~ ~]]]]
  =/  finished  (on-poke:+.started %content-routing-reply !>(reply))
  =/  received=(list [wire content-store-result])
    !<((list [wire content-store-result]) q:(need (need (on-peek:+.finished /x/inner))))
  ?>  ?=(^ received)
  =/  result=content-store-result  +.i.received
  ?>  ?=(%put -.result)
  =/  repeated  (on-poke:+.finished %content-routing-reply !>(reply))
  ;:  weld
    (expect-eq !>(/test) !>(-.i.received))
    (expect-eq !>(1) !>((lent received)))
    (expect !>(?=(~ -.finished)))
    (expect-eq !>(on-save:+.finished) !>(on-save:+.repeated))
  ==
::
++  test-rejection-completes
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %noun !>(`content-store-request`[%put [%noun 42] [~ ~] ~]))
  =/  reply=client-reply:cra
    [/~/content-store/put/provider/0v1/0v1 [%failed %revision-conflict]]
  =/  finished  (on-poke:+.started %content-routing-reply !>(reply))
  =/  received=(list [wire content-store-result])
    !<((list [wire content-store-result]) q:(need (need (on-peek:+.finished /x/inner))))
  (expect-eq !>(`(list [wire content-store-result])`~[[/test [%failed %revision-conflict]]]) !>(received))
::
++  test-callback-can-start-another-operation
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %chain !>(`content-store-request`[%put [%noun 42] [~ ~] ~]))
  =/  reply=client-reply:cra
    [/~/content-store/put/provider/0v1/0v1 [%done `1 [%published [0x1 (~(put in *(set @ux)) 0x1) ~ ~]]]]
  =/  finished  (on-poke:+.started %content-routing-reply !>(reply))
  =/  received=(list [wire content-store-result])
    !<((list [wire content-store-result]) q:(need (need (on-peek:+.finished /x/inner))))
  ?>  ?=(^ received)
  ;:  weld
    (expect-eq !>(2) !>((lent received)))
    (expect-eq !>(/test) !>(-.i.received))
    (expect !>(?=(%get -.+.i.received)))
    (expect !>(?=(~ -.finished)))
  ==
::
++  test-round-trip-and-namespace
  =/  wrapped  (agent:store inner)
  =/  initialized  on-init:~(. wrapped bowl)
  =/  put=content-store-request  [%put [%noun 42] [~ ~] ~]
  =/  published  (on-poke:+.initialized %noun !>(put))
  =/  loaded  (on-load:~(. wrapped bowl) on-save:+.published)
  =/  pages
    (on-peek:+.loaded /x/~/content-store/publications)
  =/  content=(unit (unit cage))
    (on-peek:+.loaded /x/~/content-store/content/(scot %uv (digest-cask:cr [%noun 42])))
  ;:  weld
    (expect-eq !>(on-save:+.published) !>(on-save:+.loaded))
    (expect !>(?=(^ pages)))
    (expect-eq !>(42) !>(q.q:(need (need content))))
  ==
--
