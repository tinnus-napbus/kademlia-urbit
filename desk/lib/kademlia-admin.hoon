/-  *kademlia-agent, *kademlia
/-  bp=bounded-poke
/-  cs=content-scheme, sr=scheme-routing
/+  a=kademlia-admin-common, kad=kademlia
=/  cfg=config  [20 20 3 12 %kademlia-urbit-v1]
|%
++  seed-ships
  |=  state=agent-state
  ^-  (list @p)
  =/  entry=(unit registration:cs)  (~(get by entries.registry.state) %urbit)
  ?~(entry ~ ~(tap in seeds.u.entry))
++  routing-table
  |=  state=agent-state
  ^-  table
  =/  entry=(unit overlay:sr)  (~(get by overlays.routing.state) %urbit)
  ?~(entry *table routing.u.entry)
++  ship
  |=  id=node-id
  ^-  json
  (text:a %p (~(node-to-ship kad cfg) id))
++  seeds
  |=  value=json
  ^-  (list @p)
  ?>  ?=([%o *] value)
  =/  raw=json  (~(got by p.value) 'seeds')
  ?>  ?=([%a *] raw)
  %+  turn  p.raw
  |=  item=json
  ?>  ?=([%s *] item)
  =/  who=@p  (need (slaw %p p.item))
  ?>  (lte (met 0 who) 128)
  who
++  settings
  |=  [state=agent-state level=@tas]
  ^-  json
  %-  pairs:enjs:format
  :~  ['verbosity' [%s level]]
      ['request-timeout' (text:a %dr request-timeout.settings.state)]
      ['refresh-interval' (text:a %dr refresh-interval.settings.state)]
      ['response-peer-bytes' (text:a %ud per-peer.limits.outbound.state)]
      ['response-total-bytes' (text:a %ud total.limits.outbound.state)]
      ['seeds' [%a (turn (seed-ships state) |=(who=@p (text:a %p who)))]]
  ==
++  contact-json
  |=  value=contact
  ^-  json
  %-  pairs:enjs:format
  :~  ['ship' (ship id.value)]
      ['node' (text:a %ux id.value)]
      ['seen' (text:a %da seen.value)]
      ['fails' (text:a %ud fails.value)]
  ==
::
++  resource-settings
  |=  [state=agent-state level=@tas evidence-bytes=@ud]
  ^-  json
  =/  result  (settings state level)
  ?>  ?=([%o *] result)
  [%o (~(put by p.result) 'verification-bytes' (text:a %ud evidence-bytes))]
++  buckets
  |=  [routing=table offset=@ud limit=@ud]
  ^-  json
  =/  limit=@ud  (min 100 limit)
  ?>  (gth limit 0)
  =/  remaining=(list [depth=@ud prefix=@ux value=table])  ~[[0 0x0 routing]]
  =|  rows=(list json)
  =/  skipped=@ud  offset
  =/  count=@ud  0
  |-
  ?~  remaining  (envelope:a (flop rows) ~)
  ?:  =(count limit)
    (pairs:enjs:format ~[['items' [%a (flop rows)]] ['next' (text:a %ud (add offset count))] ['consistency' [%s 'live']]])
  =/  item  i.remaining
  ?:  ?=(%fork -.value.item)
    $(remaining [[+(depth.item) (mul 2 prefix.item) zero.value.item] [+(depth.item) +((mul 2 prefix.item)) one.value.item] t.remaining])
  ?:  (gth skipped 0)
    $(remaining t.remaining, skipped (dec skipped))
  =/  row=json
    %-  pairs:enjs:format
    :~  ['depth' (text:a %ud depth.item)]
        ['prefix' (text:a %ux prefix.item)]
        ['refreshed' (text:a %da refreshed.buc.value.item)]
        ['live' [%a (turn items.live.buc.value.item contact-json)]]
        ['replacements' [%a (turn items.replacements.buc.value.item contact-json)]]
    ==
  $(remaining t.remaining, rows [row rows], count +(count))
