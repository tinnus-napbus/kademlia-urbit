::  bounded, read-only projections shared by the three admin interfaces.
/-  *bounded-poke, rb=record-budget
/+  delivery=bounded-poke
|%
++  delivery-counts
  |=  [now=@da state=delivery-state]
  ^-  json
  =/  value=delivery-summary  ~(summary delivery [now state])
  %-  pairs:enjs:format
  :~  ['active' (text %ud active.value)]
      ['queued-requests' (text %ud queued-requests.value)]
      ['queued-responses' (text %ud queued-responses.value)]
      ['expired-total' (text %ud expired.value)]
      ['overflow-dropped' (text %ud overflow-dropped.value)]
      ['response-bytes' (text %ud response-bytes.value)]
      ['byte-dropped' (text %ud byte-dropped.value)]
  ==
++  response-limits
  |=  object=json
  ^-  [per-peer=@ud total=@ud]
  =/  peer  (atom object 'response-peer-bytes' %ud)
  =/  total  (atom object 'response-total-bytes' %ud)
  ?>  &((gth peer 0) (gth total 0))
  [peer total]
++  resources
  |=  object=json
  ^-  resources:rb
  =/  value=resources:rb
    :*  (atom object 'pending-bytes' %ud)
        (atom object 'lookup-bytes' %ud)
        (atom object 'results-bytes' %ud)
        (atom object 'replica-bytes' %ud)
    ==
  ?>  ?&  (gth pending-bytes.value 0)
          (gth lookup-bytes.value 0)
          (gth results-bytes.value 0)
          (gth replica-bytes.value 0)
      ==
  value
++  deliveries
  |=  [state=delivery-state who=@p offset=@ud limit=@ud]
  ^-  json
  =/  value=peer-delivery  (~(gut by peers.state) [who *peer-delivery])
  =/  limit=@ud  (min 100 limit)
  ?>  (gth limit 0)
  =/  responses=@ud  (lent responses.value)
  =/  items=(list queued-delivery)
    ?:  (gte offset responses)
      (scag limit (slag (sub offset responses) requests.value))
    =/  first=(list queued-delivery)  (scag limit (slag offset responses.value))
    (weld first (scag (sub limit (lent first)) requests.value))
  %-  pairs:enjs:format
  :~  ['items' [%a (turn items |=(item=queued-delivery (pairs:enjs:format ~[['delivery' (text %ud id.item)] ['kind' [%s -.context.item]] ['request' (text %uv id.context.item)] ['deadline' (text %da deadline.item)]])))]]
      ['next' ?:((lth (add offset limit) (add responses (lent requests.value))) (text %ud (add offset limit)) ~)]
      ['active' ?~(active.value ~ (pairs:enjs:format ~[['delivery' (text %ud id.u.active.value)] ['kind' [%s -.context.u.active.value]] ['request' (text %uv id.context.u.active.value)]]))]
  ==
++  text
  |=  [aura=@tas value=@]
  ^-  json
  [%s (scot aura value)]
++  date
  |=  value=(unit @da)
  ^-  json
  ?~(value ~ (text %da u.value))
++  field
  |=  [object=json key=@t]
  ^-  @t
  ?>  ?=([%o *] object)
  =/  value=json  (~(got by p.object) key)
  ?>  ?=([%s *] value)
  p.value
++  atom
  |=  [object=json key=@t aura=@tas]
  ^-  @
  (need (slaw aura (field object key)))
++  verbosity
  |=  object=json
  ^-  ?(%off %info %debug)
  =/  level=@tas  (atom object 'verbosity' %tas)
  ?>  ?=(?(%off %info %debug) level)
  level
::
::  a cursor is the last map key, not an offset. skip entire earlier subtrees.
++  page
  |*  [tree=(tree [p=* q=*]) after=(unit *) limit=@ud]
  ^-  (list _?>(?=(^ tree) n.tree))
  ?>  (gth limit 0)
  =/  left=@ud  (min 100 limit)
  =|  out=(list _?>(?=(^ tree) n.tree))
  =|  stack=(list _tree)
  |- 
  ?~  tree
    ?~  stack  (flop out)
    ?>  ?=(^ i.stack)
    =/  node  i.stack
    ?:  =(left 0)  (flop out)
    $(tree r.node, stack t.stack, left (dec left), out [n.node out])
  ?:  ?&  ?=(^ after)
          |(=(p.n.tree u.after) (gor p.n.tree u.after))
      ==
    $(tree r.tree)
  $(tree l.tree, stack [tree stack])
::
::  cursor decoding is bounded before cue; invalid input is a failed scry.
++  cursor
  |=  value=@ta
  ^-  (unit *)
  ?:  =(value %start)  ~
  ?>  (lte (met 3 value) 8.192)
  `(cue (need (slaw %uv value)))
++  envelope
  |=  [items=(list json) next=(unit *)]
  ^-  json
  %-  pairs:enjs:format
  :~  ['items' [%a items]]
      ['next' ?~(next ~ (text %uv (jam u.next)))]
      ['consistency' [%s 'live']]
  ==
++  path-text
  |=  value=path
  ^-  json
  [%s (crip (spud (turn (scag 16 value) |=(part=@ta (end [3 128] part)))))]
--
