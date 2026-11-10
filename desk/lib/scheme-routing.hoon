/-  *scheme-routing, sr=scheme-routing, kad=kademlia, cs=content-scheme
/+  kad=kademlia
|_  $:  cfg=config:kad
        self=node-id:kad
        now=@da
        registry=registry:cs
        state=state:sr
    ==
::
::  retain tables only for joined schemes. verifier changes do not clear them.
::  each new membership gets an epoch independent of verifier generations.
++  reconcile
  ^-  state:sr
  =/  kept=(map scheme:cs overlay)  ~
  =/  entries  entries.registry
  |-
  ?~  entries  state(overlays kept)
  =/  left=state:sr  $(entries l.entries)
  =.  kept  overlays.left
  =.  next-epoch.state  next-epoch.left
  =?  kept  joined.q.n.entries
    =/  old=(unit overlay)  (~(get by overlays.state) p.n.entries)
    ?^  old  (~(put by kept) p.n.entries u.old)
    (~(put by kept) p.n.entries [next-epoch.state (~(empty-table kad cfg) now)])
  =?  next-epoch.state
    &(joined.q.n.entries !(~(has by overlays.state) p.n.entries))
    +(next-epoch.state)
  $(entries r.entries)
::
::  a client-only lookup uses bootstrap peers without creating a routing table.
++  start
  |=  [tag=scheme:cs target=node-id:kad]
  ^-  (unit [query state:sr])
  =/  registration=(unit registration:cs)  (~(get by entries.registry) tag)
  ?~  registration  ~
  ?.  (~(valid-node kad cfg) target)  ~
  =/  local=(unit overlay)  (~(get by overlays.state) tag)
  =/  tab=table:kad
    ?~  local  (~(empty-table kad cfg) now)
    (~(touch-bucket kad cfg) target now routing.u.local)
  =?  overlays.state  ?=(^ local)
    (~(put by overlays.state) tag u.local(routing tab))
  =/  seeds=(list node-id:kad)
    %+  turn  ~(tap in seeds.u.registration)
    |=(ship=@p (~(ship-to-node kad cfg) ship))
  :-  ~
  :-  [tag ?~(local ~ `epoch.u.local) (~(learn kad cfg) self seeds (~(start-lookup kad cfg) self target tab))]
  state
::
::  stale replies may settle a query, but cannot populate a later membership.
++  current
  |=  request=query
  ^-  (unit overlay)
  =/  local=(unit overlay)  (~(get by overlays.state) scheme.request)
  ?~  local  ~
  ?.  =(`epoch.u.local epoch.request)  ~
  local
::
::  the caller must also match the request id and authenticate its ames sender.
::  a response for another scheme cannot settle or teach this query.
++  receive
  |=  [tag=scheme:cs peer=node-id:kad returned=(list node-id:kad) request=query]
  ^-  [query state:sr]
  ?.  =(tag scheme.request)  [request state]
  ?.  (~(valid-node kad cfg) peer)  [request state]
  =/  local=(unit overlay)  (current request)
  =^  tab  lookup.request
    %+  ~(receive kad cfg)
      self
    :*  peer  now  returned
        ?~(local (~(empty-table kad cfg) now) routing.u.local)
        lookup.request
    ==
  =?  overlays.state  ?=(^ local)
    (~(put by overlays.state) tag u.local(routing tab))
  [request state]
::
::  failure accounting is similarly confined to the query's original table.
++  timeout
  |=  [peer=node-id:kad max-fails=@ud request=query]
  ^-  [query state:sr]
  ?.  (~(valid-node kad cfg) peer)  [request state]
  =/  local=(unit overlay)  (current request)
  =^  tab  lookup.request
    %+  ~(timeout kad cfg)
      self
    :*  peer  max-fails
        ?~(local (~(empty-table kad cfg) now) routing.u.local)
        lookup.request
    ==
  =?  overlays.state  ?=(^ local)
    (~(put by overlays.state) scheme.request u.local(routing tab))
  [request state]
::
::  only joined requesters are eligible contacts; clients are not transit peers.
++  heard
  |=  [tag=scheme:cs peer=node-id:kad joined=?]
  ^-  state:sr
  ?.  &(joined (~(valid-node kad cfg) peer))  state
  =/  local=(unit overlay)  (~(get by overlays.state) tag)
  ?~  local  state
  %=  state
    overlays
      (~(put by overlays.state) tag u.local(routing (~(record-success kad cfg) self peer now routing.u.local)))
  ==
::
::  a missing result means not serving this scheme, not an empty peer response.
++  nearest
  |=  [tag=scheme:cs target=node-id:kad count=@ud omit=(unit node-id:kad)]
  ^-  (unit contacts:kad)
  ?.  (~(valid-node kad cfg) target)  ~
  =/  local=(unit overlay)  (~(get by overlays.state) tag)
  ?~  local  ~
  `(~(nearest-contacts kad cfg) target count omit routing.u.local)
::
::  one global maintenance scheduler can select work across all memberships.
::  fold directly through both map and bucket trees, without tap or bucket-refs.
++  scan-refresh
  |=  interval=@dr
  ^-  refresh-plan
  =/  remaining  overlays.state
  =/  found=refresh-plan  [~ ~]
  |-
  ?~  remaining  found
  =.  found  $(remaining l.remaining)
  =.  found
    (scan-buckets interval p.n.remaining routing.q.n.remaining 0 0x0 found)
  $(remaining r.remaining)
::
::  ties use scheme, depth, and prefix so map shape cannot change the choice.
++  scan-buckets
  |=  $:  interval=@dr
          tag=scheme:cs
          tab=table:kad
          depth=@ud
          prefix=@ux
          found=refresh-plan
      ==
  ^-  refresh-plan
  ?-    -.tab
      %leaf
    =/  deadline=@da  (add interval refreshed.buc.tab)
    ?:  (gth deadline now)
      =/  future=(unit @da)  future.found
      ?:  ?~(future & (lth deadline u.future))
        found(future `deadline)
      found
    =/  candidate=refresh-candidate  [tag depth prefix refreshed.buc.tab]
    =/  due=(unit refresh-candidate)  due.found
    ?~  due  found(due `candidate)
    ?:  ?|  (lth refreshed.bucket.candidate refreshed.bucket.u.due)
            ?&  =(refreshed.bucket.candidate refreshed.bucket.u.due)
                ?:  !=(tag scheme.u.due)  (gor tag scheme.u.due)
                ?:  !=(depth depth.bucket.u.due)  (lth depth depth.bucket.u.due)
                (lth prefix prefix.bucket.u.due)
            ==
        ==
      found(due `candidate)
    found
  ::
      %fork
    =.  found
      $(tab zero.tab, depth +(depth), prefix (mul 2 prefix))
    $(tab one.tab, depth +(depth), prefix +((mul 2 prefix)))
  ==
--
