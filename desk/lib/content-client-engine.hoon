::  pure publication and retrieval transitions for the content-client wrapper.
::  a transition returns effects and plain state, never another agent core.
::
/-  *kademlia, *kademlia-agent, *content-routing, *content-routing-agent
/-  cd=content-discovery, cda=content-discovery-agent, *content-client
/+  kad=kademlia, cr=content-routing, discovery=content-discovery
/+  local=content-client-local
/+  streaming=content-client-stream
/+  scheme-record, scheme-admission, selection=content-client-records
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
  [defaults %off ~ 0v1 0v1 ~ ~ ~ ~]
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
  |=  [our=@p id=content-client-id result=content-client-result-1]
  ^-  action
  =.  active.state  (~(del by active.state) id)
  [~[[%complete-1 id result]] state]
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
  |=  [records=providers avoided=(unit locator)]
  ^-  (unit locator)
  |-
  ?~  records  ~
  =/  record=provider  i.records
  ?.  ?=(%serve -.status.body.record)  $(records t.records)
  =/  locs=locators  locations.status.body.record
  |-
  ?~  locs  ^$(records t.records)
  ?.  ?=(%scry -.i.locs)  $(locs t.locs)
  ?:  =(`i.locs avoided)  $(locs t.locs)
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
      %direct
    (direct-get id %urbit digest.query locations.query)
  ::
      %content
    ?.  (digest-valid:cr digest.query)  (fail our.bowl id %invalid)
    =/  retained=(unit local-content)  (~(get by local-content.state) digest.query)
    ?^  retained
      (finish our.bowl id [%get digest.query value.u.retained `locator.page.u.retained])
    (~(start streaming [state bowl]) id %urbit digest.query ~)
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
  |=  [id=@uv request=content-client-request-1]
  ^-  action
  ?>  (valid-id id)
  ?>  !(~(has by active.state) id)
  ?+    -.request  (~(begin local [state bowl]) id request)
      %scheme
    ?.  ?=(?(%urbit %groundwire) scheme.request)
      (fail our.bowl id %unsupported-scheme)
    ?:  =(%urbit scheme.request)
      $(request request.request)
    ?+    -.request.request  (~(begin local [state bowl]) id request)
        %resolve-name
      (resolve-name id scheme.request publisher.request.request namespace.request.request name.request.request)
    ::
        %get
      (scheme-get id scheme.request query.request.request)
    ::
        %search
      ?.  (topic-valid:discovery topic.request.request)
        (fail our.bowl id %invalid)
      (scheme-find id [%topic scheme.request topic.request.request])
    ==
  ::
      %set-config
    ?>  (valid-config value.request)
    [~ state(config value.request)]
  ::
      %set-verbosity
    [~ state(verbosity level.request)]
  ::
      %get
    (start-get bowl id query.request)
  ::
      %resolve-name
    (resolve-name id %urbit publisher.request namespace.request name.request)
  ::
      %search
    (start-search bowl id topic.request)
  ==
::
++  resolve-name
  |=  [id=@uv scheme=@tas publisher=@p namespace=@tas name=path]
  ^-  action
  =^  cards  state
    ?:  =(%urbit scheme)
      (start-get bowl id [%name publisher namespace name])
    (scheme-get id scheme [%name publisher namespace name])
  =/  op  (~(get by active.state) id)
  ?~  op  [cards state]
  =.  active.state
    %+  ~(put by active.state)  id
    ?+  -.u.op  u.op
      %pointer      [%resolve-pointer query.u.op]
      %scheme-find  [%scheme-resolve lower.u.op expected.u.op]
    ==
  [cards state]
::
++  scheme-find
  |=  [id=@uv expected=expectation:sa]
  ^-  action
  =/  allocation=allocation  take-content-id
  =.  state  next.allocation
  =/  lower=@uv  id.allocation
  =.  active.state  (~(put by active.state) id [%scheme-find lower expected])
  =/  command=command:ss:ms
    [dap.bowl /~/content-client/scheme/(scot %uv id)/(scot %uv lower) [%find expected]]
  :_  state
  ~[(local-poke our.bowl ?:(?=(%topic -.expected) %content-discovery %content-routing) %scheme-record-command-1 !>(command) /lower/scheme/(scot %uv id)/(scot %uv lower))]
