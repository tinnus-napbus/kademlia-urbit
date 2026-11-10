::  Local origins, renewal, and operation accounting for %content-discovery.
::
/-  *kademlia, *kademlia-agent, *content-discovery, *content-discovery-agent, *bounded-poke
/-  ss=scheme-record-service
/+  adapter=content-record-adapter
/+  kad=kademlia, cd=content-discovery, delivery=bounded-poke
=/  kad-cfg=config  [20 20 3 12 %kademlia-urbit-v1]
=/  defaults=discovery-config  [20 3 12 ~m5 ~d1 ~h12 8 65.536 64 8 10.000]
=/  refresh-yield=@dr  ~s1
=/  max-wire-record-bytes=@ud  65.536
=/  max-wire-records=@ud  64
::  agents install the live jael reader; pure callers default to unknown.
=|  read-rift=$-([our=@p now=@da peer=@p] (unit @ud))
|_  $:  our=@p
        now=@da
        state=discovery-state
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
  ^-  discovery-state
  =/  fresh=discovery-state  *discovery-state
  %=  fresh
    config  defaults
    next-operation  0v1
    refresh-at  (add refresh.defaults now)
    outbound  ~(init delivery [now *delivery-state])
  ==
::
++  reset-state
  ^-  [(list card:agent:gall) discovery-state]
  =/  kept=[(list card:agent:gall) delivery-state]
    ~(reset delivery [now outbound.state])
  =/  fresh=discovery-state  init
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
  |=  cfg=discovery-config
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
      (gth max-records-per-key.cfg 0)
      (lte max-records-per-key.cfg max-wire-records)
      (gth max-records-per-publisher.cfg 0)
      (lte max-records-per-publisher.cfg max-records-per-key.cfg)
      (gth max-replica-keys.cfg 0)
  ==
::
++  set-config
  |=  cfg=discovery-config
  ^-  discovery-state
  ?>  (config-valid cfg)
  state(config cfg)
::
++  record-key
  |=  rec=record
  ^-  key
  (record-key:cd rec)
::
++  record-signer
  |=  rec=record
  ^-  node-id
  (record-publisher:cd rec)
::
++  record-revision
  |=  rec=record
  ^-  @ud
  (record-revision:cd rec)
::
++  record-auth-valid
  |=  rec=record
  ^-  ?
  =/  topic=topic-path
    ?-  -.rec
      %catalog  topic.body.value.rec
      %edge     parent.body.value.rec
    ==
  (record-valid:cd now topic verify rec)
::
++  values-for
  |=  target=key
  ^-  records
  =/  out=records
    (turn (discovery-leases:adapter now (~(gut by replicas.scheme.state) [%urbit target] ~)) |=(item=leased-record value.item))
  =/  collect
    |=  [entries=(map [key record-identity] record) values=records]
    ^-  records
    ?~  entries  values
    =/  values=records  $(entries l.entries, values values)
    =?  values  =(target -.p.n.entries)  [q.n.entries values]
    $(entries r.entries, values values)
  (collect origins.state out)
::
++  put-origin
  |=  rec=record
  ^-  discovery-state
  =/  payload=@  (jam rec)
  (put-origin-sized [rec (met 3 payload)])
::
::  put-origin-sized: admit a local record whose encoded size is already known.
::
++  put-origin-sized
  |=  incoming=sized-record
  ^-  discovery-state
  ?>  (lte bytes.incoming max-wire-record-bytes)
  ?>  (lte bytes.incoming max-record-bytes.config.state)
  =/  rec=record  value.incoming
  ?>  (record-auth-valid rec)
  =?  horizons.state  ?=(%catalog -.rec)
    (~(put by horizons.state) topic.body.value.rec (max expires.body.value.rec (~(gut by horizons.state) [topic.body.value.rec now])))
  =/  target=key  (record-key rec)
  =/  identity=record-identity  (identity-of:cd rec)
  =/  origin-key=[key record-identity]  [target identity]
  =/  old=(unit record)  (~(get by origins.state) origin-key)
  ?~  old
    =/  count
      |=  [entries=(map [key record-identity] record) total=@ud publisher=@ud]
      ^-  [total=@ud publisher=@ud]
      ?~  entries  [total publisher]
      =/  left=[total=@ud publisher=@ud]
        $(entries l.entries, total total, publisher publisher)
      =/  same-key=?  =(target -.p.n.entries)
      =/  total=@ud  ?:(same-key +(total.left) total.left)
      =/  publisher=@ud
        ?:  ?&  same-key
                =((record-signer rec) (record-signer q.n.entries))
            ==
          +(publisher.left)
        publisher.left
      $(entries r.entries, total total, publisher publisher)
    =/  counts=[total=@ud publisher=@ud]  (count origins.state 0 0)
    ?>  (lth total.counts max-records-per-key.config.state)
    ?>  (lth publisher.counts max-records-per-publisher.config.state)
    state(origins (~(put by origins.state) origin-key rec))
  ?>  (gth (record-revision rec) (record-revision u.old))
  state(origins (~(put by origins.state) origin-key rec))
