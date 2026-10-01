::  content publication and retrieval inside the consuming agent.
/-  *content-store, cra=content-routing-agent, cda=content-discovery-agent
/+  engine=content-store-engine
|%
+$  card  card:agent:gall
+$  context
  $:  inner=agent:gall
      worker=agent:gall
      next=@uv
      wires=(map @uv wire)
      requests=(map @uv content-store-request)
      lower=(map [kind=?(%content %discovery) id=@uv] path)
  ==
+$  event
  $%  [%inner cards=(list card)]
      [%worker cards=(list card)]
  ==
::
++  agent
  |=  inner=agent:gall
  ^-  agent:gall
  =/  runtime=context  [inner engine 0v1 ~ ~ ~]
  |_  =bowl:gall
  +*  this  .
      app   ~(. inner.runtime bowl)
      work  ~(. worker.runtime bowl)
  ++  on-init
    ^-  (quip card _this)
    =^  first  worker.runtime  on-init:work
    =^  second  inner.runtime  on-init:app
    =^  cards  runtime
      (~(run handler runtime) bowl ~[[%worker first] [%inner second]])
    [cards this]
  ++  on-save
    !>([%content-store-wrapper next.runtime wires.runtime requests.runtime lower.runtime on-save:work on-save:app])
  ++  on-load
    |=  saved=vase
    ^-  (quip card _this)
    =/  old
      !<([%content-store-wrapper next=@uv wires=(map @uv wire) requests=(map @uv content-store-request) lower=(map [?(%content %discovery) @uv] path) worker=vase inner=vase] saved)
    =.  next.runtime  next.old
    =.  wires.runtime  wires.old
    =.  requests.runtime  requests.old
    =.  lower.runtime  lower.old
    =^  first  worker.runtime  (on-load:work worker.old)
    =^  second  inner.runtime  (on-load:app inner.old)
    =^  cards  runtime
      (~(run handler runtime) bowl ~[[%worker first] [%inner second]])
    [cards this]
  ++  on-poke
    |=  [=mark =vase]
    ^-  (quip card _this)
    ?:  ?=(?(%content-routing-reply %content-discovery-result) mark)
      ?>  =(src.bowl our.bowl)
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
    ?:  ?=([%x %126 %content-store *] path)
      (on-peek:work [%x t.t.t.path])
    (on-peek:app path)
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ^-  (quip card _this)
    ?:  ?=([%126 %content-store *] wire)
      =^  raw  worker.runtime  (on-agent:work t.t.wire sign)
      =^  cards  runtime  (~(run handler runtime) bowl ~[[%worker raw]])
      [cards this]
    =^  raw  inner.runtime  (on-agent:app wire sign)
    =^  cards  runtime  (~(run handler runtime) bowl ~[[%inner raw]])
    [cards this]
  ++  on-arvo
    |=  [=wire =sign-arvo]
    ^-  (quip card _this)
    ?:  ?=([%126 %content-store *] wire)
      =^  raw  worker.runtime  (on-arvo:work t.t.wire sign-arvo)
      =^  cards  runtime  (~(run handler runtime) bowl ~[[%worker raw]])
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
  ++  command
    |=  [id=@uv request=content-store-request]
    ^-  content-store-command
    ?-  -.request
      %put  [%put id value.request options.request lifetime.request]
      %pin  [%pin id content.request lifetime.request]
      %unpin  [%unpin id content.request]
      %delete-name  [%delete-name id namespace.request name.request]
      %get  [%get id query.request]
      %search  [%search id topic.request]
      %set-config  [%set-config value.request]
      %set-verbosity  [%set-verbosity level.request]
    ==
  ::
  ++  run
    |=  [=bowl:gall events=(list event)]
    ^-  [(list card) context]
    =/  out=(list card)  ~
    |-
    ?~  events  [(flop out) runtime]
    =/  current=event  i.events
    ?~  cards.current  $(events t.events)
    =/  card=card  i.cards.current
    =.  events  [current(cards t.cards.current) t.events]
    ?:  ?=(%inner -.current)
      ?.  ?=([%pass * %agent * %poke %content-store-request *] card)
        $(out [card out])
      ?.  =(+>+<.card [our.bowl dap.bowl])
        $(out [card out])
      =/  request=content-store-request  !<(content-store-request +>+>+>.card)
      =/  id=@uv  next.runtime
      =.  next.runtime  (end 6 +(id))
      ?>  !(~(has by wires.runtime) id)
      =.  wires.runtime  (~(put by wires.runtime) id p.card)
      =.  requests.runtime  (~(put by requests.runtime) id request)
      =/  observe=content-store-command  [%observe id dap.bowl p.card]
      =^  ignored  worker.runtime
        (on-poke:~(. worker.runtime bowl(src our.bowl)) %content-store-command !>(observe))
      =^  raw  worker.runtime
        (on-poke:~(. worker.runtime bowl(src our.bowl)) %content-store-command !>((command id request)))
      ?:  ?=(?(%set-config %set-verbosity) -.request)
        =.  wires.runtime  (~(del by wires.runtime) id)
        =.  requests.runtime  (~(del by requests.runtime) id)
        =^  ignored  worker.runtime
          (on-poke:~(. worker.runtime bowl) %content-store-command !>(`content-store-command`[%forget id]))
        $(events [[%worker raw] events])
      $(events [[%worker raw] events])
    ::  worker effects are private to the wrapper.
    ?.  ?=(%pass -.card)  $(out [card out])
    ?:  ?=([%pass * %agent * %poke %content-store-result *] card)
      =/  notice=content-store-notice  !<(content-store-notice +>+>+>.card)
      ?>  ?=([%callback @ ~] p.card)
      =/  id=@uv  (need (slaw %uv i.t.p.card))
      =/  wire=(unit wire)  (~(get by wires.runtime) id)
      ?~  wire  $(events events)
      =.  wires.runtime  (~(del by wires.runtime) id)
      =.  requests.runtime  (~(del by requests.runtime) id)
      =^  ignored  worker.runtime
        (on-poke:~(. worker.runtime bowl) %content-store-command !>(`content-store-command`[%forget id]))
      =^  raw  inner.runtime
        (on-agent:~(. inner.runtime bowl) u.wire [%fact %content-store-result !>(result.notice)])
      $(events [[%inner raw] events])
    ?:  ?=([%pass * %agent * %poke %content-routing-command *] card)
      =/  command=content-command:cra  !<(content-command:cra +>+>+>.card)
      ?:  ?=(%forget -.command)  $(events events)
      ?:  ?=(%observe -.command)
        =.  lower.runtime  (~(put by lower.runtime) [%content id.command] reply-path.command)
        $(events events)
      ?>  ?|  ?=(%publish-pointer -.command)
              ?=(%publish-provider -.command)
              ?=(%withdraw-provider -.command)
              ?=(%find-pointer -.command)
              ?=(%find-providers -.command)
          ==
      =/  path=path  (~(got by lower.runtime) [%content (@uv +<.command)])
      =.  lower.runtime  (~(del by lower.runtime) [%content (@uv +<.command)])
      =/  request=client-request:cra  (routing-request command path)
      =/  next=content-command:cra
        [%request dap.bowl (weld /~/content-store path) request]
      =.  card  [%pass (weld /~/content-store p.card) %agent [our.bowl %content-routing] %poke %content-routing-command !>(next)]
      $(out [card out])
    ?:  ?=([%pass * %agent * %poke %content-discovery-command *] card)
      =/  command=discovery-command:cda  !<(discovery-command:cda +>+>+>.card)
      ?:  ?=(%forget -.command)  $(events events)
      ?:  ?=(%observe -.command)
        =.  lower.runtime  (~(put by lower.runtime) [%discovery id.command] reply-path.command)
        $(events events)
      ?>  ?|(?=(%advertise -.command) ?=(%browse -.command))
      =/  path=path  (~(got by lower.runtime) [%discovery (@uv +<.command)])
      =.  lower.runtime  (~(del by lower.runtime) [%discovery (@uv +<.command)])
      =/  request=client-request:cda
        ?+  -.command  ~|(%unexpected-discovery-command !!)
          %browse  [%browse topic.command]
          %advertise  [%advertise topic.command format.command catalog.command entries.command `revision.command expires.command]
        ==
      =/  next=discovery-command:cda
        [%request dap.bowl (weld /~/content-store path) request]
      =.  card  [%pass (weld /~/content-store p.card) %agent [our.bowl %content-discovery] %poke %content-discovery-command !>(next)]
      $(out [card out])
    $(out [card(p (weld /~/content-store p.card)) out])
  ::
  ++  routing-request
    |=  [command=content-command:cra path=path]
    ^-  client-request:cra
    ?-  -.command
      %find-pointer  [%find-pointer namespace.command publisher.command name.command]
      %find-providers  [%find-providers content.command]
      %publish-provider  [%claim content.command expires.command locations.command]
      %withdraw-provider  [%release content.command]
      %publish-pointer
        ?>  ?=([@ @ @ *] path)
        =/  parent=@uv  (need (slaw %uv i.t.t.path))
        =/  original=content-store-request  (~(got by requests.runtime) parent)
        =/  policy=name-revision-policy
          ?:  ?=(%delete-name -.original)  [%auto ~]
          ?>  ?=(%put -.original)
          revision:(need name.options.original)
        [%pointer namespace.command name.command policy expires.command target.command]
      *  ~|(%unexpected-routing-command !!)
    ==
  ::
  ++  reply
    |=  [=bowl:gall =mark =vase]
    ^-  [(list card) context]
    ?:  =(%content-discovery-result mark)
      =/  notice=operation-notice:cda  !<(operation-notice:cda vase)
      ?.  ?=([%126 %content-store *] reply-path.notice)
        =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
        (run bowl ~[[%inner raw]])
      =^  raw  worker.runtime
        (on-poke:~(. worker.runtime bowl) mark !>(notice(reply-path t.t.reply-path.notice)))
      (run bowl ~[[%worker raw]])
    =/  reply=client-reply:cra  !<(client-reply:cra vase)
    ?.  ?=([%126 %content-store *] reply-path.reply)
      =^  raw  inner.runtime  (on-poke:~(. inner.runtime bowl) mark vase)
      (run bowl ~[[%inner raw]])
    =/  path=path  t.t.reply-path.reply
    ?:  ?=(%failed -.result.reply)
      =^  raw  worker.runtime
        (on-poke:~(. worker.runtime bowl) %content-store-failure !>([path reason.result.reply]))
      (run bowl ~[[%worker raw]])
    =?  worker.runtime  ?=(^ revision.result.reply)
      +:(on-poke:~(. worker.runtime bowl) %content-store-revision !>([path u.revision.result.reply]))
    =^  raw  worker.runtime
      (on-poke:~(. worker.runtime bowl) %content-routing-result !>(`operation-notice:cra`[path value.result.reply]))
    (run bowl ~[[%worker raw]])
  --
--
