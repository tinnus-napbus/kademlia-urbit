::  pure publication and retrieval transitions for the content-client wrapper.
::  a transition returns effects and plain state, never another agent core.
::
/-  *kademlia, *kademlia-agent, *content-routing, *content-routing-agent
/-  cd=content-discovery, cda=content-discovery-agent, *content-client
/+  kad=kademlia, cr=content-routing, discovery=content-discovery
|%
+$  effect
  $%  [%complete id=@uv result=content-client-result]
      card:agent:gall
  ==
+$  card  card:agent:gall
+$  action  [cards=(list effect) next=content-client-state]
+$  allocation  [id=@uv next=content-client-state]
+$  page-allocation
  [page=published-page cards=(list card) next=content-client-state]
--
::
=/  kad-cfg=config:kad  [20 20 3 12 %kademlia-urbit-v1]
=/  defaults=content-client-config  [~s30 ~d1 8.388.608]
|_  [state=content-client-state bowl=bowl:gall]
++  initial
  ^-  content-client-state
  [defaults %off ~ ~ ~ ~ 0v1 0v1]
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
++  valid-options
  |=  options=publication-options
  ^-  ?
  ?.  ?~  name.options
        &
      ?&  !=(%$ namespace.u.name.options)
          (name-valid:cr name.u.name.options)
          ?~  lifetime.u.name.options
            &
          (gth u.lifetime.u.name.options 0)
      ==
    |
  ?~  topic.options  &
  ?&  (topic-valid:discovery topic.u.topic.options)
      !=(%$ format.u.topic.options)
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
++  publication-ok
  |=  result=operation-result:cra
  ^-  ?
  ?.  ?=(%published -.result)  |
  !=(~ accepted.value.result)
::
++  advertisement-ok
  |=  result=discovery-result:cda
  ^-  ?
  ?.  ?=(%advertised -.result)  |
  =/  records=(list publication-result:cda)  records.value.result
  ?&  !=(~ records)
      %+  levy  records
      |=  record=publication-result:cda
      !=(~ accepted.record)
  ==
::
++  settle-put
  |=  [our=@p id=content-client-id put=put-operation]
  ^-  action
  ?.  ?&(provider-done.put pointer-done.put topic-done.put)
    =.  active.state  (~(put by active.state) id [%put put])
    [~ state]
  ?^  failure.put
    (fail our id u.failure.put)
  =/  result=put-result
    :*  content.put
        locator.put
        (need provider.put)
        pointer.put
        pointer-revision.put
        pointer-expires.put
        topic.put
    ==
  (finish our id [%put result])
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
          purpose=retrieval-purpose
      ==
  ^-  action
  =/  allocation=allocation  take-content-id
  =.  state  next.allocation
  =/  lower=@uv  id.allocation
  =.  active.state
    (~(put by active.state) parent [%providers content purpose])
  :-  :~  (content-poke our parent lower /retrieve/providers/(scot %uv parent)/(scot %uv lower) [%find-providers content])
      ==
  state
::
++  begin-scry
  |=  $:  =bowl:gall
          id=content-client-id
          content=digest
          source=locator
          purpose=retrieval-purpose
      ==
  ^-  action
  ?.  ?=(%scry -.source)  (fail our.bowl id %unsupported-locator)
  =/  deadline=@da  (add now.bowl request-timeout.config.state)
  =.  active.state
    (~(put by active.state) id [%scry content source deadline purpose])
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
++  ensure-page
  |=  $:  =bowl:gall
          id=content-client-id
          content=digest
          value=(cask)
      ==
  ^-  page-allocation
  =/  existing=(unit published-page)  (~(get by pages.state) content)
  ?^  existing  [u.existing ~ state]
  =/  spur=path
    /~/content-client/content/(scot %uv content)/(scot %da now.bowl)/(scot %uv id)
  =/  exact=path
    /g/x/1/[dap.bowl]//1/~/content-client/content/(scot %uv content)/(scot %da now.bowl)/(scot %uv id)
  =/  locator=locator  [%scry [our.bowl exact]]
  =.  pages.state  (~(put by pages.state) content [spur locator])
  [[spur locator] ~[[%pass /publish/(scot %uv id) %grow spur value]] state]
::
++  record-publication
  |=  $:  content=digest
          locator=locator
          revision=@ud
          expires=@da
          pinned=?
          originated=?
          publication=publication-result:cra
      ==
  ^-  content-client-state
  =/  existing=(unit local-publication)
    (~(get by publications.state) content)
  =/  was-pinned=?  ?~(existing | pinned.u.existing)
  =/  was-originated=?  ?~(existing | originated.u.existing)
  =/  value=local-publication
    :*  locator  revision  expires
        ?|(pinned was-pinned)
        ?|(originated was-originated)
        publication
    ==
  =.  publications.state  (~(put by publications.state) content value)
  state
