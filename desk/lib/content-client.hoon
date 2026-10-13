::  content publication and retrieval inside the consuming agent.
/-  *content-client, cra=content-routing-agent, cda=content-discovery-agent
/+  engine=content-client-engine, progress=content-client-progress
|%
+$  card  card:agent:gall
+$  context
  $:  inner=agent:gall
      state=content-client-state
      next=@uv
      wires=(map @uv wire)
      available=?
  ==
+$  saved
  [%content-client-wrapper-v3 state=content-client-state next=@uv wires=(map @uv wire) inner=vase]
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
    =/  before  state.runtime
    =^  raw  inner.runtime  on-init:app
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [[[%pass /~/content-client/dependency %arvo %c %tire [~ ~]] (weld cards (changes:progress before state.runtime bowl))] this]
  ++  on-save
    !>(`saved`[%content-client-wrapper-v3 state.runtime next.runtime wires.runtime on-save:app])
  ++  on-load
    |=  old=vase
    ^-  (quip card _this)
    =/  restored=saved  !<(saved old)
    =.  state.runtime  state.restored
    =/  before  state.runtime
    =.  next.runtime  next.restored
    =.  wires.runtime  wires.restored
    =.  available.runtime  |
    =^  raw  inner.runtime  (on-load:app inner.restored)
    =^  effects  state.runtime  reload:work
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%store effects] [%inner raw]])
    [[[%pass /~/content-client/dependency %arvo %c %tire [~ ~]] (weld cards (changes:progress before state.runtime bowl))] this]
  ++  on-poke
    |=  [=mark =vase]
    ^-  (quip card _this)
    =/  before  state.runtime
    ?:  ?=(?(%publication-ownership-1 %content-routing-reply-1 %content-discovery-result-1) mark)
      =^  cards  runtime  (~(reply handler runtime) bowl mark vase)
      [(weld cards (changes:progress before state.runtime bowl)) this]
    =^  raw  inner.runtime  (on-poke:app mark vase)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [(weld cards (changes:progress before state.runtime bowl)) this]
  ++  on-watch
    |=  =path
    ^-  (quip card _this)
    ?:  ?=([%126 %content-client *] path)
      ?>  =(src.bowl our.bowl)
      =/  value  (read:progress ((list @ta) path) (snapshot:progress state.runtime))
      ?~  value  !!
      [~[[%give %fact ~ %content-client-progress-1 !>(u.value)]] this]
    =/  before  state.runtime
    =^  raw  inner.runtime  (on-watch:app path)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [(weld cards (changes:progress before state.runtime bowl)) this]
  ++  on-leave
    |=  =path
    ^-  (quip card _this)
    ?:  ?=([%126 %content-client *] path)  `this
    =/  before  state.runtime
    =^  raw  inner.runtime  (on-leave:app path)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [(weld cards (changes:progress before state.runtime bowl)) this]
  ++  on-peek
    |=  =path
    ^-  (unit (unit cage))
    ?:  ?=([%x %126 %content-client %v1 *] path)
      =/  value  (read:progress ((list @ta) t.path) (snapshot:progress state.runtime))
      ?~  value  ~
      ``[%content-client-progress-1 !>(u.value)]
    ?:  ?=([%x %126 %content-client *] path)
      (peek:work [%x t.t.t.path])
    (on-peek:app path)
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ^-  (quip card _this)
    =/  before  state.runtime
    ?:  ?=([%126 %content-client *] wire)
      =^  effects  state.runtime  (agent-sign:work t.t.wire sign)
      =^  cards  runtime  (~(run handler runtime) bowl ~[[%store effects]])
      [(weld cards (changes:progress before state.runtime bowl)) this]
    =^  raw  inner.runtime  (on-agent:app wire sign)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [(weld cards (changes:progress before state.runtime bowl)) this]
  ++  on-arvo
    |=  [=wire =sign-arvo]
    ^-  (quip card _this)
    =/  before  state.runtime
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
      [(weld cards (changes:progress before state.runtime bowl)) this]
    =^  raw  inner.runtime  (on-arvo:app wire sign-arvo)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [(weld cards (changes:progress before state.runtime bowl)) this]
  ++  on-fail
    |=  [=term =tang]
    ^-  (quip card _this)
    =/  before  state.runtime
    =^  raw  inner.runtime  (on-fail:app term tang)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [(weld cards (changes:progress before state.runtime bowl)) this]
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
      ?.  ?=([%pass * %agent * %poke %content-client-request *] card)
        $(out [card out])
      ?.  =(+>+<.card [our.bowl dap.bowl])
        $(out [card out])
      =/  request=content-client-request  !<(content-client-request +>+>+>.card)
      =/  id=@uv  next.runtime
      =.  next.runtime  (end 6 +(id))
      ?>  !(~(has by wires.runtime) id)
      =?  wires.runtime  !?=(?(%set-config %set-verbosity) -.request)
        (~(put by wires.runtime) id p.card)
      =^  effects  state.runtime
        ?:  &(!available.runtime !?=(?(%set-config %set-verbosity) -.request))
          [~[[%complete id [%failed %dependency-unavailable]]] state.runtime]
        (~(request engine [state.runtime bowl]) id request)
      $(events [[%store effects] events])
    ?~  effects.current  $(events t.events)
    =/  effect=effect:engine  i.effects.current
    =.  events  [current(effects t.effects.current) t.events]
    ?:  ?=(?(%complete %notify) -.effect)
      =/  wire=(unit wire)  (~(get by wires.runtime) id.effect)
      ?~  wire  $(events events)
      =?  wires.runtime  ?=(%complete -.effect)
        (~(del by wires.runtime) id.effect)
      =^  raw  inner.runtime
        (on-agent:~(. inner.runtime bowl) u.wire [%fact %content-client-result !>(result.effect)])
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
    ?:  =(%publication-ownership-1 mark)
      =/  notice=ownership-notice  !<(ownership-notice vase)
      ?.  ?=([%126 %content-client *] reply-path.notice)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      ?>  =(src.bowl our.bowl)
      =^  effects  state.runtime
        (~(ownership engine [state.runtime bowl]) notice(reply-path t.t.reply-path.notice))
      (run bowl ~[[%store effects]])
    ?:  =(%content-discovery-result-1 mark)
      =/  notice=operation-notice:cda  !<(operation-notice:cda vase)
      ?.  ?=([%126 %content-client *] reply-path.notice)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      ?>  =(src.bowl our.bowl)
      =^  effects  state.runtime
        (~(discovery-result engine [state.runtime bowl]) notice(reply-path t.t.reply-path.notice))
      (run bowl ~[[%store effects]])
    =/  reply=client-reply:cra  !<(client-reply:cra vase)
    ?.  ?=([%126 %content-client *] reply-path.reply)
      =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
      (run bowl ~[[%inner raw]])
    ?>  =(src.bowl our.bowl)
    =^  effects  state.runtime
      (~(routing engine [state.runtime bowl]) reply(reply-path t.t.reply-path.reply))
    (run bowl ~[[%store effects]])
  --
--
