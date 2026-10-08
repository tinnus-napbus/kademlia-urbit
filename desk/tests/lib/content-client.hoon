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
  =/  put=content-client-request  [%put [%noun 42] [~ ~] ~]
  =/  published  (on-poke:+.initialized %noun !>(put))
  =/  commands=(list card:agent:gall)  -.published
  =/  got
    (on-poke:+.published %noun !>(`content-client-request`[%get [%content (digest-cask:cr [%noun 42])]]))
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) q:(need (need (on-peek:+.got /x/inner))))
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
    (on-poke:+.initialized %noun !>(`content-client-request`[%put [%noun 42] [~ ~] ~]))
  =/  reply=client-reply:cra
    [/~/content-client/put/provider/0v1/0v1 [%done `7 [%published [0x1 (~(put in *(set @ux)) 0x1) ~ ~]]]]
  =/  finished  (on-poke:+.started %content-routing-reply !>(reply))
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) q:(need (need (on-peek:+.finished /x/inner))))
  ?>  ?=(^ received)
  =/  result=content-client-result  +.i.received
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
    (on-poke:+.initialized %noun !>(`content-client-request`[%put [%noun 42] [~ ~] ~]))
  =/  reply=client-reply:cra
    [/~/content-client/put/provider/0v1/0v1 [%failed %revision-conflict]]
  =/  finished  (on-poke:+.started %content-routing-reply !>(reply))
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) q:(need (need (on-peek:+.finished /x/inner))))
  (expect-eq !>(`(list [wire content-client-result])`~[[/test [%failed %revision-conflict]]]) !>(received))
::
++  test-callback-can-start-another-operation
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %chain !>(`content-client-request`[%put [%noun 42] [~ ~] ~]))
  =/  reply=client-reply:cra
    [/~/content-client/put/provider/0v1/0v1 [%done `1 [%published [0x1 (~(put in *(set @ux)) 0x1) ~ ~]]]]
  =/  finished  (on-poke:+.started %content-routing-reply !>(reply))
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) q:(need (need (on-peek:+.finished /x/inner))))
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
  =/  put=content-client-request  [%put [%noun 42] [~ ~] ~]
  =/  published  (on-poke:+.initialized %noun !>(put))
  =/  loaded  (on-load:~(. wrapped bowl) on-save:+.published)
  =/  pages
    (on-peek:+.loaded /x/~/content-client/publications)
  =/  content=(unit (unit cage))
    (on-peek:+.loaded /x/~/content-client/content/(scot %uv (digest-cask:cr [%noun 42])))
  ;:  weld
    (expect-eq !>(on-save:+.published) !>(on-save:+.loaded))
    (expect !>(?=(^ pages)))
    (expect-eq !>(42) !>(q.q:(need (need content))))
  ==
::
++  test-pending-callback-survives-load
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%put [%noun 42] [~ ~] ~]))
  =/  loaded
    (on-load:~(. (agent:store inner) bowl) on-save:+.started)
  =/  reply=client-reply:cra
    [/~/content-client/put/provider/0v1/0v1 [%done `7 [%published [0x1 (~(put in *(set @ux)) 0x1) ~ ~]]]]
  =/  finished  (on-poke:+.loaded %content-routing-reply !>(reply))
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) q:(need (need (on-peek:+.finished /x/inner))))
  ?>  ?=(^ received)
  ;:  weld
    (expect-eq !>(1) !>((lent received)))
    (expect-eq !>(/test) !>(-.i.received))
    (expect !>(?=(%put -.+.i.received)))
    (expect !>(?=(~ (on-peek:+.finished /x/~/content-client/operation/0v1))))
  ==
::
++  test-settings-do-not-produce-callbacks
  =/  initialized  on-init:~(. (agent:store inner) bowl)
  =/  configured
    (on-poke:+.initialized %noun !>(`content-client-request`[%set-config [~s5 ~h6 1.024]]))
  =/  verbose
    (on-poke:+.configured %noun !>(`content-client-request`[%set-verbosity %debug]))
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) q:(need (need (on-peek:+.verbose /x/inner))))
  ;:  weld
    (expect !>(?=(~ received)))
    (expect !>(?=(~ -.configured)))
    (expect !>(?=(~ -.verbose)))
    (expect-eq !>(`content-client-config`[~s5 ~h6 1.024]) q:(need (need (on-peek:+.verbose /x/~/content-client/settings))))
    (expect-eq !>(`content-client-verbosity`%debug) q:(need (need (on-peek:+.verbose /x/~/content-client/verbosity))))
  ==
--
