::  pure publication and retrieval transitions for the content-client wrapper.
::  a transition returns effects and plain state, never another agent core.
::
/-  *kademlia, *kademlia-agent, *content-routing, *content-routing-agent
/-  cd=content-discovery, cda=content-discovery-agent, *content-client
/+  kad=kademlia, cr=content-routing, discovery=content-discovery
/+  publications=content-client-publications, pubs=content-publications
/+  local=content-client-local
|%
+$  effect  content-client-effect
+$  card  card:agent:gall
+$  action  [cards=(list effect) next=content-client-state]
+$  allocation  [id=@uv next=content-client-state]
--
::
=/  kad-cfg=config:kad  [20 20 3 12 %kademlia-urbit-v1]
=/  defaults=content-client-config  [~s30 ~d1 8.388.608]
|_  [state=content-client-state bowl=bowl:gall]
++  initial
  ^-  content-client-state
  [defaults %off initial:pubs ~ ~ 0v1 0v1 ~ 1 ~ ~ ~ ~ ~ ~]
::
++  valid-id
  |=  id=@
  ^-  ?
  (lte (met 0 id) 64)
::
++  valid-config
  |=  cfg=content-client-config
  ^-  ?
  ?&  (gth request-timeout.cfg 0)
      (gth publication-lifetime.cfg 0)
      (gth max-content-bytes.cfg 0)
  ==
::
++  bump-id
  |=  id=@
  ^-  @uv
  (end 6 +(id))
::
++  take-content-id
  ^-  allocation
  =/  id=@uv  (end 6 next-content.state)
  =.  next-content.state  (bump-id id)
  [id state]
::
++  take-discovery-id
  ^-  allocation
  =/  id=@uv  (end 6 next-discovery.state)
  =.  next-discovery.state  (bump-id id)
  [id state]
::
++  local-poke
  |=  [our=@p app=@tas =mark payload=vase =wire]
  ^-  card
  :*  %pass  wire
      %agent  [our app]
      %poke  mark  payload
  ==
::
++  content-poke
  |=  [our=@p parent=content-client-id id=@uv reply-path=path request=client-request:cra]
  ^-  card
  =/  command=content-command:cra
    [%request dap.bowl (weld /~/content-client reply-path) request]
  (local-poke our %content-routing %content-routing-command !>(command) /lower/content/(scot %uv parent)/(scot %uv id))
::
++  discovery-poke
  |=  [our=@p parent=content-client-id id=@uv reply-path=path request=client-request:cda]
  ^-  card
  =/  command=discovery-command:cda
    [%request dap.bowl (weld /~/content-client reply-path) request]
  (local-poke our %content-discovery %content-discovery-command !>(command) /lower/discovery/(scot %uv parent)/(scot %uv id))
::
++  keen-card
  |=  [id=content-client-id =spar:ames]
  ^-  card
  [%pass /scry/(scot %uv id) %keen %.n spar]
::
++  yawn-card
  |=  [id=content-client-id =spar:ames]
  ^-  card
  [%pass /scry/(scot %uv id) %arvo %a %yawn spar]
::
++  wait-card
  |=  [id=content-client-id deadline=@da]
  ^-  card
  [%pass /scry-timeout/(scot %uv id)/(scot %da deadline) %arvo %b %wait deadline]
::
++  rest-card
  |=  [id=content-client-id deadline=@da]
  ^-  card
  [%pass /scry-timeout/(scot %uv id)/(scot %da deadline) %arvo %b %rest deadline]
::
++  finish
  |=  [our=@p id=content-client-id result=content-client-result]
  ^-  action
  =.  active.state  (~(del by active.state) id)
  [~[[%complete id result]] state]
::
++  fail
  |=  [our=@p id=content-client-id reason=content-client-failure]
  ^-  action
  (finish our id [%failed reason])
::
++  first-scry
  |=  locators=locators
  ^-  (unit locator)
  |-
  ?~  locators  ~
  ?:  ?=(%scry -.i.locators)  `i.locators
  $(locators t.locators)
::
++  provider-scry
  |=  records=providers
  ^-  (unit locator)
  |-
  ?~  records  ~
  =/  record=provider  i.records
  ?.  ?=(%serve -.status.body.record)  $(records t.records)
  =/  locs=locators  locations.status.body.record
  |-
  ?~  locs  ^$(records t.records)
  ?.  ?=(%scry -.i.locs)  $(locs t.locs)
  =/  spar=spar:ames  spar.i.locs
  ?.  =(ship.spar (~(node-to-ship kad kad-cfg) provider.body.record))
    $(locs t.locs)
  `i.locs
