::  Local origins, renewal, and operation accounting for %content-routing.
::
/-  *kademlia, *kademlia-agent, *content-routing, *content-routing-agent, *bounded-poke
/-  ss=scheme-record-service
/+  adapter=content-record-adapter
/+  kad=kademlia, cr=content-routing, delivery=bounded-poke
=/  kad-cfg=config  [20 20 3 12 %kademlia-urbit-v1]
=/  defaults=content-config  [20 3 12 ~m5 ~d1 ~h12 8 65.536 64 10.000]
=/  refresh-yield=@dr  ~s1
=/  max-wire-record-bytes=@ud  65.536
=/  max-wire-records=@ud  64
::  agents install the live jael reader; pure callers default to unknown.
=|  read-rift=$-([our=@p now=@da peer=@p] (unit @ud))
|_  $:  our=@p
        now=@da
        state=content-state
        verify=verifier
    ==
++  self-id
  ^-  node-id
  (~(ship-to-node kad kad-cfg) our)
::
::  valid-id: require public operation ids to fit in 64 bits.
::
++  valid-id
  |=  id=@
  ^-  ?
  (lte (met 0 id) 64)
::
++  bump-id
  |=  id=@
  ^-  @uv
  (end 6 +(id))
::
++  init
  ^-  content-state
  =/  fresh=content-state  *content-state
  %=  fresh
    config  defaults
    next-operation  0v1
    refresh-at  (add refresh.defaults now)
    outbound  ~(init delivery [now *delivery-state])
  ==
::
++  reset-state
  ^-  [(list card:agent:gall) content-state]
  =/  kept=[(list card:agent:gall) delivery-state]
    ~(reset delivery [now outbound.state])
  =/  fresh=content-state  init
  =.  outbound.fresh  +.kept
  =.  snapshot.scheme.fresh  snapshot.scheme.state
  =.  ready.scheme.fresh  ready.scheme.state
  =.  next.scheme.fresh  next.scheme.state
  =.  next.admissions.scheme.fresh  next.admissions.scheme.state
  :_  fresh
  ?~  wake.scheme.state  -.kept
  [[%pass /scheme-admission/(scot %da u.wake.scheme.state) %arvo %b %rest u.wake.scheme.state] -.kept]
::
++  config-valid
  |=  cfg=content-config
  ^-  ?
  ?&  (gth replication.cfg 0)
      (gth concurrency.cfg 0)
      (lte concurrency.cfg replication.cfg)
      (gth global-concurrency.cfg 0)
      (gth request-timeout.cfg 0)
      (gth lease.cfg 0)
      (gth refresh.cfg 0)
      (lth refresh.cfg lease.cfg)
      (gth refresh-batch.cfg 0)
      (gth max-record-bytes.cfg 0)
      (lte max-record-bytes.cfg max-wire-record-bytes)
      (gth max-providers.cfg 0)
      (lte max-providers.cfg max-wire-records)
      (gth max-replica-keys.cfg 0)
  ==
::
++  set-config
  |=  cfg=content-config
  ^-  content-state
  ?>  (config-valid cfg)
  state(config cfg)
::
++  record-key
  |=  rec=record
  ^-  key
  ?-  -.rec
    %pointer   key.body.value.rec
    %provider  (provider-key:cr content.body.value.rec)
  ==
::
++  record-revision
  |=  rec=record
  ^-  @ud
  ?-  -.rec
    %pointer   revision.body.value.rec
    %provider  revision.body.value.rec
  ==