++  counts
  |=  routing=table
  ^-  [live=@ud replacements=@ud buckets=@ud]
  ?-    -.routing
      %leaf  [count.live.buc.routing count.replacements.buc.routing 1]
      %fork
    =/  a  $(routing zero.routing)
    =/  b  $(routing one.routing)
    [(add live.a live.b) (add replacements.a replacements.b) (add buckets.a buckets.b)]
  ==
++  inspect
  |=  [path=path state=agent-state level=@tas now=@da]
  ^-  json
  ?+    path  !!
      [%deliveries @ @ @ ~]
    (deliveries:a outbound.state (need (slaw %p i.t.path)) (need (slaw %ud i.t.t.path)) (need (slaw %ud i.t.t.t.path)))
  ::
      [%settings ~]  (settings state level)
      [%summary ~]
    =/  size  (counts (routing-table state))
    %-  pairs:enjs:format
    :~  ['live-contacts' (text:a %ud live.size)]
        ['replacement-contacts' (text:a %ud replacements.size)]
        ['buckets' (text:a %ud buckets.size)]
        ['seeds' (text:a %ud (lent (seed-ships state)))]
        ['active' (text:a %ud ~(wyt by active.state))]
        ['pending' (text:a %ud ~(wyt by pending.state))]
        ['completed' (text:a %ud ~(wyt by completed.state))]
        ['delivery' (delivery-counts:a now outbound.state)]
      ['refresh-at' (date:a refresh-at.state)]
        ['bucket-capacity' (text:a %ud k.cfg)]
        ['replacement-capacity' (text:a %ud replacement-k.cfg)]
        ['alpha' (text:a %ud alpha.cfg)]
        ['feistel-rounds' (text:a %ud rounds.cfg)]
        ['feistel-domain' [%s %kademlia-urbit-v1]]
    ==
  ::
      [%peers @ @ ~]
    (buckets (routing-table state) ?:(=(i.t.path %start) 0 (need (slaw %ud i.t.path))) (need (slaw %ud i.t.t.path)))
  ::
      [%active @ @ ~]
    =/  rows  (page:a active.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=lookup-id q=lookup]
      =/  context  (~(get by contexts.state) p.entry)
      (pairs:enjs:format ~[['id' (text:a %uv p.entry)] ['scheme' ?~(context ~ [%s scheme.u.context])] ['target' (text:a %ux target.q.entry)] ['in-flight' (text:a %ud in-flight.q.entry)] ['candidates' (text:a %ud (lent candidates.q.entry))]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%pending @ @ ~]
    =/  rows  (page:a pending.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=request-id q=pending-request]
      =/  context  (~(get by contexts.state) lookup.q.entry)
      (pairs:enjs:format ~[['id' (text:a %uv p.entry)] ['scheme' ?~(context ~ [%s scheme.u.context])] ['lookup' (text:a %uv lookup.q.entry)] ['peer' (ship peer.q.entry)] ['sent' (text:a %da sent.q.entry)] ['deadline' (text:a %da deadline.q.entry)]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%completed @ @ ~]
    =/  rows  (page:a completed.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=lookup-id q=lookup-result]
      (pairs:enjs:format ~[['id' (text:a %uv p.entry)] ['target' (text:a %ux target.q.entry)] ['contacts' (text:a %ud (lent contacts.q.entry))]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%delivery @ @ ~]
    =/  rows  (page:a peers.outbound.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@p q=peer-delivery:bp]
      (pairs:enjs:format ~[['peer' (text:a %p p.entry)] ['active' [%b ?=(^ active.q.entry)]] ['queued-requests' (text:a %ud (lent requests.q.entry))] ['queued-responses' (text:a %ud (lent responses.q.entry))] ['wake' (date:a wake.q.entry)]])
    ?~(rows ~ `p:(rear rows))
  ==
--
