::  Pure state transitions and card construction for the Kademlia agent.
::
/-  *kademlia, *kademlia-agent, *bounded-poke
/-  sr=scheme-routing, cs=content-scheme
/-  ic=peer-introduction-coordinator, ip=peer-introduction-policy
/-  pi=peer-introduction, ea=peer-discovery-export-agent, de=peer-discovery-export
/+  kad=kademlia, delivery=bounded-poke
/+  overlays=scheme-routing, schemes=content-scheme
/+  introductions=kademlia-introduction
/+  peer-codec=peer-introduction, exporter=peer-discovery-export-agent
=/  cfg=config  [20 20 3 12 %kademlia-urbit-v1]
=/  protocol=protocol-version  %kademlia-v3
=/  default-request-timeout=@dr  ~m5
=/  default-refresh-interval=@dr  ~h1
=/  refresh-yield=@dr  ~s1
=/  max-fails=@ud  3
=/  max-response-nodes=@ud  20
::  agents install the live jael reader; pure callers default to unknown.
=|  read-rift=$-([our=@p now=@da peer=@p] (unit @ud))
=/  introduction-available=$-([our=@p now=@da agent=@tas] ?)
  |=  [our=@p now=@da agent=@tas]
  &
|_  $:  our=@p
        now=@da
        src=@p
        state=agent-state
    ==
++  self-id
  ^-  node-id
  (~(ship-to-node kad cfg) our)
::
::  valid-id: require lookup and peer request IDs to fit in 64 bits.
::
++  valid-id
  |=  id=@
  ^-  ?
  (lte (met 0 id) 64)
::
::  valid-node-id: expose the configured 128-bit node-ID validation.
::
++  valid-node-id
  |=  id=node-id
  ^-  ?
  (~(valid-node kad cfg) id)
::
::  bump-id: advance a counter modulo the 64-bit ID space.
::
++  bump-id
  |=  id=@
  ^-  @uv
  (end 6 +(id))
::
::  take-request-id: allocate an unused peer request ID.
::
++  take-request-id
  ^-  [request-id agent-state]
  =/  id=request-id  (end 6 next-request.state)
  |-
  ?:  (~(has by pending.state) id)
    $(id (bump-id id))
  =.  next-request.state  (bump-id id)
  [id state]