::
++  begin-pin-publication
  |=  $:  =bowl:gall
          id=content-client-id
          content=digest
          fetched=?
          lifetime=(unit @dr)
      ==
  ^-  action
  =/  value=(unit (cask))  (~(get by values.state) content)
  ?~  value  (fail our.bowl id %provider-not-found)
  =/  allocated=page-allocation
    (ensure-page bowl id content u.value)
  =.  state  next.allocated
  =/  duration=@dr
    ?~(lifetime publication-lifetime.config.state u.lifetime)
  =/  expires=@da  (add now.bowl duration)
  =/  revision=@ud  0
  =/  lower-allocation=allocation  take-content-id
  =.  state  next.lower-allocation
  =/  lower=@uv  id.lower-allocation
  =/  locator=locator  locator.page.allocated
  =.  active.state
    (~(put by active.state) id [%pin content locator revision expires fetched])
  :-  %+  weld  cards.allocated
      :~  (content-poke our.bowl id lower /pin/provider/(scot %uv id)/(scot %uv lower) [%claim content expires ~[locator]])
      ==
  state
::
++  start-put
  |=  $:  =bowl:gall
          id=content-client-id
          value=(cask)
          options=publication-options
          lifetime=(unit @dr)
      ==
  ^-  action
  =/  bytes=@ud  (met 3 (jam value))
  ?.  ?&  !=(%$ p.value)
          (valid-options options)
          ?~(lifetime & (gth u.lifetime 0))
      ==
    (fail our.bowl id %invalid)
  ?.  (lte bytes max-content-bytes.config.state)
    (fail our.bowl id %too-large)
  =/  pointer-revision=(unit @ud)  ~
  =/  pointer-expires=(unit @da)
    ?~  name.options  ~
    ?~  lifetime.u.name.options  ~
    `(add now.bowl u.lifetime.u.name.options)
  =/  content=digest  (digest-cask:cr value)
  =/  allocated=page-allocation  (ensure-page bowl id content value)
  =/  page=published-page  page.allocated
  =/  publication=(list card)  cards.allocated
  =.  state  next.allocated
  =.  values.state  (~(put by values.state) content value)
  =/  duration=@dr
    ?~(lifetime publication-lifetime.config.state u.lifetime)
  =/  expires=@da  (add now.bowl duration)
  =/  provider-revision=@ud  0
  =/  put=put-operation
    :*  content  locator.page
        |  ~
        ?=(~ name.options)  ~  pointer-revision  pointer-expires
        provider-revision  expires
        ?=(~ topic.options)  ~
        ~
    ==
  =.  active.state  (~(put by active.state) id [%put put])
  =/  provider-allocation=allocation  take-content-id
  =.  state  next.provider-allocation
  =/  provider-id=@uv  id.provider-allocation
  =/  cards=(list card)
    %+  weld  publication
    :~  (content-poke our.bowl id provider-id /put/provider/(scot %uv id)/(scot %uv provider-id) [%claim content expires ~[locator.page]])
    ==
  =/  with-pointer=[cards=(list card) next=content-client-state]
    ?~  name.options  [cards state]
    =/  pointer-allocation=allocation  take-content-id
    =.  state  next.pointer-allocation
    =/  pointer-id=@uv  id.pointer-allocation
    :-  %+  weld  cards
        :~  (content-poke our.bowl id pointer-id /put/pointer/(scot %uv id)/(scot %uv pointer-id) [%pointer namespace.u.name.options name.u.name.options revision.u.name.options pointer-expires [%content content]])
        ==
    state
  =.  cards  cards.with-pointer
  =.  state  next.with-pointer
  =/  with-topic=[cards=(list card) next=content-client-state]
    ?~  topic.options  [cards state]
    =/  topic-allocation=allocation  take-discovery-id
    =.  state  next.topic-allocation
    =/  topic-id=@uv  id.topic-allocation
    :-  %+  weld  cards
        :~  (discovery-poke our.bowl id topic-id /put/topic/(scot %uv id)/(scot %uv topic-id) [%advertise topic.u.topic.options format.u.topic.options content entries.u.topic.options `revision.u.topic.options expires])
        ==
    state
  [cards.with-topic next.with-topic]