::
++  scheme-get
  |=  [id=@uv scheme=@tas query=content-client-query]
  ^-  action
  ?-    -.query
      %direct
    (direct-get id scheme digest.query locations.query)
  ::
      %content
    ?.  (digest-valid:cr digest.query)  (fail our.bowl id %invalid)
    =/  retained  (~(get by local-content.state) digest.query)
    ?^  retained
      (finish our.bowl id [%get digest.query value.u.retained `locator.page.u.retained])
    (~(start streaming [state bowl]) id scheme digest.query ~)
  ::
      %name
    ?.  &((lte (met 0 publisher.query) 128) !=(%$ namespace.query) (name-valid:cr name.query))
      (fail our.bowl id %invalid)
    (scheme-find id [%pointer [scheme publisher.query] namespace.query name.query])
  ==
::
++  direct-get
  |=  [id=@uv scheme=@tas content=digest locations=locators]
  ^-  action
  ?.  (digest-valid:cr content)  (fail our.bowl id %invalid)
  =/  retained  (~(get by local-content.state) content)
  ?^  retained
    (finish our.bowl id [%get content value.u.retained `locator.page.u.retained])
  =/  source  (first-scry locations)
  ?~  source
    ?:  =(%urbit scheme)  (start-get bowl id [%content content])
    (scheme-get id scheme [%content content])
  =/  deadline=@da  (add now.bowl request-timeout.config.state)
  =.  active.state
    (~(put by active.state) id [%direct-scry scheme content u.source deadline])
  ?>  ?=(%scry -.u.source)
  :_  state
  :~  [%pass /direct-scry/(scot %uv id) %keen %.n spar.u.source]
      [%pass /direct-timeout/(scot %uv id)/(scot %da deadline) %arvo %b %wait deadline]
  ==
