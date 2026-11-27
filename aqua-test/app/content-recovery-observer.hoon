::  event-driven, guest-local checks of real shared-agent delivery state.
/-  cra=content-routing-agent, cda=content-discovery-agent, bp=bounded-poke
/-  vb=verb
/+  default-agent, delivery=bounded-poke
|%
+$  target  ?(%content-routing %content-discovery)
+$  snapshot
  [saved=* active=@ud pending=@ud callbacks=@ud clean=? outbound=delivery-state:bp]
++  inspect
  |=  [=bowl:gall agent=target]
  ^-  snapshot
  =/  saved=vase
    .^(vase %gx /(scot %p our.bowl)/[agent]/(scot %da now.bowl)/dbug/state/noun)
  ?:  =(%content-routing agent)
    =/  state=content-state:cra  state:!<(content-saved-state:cra saved)
    :*  q.saved
        ~(wyt by active.state)
        pending-count.scheme.state
        ~(wyt by callbacks.state)
        ?&  =(pending-count.scheme.state ~(wyt by pending.scheme.state))
            ?=(~ completed.state)
            ?=(~ managed.state)
            ?=(~ local-revisions.state)
            ?=(~ operations.scheme.state)
            ?=(~ jobs.scheme.state)
        ==
        outbound.state
    ==
  =/  state=discovery-state:cda  state:!<(discovery-saved-state:cda saved)
  :*  q.saved
      ~(wyt by active.state)
      pending-count.scheme.state
      ~(wyt by callbacks.state)
      ?&  =(pending-count.scheme.state ~(wyt by pending.scheme.state))
          ?=(~ completed.state)
          ?=(~ managed.state)
          ?=(~ local-revisions.state)
          ?=(~ operations.scheme.state)
          ?=(~ jobs.scheme.state)
          ?=(~ batches.state)
          ?=(~ task-owner.state)
          ?=(~ completed-public.state)
      ==
      outbound.state
  ==
--
=|  watching=(unit target)
=|  checkpoint=(unit *)
=|  reloaded=?
=|  draining=?(%idle %armed %waiting)
|%
+$  state-v1  [%1 value=[watching=(unit target) checkpoint=(unit *) reloaded=? draining=?(%idle %armed %waiting)]]
+$  versioned-state
  $%  state-v1
  ==
--
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init  `this
++  on-save  !>(`state-v1`[%1 [watching checkpoint reloaded draining]])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  =/  saved  value.version
  `this(watching watching.saved, checkpoint checkpoint.saved, reloaded reloaded.saved, draining draining.saved)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  =/  command
    ;;(?([%watch agent=target] [%stopped agent=target] [%check active=@ud] [%drain ~] [%await-drain ~]) q.vase)
  ?:  ?=(?(%drain %await-drain) -.command)
    ?>  ?=(^ watching)
    ?>  reloaded
    =/  current=snapshot  (inspect bowl u.watching)
    ?>  &(=(active.current 0) =(pending.current 0) =(callbacks.current 0) clean.current)
    ::  arm before revival, but defer completion output until the thread awaits
    ::  it. the second snapshot catches drainage during the revival handshake.
    ?:  ?=(%drain -.command)
      [~[[%pass /armed %arvo %d %flog %text "recovery {(trip u.watching)} drain armed"]] this(draining %armed)]
    ?>  =(%armed draining)
    ?.  ?=(~ peers.outbound.current)  `this(draining %waiting)
    [~[[%pass /drained %arvo %d %flog %text "recovery {(trip u.watching)} drained"]] this(draining %idle)]
  ?:  ?=(%stopped -.command)
    ?>  (~(has in .^((set [@tas ?]) %ge /(scot %p our.bowl)/kademlia/(scot %da now.bowl)/$)) [agent.command |])
    [~[[%pass /stopped %arvo %d %flog %text "recovery {(trip agent.command)} stopped"]] this]
  ?:  ?=(%watch -.command)
    :_  this(watching `agent.command, checkpoint ~, reloaded |, draining %idle)
    :-  [%pass /telemetry/[agent.command] %agent [our.bowl agent.command] %watch /verb/events-plus]
    ?~  watching  ~
    ~[[%pass /telemetry/[u.watching] %agent [our.bowl u.watching] %leave ~]]
  ?>  ?=(^ watching)
  ?>  reloaded
  =/  current=snapshot  (inspect bowl u.watching)
  ?>  &(=(active.current 0) =(pending.current 0) =(callbacks.current 0) clean.current)
  =/  summary=delivery-summary:bp  ~(summary delivery [now.bowl outbound.current])
  ?>  =(active.command active.summary)
  ?>  =(queued-requests.summary 0)
  ?>  =(queued-responses.summary 0)
  [~[[%pass /checked %arvo %d %flog %text "recovery {(trip u.watching)} checked {(scow %ud active.command)}"]] this]
++  on-agent
  |=  [=wire =sign:agent:gall]
  ?>  ?=(^ watching)
  ?.  =(wire /telemetry/[u.watching])  `this
  ?:  ?=(%watch-ack -.sign)
    ?>  ?=(~ p.sign)
    [~[[%pass /ready %arvo %d %flog %text "recovery {(trip u.watching)} ready"]] this]
  ?>  ?=([%fact %verb-event-plus *] sign)
  =/  event=event-plus:vb  !<(event-plus:vb q.cage.sign)
  ?:  =(%waiting draining)
    =/  current=snapshot  (inspect bowl u.watching)
    ?.  ?=(~ peers.outbound.current)  `this
    ?>  &(=(active.current 0) =(pending.current 0) =(callbacks.current 0) clean.current)
    [~[[%pass /drained %arvo %d %flog %text "recovery {(trip u.watching)} drained"]] this(draining %idle)]
  ?:  ?=(%on-load -.cause.event)
    ?>  ?=(^ checkpoint)
    ?>  !reloaded
    ?>  =(u.checkpoint saved:(inspect bowl u.watching))
    ::  on-load may renew maintenance timers, but must not replay deliveries.
    ?>  %+  levy  effects.event
        |=(effect=effect:vb !?=([%poke [%delivery *] *] effect))
    [~[[%pass /reloaded %arvo %d %flog %text "recovery {(trip u.watching)} reloaded"]] this(reloaded &)]
  ?^  checkpoint  `this
  ?.  ?=([%on-poke %kademlia-result *] cause.event)  `this
  =/  current=snapshot  (inspect bowl u.watching)
  ?.  =(pending.current 2)  `this
  ?>  =(active.current 2)
  ?>  =(callbacks.current 2)
  =/  summary=delivery-summary:bp  ~(summary delivery [now.bowl outbound.current])
  ?>  =(active.summary 1)
  ?>  =(queued-requests.summary 1)
  [~[[%pass /pending %arvo %d %flog %text "recovery {(trip u.watching)} pending"]] this(checkpoint `saved.current)]
++  on-peek   on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