::
++  start-get
  |=  [=bowl:gall id=content-client-id query=content-client-query]
  ^-  action
  ?-    -.query
      %content
    ?.  (digest-valid:cr digest.query)  (fail our.bowl id %invalid)
    =/  local=(unit (cask))  (~(get by values.state) digest.query)
    ?~  local
      (begin-provider-query our.bowl id digest.query [%get ~])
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
++  start-pin
  |=  $:  =bowl:gall
          id=content-client-id
          content=digest
          lifetime=(unit @dr)
      ==
  ^-  action
  ?.  ?&  (digest-valid:cr content)
          ?~(lifetime & (gth u.lifetime 0))
      ==
    (fail our.bowl id %invalid)
  =/  local=(unit (cask))  (~(get by values.state) content)
  ?~  local
    (begin-provider-query our.bowl id content [%pin lifetime])
  (begin-pin-publication bowl id content | lifetime)
::
++  start-unpin
  |=  [=bowl:gall id=content-client-id content=digest]
  ^-  action
  ?.  (digest-valid:cr content)  (fail our.bowl id %invalid)
  =/  existing=(unit local-publication)
    (~(get by publications.state) content)
  ?~  existing  (finish our.bowl id [%unpin content])
  =/  old=local-publication  u.existing
  =.  state
    =/  value=local-publication  old(pinned |)
    =.  publications.state  (~(put by publications.state) content value)
    state
  ?.  pinned.old  (finish our.bowl id [%unpin content])
  ?:  originated.old  (finish our.bowl id [%unpin content])
  ?.  (lth now.bowl expires.old)  (finish our.bowl id [%unpin content])
  =/  allocation=allocation  take-content-id
  =.  state  next.allocation
  =/  lower=@uv  id.allocation
  =.  active.state  (~(put by active.state) id [%unpin content])
  :-  :~  (content-poke our.bowl id lower /unpin/provider/(scot %uv id)/(scot %uv lower) [%release content])
      ==
  state
::
++  start-delete-name
  |=  [=bowl:gall id=content-client-id namespace=@tas name=path]
  ^-  action
  ?.  ?&  !=(%$ namespace)
          (name-valid:cr name)
      ==
    (fail our.bowl id %invalid)
  =/  revision=@ud  0
  =/  lower-allocation=allocation  take-content-id
  =.  state  next.lower-allocation
  =/  lower=@uv  id.lower-allocation
  =.  active.state
    (~(put by active.state) id [%delete-name namespace name revision])
  :-  :~  (content-poke our.bowl id lower /delete-name/pointer/(scot %uv id)/(scot %uv lower) [%pointer namespace name [%auto ~] ~ [%deleted ~]])
      ==
  state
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
++  pinned-contents
  ^-  (set digest)
  %-  ~(rep by publications.state)
  |=  [[content=digest status=local-publication] out=(set digest)]
  ?:(pinned.status (~(put in out) content) out)