::
++  record-expiry
  |=  rec=record
  ^-  (unit @da)
  ?-  -.rec
    %pointer   expires.body.value.rec
    %provider  `expires.body.value.rec
  ==
::
++  record-auth-valid
  |=  rec=record
  ^-  ?
  ?-    -.rec
      %pointer
    =/  body=pointer-body  body.value.rec
    (pointer-valid:cr now namespace.body key.body publisher.body verify value.rec)
  ::
      %provider
    (provider-valid:cr now content.body.value.rec verify value.rec)
  ==
::
++  values-for
  |=  target=key
  ^-  records
  =/  out=records
    (turn (routing-leases:adapter now (~(gut by replicas.scheme.state) [%urbit target] ~)) |=(item=leased-record value.item))
  =/  origin=(unit record)  (~(get by origins.state) target)
  ?~  origin  out
  [u.origin out]
::
++  put-origin
  |=  rec=record
  ^-  content-state
  =/  payload=@  (jam rec)
  (put-origin-sized [rec (met 3 payload)])
::
::  put-origin-sized: admit a local record whose encoded size is already known.
::
++  put-origin-sized
  |=  incoming=sized-record
  ^-  content-state
  ?>  (lte bytes.incoming max-wire-record-bytes)
  ?>  (lte bytes.incoming max-record-bytes.config.state)
  =/  rec=record  value.incoming
  ?>  (record-auth-valid rec)
  =/  target=key  (record-key rec)
  =/  old=(unit record)  (~(get by origins.state) target)
  ?~  old  state(origins (~(put by origins.state) target rec))
  ?>  (gth (record-revision rec) (record-revision u.old))
  state(origins (~(put by origins.state) target rec))
::
++  operation-card
  |=  id=operation-id
  ^-  card:agent:gall
  =/  command=command:ss
    (routing-request:adapter id (~(got by active.state) id))
  :*  %pass  /scheme-start/(scot %uv id)
      %agent  [our %content-routing]
      %poke  %scheme-record-command-1  !>(command)
  ==
::
++  receive-scheme
  |=  [id=operation-id reply=result:ss]
  ^-  [(list card:agent:gall) operation-update]
  =/  found  (~(get by active.state) id)
  ?~  found  [~ ~ state]
  =/  result=operation-result  (routing-result:adapter now u.found reply)
  =.  active.state  (~(del by active.state) id)
  =.  state
    ?:  (~(has in background.state) id)
      state(background (~(del in background.state) id))
    state(completed (~(put by completed.state) id result))
  [~ ~[[id result]] state]
::
++  start-operation
  |=  [id=operation-id kind=operation-kind]
  ^-  [(list card:agent:gall) content-state]
  ?>  (valid-id id)
  ?>  !(~(has by active.state) id)
  ?>  !(~(has by completed.state) id)
  =/  op=operation  kind
  =.  active.state  (~(put by active.state) id op)
  [[(operation-card id) ~] state]
::
++  next-operation-id
  ^-  [operation-id content-state]
  =/  id=operation-id  (end 6 next-operation.state)
  |-
  ?:  ?|  (~(has by active.state) id)
          (~(has by completed.state) id)
          (~(has by callbacks.state) id)
          (~(has in background.state) id)
      ==
    $(id (bump-id id))
  =.  next-operation.state  (bump-id id)
  [id state]
::
++  publishing-keys
  ^-  (set key)
  =/  collect
    |=  [entries=(map operation-id operation) targets=(set key)]
    ^-  (set key)
    ?~  entries  targets
    =/  targets=(set key)  $(entries l.entries, targets targets)
    =/  op=operation  q.n.entries
    =?  targets  ?=(%publish -.kind.op)
      (~(put in targets) key.kind.op)
    $(entries r.entries, targets targets)
  (collect active.state ~)
::
++  refresh-card
  ^-  card:agent:gall
  [%pass /refresh %arvo %b %wait refresh-at.state]
::
++  refresh-origins
  ^-  [(list card:agent:gall) content-state]
  =/  publishing=(set key)  publishing-keys
  =/  queue=(list key)  refresh-queue.state
  =?  queue  ?=(~ queue)
    =/  collect
      |=  [entries=(map key record) out=(list key)]
      ^-  (list key)
      ?~  entries  out
      $(entries r.entries, out [p.n.entries $(entries l.entries, out out)])
    (collect origins.state ~)
  =/  cards=(list card:agent:gall)  ~
  =/  left=@ud  refresh-batch.config.state
  |-
  ?:  |(?=(~ queue) =(0 left))
    =.  refresh-queue.state  queue
    =/  delay=@dr  ?:(?=(~ queue) refresh.config.state refresh-yield)
    =.  refresh-at.state  (add delay now)
    [(flop [refresh-card cards]) state]
  =/  target=key  i.queue
  =/  remaining=(list key)  t.queue
  ?:  (~(has in publishing) target)
    $(queue remaining, left (dec left))
  =/  found=(unit record)  (~(get by origins.state) target)
  ?~  found
    $(queue remaining, left (dec left))
  =/  rec=record  u.found
  =/  expires=(unit @da)  (record-expiry rec)
  ?:  ?&  ?=(^ expires)
          (gte now u.expires)
      ==
    $(queue remaining, left (dec left))
  =^  id  state  next-operation-id
  =^  started  state  (start-operation id [%publish rec target])
  =.  background.state  (~(put in background.state) id)
  %=  $
    queue  remaining
    left   (dec left)
    cards  (weld (flop started) cards)
  ==
::
++  start-publish
  |=  [id=operation-id rec=record]
  ^-  [(list card:agent:gall) content-state]
  =/  payload=@  (jam rec)
  =/  size=@ud  (met 3 payload)
  =.  state  (put-origin-sized [rec size])
  (start-operation id [%publish rec (record-key rec)])
::
++  start-find-pointer
  |=  [id=operation-id namespace=@tas publisher=node-id name=path]
  ^-  [(list card:agent:gall) content-state]
  ?>  (identity-valid:cr publisher)
  =/  target=key  (pointer-key:cr namespace publisher name)
  (start-operation id [%find-pointer namespace publisher target name])
::
++  start-find-providers
  |=  [id=operation-id content=digest]
  ^-  [(list card:agent:gall) content-state]
  ?>  (digest-valid:cr content)
  (start-operation id [%find-providers content (provider-key:cr content)])
::
++  fail-operation
  |=  id=operation-id
  ^-  [(list card:agent:gall) operation-update]
  ?.  (valid-id id)  [~ ~ state]
  =/  found=(unit operation)  (~(get by active.state) id)
  ?~  found  [~ ~ state]
  =.  active.state  (~(del by active.state) id)
  ?:  (~(has in background.state) id)
    [~ ~ state(background (~(del in background.state) id))]
  =/  result=operation-result  [%failed %dependency-failed]
  =.  completed.state  (~(put by completed.state) id result)
  [~ ~[[id result]] state]
::
++  send-response
  |=  [ship=@p request=content-request-id message=content-message]
  ^-  [(list card:agent:gall) content-state]
  =/  deadline=@da  (add request-timeout.config.state now)
  =/  note=note:agent:gall
    [%agent [ship %content-routing] %poke %content-routing-message !>(message)]
  =/  sent=[delivery-id delivery-update]
    (~(enqueue-at delivery [now outbound.state]) (read-rift our now ship) ship deadline [%response request] note)
  =.  outbound.state  state.+.sent
  [cards.+.sent state]
::
::  find peers whose saved continuity no longer matches jael, including
::  acknowledged pokes still awaiting a response.
++  changed-peers
  ^-  (set @p)
  =/  changed=(set @p)  ~
  =/  gates=(list [p=@p q=peer-delivery])  ~(tap by peers.outbound.state)
  =.  changed
    |-
    ?~  gates  changed
    =?  changed  (stale-rift:delivery rift.q.i.gates (read-rift our now p.i.gates))
      (~(put in changed) p.i.gates)
    $(gates t.gates)
  =/  requests=(list [p=@uv q=pending-request:ss])  ~(tap by pending.scheme.state)
  |-
  ?~  requests  changed
  =/  peer=@p  ship.q.i.requests
  =?  changed  (stale-rift:delivery rift.q.i.requests (read-rift our now peer))
    (~(put in changed) peer)
  $(requests t.requests)
::
++  get-operation
  |=  id=operation-id
  ^-  (unit operation-view)
  ?.  (valid-id id)  ~
  =/  active=(unit operation)  (~(get by active.state) id)
  ?^  active  `[%running u.active]
  =/  done=(unit operation-result)  (~(get by completed.state) id)
  ?~  done  ~
  `[%complete u.done]
::
++  forget
  |=  id=operation-id
  ^-  content-state
  ?>  (valid-id id)
  ?>  !(~(has by active.state) id)
  state(completed (~(del by completed.state) id))
--
