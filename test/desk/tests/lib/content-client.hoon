/-  *content-client, cra=content-routing-agent, cda=content-discovery-agent
/+  store=content-client, client=content-client-helpers, default-agent, cr=content-routing, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.1)
::
++  ready
  ^-  (quip card:agent:gall agent:gall)
  =/  out  on-init:~(. (agent:store inner) bowl)
  (on-arvo:+.out /~/content-client/dependency [%clay %tire %& (~(put by *rock:tire:clay) %kademlia [%live ~])])
::
++  callback-access
  |=  [sender=path message=cage]
  ^-  tang
  =/  local  on-init:~(. (agent:store inner) %*(. bowl sap sender))
  =/  other  on-init:~(. (agent:store inner) %*(. bowl sap /gall/other))
  =/  remote  on-init:~(. (agent:store inner) %*(. bowl src ~nec, sap sender))
  ;:  weld
    (expect !>(?=(^ (on-poke:+.other message))))
    (expect-fail |.((on-poke:+.remote message)))
    (expect !>(?=(^ (on-poke:+.local message))))
  ==
::
++  test-callback-identity
  ;:  weld
    %+  callback-access  /gall/content-routing
    [%content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/providers/0v1/0v1 [%failed %dependency-failed]])]
    %+  callback-access  /gall/content-discovery
    [%content-discovery-result-1 !>(`operation-notice:cda`[/~/content-client/search/0v1/0v1 [%failed %dependency-failed]])]
    %+  callback-access  /gall/content-routing
    [%content-routing-local-reply-1 !>(`local-reply:cra`[/~/content-client/local/0v1 [%committed 1]])]
    %+  callback-access  /gall/content-discovery
    [%content-discovery-local-reply-1 !>(`local-reply:cda`[/~/content-client/local/0v1 [%committed 1]])]
  ==
::
++  test-remote-inspection-hidden-and-inner-paths-delegated
  =/  remote  on-init:~(. (agent:store inner) %*(. bowl src ~nec))
  =/  local  on-init:~(. (agent:store inner) bowl)
  ;:  weld
    (expect-eq !>(~) !>((on-peek:+.remote /x/~/content-client/v1/inventory)))
    (expect-eq !>(~) !>((on-peek:+.remote /x/~/content-client/v1/operations)))
    (expect-eq !>(~) !>((on-peek:+.remote /x/~/content-client/settings)))
    (expect !>(?=(^ (on-peek:+.local /x/~/content-client/v1/inventory))))
    (expect !>(?=(^ (on-peek:+.remote /x/example))))
  ==
::
++  test-dependency-subscription
  =/  ready  ready
  =/  out  on-init:~(. (agent:store inner) bowl)
  =/  loaded  (on-load:+.ready on-save:+.ready)
  ;:  weld
    (expect-eq !>(`(list card:agent:gall)`~[[%pass /~/content-client/dependency %arvo %c %tire [~ ~]]]) !>(-.out))
    (expect !>((lien -.loaded |=(card=card:agent:gall =(card [%pass /~/content-client/dependency %arvo %c %tire [~ ~]])))))
  ==
::
++  reject
  |=  app=agent:gall
  ^-  tang
  =/  before=saved:store  !<(saved:store on-save:app)
  =/  rejected
    (on-poke:app %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
  =/  after=saved:store  !<(saved:store on-save:+.rejected)
  ;:  weld
    (expect-eq !>(state.before) !>(state.after))
    (expect !>(?=(~ wires.after)))
    (expect !>(?=(~ -.rejected)))
    (expect-eq !>(~[[/test [%failed %dependency-unavailable]]]) inner.after)
  ==
::
++  test-dependency-lifecycle
  =/  ready  ready
  =/  fresh  on-init:~(. (agent:store inner) bowl)
  =/  missing  (on-arvo:+.fresh /~/content-client/dependency [%clay %tire %& ~])
  =/  held  (on-arvo:+.ready /~/content-client/dependency [%clay %tire %| %zest %kademlia %held])
  =/  dead  (on-arvo:+.ready /~/content-client/dependency [%clay %tire %| %zest %kademlia %dead])
  =/  loaded  (on-load:+.ready on-save:+.ready)
  =/  live  (on-arvo:+.held /~/content-client/dependency [%clay %tire %| %zest %kademlia %live])
  =/  unrelated  (on-arvo:+.live /~/content-client/dependency [%clay %tire %| %zest %base %dead])
  =/  started
    (on-poke:+.unrelated %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
  ;:  weld
    (reject +.fresh)
    (reject +.missing)
    (reject +.held)
    (reject +.dead)
    (reject +.loaded)
    (expect !>(?=(^ -.started)))
  ==
::
++  test-unavailable-dependency-and-settings
  =/  out  on-init:~(. (agent:store inner) bowl)
  =/  settings
    (on-poke:+.out %noun !>(`content-client-request-1`[%set-verbosity %debug]))
  =/  saved=saved:store  !<(saved:store on-save:+.settings)
  ;:  weld
    (expect-eq !>(%debug) !>(verbosity.state.saved))
    (reject +.settings)
  ==
::
++  inner
  ^-  agent:gall
  =|  received=(list [wire content-client-result-1])
  |_  =bowl:gall
  +*  this  .
      def   ~(. (default-agent this %|) bowl)
  ++  on-init  `this
  ++  on-save  !>(received)
  ++  on-load
    |=  old=vase
    `this(received !<((list [wire content-client-result-1]) old))
  ++  on-poke
    |=  [=mark =vase]
    =/  request=content-client-request-1  !<(content-client-request-1 vase)
    [[(request-1:client bowl ?:(=(mark %chain) /chain /test) request) ~] this]
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ?>  ?=(%fact -.sign)
    =/  result=content-client-result-1  !<(content-client-result-1 q.cage.sign)
    =.  received  [[wire result] received]
    `this
  ++  on-peek
    |=  =path
    ``noun+!>(received)
  ++  on-arvo  on-arvo:def
  ++  on-watch  on-watch:def
  ++  on-leave  on-leave:def
  ++  on-fail  on-fail:def
  --
::
++  test-settings-do-not-produce-callbacks
  =/  initialized  ready
  =/  configured
    (on-poke:+.initialized %noun !>(`content-client-request-1`[%set-config [~s5 ~h6 1.024]]))
  =/  verbose
    (on-poke:+.configured %noun !>(`content-client-request-1`[%set-verbosity %debug]))
  =/  saved=saved:store  !<(saved:store on-save:+.verbose)
  ;:  weld
    (expect !>(?=(~ wires.saved)))
    (expect !>(?=(~ -.configured)))
    (expect !>(?=(~ -.verbose)))
    (expect-eq !>(`content-client-config`[~s5 ~h6 1.024]) q:(need (need (on-peek:+.verbose /x/~/content-client/settings))))
    (expect-eq !>(`content-client-verbosity`%debug) q:(need (need (on-peek:+.verbose /x/~/content-client/verbosity))))
  ==
--
