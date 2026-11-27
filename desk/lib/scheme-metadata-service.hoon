::  shared local metadata driver for routing and discovery, not another agent.
/-  *scheme-metadata-service, ms=scheme-metadata-service, gw=groundwire-introduction
/+  metadata=scheme-metadata, records=scheme-record, service=scheme-record-service
/+  bridge=groundwire-introduction, crypto=urbit-record-crypto
=>  |%
::  export once per batch. neither private keys nor bundles enter metadata state.
++  sign-live
  |=  [our=@p now=@da bodies=(list body:sr)]
  ^-  (unit (list record:sr))
  ?~  bodies  `~
  ?.  .^(? %gu /(scot %p our)/gw-btc/(scot %da now)/$)  ~
  =/  exported=exported:gw
    ;;  exported:gw
    .^(* %gx /(scot %p our)/gw-btc/(scot %da now)/contact-bundle/v1/(scot %p our)/noun)
  ?.  ?=(%bundle -.exported)  ~
  =/  bundle=@  (jam value.exported)
  ?~  (decode:bridge our [%groundwire-1 bundle])  ~
  =/  out=(list record:sr)  ~
  =/  todo=(list body:sr)  bodies
  |-
  ?~  todo  `(flop out)
  ?.  =([%groundwire our] (publisher:records i.todo))  ~
  ?.  (body-valid:records i.todo)  ~
  =/  record=record:sr
    [i.todo [%groundwire-1 (sign:crypto our now (message:records i.todo)) `bundle]]
  $(todo t.todo, out [record out])
--
::  tests inject signing; the agent installs +sign-live explicitly.
=|  sign=$-([our=@p now=@da bodies=(list body:sr)] (unit (list record:sr)))
|_  [state=state:ms bowl=bowl:gall family=?(%routing %discovery) registry=registry:cs ready=? config=settings]
++  notify
  |=  [who=callback value=result:ms]
  ^-  card:agent:gall
  [%pass /metadata-reply %agent [our.bowl agent.who] %poke %scheme-metadata-reply-1 !>(`reply:ms`[path.who value])]
::
++  available
  |=  scheme=@tas
  ^-  (unit failure)
  ::  urbit keeps its existing authority; do not allocate a second revision ledger.
  ?.  =(%groundwire scheme)  `%unsupported
  ?.  ready  `%unavailable
  =/  entry  (~(get by entries.registry) scheme)
  ?~  entry  `%unsupported
  ?~  verifier.u.entry  `%unavailable
  ~
::
++  schedule
  ^-  action:ms
  =/  next=(unit @da)  ~(next-expiry metadata [metadata.state our.bowl now.bowl])
  =?  next  ?=(^ next)
    `?:((lte u.next now.bowl) (add ~m1 now.bowl) u.next)
  =?  next  ?=(^ origins.state)
    `?~(next (max (add ~s1 now.bowl) refresh-at.state) (min u.next (max (add ~s1 now.bowl) refresh-at.state)))
  =/  deadline=(unit @da)
    %-  ~(rep by tasks.state)
    |=  [[id=@uv task=task] out=(unit @da)]
    `?~(out deadline.task (min u.out deadline.task))
  =?  next  ?=(^ deadline)
    `?~(next u.deadline (min u.next u.deadline))
  ?:  =(next wake.state)  [~ state]
  :_  state(wake next)
  %+  weld
    ?~  wake.state  ~
    ~[[%pass /scheme-metadata/(scot %da u.wake.state) %arvo %b %rest u.wake.state]]
  ^-  (list card:agent:gall)
  ?~  next  ~
  ~[[%pass /scheme-metadata/(scot %da u.next) %arvo %b %wait u.next]]
::
::  check the complete batch before changing metadata or emitting any records.
++  prepare
  |=  bodies=(list body:sr)
  ^-  $%([%ok values=(list signed-record)] [%error reason=failure])
  ?:  (gth (add ~(wyt by tasks.state) (lent bodies)) 64)  [%error %busy]
  =/  signed  (sign our.bowl now.bowl bodies)
  ?~  signed  [%error %unavailable]
  =/  values  u.signed
  =/  total=@ud  pending-bytes.state
  =/  out=(list signed-record)  ~
  |-
  ?~  bodies
    ?^  values  [%error %invalid]
    [%ok (flop out)]
  ?~  values  [%error %invalid]
  ?.  =(i.bodies body.i.values)  [%error %invalid]
  =/  budget  (~(get by budgets.config) scheme:(publisher:records i.bodies))
  =/  size=@ud  (met 3 (jam i.values))
  =/  body-size=@ud  (met 3 (jam i.bodies))
  ?:  (gth size ?~(budget max-record-bytes.config record-bytes.u.budget))  [%error %too-large]
  ?^  budget
    ?:  |((gth body-size body-bytes.u.budget) (gth (met 3 (jam evidence.i.values)) evidence-bytes.u.budget))
      [%error %too-large]
    ?:  (gth (add total size) max-pending-bytes.config)  [%error %too-large]
    $(bodies t.bodies, values t.values, total (add total size), out [[i.values size body-size] out])
  ?:  (gth (add total size) max-pending-bytes.config)  [%error %too-large]
  $(bodies t.bodies, values t.values, total (add total size), out [[i.values size body-size] out])
::
::  only bodies are retained for refresh; every refresh obtains current evidence.
++  retain
  |=  values=(list signed-record)
  ^-  (unit state:ms)
  |-
  ?~  values  `state
  =/  key  (identity:service body.value.i.values)
  =/  old  (~(get by origins.state) key)
  =/  size=@ud  body-bytes.i.values
  =.  bytes.state  (add (sub bytes.state ?~(old 0 bytes.u.old)) size)
  ?:  (gth bytes.state 268.435.456)  ~
  =.  origins.state  (~(put by origins.state) key [body.value.i.values size])
  $(values t.values)
::
++  publish
  |=  [who=(unit callback) revision=@ud values=(list signed-record)]
  ^-  action:ms
  ?~  values
    :_  state
    ?~  who  ~
    ~[(notify u.who [%replication revision ~])]
  =/  batch=@uv  next.state
  =.  next.state  +(next.state)
  =.  batches.state  (~(put by batches.state) batch [who revision ~ ~])
  =/  cards=(list card:agent:gall)  ~
  =/  todo=(list signed-record)  values
  |-
  ?~  todo  [(flop cards) state]
  =/  id=@uv  next.state
  =.  next.state  +(next.state)
  =/  key=@ux  (record-key:records body.value.i.todo)
  =.  tasks.state
    (~(put by tasks.state) id [batch key (identity:service body.value.i.todo) (add now.bowl timeout.config) bytes.i.todo])
  =.  pending-bytes.state  (add pending-bytes.state bytes.i.todo)
  =/  old  (~(got by batches.state) batch)
  =.  batches.state  (~(put by batches.state) batch old(waiting (~(put in waiting.old) id)))
  =/  command=command:ss  [dap.bowl /metadata/(scot %uv id) [%publish value.i.todo]]
  %=  $
    todo    t.todo
    cards   [[%pass /metadata/(scot %uv id) %agent [our.bowl dap.bowl] %poke %scheme-record-command-1 !>(command)] cards]
  ==
::
++  start
  |=  [owner=@tas command=command:ms]
  ^-  action:ms
  =/  who=callback  [owner reply-path.command]
  =/  request=request:sm  request.command
  =/  denied  (available scheme.request)
  ?^  denied  [~[(notify who [%failed u.denied])] state]
  ?.  =(?=(?(%read-topic %write-topic) -.action.request) =(%discovery family))
    [~[(notify who [%failed %invalid])] state]
  =/  changed  (~(apply metadata [metadata.state our.bowl now.bowl]) owner request)
  ?+    -.result.changed  [~[(notify who result.changed)] state]
      %committed
    =/  prepared  (prepare bodies.result.changed)
    ?:  ?=(%error -.prepared)  [~[(notify who [%failed reason.prepared])] state]
    =/  retained  (retain values.prepared)
    ?~  retained  [~[(notify who [%failed %too-large])] state]
    =.  state  u.retained(metadata state.changed)
    =?  refresh-at.state  =(0 refresh-at.state)  (add now.bowl refresh.config)
    =^  cards=(list card:agent:gall)  state  (publish `who revision.result.changed values.prepared)
    =/  scheduled=action:ms  schedule
    [[(notify who [%committed revision.result.changed]) (weld cards cards.scheduled)] state.scheduled]
  ==
::
++  receive
  |=  [id=@uv result=result:ss]
  ^-  action:ms
  =/  task  (~(get by tasks.state) id)
  ?~  task  [~ state]
  =.  tasks.state  (~(del by tasks.state) id)
  =.  pending-bytes.state  (sub pending-bytes.state bytes.u.task)
  =/  batch  (~(got by batches.state) batch.u.task)
  =?  result  ?=(%done -.result)  result(records ~)
  =.  batch
    batch(waiting (~(del in waiting.batch) id), results [[key.u.task result] results.batch])
  ?^  waiting.batch
    =.  batches.state  (~(put by batches.state) batch.u.task batch)
    schedule
  =.  batches.state  (~(del by batches.state) batch.u.task)
  =/  scheduled=action:ms  schedule
  :_  state.scheduled
  ?~  callback.batch  cards.scheduled
  [(notify u.callback.batch [%replication revision.batch (flop results.batch)]) cards.scheduled]
::
::  bounded maintenance; failed signing leaves desired metadata intact for retry.
++  tick
  ^-  action:ms
  =.  wake.state  ~
  =/  cards=(list card:agent:gall)  ~
  =/  expired=(list @uv)
    %-  ~(rep by tasks.state)
    |=  [[id=@uv task=task] out=(list @uv)]
    ?:((lte deadline.task now.bowl) [id out] out)
  =^  cards=(list card:agent:gall)  state
    |-
    ?~  expired  [cards state]
    =^  more=(list card:agent:gall)  state  (receive i.expired [%failed %timeout])
    $(expired t.expired, cards (weld cards more))
  =/  due  (scag batch.config ~(due metadata [metadata.state our.bowl now.bowl]))
  =^  cards=(list card:agent:gall)  state
    |-
    ?~  due  [cards state]
    ?^  (available scheme.i.due)  $(due t.due)
    =/  changed  (~(expire metadata [metadata.state our.bowl now.bowl]) i.due)
    ?>  ?=(%committed -.result.changed)
    =/  prepared  (prepare bodies.result.changed)
    ?:  ?=(%error -.prepared)  $(due t.due)
    =/  retained  (retain values.prepared)
    ?~  retained  $(due t.due)
    =.  state  u.retained(metadata state.changed)
    =^  more=(list card:agent:gall)  state  (publish ~ revision.result.changed values.prepared)
    $(due t.due, cards (weld cards more))
  ?:  (gth refresh-at.state now.bowl)
    =/  scheduled=action:ms  schedule
    [(weld cards cards.scheduled) state.scheduled]
  =?  state  ?=(~ remaining.state)
    =/  queue=(list *)
      %-  ~(rep by origins.state)
      |=  [[key=* value=origin] out=(list *)]
      [key out]
    state(remaining queue, refresh-retry |)
  =/  left=@ud  batch.config
  =/  queue=(list *)  remaining.state
  |-
  ?:  |(=(0 left) ?=(~ queue))
    =.  remaining.state  queue
    =.  refresh-at.state
      (add now.bowl ?~(queue ?:(refresh-retry.state (min ~m1 refresh.config) refresh.config) ~s1))
    =/  scheduled=action:ms  schedule
    [(weld cards cards.scheduled) state.scheduled]
  =/  key  i.queue
  =/  rest=(list *)  t.queue
  =/  found  (~(get by origins.state) key)
  ?~  found  $(queue rest, left (dec left))
  ?.  (fresh:records now.bowl body.u.found)
    =.  origins.state  (~(del by origins.state) key)
    $(state state(bytes (sub bytes.state bytes.u.found)), queue rest, left (dec left))
  ?^  (available scheme:(publisher:records body.u.found))
    $(queue rest, left (dec left), refresh-retry.state &)
  =/  active=?
    %-  ~(rep by tasks.state)
    |=  [[id=@uv task=task] found=$~(| ?)]
    |(found =(identity.task key))
  ?:  active  $(queue rest, left (dec left))
  =/  prepared  (prepare ~[body.u.found])
  ?:  ?=(%error -.prepared)  $(queue rest, left (dec left), refresh-retry.state &)
  =^  more=(list card:agent:gall)  state  (publish ~ (revision:service body.u.found) values.prepared)
  $(cards (weld cards more), queue rest, left (dec left))
--