::
++  begin-provider-query
  |=  $:  our=@p
          parent=content-client-id
          content=digest
      ==
  ^-  action
  =/  allocation=allocation  take-content-id
  =.  state  next.allocation
  =/  lower=@uv  id.allocation
  =.  active.state
    (~(put by active.state) parent [%providers content])
  :-  :~  (content-poke our parent lower /retrieve/providers/(scot %uv parent)/(scot %uv lower) [%find-providers content])
      ==
  state
::
++  begin-scry
  |=  $:  =bowl:gall
          id=content-client-id
          content=digest
          source=locator
      ==
  ^-  action
  ?.  ?=(%scry -.source)  (fail our.bowl id %unsupported-locator)
  =/  deadline=@da  (add now.bowl request-timeout.config.state)
  =.  active.state
    (~(put by active.state) id [%scry content source deadline])
  :-  :~  (keen-card id spar.source)
          (wait-card id deadline)
      ==
  state
::
++  begin-pointer-query
  |=  [our=@p parent=content-client-id query=content-client-query]
  ^-  action
  ?.  ?=(%name -.query)  (fail our parent %invalid)
  =/  allocation=allocation  take-content-id
  =.  state  next.allocation
  =/  lower=@uv  id.allocation
  =/  publisher=node-id
    (~(ship-to-node kad kad-cfg) publisher.query)
  =.  active.state  (~(put by active.state) parent [%pointer query])
  :-  :~  (content-poke our parent lower /get/pointer/(scot %uv parent)/(scot %uv lower) [%find-pointer namespace.query publisher name.query])
      ==
  state