::
::  retain withdrawals through the longest prior signed announcement lifetime.
++  withdrawal-bodies
  |=  topic=topic-path
  ^-  unsigned-records:cd
  =/  previous=(unit record)
    (~(get by origins.state) [(topic-key:cd topic) [%catalog self-id]])
  ?~  previous  ~
  ?>  ?=(%catalog -.u.previous)
  %+  revision-bodies:cd  topic
  :*  self-id
      +((~(gut by revisions.state) [topic 0]))
      (max (add now lease.config.state) (~(gut by horizons.state) [topic now]))
      &
      catalog.body.value.u.previous
  ==
::
++  operation-card
  |=  id=operation-id
  ^-  card:agent:gall
  =/  command=command:ss
    (discovery-request:adapter id (~(got by active.state) id))
  :*  %pass  /scheme-start/(scot %uv id)
      %agent  [our %content-discovery]
      %poke  %scheme-record-command-1  !>(command)
  ==
::
++  receive-scheme
  |=  [id=operation-id reply=result:ss]
  ^-  [(list card:agent:gall) operation-update]
  =/  found  (~(get by active.state) id)
  ?~  found  [~ ~ state]
  =/  result=operation-result  (discovery-result:adapter now u.found reply)
  =.  active.state  (~(del by active.state) id)
  =.  state
    ?:  (~(has in background.state) id)
      state(background (~(del in background.state) id))
    state(completed (~(put by completed.state) id result))
  [~ ~[[id result]] state]
::
++  start-operation
  |=  [id=operation-id kind=operation-kind]
  ^-  [(list card:agent:gall) discovery-state]
  ?>  (valid-id id)
  ?>  !(~(has by active.state) id)
  ?>  !(~(has by completed.state) id)
  =/  op=operation  kind
  =.  active.state  (~(put by active.state) id op)
  [[(operation-card id) ~] state]
::
++  next-operation-id
  ^-  [operation-id discovery-state]
  =/  id=operation-id  (end 6 next-operation.state)
  |-
  ?:  ?|  (~(has by active.state) id)
          (~(has by completed.state) id)
          (~(has by callbacks.state) id)
          (~(has by batches.state) id)
          (~(has by completed-public.state) id)
          (~(has in background.state) id)
      ==
    $(id (bump-id id))
  =.  next-operation.state  (bump-id id)
  [id state]
::
++  publishing-records
  ^-  (set [key record-identity])
  =/  collect
    |=  [entries=(map operation-id operation) targets=(set [key record-identity])]
    ^-  (set [key record-identity])
    ?~  entries  targets
    =/  targets=(set [key record-identity])
      $(entries l.entries, targets targets)
    =/  op=operation  q.n.entries
    =?  targets  ?=(%publish -.kind.op)
      (~(put in targets) [key.kind.op (identity-of:cd value.kind.op)])
    $(entries r.entries, targets targets)
  (collect active.state ~)
::
++  refresh-card
  ^-  card:agent:gall
  [%pass /refresh %arvo %b %wait refresh-at.state]
::
++  refresh-origins
  ^-  [(list card:agent:gall) discovery-state]
  =/  publishing=(set [key record-identity])  publishing-records
  =/  queue=(list [key record-identity])  refresh-queue.state
  =?  queue  ?=(~ queue)
    =/  collect
      |=  [entries=(map [key record-identity] record) out=(list [key record-identity])]
      ^-  (list [key record-identity])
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
  =/  target=[key record-identity]  i.queue
  =/  remaining=(list [key record-identity])  t.queue
  ?:  (~(has in publishing) target)
    $(queue remaining, left (dec left))
  =/  found=(unit record)  (~(get by origins.state) target)
  ?~  found
    $(queue remaining, left (dec left))
  =/  rec=record  u.found
  ?.  (lth now (record-expiry:cd rec))
    $(queue remaining, left (dec left))
  =^  id  state  next-operation-id
  =^  started  state  (start-operation id [%publish rec -.target])
  =.  background.state  (~(put in background.state) id)
  %=  $
    queue  remaining
    left   (dec left)
    cards  (weld (flop started) cards)
  ==
::
++  start-publish
  |=  [id=operation-id rec=record]
  ^-  [(list card:agent:gall) discovery-state]
  =/  payload=@  (jam rec)
  =/  size=@ud  (met 3 payload)
  =.  state  (put-origin-sized [rec size])
  (start-operation id [%publish rec (record-key rec)])
::
++  start-browse
  |=  [id=operation-id topic=topic-path]
  ^-  [(list card:agent:gall) discovery-state]
  ?>  (topic-valid:cd topic)
  (start-operation id [%browse topic (topic-key:cd topic)])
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
  |=  [ship=@p request=discovery-request-id message=discovery-message]
  ^-  [(list card:agent:gall) discovery-state]
  =/  deadline=@da  (add request-timeout.config.state now)
  =/  note=note:agent:gall
    [%agent [ship %content-discovery] %poke %content-discovery-message !>(message)]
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
  ^-  discovery-state
  ?>  (valid-id id)
  ?>  !(~(has by active.state) id)
  state(completed (~(del by completed.state) id))
--
