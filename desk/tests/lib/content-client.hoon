/-  *content-client, cra=content-routing-agent
/+  store=content-client, diagnostics=content-client-progress, client=content-client-helpers, default-agent, cr=content-routing, *test
|%
++  test-terminal-failure-diagnostics-survive-load
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  committed  (reserve +.started)
  =/  failed
    (on-poke:+.committed %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%failed %revision-conflict]]))
  =/  saved=saved:store  !<(saved:store on-save:+.failed)
  =/  loaded  (on-load:+.failed on-save:+.failed)
  =/  view  (~(got by (snapshot:diagnostics state.saved)) 0v1)
  =/  task=publication-task-progress  (~(got by tasks.view) 3)
  =/  updated
    (on-poke:+.failed %noun !>(`content-client-request`[%update 0v1 [%noun 43] [~ ~ ~]]))
  =/  next=saved:store  !<(saved:store on-save:+.updated)
  =/  stale
    (on-poke:+.updated %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%failed %invalid]]))
  ;:  weld
    (expect-eq !>(%failed) !>(stage.task))
    (expect-eq !>(`%revision-conflict) !>(error.task))
    (expect-eq !>(~) !>(workflow.view))
    (expect-eq !>(~) !>(wake.state.saved))
    (expect-eq !>((on-peek:+.failed /x/~/content-client/v1/publication/0v1)) !>((on-peek:+.loaded /x/~/content-client/v1/publication/0v1)))
    (expect !>((levy ~(val by tasks.state.next) |=(task=publication-task =(2 generation.task)))))
    (expect-eq on-save:+.updated on-save:+.stale)
  ==
::
++  test-diagnostic-snapshots
  =/  initialized  ready
  =/  all  (on-watch:+.initialized /~/content-client/v1/publications)
  =/  missing  (on-watch:+.initialized /~/content-client/v1/publication/0v1)
  =/  peek  (on-peek:+.initialized /x/~/content-client/v1/publications)
  =/  unknown  (mule |.((on-watch:+.initialized /~/content-client/v2/publications)))
  =/  foreign=bowl:gall  bowl
  =.  src.foreign  ~nec
  =/  remote  (mule |.((on-watch:~(. +.initialized foreign) /~/content-client/v1/publications)))
  =/  left  (on-leave:+.initialized /~/content-client/v1/publications)
  ;:  weld
    (expect-eq !>(`(list card:agent:gall)`~[[%give %fact ~ %content-client-progress-1 !>(`content-client-progress`[%publications ~])]]) !>(-.all))
    (expect-eq !>(`(list card:agent:gall)`~[[%give %fact ~ %content-client-progress-1 !>(`content-client-progress`[%publication 0v1 ~])]]) !>(-.missing))
    (expect-eq !>(``[%content-client-progress-1 !>(`content-client-progress`[%publications ~])]) !>(peek))
    (expect !>(?=(%| -.unknown)))
    (expect !>(?=(%| -.remote)))
    (expect !>(?=(~ -.left)))
  ==
::
++  test-diagnostic-transitions
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  accepted=saved:store  !<(saved:store on-save:+.started)
  =/  initial  (~(got by (snapshot:diagnostics state.accepted)) 0v1)
  =/  nacked  (on-agent:+.started /~/content-client/publication/1 [%poke-ack `[leaf+"rejected"]])
  =/  retry=saved:store  !<(saved:store on-save:+.nacked)
  =/  waiting  (~(got by (snapshot:diagnostics state.retry)) 0v1)
  =/  committed  (reserve +.started)
  =/  handed
    (on-poke:+.committed %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%accepted `7]]))
  =/  pending=saved:store  !<(saved:store on-save:+.handed)
  =/  remote  (~(got by (snapshot:diagnostics state.pending)) 0v1)
  =/  finished
    (on-poke:+.handed %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%done `7 [%published [0x1 (silt ~[0x1]) ~ ~]]]]))
  =/  final=saved:store  !<(saved:store on-save:+.finished)
  ;:  weld
    (expect-eq !>(2) !>(~(wyt by tasks.initial)))
    (expect-eq !>(%awaiting-local) !>(stage:(~(got by tasks.initial) 1)))
    (expect-eq !>(%queued) !>(stage:(~(got by tasks.waiting) 1)))
    (expect-eq !>(`(add now:bowl ~s5)) !>(retry-at:(~(got by tasks.waiting) 1)))
    (expect-eq !>(1) !>(~(wyt by tasks.remote)))
    (expect-eq !>(%awaiting-replication) !>(stage:(~(got by tasks.remote) 3)))
    (expect-eq !>(~) !>(tasks:(~(got by (snapshot:diagnostics state.final)) 0v1)))
  ==
::
++  test-diagnostic-change-facts
  =/  initialized  ready
  =/  subscribed=bowl:gall  bowl
  =.  sup.subscribed
    (~(put by (~(put by *bitt:gall) ~[/a] [~zod /~/content-client/v1/publications])) ~[/b] [~zod /~/content-client/v1/publications])
  =/  before=saved:store  !<(saved:store on-save:+.initialized)
  =/  started
    (on-poke:~(. +.initialized subscribed) %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  after=saved:store  !<(saved:store on-save:+.started)
  =/  facts
    (skim -.started |=(card=card:agent:gall ?=([%give %fact * %content-client-progress-1 *] card)))
  ;:  weld
    (expect-eq !>(1) !>((lent facts)))
    (expect-eq !>(facts) !>((changes:diagnostics state.before state.after subscribed)))
    (expect-eq !>(~) !>((changes:diagnostics state.after state.after subscribed)))
    (expect-eq !>(~) !>((changes:diagnostics state.before state.after bowl)))
    (expect-eq !>(~) !>((changes:diagnostics state.after state.after(verbosity %debug) subscribed)))
  ==
::
++  test-diagnostic-single-publication-and-cleanup
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  saved=saved:store  !<(saved:store on-save:+.started)
  =/  subscribed=bowl:gall  bowl
  =.  sup.subscribed
    (~(put by *bitt:gall) ~[/one] [~zod /~/content-client/v1/publication/0v1])
  =/  before=content-client-state  state.saved
  =/  after=content-client-state  before
  ::  a newer local deletion still needs to show an older withdrawal.
  =/  entry=publication:pub  (~(got by entries.ledger.after) 0v1)
  =.  entries.ledger.after
    (~(put by entries.ledger.after) 0v1 entry(generation 2, pending ~, retained ~, phase %deleted))
  =/  old=publication-task  (~(got by tasks.after) 1)
  =.  tasks.after
    (~(put by tasks.after) 1 old(role %retire, status %accepted, resource `[%provider 0v123], call [%routing [%release 0v123]]))
  =/  view  (~(got by (snapshot:diagnostics after)) 0v1)
  =/  facts  (changes:diagnostics before after subscribed)
  ;:  weld
    (expect-eq !>(2) !>(generation.view))
    (expect-eq !>(%deleted) !>(phase.view))
    (expect-eq !>(~) !>(retained.view))
    (expect-eq !>(1) !>(generation:(~(got by tasks.view) 1)))
    (expect-eq !>(%retire) !>(role:(~(got by tasks.view) 1)))
    (expect-eq !>((silt ~[`publication-resource:pub`[%provider 0v123]])) !>(resources:(~(got by tasks.view) 1)))
    (expect-eq !>(`(list card:agent:gall)`~[[%give %fact ~[/~/content-client/v1/publication/0v1] %content-client-progress-1 !>(`content-client-progress`[%publication 0v1 `view])]]) !>(facts))
    (expect-eq !>(~) !>((changes:diagnostics before after subscribed(sup (~(put by *bitt:gall) ~[/other] [~zod /~/content-client/v1/publication/0v2])))))
  ==
::
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.1)
::
++  ready
  ^-  (quip card:agent:gall agent:gall)
  =/  out  on-init:~(. (agent:store inner) bowl)
  (on-arvo:+.out /~/content-client/dependency [%clay %tire %& (~(put by *rock:tire:clay) %kademlia [%live ~])])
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
    (on-poke:app %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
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
    (on-poke:+.unrelated %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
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
    (on-poke:+.out %noun !>(`content-client-request`[%set-verbosity %debug]))
  =/  saved=saved:store  !<(saved:store on-save:+.settings)
  ;:  weld
    (expect-eq !>(%debug) !>(verbosity.state.saved))
    (reject +.settings)
  ==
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
    (on-poke:app %publication-ownership-1 !>(`ownership-notice`[/~/content-client/publication/1 [[%example 0v1] 1] ~]))
  (on-poke:+.first %publication-ownership-1 !>(`ownership-notice`[/~/content-client/publication/2 [[%example 0v1] 1] ~]))
::
++  test-progress-keeps-wire-until-terminal-result
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  accepted=saved:store  !<(saved:store on-save:+.started)
  =/  committed  (reserve +.started)
  =/  handed
    (on-poke:+.committed %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%accepted `7]]))
  =/  pending=saved:store  !<(saved:store on-save:+.handed)
  =/  reply=client-reply:cra
    [/~/content-client/publication/3 [%done `7 [%published [0x1 (silt ~[0x1]) ~ ~]]]]
  =/  finished  (on-poke:+.handed %content-routing-reply-1 !>(reply))
  =/  final=saved:store  !<(saved:store on-save:+.finished)
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) inner.final)
  =/  repeated  (on-poke:+.finished %content-routing-reply-1 !>(reply))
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
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %chain !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  committed  (reserve +.started)
  =/  finished
    (on-poke:+.committed %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%done `1 [%published [0x1 (silt ~[0x1]) ~ ~]]]]))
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
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  loaded
(on-load:~(. (agent:store inner) bowl) on-save:+.started)
  =/  committed  (reserve +.loaded)
  =/  finished
    (on-poke:+.committed %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%done `1 [%published [0x1 (silt ~[0x1]) ~ ~]]]]))
  =/  saved=saved:store  !<(saved:store on-save:+.finished)
  ;:  weld
    (expect-eq on-save:+.started on-save:+.loaded)
    (expect !>(?=(~ wires.saved)))
    (expect !>(?=(^ (on-peek:+.finished /x/~/content-client/publication/0v1))))
    (expect !>(?=(^ (on-peek:+.finished /x/~/content-client/content/(scot %uv (digest-cask:cr [%noun 42]))))))
  ==
::
++  test-invalid-request-releases-wire
  =/  initialized  ready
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
::  an older dependency rejects our versioned mark; gall returns that crash
::  as a nack.  retry keeps the original intent and callback until recovery.
++  test-interface-nack-retries-through-wrapper
  =/  initialized  ready
  =/  started
    (on-poke:+.initialized %noun !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]))
  =/  sent=card:agent:gall
    (need (find-card -.started /~/content-client/publication/1))
  ?>  ?=([%pass * %agent * %poke %publication-control-1 *] sent)
  =/  rejected
    %-  mule
    |.  (on-poke:~(. (default-agent inner %|) bowl) %publication-control-1 +>+>+>.sent)
  ?>  ?=(%| -.rejected)
  =/  nacked  (on-agent:+.started p.sent [%poke-ack `p.rejected])
  =/  pending=saved:store  !<(saved:store on-save:+.nacked)
  =/  task=publication-task  (~(got by tasks.state.pending) 1)
  =/  late=bowl:gall  bowl
  =.  now.late  (add now.late ~s5)
  =/  retried
    (on-arvo:~(. +.nacked late) /~/content-client/publication-wake/(scot %da now.late) [%behn %wake ~])
  =/  committed  (reserve +.retried)
  =/  finished
    (on-poke:+.committed %content-routing-reply-1 !>(`client-reply:cra`[/~/content-client/publication/3 [%done `1 [%published [0x1 (silt ~[0x1]) ~ ~]]]]))
  =/  final=saved:store  !<(saved:store on-save:+.finished)
  =/  received=(list [wire content-client-result])
    !<((list [wire content-client-result]) inner.final)
  ?>  ?=(^ received)
  ;:  weld
    (expect-eq !>(%queued) !>(status.task))
    (expect-eq !>(`now.late) !>(wake.state.pending))
    (expect-eq !>(`/test) !>((~(get by wires.pending) 0v1)))
    (expect-eq !>(`sent) !>((find-card -.retried p.sent)))
    (expect !>(?=(~ wires.final)))
    (expect-eq !>(4) !>((lent received)))
    (expect-eq !>(`[wire content-client-result]`[/test [%publication 0v1 1 %replicated ~]]) !>(i.received))
  ==
::
++  find-card
  |=  [cards=(list card:agent:gall) target=wire]
  ^-  (unit card:agent:gall)
  ?~  cards  ~
  ?:  &(?=(%pass -.i.cards) =(p.i.cards target))  `i.cards
  $(cards t.cards)
::
++  test-settings-do-not-produce-callbacks
  =/  initialized  ready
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