::
++  start-get
  |=  [=bowl:gall id=content-client-id query=content-client-query]
  ^-  action
  ?-    -.query
      %content
    ?.  (digest-valid:cr digest.query)  (fail our.bowl id %invalid)
    =/  retained=(unit local-content)  (~(get by local-content.state) digest.query)
    ?^  retained
      (finish our.bowl id [%get digest.query value.u.retained `locator.page.u.retained])
    =/  local=(unit (cask))  (bind (~(get by values.ledger.state) digest.query) |=(entry=publication-value:pub value.entry))
    ?~  local
      (begin-provider-query our.bowl id digest.query)
    =/  page=(unit published-page)  (~(get by pages.state) digest.query)
    =/  source=(unit locator)  ?~(page ~ `locator.u.page)
    (finish our.bowl id [%get digest.query u.local source])
  ::
      %name
    ?.  ?&  (lte (met 0 publisher.query) 128)
            !=(%$ namespace.query)
            (name-valid:cr name.query)
        ==
      (fail our.bowl id %invalid)
    (begin-pointer-query our.bowl id query)
  ==
::
++  start-search
  |=  [=bowl:gall id=content-client-id topic=topic-path:cd]
  ^-  action
  ?.  (topic-valid:discovery topic)  (fail our.bowl id %invalid)
  =/  allocation=allocation  take-discovery-id
  =.  state  next.allocation
  =/  lower=@uv  id.allocation
  =.  active.state  (~(put by active.state) id [%search topic])
  :-  :~  (discovery-poke our.bowl id lower /search/(scot %uv id)/(scot %uv lower) [%browse topic])
      ==
  state
::
++  request
  |=  [id=@uv request=content-client-request]
  ^-  action
  ?>  (valid-id id)
  ?>  !(~(has by active.state) id)
  ?-    -.request
      %set-config
    ?>  (valid-config value.request)
    [~ state(config value.request)]
  ::
      %set-verbosity
    [~ state(verbosity level.request)]
  ::
      %create
    (~(begin publications [state bowl]) id request)
  ::
      %update
    (~(begin publications [state bowl]) id request)
  ::
      %remove
    (~(begin publications [state bowl]) id request)
  ::
      %get
    (start-get bowl id query.request)
  ::
      %search
    (start-search bowl id topic.request)
  ==
::
::  the shared routing agent reports its allocated revision with the result.
++  routing
  |=  reply=client-reply:cra
  ^-  action
  =/  path=path  reply-path.reply
  ?:  ?=([%publication @ ~] path)
    =/  id=(unit @ud)  (slaw %ud i.t.path)
    ?~  id  [~ state]
    ?:  ?=(%accepted -.result.reply)
      (~(write-reply publications [state bowl]) u.id & |)
    ?:  ?=(%failed -.result.reply)
      (~(failed-reply publications [state bowl]) u.id reason.result.reply)
    =/  result=operation-result:cra  value.result.reply
    =/  replicated=?
      ?.  ?=(%published -.result)  |
      =/  self=node-id  (~(ship-to-node kad kad-cfg) our.bowl)
      (gth ~(wyt in accepted.value.result) ?:((~(has in accepted.value.result) self) 1 0))
    (~(write-reply publications [state bowl]) u.id & replicated)
  ?.  ?=([@ @ @ @ ~] path)  [~ state]
  =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
  ?~  parent  [~ state]
  ?.  (~(has by active.state) u.parent)  [~ state]
  ?:  ?=(%failed -.result.reply)
    (fail our.bowl u.parent reason.result.reply)
  ?.  ?=(%done -.result.reply)  [~ state]
  (routing-result [path value.result.reply])
::
++  routing-result
  |=  notice=operation-notice:cra
  ^-  action
  =/  path=path  reply-path.notice
  ?+    path  [~ state]
      [%get %pointer @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%pointer -.u.op)  [~ state]
    ?.  ?=(%pointer -.result.notice)
      (fail our.bowl u.parent %dependency-failed)
    =/  selection=pointer-selection  selection.value.result.notice
    ?-    -.selection
        %none
      (fail our.bowl u.parent %pointer-not-found)
    ::
        %conflict
      (fail our.bowl u.parent %pointer-conflict)
    ::
        %found
      =/  target=target  target.body.record.selection
      ?-    -.target
          %content
        (start-get bowl u.parent [%content digest.target])
      ::
          %direct
        ?~  digest.target
          (fail our.bowl u.parent %unverifiable-direct)
        =/  source=(unit locator)  (first-scry locations.target)
        ?~  source
          (fail our.bowl u.parent %unsupported-locator)
        (begin-scry bowl u.parent u.digest.target u.source)
      ::
          %deleted
        (fail our.bowl u.parent %pointer-not-found)
      ==
    ==
  ::
      [%retrieve %providers @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%providers -.u.op)  [~ state]
    ?.  ?=(%providers -.result.notice)
      (fail our.bowl u.parent %dependency-failed)
    =/  records=providers  records.selection.value.result.notice
    ?~  records
      (fail our.bowl u.parent %provider-not-found)
    =/  source=(unit locator)  (provider-scry records)
    ?~  source
      (fail our.bowl u.parent %unsupported-locator)
    (begin-scry bowl u.parent content.u.op u.source)
  ==
::
++  discovery-result
  |=  notice=operation-notice:cda
  ^-  action
  =/  path=path  reply-path.notice
  ?:  ?=([%publication @ ~] path)
    =/  id=(unit @ud)  (slaw %ud i.t.path)
    ?~  id  [~ state]
    ?:  ?=(%accepted -.result.notice)
      (~(write-reply publications [state bowl]) u.id & |)
    ?:  ?=(%failed -.result.notice)
      (~(failed-reply publications [state bowl]) u.id reason.result.notice)
    ?.  ?=(%advertised -.result.notice)  [~ state]
    =/  self=node-id  (~(ship-to-node kad kad-cfg) our.bowl)
    =/  replicated=?
      %+  levy  records.value.result.notice
      |=  record=publication-result:cda
      (gth ~(wyt in accepted.record) ?:((~(has in accepted.record) self) 1 0))
    (~(write-reply publications [state bowl]) u.id & replicated)
  ?+    path  [~ state]
      [%search @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%search -.u.op)  [~ state]
    ?.  ?=(%topic -.result.notice)
      (fail our.bowl u.parent %dependency-failed)
    (finish our.bowl u.parent [%search value.result.notice])
  ==
::
++  agent-sign
  |=  [=wire =sign:agent:gall]
  ^-  action
  ?.  ?=(%poke-ack -.sign)  [~ state]
  ?~  p.sign  [~ state]
  ?:  ?=([%local @ ~] wire)
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  [~ state]
    (~(nack local [state bowl]) u.id)
  ?:  ?=([%publication @ ~] wire)
    =/  id=(unit @ud)  (slaw %ud i.t.wire)
    ?~  id  [~ state]
    (~(nack publications [state bowl]) u.id)
  ?.  ?=([%lower ?(%content %discovery) @ @ ~] wire)
    [~ state]
  =/  parent=(unit @uv)  (slaw %uv i.t.t.wire)
  ?~  parent  [~ state]
  ?.  (~(has by active.state) u.parent)  [~ state]
  (fail our.bowl u.parent %dependency-failed)
::
++  arvo-sign
  |=  [=wire =sign-arvo]
  ^-  action
  ?:  ?=([%publication-wake @ ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)  [~ state]
    =/  wake=(unit @da)  wake.state
    ?~  wake  [~ state]
    ?.  =((scot %da u.wake) i.t.wire)  [~ state]
    ~(pump publications [state(wake ~) bowl])
  ?:  ?=([%scry @ ~] wire)
    ?.  ?=([%ames %sage *] sign-arvo)  [~ state]
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.id)
    ?~  op  [~ state]
    ?.  ?=(%scry -.u.op)  [~ state]
    =/  scry=scry-operation  value.u.op
    =/  source=locator  source.scry
    ?.  ?=(%scry -.source)  [~ state]
    =/  sage=sage:mess:ames  sage.sign-arvo
    =/  cleanup=(list card)
      ~[(rest-card u.id deadline.scry) (yawn-card u.id p.sage)]
    ?~  q.sage
      =/  failed=action  (fail our.bowl u.id %remote-scry-empty)
      [(weld cleanup cards.failed) next.failed]
    =/  page=page  q.sage
    =/  value=(cask)  [p.page q.page]
    =/  encoded=@  (jam value)
    ?.  (lte (met 3 encoded) max-content-bytes.config.state)
      =/  failed=action  (fail our.bowl u.id %remote-scry-too-large)
      [(weld cleanup cards.failed) next.failed]
    ?.  =(content.scry (shax encoded))
      =/  failed=action  (fail our.bowl u.id %digest-mismatch)
      [(weld cleanup cards.failed) next.failed]
    =/  finished=action
      (finish our.bowl u.id [%get content.scry value `source])
    [(weld cleanup cards.finished) next.finished]
  ?:  ?=([%scry-timeout @ @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  [~ state]
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    =/  deadline=(unit @da)  (slaw %da i.t.t.wire)
    ?~  id  [~ state]
    ?~  deadline  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.id)
    ?~  op  [~ state]
    ?.  ?=(%scry -.u.op)  [~ state]
    =/  scry=scry-operation  value.u.op
    ?.  =(deadline.scry u.deadline)  [~ state]
    =/  source=locator  source.scry
    ?.  ?=(%scry -.source)  [~ state]
    =/  failed=action  (fail our.bowl u.id %request-timeout)
    [[(yawn-card u.id spar.source) cards.failed] next.failed]
  [~ state]
::
++  peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  ~
      [%x ~]
    [~ ~]
  ::
      [%x %settings ~]
    ``noun+!>(config.state)
  ::
      [%x %verbosity ~]
    ``noun+!>(verbosity.state)
  ::
      [%x %publications ~]
    ``noun+!>(entries.ledger.state)
  ::
      [%x %publication @ ~]
    =/  id=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  id  ~
    =/  pub=(unit publication:pub)  (~(get by entries.ledger.state) u.id)
    ?~  pub  ~
    ``noun+!>(u.pub)
  ::
      [%x %operation @ ~]
    =/  id=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  id  ~
    =/  active=(unit content-client-operation)
      (~(get by active.state) u.id)
    ?~  active  ~
    ``noun+!>(`content-client-view`[%running u.active])
  ::
      [%x %content @ ~]
    =/  content=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  content  ~
    ?.  (digest-valid:cr u.content)  ~
    =/  value=(unit (cask))  (bind (~(get by values.ledger.state) u.content) |=(entry=publication-value:pub value.entry))
    ?~  value  ~
    =/  page=(cask)  u.value
    ``[p.page !>(q.page)]
  ::
      [%x %page @ ~]
    =/  content=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  content  ~
    =/  page=(unit published-page)  (~(get by pages.state) u.content)
    ?~  page  ~
    ``noun+!>(u.page)
  ==
::
++  ownership
  |=  notice=ownership-notice
  ^-  action
  ?.  ?=([%publication @ ~] reply-path.notice)  [~ state]
  =/  id=(unit @ud)  (slaw %ud i.t.reply-path.notice)
  ?~  id  [~ state]
  (~(control-reply publications [state bowl]) u.id notice)
::
++  reload
  ^-  action
  ~(reload publications [state bowl])

--