::
::  start one request; completion is an effect, never retained in state.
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
      %put
    (start-put bowl id value.request options.request lifetime.request)
  ::
      %pin
    (start-pin bowl id content.request lifetime.request)
  ::
      %unpin
    (start-unpin bowl id content.request)
  ::
      %delete-name
    (start-delete-name bowl id namespace.request name.request)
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
  ?.  ?=([@ @ @ @ ~] path)  [~ state]
  =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
  ?~  parent  [~ state]
  =/  op=(unit content-client-operation)  (~(get by active.state) u.parent)
  ?~  op  [~ state]
  ?:  ?=(%failed -.result.reply)
    (fail our.bowl u.parent reason.result.reply)
  =?  state  ?=(^ revision.result.reply)
    =/  revision=@ud  u.revision.result.reply
    =/  value=content-client-operation  u.op
    =.  value
      ?-    -.value
          %put
        ?:  =(%pointer i.t.path)
          value(value value.value(pointer-revision `revision))
        value(value value.value(provider-revision revision))
      ::
          %pin
        value(value value.value(revision revision))
      ::
          %delete-name
        value(value value.value(revision revision))
      ::
          *
        value
      ==
    state(active (~(put by active.state) u.parent value))
  (routing-result [path value.result.reply])
::
++  routing-result
  |=  notice=operation-notice:cra
  ^-  action
  =/  path=path  reply-path.notice
  ?+    path  [~ state]
      [%unpin %provider @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%unpin -.u.op)  [~ state]
    ?.  ?&  ?=(%published -.result.notice)
            (publication-ok result.notice)
        ==
      (fail our.bowl u.parent %provider-publication-failed)
    (finish our.bowl u.parent [%unpin content.value.u.op])
  ::
      [%delete-name %pointer @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%delete-name -.u.op)  [~ state]
    ?.  ?&  ?=(%published -.result.notice)
            (publication-ok result.notice)
        ==
      (fail our.bowl u.parent %pointer-publication-failed)
    =/  deleted=delete-name-operation  value.u.op
    =/  result=content-client-result
      [%delete-name namespace.deleted name.deleted revision.deleted value.result.notice]
    (finish our.bowl u.parent result)
  ::
      [%put %provider @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%put -.u.op)  [~ state]
    =/  put=put-operation  value.u.op
    =.  provider-done.put  &
    =?  provider.put  ?=(%published -.result.notice)
      `value.result.notice
    =.  failure.put
      ?^  failure.put  failure.put
      ?.  ?=(%published -.result.notice)  `%dependency-failed
      ?.  (publication-ok result.notice)  `%provider-publication-failed
      ~
    =.  state
      ?.  ?&  ?=(%published -.result.notice)
              (publication-ok result.notice)
          ==
        state
      %-  record-publication
      :*  content.put  locator.put
          provider-revision.put  provider-expires.put
          |  &  value.result.notice
      ==
    (settle-put our.bowl u.parent put)
  ::
      [%put %pointer @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%put -.u.op)  [~ state]
    =/  put=put-operation  value.u.op
    =.  pointer-done.put  &
    =?  pointer.put  ?=(%published -.result.notice)
      `value.result.notice
    =.  failure.put
      ?^  failure.put  failure.put
      ?.  ?=(%published -.result.notice)  `%dependency-failed
      ?.  (publication-ok result.notice)  `%pointer-publication-failed
      ~
    (settle-put our.bowl u.parent put)
  ::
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
        (begin-scry bowl u.parent u.digest.target u.source [%get ~])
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
    =/  query=provider-query-operation  value.u.op
    (begin-scry bowl u.parent content.query u.source purpose.query)
  ::
      [%pin %provider @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%pin -.u.op)  [~ state]
    =/  pin=pin-operation  value.u.op
    ?.  ?&  ?=(%published -.result.notice)
            (publication-ok result.notice)
        ==
      =/  reason=content-client-failure
        ?:(?=(%published -.result.notice) %provider-publication-failed %dependency-failed)
      (fail our.bowl u.parent reason)
    =.  state
      %-  record-publication
      :*  content.pin  locator.pin  revision.pin  expires.pin
          &  |  value.result.notice
      ==
    =/  result=pin-result
      :*  content.pin  locator.pin  revision.pin  expires.pin
          value.result.notice  fetched.pin
      ==
    (finish our.bowl u.parent [%pin result])
  ==
::
++  discovery-result
  |=  notice=operation-notice:cda
  ^-  action
  =/  path=path  reply-path.notice
  ?+    path  [~ state]
      [%put %topic @ @ ~]
    =/  parent=(unit @uv)  (slaw %uv i.t.t.path)
    =/  lower=(unit @uv)  (slaw %uv i.t.t.t.path)
    ?~  parent  [~ state]
    ?~  lower  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.parent)
    ?~  op  [~ state]
    ?.  ?=(%put -.u.op)  [~ state]
    =/  put=put-operation  value.u.op
    =.  topic-done.put  &
    =?  topic.put  ?=(%advertised -.result.notice)
      `value.result.notice
    =.  failure.put
      ?^  failure.put  failure.put
      ?.  ?=(%advertised -.result.notice)  `%dependency-failed
      ?.  (advertisement-ok result.notice)  `%topic-publication-failed
      ~
    (settle-put our.bowl u.parent put)
  ::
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
    ?.  (lte (met 3 (jam value)) max-content-bytes.config.state)
      =/  failed=action  (fail our.bowl u.id %remote-scry-too-large)
      [(weld cleanup cards.failed) next.failed]
    ?.  (verify-cask:cr content.scry value)
      =/  failed=action  (fail our.bowl u.id %digest-mismatch)
      [(weld cleanup cards.failed) next.failed]
    =.  values.state  (~(put by values.state) content.scry value)
    ?-    -.purpose.scry
        %get
      =/  finished=action
        (finish our.bowl u.id [%get content.scry value `source])
      [(weld cleanup cards.finished) next.finished]
    ::
        %pin
      =/  begun=action
        (begin-pin-publication bowl u.id content.scry & lifetime.purpose.scry)
      [(weld cleanup cards.begun) next.begun]
    ==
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
    ``noun+!>(publications.state)
  ::
      [%x %pins ~]
    ``noun+!>(pinned-contents)
  ::
      [%x %provider @ ~]
    =/  content=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  content  ~
    =/  publication=(unit local-publication)
      (~(get by publications.state) u.content)
    ?~  publication  ~
    ``noun+!>(u.publication)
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
    =/  value=(unit (cask))  (~(get by values.state) u.content)
    ?~  value  ~
    =/  page=(cask)  u.value
    ``[p.page !>(q.page)]
  ::
      [%x %publication @ ~]
    =/  content=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  content  ~
    =/  page=(unit published-page)  (~(get by pages.state) u.content)
    ?~  page  ~
    ``noun+!>(u.page)
  ==
--