::
::  take-lookup-id: allocate an unused internally-owned lookup ID.
::
++  take-lookup-id
  ^-  [lookup-id agent-state]
  =/  id=lookup-id  (end 6 next-lookup.state)
  |-
  ?:  ?|  (~(has by active.state) id)
          (~(has by completed.state) id)
          (~(has by callbacks.state) id)
          =(maintenance.state `id)
      ==
    $(id (bump-id id))
  =.  next-lookup.state  (bump-id id)
  [id state]
::
++  init
  ^-  agent-state
  :*  ~(reconcile overlays [cfg self-id now default-registry:schemes *state:sr])
      default-registry:schemes
      ~  ~  ~  ~  0v1
      [default-request-timeout default-refresh-interval]
      ~  0v1
      `(add default-refresh-interval now)
      ~
      ~(init delivery [now *delivery-state])
      *state:ic  ~  ~  0v1
      *state:ea
  ==
::
::  reset-state: reset protocol state without forgetting Gall pokes already sent.
::
++  reset-state
  ^-  [(list card:agent:gall) agent-state]
  =/  kept=[(list card:agent:gall) delivery-state]
    ~(reset delivery [now outbound.state])
  =^  intro-cards  state  ~(reset introductions(available introduction-available) [our now cfg state])
  =^  export-cards  state  export-cancel
  =/  fresh=agent-state  init
  =.  outbound.fresh  +.kept
  =.  introductions.fresh  introductions.state
  =.  next-introduction.fresh  next-introduction.state
  =.  exports.fresh  exports.state
  [(weld export-cards (weld intro-cards -.kept)) fresh]
::
::  refresh-card: recreate the one currently expected global refresh wake.
::
++  refresh-card
  ^-  (list card:agent:gall)
  ?~  refresh-at.state  ~
  :~  [%pass /refresh/(scot %da u.refresh-at.state) %arvo %b %wait u.refresh-at.state]
  ==
::
++  complete
  |=  [id=lookup-id lup=lookup result=(list node-id)]
  ^-  agent-state
  =.  active.state  (~(del by active.state) id)
  =.  contexts.state  (~(del by contexts.state) id)
  =.  completed.state  (~(put by completed.state) id [target.lup result])
  state
::
++  advance
  |=  [id=lookup-id lup=lookup]
  ^-  [(list card:agent:gall) lookup-update]
  =.  active.state  (~(put by active.state) id lup)
  =^  intro-cards  state  (~(prepare introductions(available introduction-available) [our now cfg state]) id)
  =.  lup  (~(got by active.state) id)
  =/  dispatched=[peers=(list node-id) state=lookup]
    (~(dispatch-ready kad cfg) lup |=(peer=node-id (~(ready introductions [our now cfg state]) id peer)))
  =.  lup  state.dispatched
  =.  active.state  (~(put by active.state) id lup)
  =/  result=(unit (list node-id))  (~(lookup-result kad cfg) lup)
  ?^  result
    =.  state  (complete id lup u.result)
    =^  cancelled  state  (~(cancel introductions(available introduction-available) [our now cfg state]) id)
    [(weld intro-cards cancelled) `id state]
  =/  peers=(list node-id)  peers.dispatched
  =^  progress-cards  state  (progress id lup)
  =/  cards=(list card:agent:gall)  (flop progress-cards)
  |-
  ?~  peers  [(weld intro-cards (flop cards)) ~ state]
  =/  peer=node-id  i.peers
  =^  request  state  take-request-id
  =/  deadline=@da  (add request-timeout.settings.state now)
  =/  ship=@p  (~(node-to-ship kad cfg) peer)
  =/  context  (~(got by contexts.state) id)
  =/  message=peer-message
    [%find-node protocol scheme.context (~(has by overlays.routing.state) scheme.context) request target.lup]
  =/  note=note:agent:gall
    [%agent [ship %kademlia] %poke %kademlia-message-3 !>(message)]
  =/  rift=(unit @ud)  (read-rift our now ship)
  =/  enqueued=[delivery-id delivery-update]
    (~(enqueue-at delivery [now outbound.state]) rift ship deadline [%request request] note)
  =.  outbound.state  state.+.enqueued
  =/  pending=pending-request  [id peer now deadline -.enqueued rift]
  =.  pending.state  (~(put by pending.state) request pending)
  =/  timer=card:agent:gall
    [%pass /timeout/(scot %uv request) %arvo %b %wait deadline]
  $(peers t.peers, cards (weld cards.+.enqueued [timer cards]))
::
++  fail-request
  |=  [request=request-id cancel=?]
  ^-  [(list card:agent:gall) lookup-update]
  ?.  (valid-id request)  [~ ~ state]
  =/  pending=(unit pending-request)  (~(get by pending.state) request)
  ?~  pending  [~ ~ state]
  =/  pen=pending-request  u.pending
  =/  ship=@p  (~(node-to-ship kad cfg) peer.pen)
  =/  dropped=delivery-update
    (~(cancel delivery [now outbound.state]) ship delivery.pen)
  =.  outbound.state  state.dropped
  =.  pending.state  (~(del by pending.state) request)
  =/  cancellation=(list card:agent:gall)
    ?:  cancel
      :~  [%pass /timeout/(scot %uv request) %arvo %b %rest deadline.pen]
      ==
    ~
  =/  active=(unit lookup)  (~(get by active.state) lookup.pen)
  =.  cancellation  (weld cards.dropped cancellation)
  ?~  active  [cancellation ~ state]
  =/  context  (~(got by contexts.state) lookup.pen)
  =^  failed  routing.state
    (~(timeout overlays [cfg self-id now registry.state routing.state]) peer.pen max-fails [scheme.context epoch.context u.active])
  =/  advanced=[(list card:agent:gall) lookup-update]
    (advance lookup.pen lookup.failed)
  [(weld cancellation -.advanced) +.advanced]
::
::  ordinary contacts use the same evidence-table encoding as introduced peers.
::
++  pack-nodes
  |=  ids=(list node-id)
  ^-  [count=@ud packed=@]
  =/  bounded=(list node-id)  (scag max-response-nodes ids)
  [(lent bounded) (need (encode:peer-codec default-limits:peer-codec (turn bounded |=(id=node-id `contact:pi`[id ~]))))]
::
::  enforce the response size before cue, then validate references and count.
::
++  valid-node-payload
  |=  [count=@ud packed=@]
  ^-  ?
  ?:  (gth count max-response-nodes)  |
  =/  decoded  (decode:peer-codec default-limits:peer-codec packed)
  ?~  decoded  |
  =(count (lent peers.u.decoded))
::
::  convenience for callers that only need the ids of a validated page.
::
++  unpack-nodes
  |=  [count=@ud packed=@]
  ^-  (list node-id)
  ?>  (valid-node-payload count packed)
  (turn peers:(need (decode:peer-codec default-limits:peer-codec packed)) |=(peer=peer:pi id.peer))
::
++  receive-nodes
  |=  [request=request-id count=@ud packed=@]
  ^-  [(list card:agent:gall) lookup-update]
  (receive-scheme-nodes %urbit request count packed)
::
++  receive-scheme-nodes
  |=  [tag=scheme:cs request=request-id count=@ud packed=@]
  ^-  [(list card:agent:gall) lookup-update]
  ?.  (scheme-valid:schemes tag)  [~ ~ state]
  ?.  (valid-id request)  [~ ~ state]
  =/  pending=(unit pending-request)  (~(get by pending.state) request)
  ?~  pending  [~ ~ state]
  =/  pen=pending-request  u.pending
  =/  context  (~(got by contexts.state) lookup.pen)
  ?.  =(tag scheme.context)  [~ ~ state]
  =/  sender=node-id  (~(ship-to-node kad cfg) src)
  ?.  =(sender peer.pen)  [~ ~ state]
  ?:  (gth count max-response-nodes)  (fail-request request &)
  =/  decoded  (decode:peer-codec default-limits:peer-codec packed)
  ?~  decoded  (fail-request request &)
  ?.  =(count (lent peers.u.decoded))
    (fail-request request &)
  =^  ids  state  (admit-peers lookup.pen (contacts:peer-codec u.decoded))
  =.  pending.state  (~(del by pending.state) request)
  =/  cancellation=card:agent:gall
    [%pass /timeout/(scot %uv request) %arvo %b %rest deadline.pen]
  =/  active=(unit lookup)  (~(get by active.state) lookup.pen)
  ?~  active  [[cancellation ~] ~ state]
  =^  received  routing.state
    (~(receive overlays [cfg self-id now registry.state routing.state]) tag sender (scag k.cfg ids) [scheme.context epoch.context u.active])
  =/  advanced=[(list card:agent:gall) lookup-update]
    (advance lookup.pen lookup.received)
  [[cancellation -.advanced] +.advanced]
::
++  receive-find-node
  |=  [request=request-id target=node-id]
  ^-  [(list card:agent:gall) agent-state]
  (receive-scheme-find %urbit & request target)
::
++  receive-scheme-find
  |=  [tag=scheme:cs joined=? request=request-id target=node-id]
  ^-  [(list card:agent:gall) agent-state]
  ?.  (scheme-valid:schemes tag)  [~ state]
  ?.  (valid-id request)  [~ state]
  ?.  (~(valid-node kad cfg) target)  [~ state]
  =/  sender=node-id  (~(ship-to-node kad cfg) src)
  =.  routing.state
    (~(heard overlays [cfg self-id now registry.state routing.state]) tag sender joined)
  =/  nearest=(unit contacts)
    (~(nearest overlays [cfg self-id now registry.state routing.state]) tag target k.cfg `sender)
  ?~  nearest  [~ state]
  %-  apply-export
    %+  ~(submit exporter(available introduction-available) [export-bowl exports.state])
      policy.introductions.state
    :*  src  request  tag
        (turn u.nearest |=(con=contact [id.con (~(node-to-ship kad cfg) id.con)]))
        (add request-timeout.settings.state now)
    ==
::
::  retained, not-yet-introduced evidence has a separate global budget. peers
::  whose evidence cannot fit are omitted rather than dispatched without it.
++  evidence-bytes
  |=  proofs=(list evidence:pi)
  ^-  @ud
  (roll proofs |=([proof=evidence:pi total=@ud] (add total (met 3 payload.proof))))
::
++  admit-peers
  |=  [id=lookup-id peers=(list contact:pi)]
  ^-  [(list node-id) agent-state]
  ?.  (~(required introductions [our now cfg state]) id)
    [(turn peers |=(peer=contact:pi id.peer)) state]
  =/  gate  (~(gut by gates.state) id *introduction-gate)
  =/  bytes=@ud
    =/  entries  gates.state
    |-
    ?~  entries  0
    ;:  add  $(entries l.entries)  $(entries r.entries)
      =/  proofs  evidence.q.n.entries
      |-
      ?~  proofs  0
      ;:  add  (evidence-bytes q.n.proofs)  $(proofs l.proofs)  $(proofs r.proofs)  ==
    ==
  =/  local=@ud
    =/  proofs  evidence.gate
    |-
    ?~  proofs  0
    ;:  add  (evidence-bytes q.n.proofs)  $(proofs l.proofs)  $(proofs r.proofs)  ==
  =/  ids=(list node-id)  ~
  |-
  ?~  peers  [(flop ids) state(gates (~(put by gates.state) id gate))]
  =/  peer  i.peers
  ?:  ?|  =(~ evidence.peer)
          (~(has by evidence.gate) id.peer)
          (~(has by waiting.gate) id.peer)
          (~(has in approved.gate) id.peer)
      ==
    $(peers t.peers, ids [id.peer ids])
  =/  size  (evidence-bytes evidence.peer)
  ?:  |((gth (add local size) 4.194.304) (gth (add bytes size) 67.108.864) (gte ~(wyt by evidence.gate) 400))
    $(peers t.peers)
  $(peers t.peers, ids [id.peer ids], local (add local size), bytes (add bytes size), gate gate(evidence (~(put by evidence.gate) id.peer evidence.peer)))
::
++  export-bowl
  ^-  bowl:gall
  %*(. *bowl:gall our our, src src, dap %kademlia, now now)
::
++  apply-export
  |=  update=update:ea
  ^-  [(list card:agent:gall) agent-state]
  =.  exports.state  state.update
  =/  cards  cards.update
  =/  responses  responses.update
  |-
  ?~  responses  [cards state]
  =/  response  i.responses
  ?.  (~(has by overlays.routing.state) scheme.response)
    $(responses t.responses)
  ::  leave room for encoding overhead; the exporter bounds opaque bytes.
  ::  shrink by halves if necessary, never jam every growing prefix.
  =/  contacts  contacts.response
  =/  payload=[count=@ud packed=@]
    |-
    =/  encoded  (encode:peer-codec default-limits:peer-codec contacts)
    ?^  encoded  [(lent contacts) u.encoded]
    $(contacts (scag (div (lent contacts) 2) contacts))
  =/  message=peer-message  [%nodes protocol scheme.response id.response count.payload packed.payload]
  =/  note=note:agent:gall
    [%agent [peer.response %kademlia] %poke %kademlia-message-3 !>(message)]
  =/  sent=[delivery-id delivery-update]
    (~(enqueue-at delivery [now outbound.state]) (read-rift our now peer.response) peer.response (add now request-timeout.settings.state) [%response id.response] note)
  $(responses t.responses, cards (weld cards cards.+.sent), state state(outbound state.+.sent))
::
++  export-sign
  |=  [wire=wire sign=sign:agent:gall]
  (apply-export (~(sign exporter(available introduction-available) [export-bowl exports.state]) wire sign))
::
++  export-timeout
  |=  deadline=@da
  (apply-export (~(timeout exporter(available introduction-available) [export-bowl exports.state]) deadline))
::
++  export-restore
  (apply-export ~(restore exporter(available introduction-available) [export-bowl exports.state]))
::
++  export-cancel
  (apply-export ~(cancel exporter(available introduction-available) [export-bowl exports.state]))
::
::  peer-breach: clear transport state and snapshot every pending request for
::  the old peer, including acknowledged pokes still awaiting a response.
++  peer-breach
  |=  peer=@p
  ^-  [cards=(list card:agent:gall) requests=(list @uv) state=agent-state]
  =^  cards  outbound.state  (~(breach delivery [now outbound.state]) peer)
  =/  id=node-id  (~(ship-to-node kad cfg) peer)
  =.  gates.state
    (~(run by gates.state) |=(gate=introduction-gate gate(approved (~(del in approved.gate) id))))
  :*  cards
      %+  murn  ~(tap by pending.state)
      |=  [request=@uv value=pending-request]
      ^-  (unit @uv)
      ?:(=(id peer.value) `request ~)
      state
  ==
::
::  changed-peers: check both transport gates and acknowledged requests.
::  the temporary set deduplicates cleanup; no continuity history is retained.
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
  =/  requests=(list [p=@uv q=pending-request])  ~(tap by pending.state)
  |-
  ?~  requests  changed
  =/  peer=@p  (~(node-to-ship kad cfg) peer.q.i.requests)
  =?  changed  (stale-rift:delivery rift.q.i.requests (read-rift our now peer))
    (~(put in changed) peer)
  $(requests t.requests)
::
::  delivery-ack: release a peer gate and apply a request nack if still live.
++  delivery-ack
  |=  [peer=@p id=delivery-id error=(unit tang)]
  ^-  [(list card:agent:gall) lookup-update]
  =/  updated=delivery-update
    (~(acknowledge delivery [now outbound.state]) peer id error)
  =.  outbound.state  state.updated
  ?~  acked.updated  [cards.updated ~ state]
  ?~  error.u.acked.updated  [cards.updated ~ state]
  ?.  ?=(%request -.context.u.acked.updated)  [cards.updated ~ state]
  =/  failed=[(list card:agent:gall) lookup-update]
    (fail-request id.context.u.acked.updated &)
  [(weld cards.updated -.failed) +.failed]
::
::  delivery-expire: discard expired local queue entries for one peer.
::
++  delivery-expire
  |=  [peer=@p deadline=@da]
  ^-  [(list card:agent:gall) agent-state]
  =/  updated=delivery-update
    (~(expire delivery [now outbound.state]) peer deadline)
  =.  outbound.state  state.updated
  [cards.updated state]
::
++  set-seeds
  |=  ships=(list @p)
  ^-  agent-state
  =/  changed=registry-result:cs
    (change:schemes registry.state [%set-seeds %urbit (silt ships)])
  ?>  ?=(%ok -.changed)
  (sync-registry value.changed)
::
::  registry is a pure-engine snapshot of the coordinator's authoritative value.
::  reconcile memberships before accepting further peer traffic.
++  sync-registry
  |=  fresh=registry:cs
  ^-  agent-state
  =/  previous=registry:cs  registry.state
  =.  registry.state  fresh
  =.  routing.state
    ~(reconcile overlays [cfg self-id now registry.state routing.state])
  =/  entries  entries.fresh
  |-
  ?~  entries  state
  =.  state  $(entries l.entries)
  =/  old=(unit registration:cs)  (~(get by entries.previous) p.n.entries)
  =/  local=(unit overlay:sr)  (~(get by overlays.routing.state) p.n.entries)
  =?  routing.state
    ?&  ?=(^ local)
        ?=(^ seeds.q.n.entries)
        ?~(old & |(!joined.u.old !=(seeds.u.old seeds.q.n.entries)))
        ?=(%leaf -.routing.u.local)
        =(0 count.live.buc.routing.u.local)
    ==
    %=  routing.state
      overlays
        (~(put by overlays.routing.state) p.n.entries u.local(routing [%leaf (sub now refresh-interval.settings.state) live.buc.routing.u.local replacements.buc.routing.u.local]))
    ==
  $(entries r.entries)
::
::  reset the one global wake after routing configuration changes.
++  bootstrap
  ^-  [(list card:agent:gall) agent-state]
  =/  cards=(list card:agent:gall)
    ?~  refresh-at.state  ~
    ~[[%pass /refresh/(scot %da u.refresh-at.state) %arvo %b %rest u.refresh-at.state]]
  =.  refresh-at.state  ~
  ?^  maintenance.state  [cards state]
  =/  scheduled=[(list card:agent:gall) agent-state]  schedule-next-refresh
  [(weld cards -.scheduled) +.scheduled]
::
::  set-request-timeout: update the positive timeout used for new requests.
::
++  set-request-timeout
  |=  duration=@dr
  ^-  agent-state
  ?>  (gth duration 0)
  state(request-timeout.settings duration)
::
::  set-refresh-interval: replace the cadence and the one outstanding wake.
::
++  set-refresh-interval
  |=  duration=@dr
  ^-  [(list card:agent:gall) agent-state]
  ?>  (gth duration 0)
  =.  refresh-interval.settings.state  duration
  =/  cards=(list card:agent:gall)  ~
  =.  cards
    ?~  refresh-at.state  cards
    [[%pass /refresh/(scot %da u.refresh-at.state) %arvo %b %rest u.refresh-at.state] cards]
  =.  refresh-at.state  ~
  ?:  ?=(^ maintenance.state)
    [(flop cards) state]
  =/  scheduled=[(list card:agent:gall) agent-state]  schedule-next-refresh
  [(weld (flop cards) -.scheduled) +.scheduled]
::
++  start
  |=  [id=lookup-id target=node-id]
  ^-  [(list card:agent:gall) lookup-update]
  (start-scheme %urbit id target)
::
++  start-scheme
  |=  [tag=scheme:cs id=lookup-id target=node-id]
  ^-  [(list card:agent:gall) lookup-update]
  ?>  (scheme-valid:schemes tag)
  ?>  (valid-id id)
  ?>  (~(valid-node kad cfg) target)
  ?>  !(~(has by active.state) id)
  ?>  !(~(has by completed.state) id)
  =^  query  routing.state
    (need (~(start overlays [cfg self-id now registry.state routing.state]) tag target))
  ::  evidence-bearing bootstrap entries are seeds without needing a second poke.
  =.  lookup.query
    %+  ~(learn kad cfg)  self-id
    :-  %+  turn
          ~(tap in ~(key by (~(gut by seeds.policy.introductions.state) tag *(map @p proofs:ip))))
        |=(ship=@p (~(ship-to-node kad cfg) ship))
    lookup.query
  =.  contexts.state
    (~(put by contexts.state) id [scheme.query epoch.query])
  (advance id lookup.query)
::
++  scan-refresh
  ^-  refresh-plan:sr
  (~(scan-refresh overlays [cfg self-id now registry.state routing.state]) refresh-interval.settings.state)
::
::  schedule-refresh: install the sole global wake at one known deadline.
::
++  schedule-refresh
  |=  deadline=@da
  ^-  [(list card:agent:gall) agent-state]
  =.  refresh-at.state  `deadline
  :-  :~  [%pass /refresh/(scot %da deadline) %arvo %b %wait deadline]
      ==
  state
::
::  schedule-next-refresh: install the sole global wake for the earliest leaf.
::
++  schedule-next-refresh
  ^-  [(list card:agent:gall) agent-state]
  ?>  ?=(~ maintenance.state)
  =/  scan=refresh-plan:sr  scan-refresh
  ?^  due.scan  (schedule-refresh +(now))
  ?~  future.scan  [~ state]
  (schedule-refresh u.future.scan)
::
::  drive-refresh: start one stale-bucket lookup or schedule the next wake.
::
++  drive-refresh
  |=  entropy=@
  ^-  [(list card:agent:gall) agent-state]
  ?.  =(~ maintenance.state)  [~ state]
  =/  scan=refresh-plan:sr  scan-refresh
  ?~  due.scan
    ?~  future.scan  [~ state]
    (schedule-refresh u.future.scan)
  =/  target=node-id  (~(refresh-target kad cfg) bucket.u.due.scan entropy)
  =^  id  state  take-lookup-id
  =.  maintenance.state  `id
  =/  started=[(list card:agent:gall) lookup-update]  (start-scheme scheme.u.due.scan id target)
  =.  state  state.+.started
  ?~  completion.+.started
    [-.started state]
  ::  An empty lookup completed synchronously.  Reap it and yield via Behn.
  =.  completed.state  (~(del by completed.state) id)
  =.  gates.state  (~(del by gates.state) id)
  =.  maintenance.state  ~
  =/  deadline=@da  (add refresh-yield now)
  =.  refresh-at.state  `deadline
  =/  timer=card:agent:gall
    [%pass /refresh/(scot %da deadline) %arvo %b %wait deadline]
  [(weld -.started [timer ~]) state]
::
::  run-refresh: consume a matching global wake and begin a refresh step.
::
++  run-refresh
  |=  [deadline=@da entropy=@]
  ^-  [(list card:agent:gall) agent-state]
  ?.  =(refresh-at.state `deadline)  [~ state]
  =.  refresh-at.state  ~
  ?:  ?=(^ maintenance.state)  [~ state]
  (drive-refresh entropy)
::
::  continue-refresh: after a maintenance lookup settles, start the next due leaf.
::
++  continue-refresh
  |=  [id=lookup-id entropy=@]
  ^-  [(list card:agent:gall) agent-state]
  ?.  =(maintenance.state `id)  [~ state]
  ?.  (~(has by completed.state) id)  [~ state]
  =.  completed.state  (~(del by completed.state) id)
  =.  gates.state  (~(del by gates.state) id)
  =.  maintenance.state  ~
  (drive-refresh entropy)
::
::  start-for: allocate an internal lookup ID and remember its local callback.
::
++  start-for
  |=  [target=node-id callback=lookup-callback]
  ^-  [(list card:agent:gall) lookup-update]
  (start-scheme-for %urbit target callback)
::
++  start-scheme-for
  |=  [tag=scheme:cs target=node-id callback=lookup-callback]
  ^-  [(list card:agent:gall) lookup-update]
  =^  id  state  take-lookup-id
  =.  callbacks.state  (~(put by callbacks.state) id callback)
  (start-scheme tag id target)
::
::  opt-in, bounded early contacts; never advertise unresponsive candidates.
++  start-scheme-progress-for
  |=  [tag=scheme:cs target=node-id callback=lookup-callback]
  ^-  [(list card:agent:gall) lookup-update]
  =^  id  state  take-lookup-id
  =.  callbacks.state  (~(put by callbacks.state) id [%progress callback ~])
  (start-scheme tag id target)
::
++  progress
  |=  [id=lookup-id lup=lookup]
  ^-  [(list card:agent:gall) agent-state]
  =/  listener  (~(get by callbacks.state) id)
  ?.  ?=([~ %progress [@ *] *] listener)  [~ state]
  =/  remaining=@ud  (sub 3 (min 3 ~(wyt in seen.u.listener)))
  =/  contacts=(list node-id)  ~
  =/  candidates  candidates.lup
  |-
  ?:  |(?=(~ candidates) =(remaining 0))
    ?~  contacts  [~ state]
    =.  callbacks.state  (~(put by callbacks.state) id u.listener)
    =/  notice=lookup-notice  [reply-path.callback.u.listener [target.lup (flop contacts)]]
    [~[[%pass /progress/(scot %uv id) %agent [our recipient.callback.u.listener] %poke %kademlia-progress-1 !>(notice)]] state]
  ?:  |(!=(%succeeded status.i.candidates) (~(has in seen.u.listener) id.i.candidates))
    $(candidates t.candidates)
  $(candidates t.candidates, remaining (dec remaining), contacts [id.i.candidates contacts], seen.u.listener (~(put in seen.u.listener) id.i.candidates))
::
::  notify: emit the callback for one completed lookup, if it has one.
::
++  notify
  |=  id=lookup-id
  ^-  [(list card:agent:gall) agent-state]
  =/  listener  (~(get by callbacks.state) id)
  ?~  listener  [~ state]
  =/  callback=lookup-callback
    ?:  ?=([%progress [@ *] *] u.listener)  callback.u.listener
    u.listener
  =/  result=(unit lookup-result)  (~(get by completed.state) id)
  ?~  result  [~ state]
  =/  notice=lookup-notice  [reply-path.callback u.result]
  =/  card=card:agent:gall
    :*  %pass  /callback/(scot %uv id)
        %agent  [our recipient.callback]
        %poke  %kademlia-result  !>(notice)
    ==
  =.  callbacks.state  (~(del by callbacks.state) id)
  =.  completed.state  (~(del by completed.state) id)
  =.  gates.state  (~(del by gates.state) id)
  [[card ~] state]
::
++  forget
  |=  id=lookup-id
  ^-  agent-state
  ?>  (valid-id id)
  ?>  !(~(has by active.state) id)
  state(completed (~(del by completed.state) id), gates (~(del by gates.state) id))
::
++  get-summary
  ^-  summary
  :*  self-id
      (lent seed-list)
      ~(wyt by active.state)
      ~(wyt by pending.state)
      ~(wyt by completed.state)
      refresh-at.state
      maintenance.state
  ==
::
++  seed-list
  ^-  (list node-id)
  =/  entry=(unit registration:cs)  (~(get by entries.registry.state) %urbit)
  ?~  entry  ~
  %+  sort
    %+  murn  ~(tap in seeds.u.entry)
    |=  ship=@p
    =/  id=node-id  (~(ship-to-node kad cfg) ship)
    ?:(=(id self-id) ~ `id)
  |=([a=node-id b=node-id] (lth a b))
::
::  legacy inspection surfaces show the built-in overlay.
++  urbit-table
  ^-  table
  =/  local=(unit overlay:sr)  (~(get by overlays.routing.state) %urbit)
  ?~(local (~(empty-table kad cfg) now) routing.u.local)
::
++  get-lookup
  |=  id=lookup-id
  ^-  (unit lookup-view)
  ?.  (valid-id id)  ~
  =/  active=(unit lookup)  (~(get by active.state) id)
  ?^  active  `[%running u.active]
  =/  completed=(unit lookup-result)  (~(get by completed.state) id)
  ?~  completed  ~
  `[%complete u.completed]
--
