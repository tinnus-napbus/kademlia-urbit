::  content publication and retrieval inside the consuming agent.
/-  *content-client, cra=content-routing-agent, cda=content-discovery-agent
/+  engine=content-client-engine
/+  local=content-client-local
/+  streaming=content-client-stream
|%
+$  card  card:agent:gall
+$  context
  $:  inner=agent:gall
      state=content-client-state
      next=@uv
      wires=(map @uv wire)
      available=?
  ==
+$  state-v1
  [%1 state=content-client-state next=@uv wires=(map @uv wire) inner=vase]
+$  versioned-state
  $%  state-v1
  ==
+$  saved  state-v1
+$  event
  $%  [%inner cards=(list card)]
      [%store effects=(list effect:engine)]
  ==
::
++  agent
  |=  inner=agent:gall
  ^-  agent:gall
  =/  runtime=context
    [inner initial:engine 0v1 ~ |]
  |_  =bowl:gall
  +*  this  .
      app   ~(. inner.runtime bowl)
      work  ~(. engine [state.runtime bowl])
  ++  on-init
    ^-  (quip card _this)
    =^  raw  inner.runtime  on-init:app
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [[[%pass /~/content-client/dependency %arvo %c %tire [~ ~]] cards] this]
  ++  on-save
    !>(`saved`[%1 state.runtime next.runtime wires.runtime on-save:app])
  ++  on-load
    |=  old=vase
    ^-  (quip card _this)
    =/  loaded  !<(versioned-state old)
    =/  restored=state-v1
      ?-  -.loaded
        %1  loaded
      ==
    =.  state.runtime  state.restored
    =.  next.runtime  next.restored
    =.  wires.runtime  wires.restored
    =.  available.runtime  |
    =^  raw  inner.runtime  (on-load:app inner.restored)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [[[%pass /~/content-client/dependency %arvo %c %tire [~ ~]] cards] this]
  ++  on-poke
    |=  [=mark =vase]
    ^-  (quip card _this)
    ?:  ?=(?(%content-routing-reply-1 %content-discovery-result-1 %content-routing-local-reply-1 %content-discovery-local-reply-1 %scheme-metadata-reply-1 %scheme-record-reply-1 %scheme-provider-update-1) mark)
      =^  cards  runtime  (~(reply handler runtime) bowl mark vase)
      [cards this]
    =^  raw  inner.runtime  (on-poke:app mark vase)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [cards this]
  ++  on-watch
    |=  =path
    ^-  (quip card _this)
    =^  raw  inner.runtime  (on-watch:app path)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [cards this]
  ++  on-leave
    |=  =path
    ^-  (quip card _this)
    =^  raw  inner.runtime  (on-leave:app path)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [cards this]
  ++  on-peek
    |=  =path
    ^-  (unit (unit cage))
    ?:  &(?=([%x %126 %content-client *] path) !=(src.bowl our.bowl))
      ~
    ?:  =(path /x/~/content-client/v1/inventory)
      ``noun+!>((~(run by local-content.state.runtime) |=(entry=local-content [expires.entry page.entry])))
    ?:  =(path /x/~/content-client/v1/operations)
      ``noun+!>(local-operations.state.runtime)
    ?:  ?=([%x %126 %content-client %v1 *] path)  ~
    ?:  ?=([%x %126 %content-client *] path)
      (peek:work [%x t.t.t.path])
    (on-peek:app path)
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ^-  (quip card _this)
    ?:  ?=([%126 %content-client *] wire)
      =^  effects  state.runtime  (agent-sign:work t.t.wire sign)
      =^  cards  runtime  (~(run handler runtime) bowl ~[[%store effects]])
      [cards this]
    =^  raw  inner.runtime  (on-agent:app wire sign)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [cards this]
  ++  on-arvo
    |=  [=wire =sign-arvo]
    ^-  (quip card _this)
    ?:  =(wire /~/content-client/dependency)
      ?>  ?=([%clay %tire *] sign-arvo)
      ?-    -.p.sign-arvo
          %&
        =/  status  (~(get by p.p.sign-arvo) %kademlia)
        `this(available.runtime ?~(status | =(%live zest.u.status)))
      ::
          %|
        ?.  ?=([%zest %kademlia *] p.p.sign-arvo)  `this
        `this(available.runtime =(%live zest.p.p.sign-arvo))
      ==
    ?:  ?=([%126 %content-client *] wire)
      =^  effects  state.runtime  (arvo-sign:work t.t.wire sign-arvo)
      =^  cards  runtime  (~(run handler runtime) bowl ~[[%store effects]])
      [cards this]
    =^  raw  inner.runtime  (on-arvo:app wire sign-arvo)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [cards this]
  ++  on-fail
    |=  [=term =tang]
    ^-  (quip card _this)
    =^  raw  inner.runtime  (on-fail:app term tang)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [cards this]
  --
::
++  handler
  |_  runtime=context
  ::  consume client requests and completion effects before returning real cards.
  ++  run
    |=  [=bowl:gall events=(list event)]
    ^-  [(list card) context]
    =/  out=(list card)  ~
    |-
    ?~  events  [(flop out) runtime]
    =/  current=event  i.events
    ?:  ?=(%inner -.current)
      ?~  cards.current  $(events t.events)
      =/  card=card  i.cards.current
      =.  events  [current(cards t.cards.current) t.events]
      ?.  ?=([%pass * %agent * %poke %content-client-request-1 *] card)
        $(out [card out])
      ?.  =(+>+<.card [our.bowl dap.bowl])
        $(out [card out])
      =/  request=content-client-request-1  !<(content-client-request-1 +>+>+>.card)
      =/  settings=?  ?=(?(%set-config %set-verbosity) -.request)
      =/  id=@uv  next.runtime
      =.  next.runtime  (end 6 +(id))
      ?>  !(~(has by wires.runtime) id)
      =?  wires.runtime  !settings
        (~(put by wires.runtime) id p.card)
      =^  effects  state.runtime
        ?:  &(!available.runtime !settings)
          [~[[%complete-1 id [%failed %dependency-unavailable]]] state.runtime]
        (~(request engine [state.runtime bowl]) id request)
      $(events [[%store effects] events])
    ?~  effects.current  $(events t.events)
    =/  effect=effect:engine  i.effects.current
    =.  events  [current(effects t.effects.current) t.events]
    ?:  ?=(?(%complete-1 %notify-1) -.effect)
      =/  wire=(unit wire)  (~(get by wires.runtime) id.effect)
      ?~  wire  $(events events)
      =?  wires.runtime  ?=(%complete-1 -.effect)
        (~(del by wires.runtime) id.effect)
      =^  raw  inner.runtime
        (on-agent:~(. inner.runtime bowl) u.wire [%fact %content-client-result-1 !>(result.effect)])
      $(events [[%inner raw] events])
    ::  reserve only the wrapper's outbound wires, never the client's cards.
    =/  card=card
      ?:  ?=(%pass -.effect)
        effect(p (weld /~/content-client p.effect))
      effect
    $(out [card out])
  ::
  ++  reply
    |=  [=bowl:gall =mark =vase]
    ^-  [(list card) context]
    ?:  =(%scheme-provider-update-1 mark)
      ?>  =(src.bowl our.bowl)
      =/  notice=provider-update:ss:ms  !<(provider-update:ss:ms vase)
      ?.  ?=([%126 %content-client %scheme @ @ ~] reply-path.notice)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      =^  effects  state.runtime
        (~(update streaming [state.runtime bowl]) notice(reply-path t.t.reply-path.notice))
      (run bowl ~[[%store effects]])
    ?:  =(%scheme-record-reply-1 mark)
      ?>  =(src.bowl our.bowl)
      =/  notice=reply:ss:ms  !<(reply:ss:ms vase)
      ?.  ?=([%126 %content-client %scheme @ @ ~] reply-path.notice)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      =^  effects  state.runtime
        (~(scheme-result engine [state.runtime bowl]) notice(reply-path t.t.reply-path.notice))
      (run bowl ~[[%store effects]])
    ?:  =(%scheme-metadata-reply-1 mark)
      ?>  =(src.bowl our.bowl)
      =/  notice=reply:ms  !<(reply:ms vase)
      ?.  ?=([%126 %content-client %local @ ~] reply-path.notice)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      =/  id=(unit @uv)  (slaw %uv i.t.t.t.reply-path.notice)
      ?~  id  [~ runtime]
      =^  effects  state.runtime
        (~(scheme-reply local [state.runtime bowl]) u.id result.notice)
      (run bowl ~[[%store effects]])
    ?:  ?=(?(%content-routing-local-reply-1 %content-discovery-local-reply-1) mark)
      ?>  =(src.bowl our.bowl)
      =/  routing=?  =(%content-routing-local-reply-1 mark)
      =/  path=path
        ?:  routing  reply-path:!<(local-reply:cra vase)
        reply-path:!<(local-reply:cda vase)
      ?.  ?=([%126 %content-client %local @ ~] path)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      =/  id=(unit @uv)  (slaw %uv i.t.t.t.path)
      ?~  id  [~ runtime]
      =^  effects  state.runtime
        ?:  routing
          (~(routing local [state.runtime bowl]) u.id result:!<(local-reply:cra vase))
        (~(discovery local [state.runtime bowl]) u.id result:!<(local-reply:cda vase))
      (run bowl ~[[%store effects]])
    ?:  =(%content-discovery-result-1 mark)
      ?>  =(src.bowl our.bowl)
      =/  notice=operation-notice:cda  !<(operation-notice:cda vase)
      ?.  ?=([%126 %content-client *] reply-path.notice)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      =^  effects  state.runtime
        (~(discovery-result engine [state.runtime bowl]) notice(reply-path t.t.reply-path.notice))
      (run bowl ~[[%store effects]])
    ?>  =(src.bowl our.bowl)
    =/  reply=client-reply:cra  !<(client-reply:cra vase)
    ?.  ?=([%126 %content-client *] reply-path.reply)
      =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
      (run bowl ~[[%inner raw]])
    =^  effects  state.runtime
      (~(routing engine [state.runtime bowl]) reply(reply-path t.t.reply-path.reply))
    (run bowl ~[[%store effects]])
  --
--