::
::  a direct hint is tried once. discovery stays pinned to its digest and scheme,
::  and must not choose the failed hint again from a provider announcement.
++  scry-failed
  |=  [id=@uv reason=content-client-failure]
  ^-  action
  =/  op  (~(got by active.state) id)
  ?.  ?=(%direct-scry -.op)  (fail our.bowl id reason)
  =/  retained  (~(get by local-content.state) content.value.op)
  ?^  retained
    (finish our.bowl id [%get content.value.op value.u.retained `locator.page.u.retained])
  (~(start streaming [state bowl]) id scheme.op content.value.op `source.value.op)
::
::  the lower agents authenticate records. recheck context and expiry, then
::  select revisions/conflicts without interpreting verifier-specific evidence.
++  scheme-result
  |=  reply=reply:ss:ms
  ^-  action
  ?.  ?=([%scheme @ @ ~] reply-path.reply)  [~ state]
  =/  id  (slaw %uv i.t.reply-path.reply)
  =/  lower  (slaw %uv i.t.t.reply-path.reply)
  ?~  id  [~ state]
  ?~  lower  [~ state]
  =/  op  (~(get by active.state) u.id)
  ?~  op  [~ state]
  ?:  ?=(%stream -.u.op)
    (~(done streaming [state bowl]) u.id u.lower result.reply)
  ?.  ?=(?(%scheme-find %scheme-find-except %scheme-resolve) -.u.op)  [~ state]
  ?.  =(?:(?=(%scheme-find-except -.u.op) lower.u.op lower.u.op) u.lower)  [~ state]
  ?:  ?=(%failed -.result.reply)
    %^  fail  our.bowl  u.id
    ?+  reason.result.reply  %dependency-failed
      %unsupported  %unsupported-scheme
      %unavailable  %dependency-unavailable
      %timeout      %request-timeout
      %busy         %busy
      %too-large    %too-large
    ==
  ?:  truncated.result.reply  (fail our.bowl u.id %dependency-failed)
  =/  expected=expectation:sa
    ?:(?=(%scheme-find-except -.u.op) expected.u.op expected.u.op)
  =/  selected
    %-  select:selection
    %+  skim  records.result.reply
    |=  rec=record:sr
    &((matches:scheme-admission expected body.rec) (fresh:scheme-record now.bowl body.rec))
  ?-    -.expected
      %pointer
    ?^  conflicts.selected  (fail our.bowl u.id %pointer-conflict)
    ?~  records.selected  (fail our.bowl u.id %pointer-not-found)
    =/  rec=record:sr  i.records.selected
    ?>  ?=(%pointer -.body.rec)
    =/  target=target  target.value.body.rec
    ?:  ?=(%scheme-resolve -.u.op)
      ?:  ?=(%deleted -.target)  (fail our.bowl u.id %pointer-not-found)
      (finish our.bowl u.id [%resolved target])
    ?-    -.target
        %content
      (scheme-get u.id scheme.publisher.expected [%content digest.target])
    ::
        %deleted
      (fail our.bowl u.id %pointer-not-found)
    ::
        %direct
      ?~  digest.target  (fail our.bowl u.id %unverifiable-direct)
      (direct-get u.id scheme.publisher.expected u.digest.target locations.target)
    ==
  ::
      %providers
    =/  values=(list record:sr)  records.selected
    =/  serving=?  |
    |-
    ?~  values
      (fail our.bowl u.id ?:(serving %unsupported-locator %provider-not-found))
    =/  rec=record:sr  i.values
    ?>  ?=(%provider -.body.rec)
    ?.  ?=(%serve -.status.value.body.rec)  $(values t.values)
    =/  source
      %-  first-scry
      %+  skim  locations.status.value.body.rec
      |=  loc=locator
      ?&  ?=(%scry -.loc)
          =(ship.spar.loc identifier.publisher.value.body.rec)
          ?.(?=(%scheme-find-except -.u.op) & !=(loc avoided.u.op))
      ==
    ?~  source  $(values t.values, serving &)
    (begin-scry bowl u.id content.expected u.source)
  ::
      %topic
    =/  visible=(list record:sr)
      %+  skim  records.selected
      |=  rec=record:sr
      ?+  -.body.rec  |
        %catalog  !withdrawn.value.body.rec
        %edge     !withdrawn.value.body.rec
      ==
    (finish our.bowl u.id [%search-scheme scheme.expected topic.expected visible conflicts.selected accepted.result.reply timed-out.result.reply])
  ::
      %key
    (fail our.bowl u.id %invalid)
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
    ?.  ?=(?(%pointer %resolve-pointer) -.u.op)  [~ state]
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
      ?:  ?=(%resolve-pointer -.u.op)
        ?:  ?=(%deleted -.target)  (fail our.bowl u.parent %pointer-not-found)
        (finish our.bowl u.parent [%resolved target])
      ?-    -.target
          %content
        (start-get bowl u.parent [%content digest.target])
      ::
          %direct
        ?~  digest.target
          (fail our.bowl u.parent %unverifiable-direct)
        (direct-get u.parent %urbit u.digest.target locations.target)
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
    ?.  ?=(?(%providers %providers-except) -.u.op)  [~ state]
    ?.  ?=(%providers -.result.notice)
      (fail our.bowl u.parent %dependency-failed)
    =/  records=providers  records.selection.value.result.notice
    ?~  records
      (fail our.bowl u.parent %provider-not-found)
    =/  source=(unit locator)
      (provider-scry records ?:(?=(%providers-except -.u.op) `avoided.u.op ~))
    ?~  source
      (fail our.bowl u.parent %unsupported-locator)
    (begin-scry bowl u.parent ?:(?=(%providers-except -.u.op) content.u.op content.u.op) u.source)
  ==
::
++  discovery-result
  |=  notice=operation-notice:cda
  ^-  action
  =/  path=path  reply-path.notice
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
  ?:  ?=([%lower %scheme @ @ ~] wire)
    =/  id  (slaw %uv i.t.t.wire)
    =/  lower  (slaw %uv i.t.t.t.wire)
    ?~  id  [~ state]
    ?~  lower  [~ state]
    =/  op  (~(get by active.state) u.id)
    ?~  op  [~ state]
    ?:  ?=(%stream -.u.op)
      (~(done streaming [state bowl]) u.id u.lower [%failed %dependency-failed])
    ?.  ?=(?(%scheme-find %scheme-find-except %scheme-resolve) -.u.op)  [~ state]
    ?.  =(u.lower ?:(?=(%scheme-find-except -.u.op) lower.u.op lower.u.op))  [~ state]
    (fail our.bowl u.id %dependency-failed)
  ?:  ?=([%local @ ~] wire)
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  [~ state]
    (~(nack local [state bowl]) u.id)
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
  ?:  ?=([?(%stream-scry %stream-flight %stream-discovery) *] wire)
    (~(arvo streaming [state bowl]) wire sign-arvo)
  ?:  ?=([?(%scry %direct-scry) @ ~] wire)
    ?.  ?=([%ames %sage *] sign-arvo)  [~ state]
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.id)
    ?~  op  [~ state]
    ?.  ?=(?(%scry %direct-scry) -.u.op)  [~ state]
    ?.  =(i.wire -.u.op)  [~ state]
    =/  scry=scry-operation
      ?:(?=(%direct-scry -.u.op) value.u.op value.u.op)
    =/  source=locator  source.scry
    ?.  ?=(%scry -.source)  [~ state]
    =/  sage=sage:mess:ames  sage.sign-arvo
    ?.  =(p.sage spar.source)  [~ state]
    =/  cleanup=(list card)
      ?:  ?=(%direct-scry -.u.op)
        :~  [%pass /direct-timeout/(scot %uv u.id)/(scot %da deadline.scry) %arvo %b %rest deadline.scry]
            [%pass wire %arvo %a %yawn p.sage]
        ==
      ~[(rest-card u.id deadline.scry) (yawn-card u.id p.sage)]
    ?~  q.sage
      =/  failed=action  (scry-failed u.id %remote-scry-empty)
      [(weld cleanup cards.failed) next.failed]
    =/  page=page  q.sage
    =/  value=(cask)  [p.page q.page]
    =/  encoded=@  (jam value)
    ?.  (lte (met 3 encoded) max-content-bytes.config.state)
      =/  failed=action  (scry-failed u.id %remote-scry-too-large)
      [(weld cleanup cards.failed) next.failed]
    ?.  =(content.scry (shax encoded))
      =/  failed=action  (scry-failed u.id %digest-mismatch)
      [(weld cleanup cards.failed) next.failed]
    =/  finished=action
      (finish our.bowl u.id [%get content.scry value `source])
    [(weld cleanup cards.finished) next.finished]
  ?:  ?=([?(%scry-timeout %direct-timeout) @ @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  [~ state]
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    =/  deadline=(unit @da)  (slaw %da i.t.t.wire)
    ?~  id  [~ state]
    ?~  deadline  [~ state]
    =/  op=(unit content-client-operation)
      (~(get by active.state) u.id)
    ?~  op  [~ state]
    ?.  ?=(?(%scry %direct-scry) -.u.op)  [~ state]
    ?.  =(?=(%direct-timeout i.wire) ?=(%direct-scry -.u.op))  [~ state]
    =/  scry=scry-operation
      ?:(?=(%direct-scry -.u.op) value.u.op value.u.op)
    ?.  =(deadline.scry u.deadline)  [~ state]
    =/  source=locator  source.scry
    ?.  ?=(%scry -.source)  [~ state]
    =/  failed=action  (scry-failed u.id %request-timeout)
    :_  next.failed
    :-  ?:  ?=(%direct-scry -.u.op)
          [%pass /direct-scry/(scot %uv u.id) %arvo %a %yawn spar.source]
        (yawn-card u.id spar.source)
    cards.failed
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
      [%x %operation @ ~]
    =/  id=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  id  ~
    =/  active=(unit content-client-operation)
      (~(get by active.state) u.id)
    ?~  active  ~
    ``noun+!>(`content-client-view`[%running u.active])
  ==
--
