/-  *scheme-record-service, ss=scheme-record-service, cs=content-scheme
/-  sr=scheme-record, sa=scheme-admission, sc=scheme-coordinator
/-  ka=kademlia-agent, rb=record-budget, pool=shared-atoms
/+  records=scheme-record, admission=scheme-admission, schemes=content-scheme
/+  cr=content-routing, cd=content-discovery, delivery=bounded-poke, kad=kademlia
/+  budget=record-budget, bounded=bounded-jam, shared=shared-atoms
=|  read-rift=$-([our=@p now=@da peer=@p] (unit @ud))
=>
|%
++  pending-size
  |=  state=state:ss
  ^-  @ud
  =/  total=@ud  0
  =.  total
    =/  todo  ~(tap by operations.state)
    |-
    ?~  todo  total
    ?~  publication.q.i.todo  $(todo t.todo)
    $(todo t.todo, total (add total (mul 2 (met 3 payload.u.publication.q.i.todo))))
  =.  total
    =/  todo  ~(tap by pending.state)
    |-
    ?~  todo  total
    ?~  values.q.i.todo  $(todo t.todo)
    $(todo t.todo, total (add total bytes.retained.u.values.q.i.todo))
  =/  todo  ~(tap by pending.admissions.state)
  |-
  ?~  todo  total
  ?:  =(%origin purpose.q.i.todo)  $(todo t.todo)
  $(todo t.todo, total (add total bytes.record.q.i.todo))
::
++  registry-watch
  |=  our=@p
  ^-  card:agent:gall
  [%pass /scheme-registry %agent [our %kademlia] %watch /schemes/v1]
::
++  identity
  |=  body=body:sr
  ^-  *
  ?-  -.body
    %pointer   [%pointer publisher.value.body namespace.value.body name.value.body]
    %provider  [%provider publisher.value.body content.value.body]
    %catalog   [%catalog publisher.value.body topic.value.body]
    %edge      [%edge publisher.value.body parent.value.body source.value.body]
  ==
++  revision
  |=  body=body:sr
  ^-  @ud
  ?-  -.body
    %pointer   revision.value.body
    %provider  revision.value.body
    %catalog   revision.value.body
    %edge      revision.value.body
  ==
++  expiry
  |=  body=body:sr
  ^-  (unit @da)
  ?-  -.body
    %pointer   expires.value.body
    %provider  `expires.value.body
    %catalog   `expires.value.body
    %edge      `expires.value.body
  ==
::
::  keep the newest revision per logical identity, preserving conflicting bodies.
::  index bodies separately from evidence, keeping the first copy of each body.
::  unrelated identities and same-revision forks never require list rescans.
++  select
  |=  values=(list record:sr)
  ^-  (list record:sr)
  =|  heads=(map * [revision=@ud bodies=(map body:sr record:sr)])
  |-
  ?~  values
    %+  sort
      ^-  (list record:sr)
      %-  ~(rep by heads)
      |=  [[key=* head=[revision=@ud bodies=(map body:sr record:sr)]] out=(list record:sr)]
      =/  todo  bodies.head
      |-  ^-  (list record:sr)
      ?~  todo  out
      $(todo l.todo, out [q.n.todo $(todo r.todo)])
    dor
  =/  rec=record:sr  i.values
  =/  key  (identity body.rec)
  =/  rev  (revision body.rec)
  =/  old  (~(get by heads) key)
  ?:  ?~(old & (gth rev revision.u.old))
    $(values t.values, heads (~(put by heads) key [rev (~(put by *(map body:sr record:sr)) body.rec rec)]))
  ?>  ?=(^ old)
  ?:  |((lth rev revision.u.old) (~(has by bodies.u.old) body.rec))
    $(values t.values)
  $(values t.values, heads (~(put by heads) key [rev (~(put by bodies.u.old) body.rec rec)]))
--
|_  $:  bowl=bowl:gall
        family=?(%routing %discovery)
        limits=limits
        state=state:ss
        builtin=$-(verification:cs verdict:cs)
    ==
++  admission-config
  ^-  config:sa
  [64 8 (min 65.536 max-bytes.limits) (min ~s30 timeout.limits) budgets.state]
::
::  policy changes affect new admissions, not already authenticated replicas.
++  configure-budget
  |=  request=command:rb
  ^-  (unit state:ss)
  ?:  =(%urbit scheme.request)  ~
  ?.  (~(has by entries.registry.snapshot.state) scheme.request)  ~
  ?~  value.request
    `state(budgets (~(del by budgets.state) scheme.request))
  ?.  (valid:budget u.value.request)  ~
  `state(budgets (~(put by budgets.state) scheme.request u.value.request))
::
++  wire-record-limit
  |=  tag=scheme:cs
  ^-  @ud
  =/  custom  (~(get by budgets.state) tag)
  ?~  custom  (min 65.536 max-bytes.limits)
  record-bytes.u.custom
::
++  wire-response-limit
  |=  tag=scheme:cs
  ^-  @ud
  =/  custom  (~(get by budgets.state) tag)
  ?~  custom  262.144
  response-bytes.u.custom
::
::  pending state is bounded by operations/admissions and request concurrency.
::  a local publication owns both its encoded payload and its decoded record.
++  pending-bytes
  (pending-size state)
::
++  drop-replica
  |=  fingerprint=@uvI
  ^-  state:ss
  =/  charge  (~(get by replica-charges.state) fingerprint)
  ?~  charge  state
  %=  state
    replica-pool  (release:shared replica-pool.state u.charge)
    replica-charges  (~(del by replica-charges.state) fingerprint)
  ==
::
++  live
  |=  entries=(list entry)
  ^-  (list entry)
  %+  skim  entries
  |=  item=entry
  &((lth now.bowl until.item) (fresh:records now.bowl body.value.item))
::
++  visible
  |=  entries=(list entry)
  ^-  (list entry)
  %+  skim  (live entries)
  |=  item=entry
  (gte checked.item (quarantine-floor:records body.value.item quarantine.state))
::
::  invoked on registry snapshots and capacity pressure, not on every read.
++  prune
  ^-  state:ss
  =/  entries  replicas.state
  =/  fresh=(map [scheme:cs @ux] (list entry))  ~
  =/  count=@ud  0
  |-
  ?~  entries  state(replicas fresh, count count)
  =/  left=state:ss  $(entries l.entries)
  =.  fresh  replicas.left
  =.  count  count.left
  =.  replica-pool.state  replica-pool.left
  =.  replica-charges.state  replica-charges.left
  =/  registered=(unit registration:cs)
    (~(get by entries.registry.snapshot.state) scheme.p.n.entries)
  =/  kept=(list entry)
    ?~  registered  ~
    ?.  joined.u.registered  ~
    (live q.n.entries)
  =.  state
    =/  removed  (skip q.n.entries |=(item=entry (lien kept |=(other=entry =(fingerprint.item fingerprint.other)))))
    |-
    ?~  removed  state
    $(removed t.removed, state (drop-replica fingerprint.i.removed))
  =?  fresh  ?=(^ kept)  (~(put by fresh) p.n.entries kept)
  =?  count  ?=(^ kept)  +(count)
  $(entries r.entries)
::
::  called only after admission approval; proof outages never enter this arm.
++  put
  |=  [value=record:sr fingerprint=@uvI checked=@uv]
  ^-  [status state:ss]
  ::  a proof requested before quarantine cannot re-admit the old policy.
  ?:  (lth checked (quarantine-floor:records body.value quarantine.state))
    [[%rejected %unavailable] state]
  =/  key=[scheme:cs @ux]
    [scheme:(publisher:records body.value) (record-key:records body.value)]
  =/  old=(list entry)  (live (~(gut by replicas.state) key ~))
  =/  same=(list entry)
    (skim old |=(item=entry =((identity body.value.item) (identity body.value))))
  ?:  (lien same |=(item=entry (gth (revision body.value.item) (revision body.value))))
    [[%rejected %stale] state]
  =/  kept=(list entry)
    %+  skip  old
    |=  item=entry
    ?&  =((identity body.value.item) (identity body.value))
        |((lth (revision body.value.item) (revision body.value)) =(body.value.item body.value))
    ==
  =/  equal=@ud
    %-  lent
    (skim kept |=(item=entry =((identity body.value.item) (identity body.value))))
  ?:  (gte equal 2)  [[%rejected %conflict-cap] state]
  ?:  (gte (lent kept) max-records.limits)  [[%rejected %record-cap] state]
  =/  publisher=identity:cs  (publisher:records body.value)
  ?:  (gte (lent (skim kept |=(item=entry =(publisher (publisher:records body.value.item))))) max-per-publisher.limits)
    [[%rejected %record-cap] state]
  =/  until=@da  (add now.bowl lease.limits)
  =/  signed=(unit @da)  (expiry body.value)
  =?  until  ?=(^ signed)  (min until u.signed)
  ::  withdrawals must outlive every still-valid announcement they replace.
  =?  until
    ?-  -.body.value
      %pointer   |
      %provider  ?=(%withdraw -.status.value.body.value)
      %catalog   withdrawn.value.body.value
      %edge      withdrawn.value.body.value
    ==
    (need signed)
  =?  state
    &(!(~(has by replicas.state) key) (gte count.state max-keys.limits))
    prune
  =/  adding=?  !(~(has by replicas.state) key)
  ?:  &(adding (gte count.state max-keys.limits))
    [[%rejected %capacity] state]
  =/  previous=state:ss  state
  =.  state
    =/  removed
      (skip (~(gut by replicas.state) key ~) |=(item=entry (lien kept |=(other=entry =(fingerprint.item fingerprint.other)))))
    |-
    ?~  removed  state
    $(removed t.removed, state (drop-replica fingerprint.i.removed))
  =/  retained
    (retain:shared replica-pool.state value (max replica-bytes.resources.state bytes.replica-pool.previous))
  ?~  retained
    =.  state  previous
    =/  before  bytes.replica-pool.state
    =.  state  prune
    ?:  =(before bytes.replica-pool.state)  [[%rejected %capacity] state]
    (put value fingerprint checked)
  =.  replica-pool.state  +.u.retained
  =.  replica-charges.state
    (~(put by replica-charges.state) fingerprint charge.-.u.retained)
  =.  value  ;;(record:sr value.-.u.retained)
  :-  [%accepted ~]
  %=  state
    replicas  (~(put by replicas.state) key [[value fingerprint until checked] kept])
    count     (add count.state ?:(adding 1 0))
  ==
::
++  apply
  |=  transition=action:sa
  ^-  action
  =.  admissions.state  state.transition
  =/  effects  effects.transition
  =/  cards=(list card:agent:gall)  ~
  =/  responses=(list response)  ~
  |-
  ?~  effects
    =/  next=(unit @da)
      ~(wake admission [now.bowl registry.snapshot.state admission-config admissions.state builtin])
    =.  next
      %+  roll  ~(tap by operations.state)
      |=  [item=[@uv operation] out=(unit @da)]
      ?:  ?=(?(%requests %stream-requests) phase.+.item)  out
      `?~(out deadline.+.item (min u.out deadline.+.item))
    =.  next
      %+  roll  ~(tap by pending.state)
      |=  [item=[@uv pending-request] out=(unit @da)]
      `?~(out deadline.+.item (min u.out deadline.+.item))
    =?  next  ?=(^ recheck.state)
      =/  due=@da
        ?~(resume.u.recheck.state deadline.u.recheck.state (min deadline.u.recheck.state u.resume.u.recheck.state))
      `?~(next due (min u.next due))
    ?:  =(next wake.state)  [state (flop cards) (flop responses)]
    =?  cards  ?=(^ wake.state)
      [[%pass /scheme-admission/(scot %da u.wake.state) %arvo %b %rest u.wake.state] cards]
    =?  cards  ?=(^ next)
      [[%pass /scheme-admission/(scot %da u.next) %arvo %b %wait u.next] cards]
    [state(wake next) (flop cards) (flop responses)]
  =/  effect  i.effects
  ?-    -.effect
      %verify
    =/  request=request:sc  [dap.bowl id.effect deadline.effect input.effect]
    %=  $
      effects  t.effects
      cards
        [[%pass /scheme-admit/(scot %uv id.effect) %agent [our.bowl %kademlia] %poke %scheme-verification-request-1 !>(request)] cards]
    ==
  ::
      %complete
    ?:  ?&  ?=(^ recheck.state)
            ?=(^ pending.u.recheck.state)
            =(token.effect token.u.pending.u.recheck.state)
        ==
      $(effects t.effects, state (rechecked result.effect))
    =/  client  (~(get by jobs.state) token.effect)
    ?^  client
      =.  jobs.state  (~(del by jobs.state) token.effect)
      =/  done=action  (client-verified u.client result.effect)
      %=  $
        effects  t.effects
        state  state.done
        cards  (weld (flop cards.done) cards)
        responses  (weld (flop responses.done) responses)
      ==
    =/  destination  (~(get by destinations.state) token.effect)
    ?~  destination  $(effects t.effects)
    =.  destinations.state  (~(del by destinations.state) token.effect)
    =.  owners.state  (~(del by owners.state) [ship.u.destination id.u.destination])
    ::  neither approval nor replies may cross a continuity breach.
    ?:  (stale-rift:delivery rift.u.destination (read-rift our.bowl now.bowl ship.u.destination))
      $(effects t.effects)
    =^  status  state
      ?-  -.result.effect
        %rejected  [[%rejected reason.result.effect] state]
        %approved  (put value.result.effect fingerprint.result.effect token.effect)
      ==
    $(effects t.effects, responses [[ship.u.destination [%stored id.u.destination status]] responses])
  ==
::
::  one maintenance sweep, one outstanding proof, and at most sixteen scan
::  steps per event. cursors hold keys/fingerprints, never a store snapshot.
++  begin-recheck
  |=  request=recheck-request:cs
  ^-  action
  ?>  ready.state
  ?>  =(~ recheck.state)
  ?>  (scheme-valid:schemes scheme.request)
  ?:  &(?=(%publisher -.scope.request) !(identity-valid:schemes [scheme.request identifier.scope.request]))
    ~|(%invalid-recheck-publisher !!)
  =/  registered  (~(get by entries.registry.snapshot.state) scheme.request)
  ?>  ?=(^ registered)
  ?>  joined.u.registered
  ?>  |(=(%urbit scheme.request) ?=(^ verifier.u.registered))
  =/  id=@uv  next.state
  =.  next.state  +(id)
  =?  quarantine.state  =(%quarantine mode.request)
    ?>  |((~(has by quarantine.state) [scheme.request scope.request]) (lth ~(wyt by quarantine.state) 64))
    (~(put by quarantine.state) [scheme.request scope.request] id)
  =.  recheck.state
    `[id request generation.u.registered (add now.bowl ~h1) ~ ~ ~ `now.bowl *recheck-progress]
  ::  retire older store admissions so a late approval cannot resurrect a
  ::  record removed by this sweep. admission itself is bounded to 64 jobs.
  =/  todo  ~(tap by pending.admissions.state)
  =/  cards=(list card:agent:gall)  ~
  =/  responses=(list response)  ~
  |-
  ?~  todo
    =/  sent=action  recheck-step
    [state.sent (weld cards cards.sent) (weld responses responses.sent)]
  ?.  ?&  =(%replica purpose.q.i.todo)
          (recheck-matches:records request body.value.record.q.i.todo)
      ==
    $(todo t.todo)
  =/  cancelled=action
    %-  apply
    (~(finish admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]) p.i.todo %unavailable)
  $(todo t.todo, state state.cancelled, cards (weld cards cards.cancelled), responses (weld responses responses.cancelled))
::
++  recheck-current
  |=  job=recheck-job
  ^-  ?
  =/  registered  (~(get by entries.registry.snapshot.state) scheme.request.job)
  ?~  registered  |
  &(ready.state joined.u.registered =(generation.job generation.u.registered))
::
::  unavailable proofs never delete a record or lift a quarantine barrier.
::  compare the exact admission stamp as well as the bytes and lease: a reply
::  cannot affect a renewed/replaced record, nor renew a lease itself.
++  rechecked
  |=  outcome=outcome:sa
  ^-  state:ss
  ?~  recheck.state  state
  =/  job=recheck-job  u.recheck.state
  ?~  pending.job  state
  =/  pending  u.pending.job
  =/  job=recheck-job  job
  =.  job  job(pending ~, resume `now.bowl)
  ?.  (recheck-current job)
    state(recheck `job)
  =/  old=(list entry)  (~(gut by replicas.state) key.pending ~)
  =/  found=(unit entry)
    %+  find-first  old
    |=  item=entry
    =(item.pending [fingerprint.item checked.item until.item])
  ?~  found
    state(recheck `job(skipped.progress +(skipped.progress.job)))
  =.  examined.progress.job  +(examined.progress.job)
  ?:  ?&  ?=(%rejected -.outcome)
          !=(%invalid reason.outcome)
      ==
    state(recheck `job(unavailable.progress +(unavailable.progress.job)))
  =/  invalid=?  ?=(%rejected -.outcome)
  =/  released  ?:(invalid (drop-replica fingerprint.u.found) state)
  =.  replica-pool.state  replica-pool.released
  =.  replica-charges.state  replica-charges.released
  =/  kept=(list entry)
    %+  murn  old
    |=  item=entry
    ^-  (unit entry)
    ?.  =(item.pending [fingerprint.item checked.item until.item])  `item
    ?:  invalid  ~
    `item(checked (max checked.item id.job))
  =.  replicas.state
    ?~  kept  (~(del by replicas.state) key.pending)
    (~(put by replicas.state) key.pending kept)
  =?  count.state  ?=(~ kept)  (dec count.state)
  =.  progress.job
    ?:  invalid  progress.job(invalid +(invalid.progress.job))
    progress.job(valid +(valid.progress.job))
  state(recheck `job)
::
++  find-first
  |=  [items=(list entry) matches=$-(entry ?)]
  ^-  (unit entry)
  ?~  items  ~
  ?:  (matches i.items)  `i.items
  $(items t.items)
::
++  stop-recheck
  |=  status=?(%complete %interrupted %timeout)
  ^-  action
  ?:  =(~ recheck.state)  [state ~ ~]
  =/  job=recheck-job  (need recheck.state)
  =.  recheck.state  ~
  =.  last-recheck.state  `[id.job request.job status progress.job]
  =?  quarantine.state  &(=(%complete status) =(0 unavailable.progress.job))
    %-  ~(gas by *quarantine:cs)
    %+  skip  ~(tap by quarantine.state)
    |=  item=[p=[scheme=scheme:cs scope=recheck-scope:cs] q=@uv]
    ?&  =(scheme.request.job scheme.p.item)
        (lte q.item id.job)
        |(?=(%all -.scope.request.job) =(scope.request.job scope.p.item))
    ==
  =/  admission-id=(unit @uv)
    ?~  pending.job  ~
    (~(get by owners.admissions.state) token.u.pending.job)
  %-  apply
  ?~  admission-id  [admissions.state ~]
  (~(finish admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]) u.admission-id %unavailable)
::
++  next-replica-key
  |=  [after=(unit replica-key) tree=(map replica-key (list entry))]
  ^-  (unit replica-key)
  ?~  tree  ~
  ?:  ?&  ?=(^ after)
          |(=(p.n.tree u.after) (gor p.n.tree u.after))
      ==
    $(tree r.tree)
  =/  left=(unit replica-key)  $(tree l.tree)
  ?^(left left `p.n.tree)
::
++  recheck-step
  ^-  action
  =/  budget=@ud  16
  =/  cards=(list card:agent:gall)  ~
  =/  responses=(list response)  ~
  |-
  ?:  =(~ recheck.state)  [state cards responses]
  =/  job=recheck-job  (need recheck.state)
  =/  stop=(unit ?(%complete %interrupted %timeout))
    ?.  (recheck-current job)  `%interrupted
    ?:  (gte now.bowl deadline.job)  `%timeout
    ~
  ?^  stop
    =/  done=action  (stop-recheck u.stop)
    [state.done (weld cards cards.done) (weld responses responses.done)]
  ?^  pending.job  [state cards responses]
  ?:  ?&  ?=(^ resume.job)
          (lth now.bowl u.resume.job)
      ==
    [state cards responses]
  ?:  =(0 budget)
    =.  recheck.state  `job(resume `(add now.bowl ~s1))
    =/  scheduled=action  (apply [admissions.state ~])
    [state.scheduled (weld cards cards.scheduled) responses]
  =.  budget  (dec budget)
  ?~  remaining.job
    =/  next=(unit replica-key)  (next-replica-key cursor.job replicas.state)
    ?~  next
      =/  done=action  (stop-recheck %complete)
      [state.done (weld cards cards.done) (weld responses responses.done)]
    =.  cursor.job  next
    =/  job=recheck-job  job
    =.  remaining.job
      %+  murn  (~(got by replicas.state) u.next)
      |=  item=entry
      ^-  (unit recheck-item)
      ?.  ?&  (lth checked.item id.job)
              (lth now.bowl until.item)
              (fresh:records now.bowl body.value.item)
              (recheck-matches:records request.job body.value.item)
          ==
        ~
      `[fingerprint.item checked.item until.item]
    $(state state(recheck `job))
  =/  key=replica-key  (need cursor.job)
  =/  candidate=recheck-item  i.remaining.job
  =/  job=recheck-job  job(remaining t.remaining.job)
  =/  found=(unit entry)
    %+  find-first  (~(gut by replicas.state) key ~)
    |=  item=entry
    =(candidate [fingerprint.item checked.item until.item])
  ?~  found
    $(state state(recheck `job(skipped.progress +(skipped.progress.job))))
  =/  token=@uv  next.state
  =/  measured  (measure:admission value.u.found)
  ?:  (gth (add pending-bytes bytes.measured) pending-bytes.resources.state)
    $(state state(recheck `job(remaining [candidate remaining.job])), budget 0)
  =.  next.state  +(token)
  =.  recheck.state  `job(pending `[token key candidate], resume ~)
  =/  sent=action
    %-  apply
    %:  ~(submit admission [now.bowl registry.snapshot.state admission-config admissions.state builtin])
      token  [%key scheme.key key.key family]  %replica
      deadline.job  measured
    ==
  $(state state.sent, cards (weld cards cards.sent), responses (weld responses responses.sent))
::
++  receive-store
  |=  [id=@uv tag=scheme:cs key=@ux payload=@]
  ^-  action
  ?.  &((lte (met 0 id) 64) (scheme-valid:schemes tag) (lte (met 0 key) 128))
    [state ~ ~]
  ?:  (~(has by owners.state) [src.bowl id])  [state ~ ~]
  ?.  ready.state  [state ~ ~[[src.bowl [%stored id [%rejected %unavailable]]]]]
  ?.  (lte (met 3 payload) (wire-record-limit tag))
    [state ~ ~[[src.bowl [%stored id [%rejected %too-large]]]]]
  =/  raw  (decode:bounded payload (wire-record-limit tag) 100.000)
  ?~  raw  [state ~ ~[[src.bowl [%stored id [%rejected %invalid]]]]]
  =/  decoded  (mule |.(;;(record:sr u.raw)))
  ?:  ?=(%| -.decoded)  [state ~ ~[[src.bowl [%stored id [%rejected %invalid]]]]]
  ?.  =(u.raw p.decoded)  [state ~ ~[[src.bowl [%stored id [%rejected %invalid]]]]]
  =/  measured  (measure:admission p.decoded)
  ?:  (gth (add pending-bytes bytes.measured) pending-bytes.resources.state)
    [state ~ ~[[src.bowl [%stored id [%rejected %busy]]]]]
  =/  token=@uv  next.state
  =.  next.state  +(token)
  =.  destinations.state
    (~(put by destinations.state) token [src.bowl id (read-rift our.bowl now.bowl src.bowl)])
  =.  owners.state  (~(put by owners.state) [src.bowl id] token)
  %-  apply
  %:  ~(submit admission [now.bowl registry.snapshot.state admission-config admissions.state builtin])
    token
    [%key tag key family]
    %replica
    (add now.bowl timeout.limits)
    measured
  ==
::
++  receive-result
  |=  result=result:sc
  ^-  action
  =/  done=action
    %-  apply
    (~(finish admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]) token.result ?:(ready.state result.result %unavailable))
  =.  state  state.done
  =/  more=action  recheck-step
  [state.more (weld cards.done cards.more) (weld responses.done responses.more)]
::
++  reconcile
  ^-  action
  =/  result=action
    (apply ~(reconcile admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]))
  =.  state  state.result
  =/  cards  cards.result
  =/  responses  responses.result
  =/  pending  ~(tap by pending.state)
  =.  state
    |-
    ?~  pending  state
    ?:  &((lth now.bowl deadline.q.i.pending) !(stale-rift:delivery rift.q.i.pending (read-rift our.bowl now.bowl ship.q.i.pending)))
      $(pending t.pending)
    =/  failed=action  (fail-request p.i.pending %timeout)
    $(pending t.pending, state state.failed)
  =/  operations  ~(tap by operations.state)
  =/  expired=action
    |-
    ?~  operations  [state cards responses]
    ?:  |(?=(?(%requests %stream-requests) phase.q.i.operations) (lth now.bowl deadline.q.i.operations))
      $(operations t.operations)
    =/  failed=action  (finish-operation p.i.operations [%failed %timeout])
    $(operations t.operations, state state.failed, cards (weld cards cards.failed))
  =.  state  state.expired
  =.  cards  cards.expired
  =/  checked=action  recheck-step
  =.  state  state.checked
  =/  more=action  pump
  [state.more (weld cards (weld cards.checked cards.more)) (weld responses (weld responses.checked responses.more))]
::
++  registry-update
  |=  snapshot=snapshot:sc
  ^-  action
  ?:  (lth revision.snapshot revision.snapshot.state)  [state ~ ~]
  =.  snapshot.state  snapshot
  =.  ready.state  &
  =.  state  prune
  =.  quarantine.state
    %-  ~(gas by *quarantine:cs)
    %+  skim  ~(tap by quarantine.state)
    |=  item=[p=[scheme=scheme:cs scope=recheck-scope:cs] q=@uv]
    =/  registration  (~(get by entries.registry.snapshot.state) scheme.p.item)
    ?~(registration | joined.u.registration)
  reconcile
::
++  query-key
  |=  expected=expectation:sa
  ^-  (unit [scheme:cs @ux])
  ?-    -.expected
      %pointer
    ?.  ?&  =(%routing family)
            (identity-valid:schemes publisher.expected)
            (scheme-valid:schemes namespace.expected)
            (name-valid:cr name.expected)
        ==
      ~
    `[scheme.publisher.expected (pointer-key:records publisher.expected namespace.expected name.expected)]
  ::
      %providers
    ?.  &(=(%routing family) (scheme-valid:schemes scheme.expected) (digest-valid:cr content.expected))  ~
    `[scheme.expected (provider-key:records scheme.expected content.expected)]
  ::
      %topic
    ?.  &(=(%discovery family) (scheme-valid:schemes scheme.expected) (topic-valid:cd topic.expected))  ~
    `[scheme.expected (topic-key:records scheme.expected topic.expected)]
  ::
      %key  ~
  ==
::
++  receive-query
  |=  [id=@uv expected=expectation:sa]
  ^-  action
  ?.  &((lte (met 0 id) 64) ready.state)  [state ~ ~]
  =/  key  (query-key expected)
  ?~  key  [state ~ ~]
  =/  registration  (~(get by entries.registry.snapshot.state) -.u.key)
  ?~  registration  [state ~ ~]
  ?.  joined.u.registration  [state ~ ~]
  =/  values=(list record:sr)
    %+  murn  (visible (~(gut by replicas.state) u.key ~))
    |=  item=entry
    ?:((matches:admission expected body.value.item) `value.item ~)
  ::  build a sharing-aware bounded prefix before serializing the response.
  =.  values
    =/  remaining  values
    =|  selected=(list record:sr)
    =|  retained=state:pool
    =/  maximum  (wire-response-limit -.u.key)
    |-
    ?~  remaining  (flop selected)
    =/  next  (retain:shared retained i.remaining (sub maximum (min 128 maximum)))
    ?~  next  (flop selected)
    $(remaining t.remaining, selected [i.remaining selected], retained +.u.next)
  =/  count=@ud  (lent values)
  =/  payload=@  (jam values)
  |-
  ?:  (lte (met 3 payload) (wire-response-limit -.u.key))
    [state ~ ~[[src.bowl [%records id count payload]]]]
  =.  count  (div count 2)
  =.  values  (scag count values)
  $(payload (jam values))
::
::  outbound operations retain no completed results: the caller gets one reply.
++  finish-operation
  |=  [id=@uv result=result:ss]
  ^-  action
  =/  found  (~(get by operations.state) id)
  ?~  found  [state ~ ~]
  ::  retire deliveries as well as proof jobs, including early stream cancellation.
  =.  state
    =/  todo  ~(tap by pending.state)
    |-
    ?~  todo  state
    ?.  =(id operation.q.i.todo)  $(todo t.todo)
    $(todo t.todo, state state:(end-request p.i.todo))
  =.  admissions.state
    =/  todo  ~(tap by jobs.state)
    =/  retained  admissions.state
    |-
    ?~  todo  retained
    ?.  =(id operation.q.i.todo)  $(todo t.todo)
    =/  owner  (~(get by owners.retained) p.i.todo)
    ?~  owner  $(todo t.todo)
    $(todo t.todo, retained state:(~(finish admission [now.bowl registry.snapshot.state admission-config retained builtin]) u.owner %unavailable))
  =.  result-pool.state
    =/  todo  ~(val by charges.u.found)
    =/  retained  result-pool.state
    |-
    ?~  todo  retained
    $(todo t.todo, retained (release:shared retained i.todo))
  =.  operations.state  (~(del by operations.state) id)
  =.  jobs.state
    %-  ~(gas by *(map @uv [operation=@uv request=(unit @uv)]))
    (skip ~(tap by jobs.state) |=([p=@uv q=[operation=@uv request=(unit @uv)]] =(id operation.q)))
  =?  result  &(?=(%done -.result) ?=(%stream-requests phase.u.found))
    result(records ~)
  :*  state
      ~[[%pass /scheme-reply/(scot %uv id) %agent [our.bowl recipient.u.found] %poke %scheme-record-reply-1 !>(`reply`[reply-path.u.found result])]]
      ~
  ==
::
++  lookup
  |=  id=@uv
  ^-  action
  =/  op  (~(got by operations.state) id)
  =/  key=[scheme:cs @ux]
    ?^  publication.op
      [scheme:(publisher:records body.value.u.publication.op) (record-key:records body.value.u.publication.op)]
    (need (query-key expected.op))
  =.  phase.op  ?:(?=(%stream-lookup phase.op) %stream-lookup %lookup)
  =.  operations.state  (~(put by operations.state) id op)
  =/  request=command:ka
    ?^  publication.op  [%find-scheme-for -.key +.key dap.bowl /scheme-lookup/(scot %uv id)]
    [%find-scheme-progress-for -.key +.key dap.bowl /scheme-lookup/(scot %uv id)]
  [state ~[[%pass /scheme-lookup/(scot %uv id) %agent [our.bowl %kademlia] %poke %kademlia-command !>(request)]] ~]
::
++  start
  |=  command=command:ss
  ^-  action
  ?:  ?=(%cancel-stream -.request.command)
    =/  todo  ~(tap by operations.state)
    =/  cards=(list card:agent:gall)  ~
    |-
    ?~  todo  [state cards ~]
    =/  op  q.i.todo
    ?.  ?&  ?=(?(%stream-lookup %stream-overlap %stream-requests) phase.op)
            =(recipient.command recipient.op)
            =(reply-path.command reply-path.op)
        ==
      $(todo t.todo)
    =/  stopped=action  (finish-operation p.i.todo [%failed %unavailable])
    ::  cancellation is terminal locally; there is no extra reply to retain.
    =.  state  state.stopped
    =/  scheduled=action  (apply [admissions.state ~])
    $(todo t.todo, state state.scheduled, cards (weld cards cards.scheduled))
  =/  id=@uv  next.state
  =.  next.state  +(id)
  =/  op=operation
    [recipient.command reply-path.command *expectation:sa ~ %lookup (add now.bowl timeout.limits) ~ 0 ~ ~ ~ ~ | *state:pool ~]
  =.  operations.state  (~(put by operations.state) id op)
  ?.  ready.state
    (finish-operation id [%failed %unavailable])
  ?:  (gth ~(wyt by operations.state) 64)
    (finish-operation id [%failed %busy])
  ?-    -.request.command
      ?(%find %stream-providers)
    =/  expected=expectation:sa
      ?:  ?=(%find -.request.command)  expected.request.command
      [%providers scheme.request.command content.request.command]
    =/  key  (query-key expected)
    ?~  key  (finish-operation id [%failed %wrong-context])
    =/  denied
      (~(available admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]) -.u.key %lookup)
    ?^  denied  (finish-operation id [%failed u.denied])
    =.  operations.state
      (~(put by operations.state) id op(expected expected, phase ?:(?=(%stream-providers -.request.command) %stream-lookup %lookup)))
    =/  sent=action  (lookup id)
    =.  state  state.sent
    ::  trusted, visible replicas can start immutable retrieval before discovery.
    ::  retain them under the normal result budgets to deduplicate later replies.
    =^  early  state
      ^-  [(list card:agent:gall) state:ss]
      ?.  ?=(%stream-providers -.request.command)  [~ state]
      =/  early=(list card:agent:gall)  ~
      =/  entries
        %+  skim  (visible (~(gut by replicas.state) u.key ~))
        |=  item=entry
        (matches:admission expected body.value.item)
      =/  values  (select (turn entries |=(item=entry value.item)))
      =/  todo  entries
      =/  op  (~(got by operations.state) id)
      |-
      ?~  todo
        [(flop early) state(operations (~(put by operations.state) id op))]
      =/  rec  value.i.todo
      ?.  (lien values |=(other=record:sr =(other rec)))  $(todo t.todo)
      ?.  ?=([%provider *] body.rec)  $(todo t.todo)
      ?.  ?=(%serve -.status.value.body.rec)  $(todo t.todo)
      ::  conflicting newest bodies for one provider are not usable hints.
      ?:  (lien values |=(other=record:sr &(!=(body.rec body.other) =((identity body.rec) (identity body.other)))))
        $(todo t.todo)
      ?:  (gte ~(wyt by records.op) (min 64 max-records.limits))  $(todo t.todo)
      =/  global  (retain:shared result-pool.state rec results-bytes.resources.state)
      ?~  global  $(todo t.todo)
      =/  local  (retain:shared retained.op value.-.u.global lookup-bytes.resources.state)
      ?~  local  $(todo t.todo)
      =/  fingerprint  fingerprint.i.todo
      =.  result-pool.state  +.u.global
      =.  op
        %=  op
          retained  +.u.local
          charges  (~(put by charges.op) fingerprint charge.-.u.global)
          records  (~(put by records.op) fingerprint rec)
        ==
      $(todo t.todo, early [[%pass /scheme-reply/(scot %uv id) %agent [our.bowl recipient.op] %poke %scheme-provider-update-1 !>(`provider-update`[reply-path.op value.body.rec])] early])
    =/  scheduled=action  (apply [admissions.state ~])
    [state.scheduled (weld early (weld cards.sent cards.scheduled)) ~]
  ::
      %publish
    =/  value=record:sr  value.request.command
    =/  payload=@  (jam value)
    ?:  (gth (add pending-bytes (mul 2 (met 3 payload))) pending-bytes.resources.state)
      (finish-operation id [%failed %busy])
    =.  expected.op
      [%key scheme:(publisher:records body.value) (record-key:records body.value) family]
    =.  publication.op  `[value payload]
    =.  phase.op  %auth
    =.  operations.state  (~(put by operations.state) id op)
    =.  jobs.state  (~(put by jobs.state) id [id ~])
    %-  apply
    (~(submit admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]) id expected.op %origin deadline.op [value (met 3 payload) (shax payload)])
  ==
::
++  client-verified
  |=  [job=[operation=@uv request=(unit @uv)] outcome=outcome:sa]
  ^-  action
  =/  found  (~(get by operations.state) operation.job)
  ?~  found  [state ~ ~]
  ?~  request.job
    ?.  =(%auth phase.u.found)  [state ~ ~]
    ?:  ?=(%rejected -.outcome)
      (finish-operation operation.job [%failed reason.outcome])
    (lookup operation.job)
  =/  pending  (~(get by pending.state) u.request.job)
  ?~  pending  [state ~ ~]
  ?:  |(!(lth now.bowl deadline.u.pending) (stale-rift:delivery rift.u.pending (read-rift our.bowl now.bowl ship.u.pending)))
    (fail-request u.request.job %timeout)
  =/  op=operation  u.found
  ?:  ?=(%approved -.outcome)
    ?:  (~(has by records.op) fingerprint.outcome)  (verify-next u.request.job)
    =/  global  (retain:shared result-pool.state value.outcome results-bytes.resources.state)
    =/  local
      ?~  global  `(unit [held:pool state:pool])`~
      (retain:shared retained.op value.-.u.global lookup-bytes.resources.state)
    ?:  |(?=(~ local) ?=(~ global) (gte ~(wyt by records.op) (min 64 max-records.limits)))
      ::  finish through pump after retiring this operation's pending requests.
      =.  operations.state  (~(put by operations.state) operation.job op(truncated &, remaining ~))
      =/  todo  ~(tap by pending.state)
      =.  state
        |-
        ?~  todo  state
        ?.  =(operation.job operation.q.i.todo)  $(todo t.todo)
        $(todo t.todo, state state:(end-request p.i.todo))
      pump
    =.  result-pool.state  +.u.global
    =.  op
      %=  op
        retained  +.u.local
        charges  (~(put by charges.op) fingerprint.outcome charge.-.u.global)
        records  (~(put by records.op) fingerprint.outcome ;;(record:sr value.-.u.global))
      ==
    =.  operations.state  (~(put by operations.state) operation.job op)
    =/  next=action  (verify-next u.request.job)
    ?.  ?=(?(%stream-overlap %stream-requests) phase.op)  next
    ?>  ?=(%provider -.body.value.outcome)
    %=  next
      cards
      :_  cards.next
      [%pass /scheme-reply/(scot %uv operation.job) %agent [our.bowl recipient.op] %poke %scheme-provider-update-1 !>(`provider-update`[reply-path.op value.body.value.outcome])]
    ==
  =.  op  op(rejected (~(put by rejected.op) ship.u.pending reason.outcome))
  =.  operations.state  (~(put by operations.state) operation.job op)
  (verify-next u.request.job)
::
::  one proof per responding peer at a time, sharing inbound admission limits.
++  verify-next
  |=  request=@uv
  ^-  action
  =/  pen  (~(got by pending.state) request)
  =/  batch  (need values.pen)
  ?~  remaining.batch  (end-request request)
  =/  op  (~(got by operations.state) operation.pen)
  =/  measured=measured:sa  record.i.remaining.batch
  =.  pending.state
    %+  ~(put by pending.state)  request
    pen(values `batch(retained (release:shared retained.batch charge.i.remaining.batch), remaining t.remaining.batch))
  ?:  (~(has by records.op) fingerprint.measured)  $(request request)
  ?:  (gth (add pending-bytes bytes.measured) pending-bytes.resources.state)
    (fail-request request %busy)
  =/  token=@uv  next.state
  =.  next.state  +(token)
  =.  jobs.state  (~(put by jobs.state) token [operation.pen `request])
  %-  apply
  (~(submit admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]) token expected.op %lookup deadline.pen measured)
::
++  end-request
  |=  request=@uv
  ^-  action
  =/  found  (~(get by pending.state) request)
  ?~  found  [state ~ ~]
  =/  pen=pending-request  u.found
  =?  cancelled.state  ?=(^ delivery.pen)
    [[ship.pen u.delivery.pen] cancelled.state]
  =.  pending.state  (~(del by pending.state) request)
  =.  pending-count.state  (dec pending-count.state)
  =/  op  (~(got by operations.state) operation.pen)
  =.  operations.state
    (~(put by operations.state) operation.pen op(in-flight (dec in-flight.op)))
  [state ~ ~]
::
++  fail-request
  |=  [request=@uv reason=failure]
  ^-  action
  =/  found  (~(get by pending.state) request)
  ?~  found  [state ~ ~]
  =/  op  (~(got by operations.state) operation.u.found)
  =.  op
    ?:  =(%timeout reason)  op(timed-out (~(put in timed-out.op) ship.u.found))
    op(rejected (~(put by rejected.op) ship.u.found reason))
  =.  operations.state  (~(put by operations.state) operation.u.found op)
  (end-request request)
::
++  peer-breach
  |=  peer=@p
  ^-  action
  =/  todo  ~(tap by pending.state)
  |-
  ?~  todo  [state ~ ~]
  ?.  =(peer ship.q.i.todo)  $(todo t.todo)
  =/  failed=action  (fail-request p.i.todo %timeout)
  $(todo t.todo, state state.failed)
::
++  attempted
  |=  id=@uv
  ^-  (set @p)
  =/  op  (~(got by operations.state) id)
  =/  seen=(set @p)  (~(uni in accepted.op) timed-out.op)
  =.  seen  (~(uni in seen) ~(key by rejected.op))
  =/  pending  pending.state
  |-
  ?~  pending  seen
  =.  seen  $(pending l.pending)
  =?  seen  =(id operation.q.n.pending)
    (~(put in seen) ship.q.n.pending)
  $(pending r.pending)
::
::  at most three early peers, sharing the ordinary request/proof budgets.
++  receive-progress
  |=  [id=@uv target=@ux peers=(list @ux)]
  ^-  action
  =/  found  (~(get by operations.state) id)
  ?~  found  [state ~ ~]
  =/  op=operation  u.found
  ?.  ?=(?(%lookup %overlap %stream-lookup %stream-overlap) phase.op)  [state ~ ~]
  ?^  publication.op  [state ~ ~]
  ?.  =(target +:(need (query-key expected.op)))  [state ~ ~]
  =/  seen  (~(gas in (attempted id)) remaining.op)
  =/  budget=@ud  (sub (min 3 replication.limits) (min (min 3 replication.limits) ~(wyt in seen)))
  =/  todo  (scag 3 peers)
  |-
  ?:  |(?=(~ todo) =(budget 0))
    =.  phase.op  ?:(?=(?(%stream-lookup %stream-overlap) phase.op) %stream-overlap %overlap)
    =.  operations.state  (~(put by operations.state) id op)
    pump
  ?:  (gth (met 0 i.todo) 128)  $(todo t.todo)
  =/  peer=@p  (~(node-to-ship kad [20 20 3 12 %kademlia-urbit-v1]) i.todo)
  ?:  |(=(peer our.bowl) (~(has in seen) peer))  $(todo t.todo)
  $(todo t.todo, budget (dec budget), seen (~(put in seen) peer), remaining.op (weld remaining.op ~[peer]))
::
++  receive-lookup
  |=  [id=@uv target=@ux peers=(list @ux)]
  ^-  action
  =/  found  (~(get by operations.state) id)
  ?~  found  [state ~ ~]
  =/  op=operation  u.found
  ?.  ?=(?(%lookup %overlap %stream-lookup %stream-overlap) phase.op)  [state ~ ~]
  =/  key=@ux
    ?^  publication.op  (record-key:records body.value.u.publication.op)
    +:(need (query-key expected.op))
  ?.  =(target key)  [state ~ ~]
  ::  do not wait on speculative peers outside the final frontier. already
  ::  received responses may finish verification; their evidence remains useful.
  =.  state
    =/  eligible=(set @p)
      %-  silt
      %+  turn  (skim (scag replication.limits peers) |=(@ux (lte (met 0 +<) 128)))
      |=(peer=@ux (~(node-to-ship kad [20 20 3 12 %kademlia-urbit-v1]) peer))
    =/  todo  ~(tap by pending.state)
    |-
    ?~  todo  state
    ?:  |(!=(id operation.q.i.todo) (~(has in eligible) ship.q.i.todo) ?=(^ values.q.i.todo))
      $(todo t.todo)
    $(todo t.todo, state state:(end-request p.i.todo))
  =/  op=operation  (~(got by operations.state) id)
  =/  seen=(set @p)  (attempted id)
  =/  candidates=(list @p)  ~
  =.  candidates
    =/  todo  (scag replication.limits peers)
    |-
    ?~  todo  (flop candidates)
    ?:  (gth (met 0 i.todo) 128)  $(todo t.todo)
    =/  peer=@p  (~(node-to-ship kad [20 20 3 12 %kademlia-urbit-v1]) i.todo)
    ?:  (~(has in seen) peer)  $(todo t.todo)
    $(todo t.todo, seen (~(put in seen) peer), candidates [peer candidates])
  ::  self is eligible only when joined, not merely registered as a client.
  =/  tag=scheme:cs
    ?^  publication.op  scheme:(publisher:records body.value.u.publication.op)
    -:(need (query-key expected.op))
  =/  reg  (~(get by entries.registry.snapshot.state) tag)
  =?  candidates  &(?=(^ reg) joined.u.reg !(~(has in seen) our.bowl))
    [our.bowl candidates]
  =.  operations.state
    (~(put by operations.state) id op(phase ?:(?=(?(%stream-lookup %stream-overlap) phase.op) %stream-requests %requests), remaining (scag replication.limits candidates)))
  pump
::
++  fail-lookup
  |=  id=@uv
  ^-  action
  =/  found  (~(get by operations.state) id)
  ?~  found  [state ~ ~]
  ?.  ?=(?(%lookup %overlap %stream-lookup %stream-overlap) phase.u.found)  [state ~ ~]
  (finish-operation id [%failed %dependency-failed])
::
::  verify sender, kind, deadline and continuity before decoding a response.
++  expected-response
  |=  [id=@uv publishing=?]
  ^-  ?
  =/  pen  (~(get by pending.state) id)
  ?~  pen  |
  =/  op  (~(get by operations.state) operation.u.pen)
  ?~  op  |
  ?&  =(src.bowl ship.u.pen)
      =(publishing ?=(^ publication.u.op))
      ?=(~ values.u.pen)
      (lth now.bowl deadline.u.pen)
      !(stale-rift:delivery rift.u.pen (read-rift our.bowl now.bowl ship.u.pen))
  ==
::
++  receive-stored
  |=  [id=@uv status=status]
  ^-  action
  ?.  (expected-response id &)  [state ~ ~]
  =/  pen  (~(got by pending.state) id)
  =/  op  (~(got by operations.state) operation.pen)
  =.  op
    ?:  ?=(%accepted -.status)
      op(accepted (~(put in accepted.op) ship.pen))
    op(rejected (~(put by rejected.op) ship.pen reason.status))
  =.  operations.state  (~(put by operations.state) operation.pen op)
  =/  done=action  (end-request id)
  =.  state  state.done
  pump
::
++  receive-records
  |=  [id=@uv count=@ud payload=@]
  ^-  action
  ?.  (expected-response id |)  [state ~ ~]
  =/  pen  (~(got by pending.state) id)
  =/  op  (~(got by operations.state) operation.pen)
  =/  key  (need (query-key expected.op))
  ?.  &((lte count 64) (lte (met 3 payload) (wire-response-limit -.key)))
    (fail-request id %invalid)
  ?:  (gth (add pending-bytes (met 3 payload)) pending-bytes.resources.state)
    (fail-request id %busy)
  =/  raw  (decode:bounded payload (wire-response-limit -.key) 100.000)
  ?~  raw  (fail-request id %invalid)
  ::  reject the actual list length before invoking a recursive record mold.
  ?.  =/  rest=*  u.raw
      =/  left  count
      |-
      ?:  =(0 left)  =(0 rest)
      ?@  rest  |
      $(rest +.rest, left (dec left))
    (fail-request id %invalid)
  ::  validate the entire batch before retaining any of it or sending proofs.
  =/  checked
    =/  rest=*  u.raw
    =/  bytes=@ud  0
    =|  out=(list measured:sa)
    |-  ^-  $%([%ok values=(list measured:sa)] [%error reason=rejection:sa])
    ?@  rest  [%ok (flop out)]
    =/  decoded  (mule |.(;;(record:sr -.rest)))
    ?:  ?=(%| -.decoded)  [%error %invalid]
    ?.  =(-.rest p.decoded)  [%error %invalid]
    =/  item  (measure:admission p.decoded)
    =.  bytes  (add bytes bytes.item)
    ?:  (gth bytes 67.108.864)  [%error %too-large]
    =/  denied
      (~(precheck admission [now.bowl registry.snapshot.state admission-config admissions.state builtin]) expected.op %lookup item)
    ?^  denied  [%error u.denied]
    $(rest +.rest, out [item out])
  ?:  ?=(%error -.checked)  (fail-request id reason.checked)
  ::  retain the decoded remainder once, sharing evidence atoms within the batch.
  ::  each consumed record releases its charge before entering proof admission.
  =/  held
    =/  todo  values.checked
    =|  retained=state:pool
    =|  out=(list [record=measured:sa charge=charge:pool])
    =/  limit  (sub pending-bytes.resources.state (min pending-bytes pending-bytes.resources.state))
    |-  ^-  (unit [retained=state:pool remaining=(list [record=measured:sa charge=charge:pool])])
    ?~  todo  `[retained (flop out)]
    =/  next  (retain:shared retained i.todo limit)
    ?~  next  ~
    $(todo t.todo, retained +.u.next, out [[;;(measured:sa value.-.u.next) charge.-.u.next] out])
  ?~  held  (fail-request id %busy)
  =.  operations.state
    (~(put by operations.state) operation.pen op(accepted (~(put in accepted.op) ship.pen)))
  =.  pending.state
    %+  ~(put by pending.state)  id
    pen(values held)
  =/  verified=action  (verify-next id)
  =.  state  state.verified
  =/  more=action  pump
  [state.more (weld cards.verified cards.more) (weld responses.verified responses.more)]
::
::  dispatch fairly across operations; no parallel unbounded outbox.
++  pump
  ^-  action
  =/  todo  ~(tap by operations.state)
  =/  cards=(list card:agent:gall)  ~
  =/  responses=(list response)  ~
  |-
  ?~  todo
    =/  scheduled=action  (apply [admissions.state ~])
    [state.scheduled (weld cards cards.scheduled) responses]
  =/  id=@uv  p.i.todo
  =/  op  (~(got by operations.state) id)
  ?.  ?=(?(%overlap %stream-overlap %requests %stream-requests) phase.op)  $(todo t.todo)
  ?:  &(?=(?(%requests %stream-requests) phase.op) ?=(~ remaining.op) =(in-flight.op 0))
    =/  fresh=(list record:sr)
      (skim ~(val by records.op) |=(rec=record:sr (fresh:records now.bowl body.rec)))
    =/  done=action
      (finish-operation id [%done accepted.op rejected.op timed-out.op (select fresh) truncated.op])
    $(todo t.todo, state state.done, cards (weld cards cards.done))
  ?:  |(!ready.state ?=(~ remaining.op) (gte in-flight.op concurrency.limits) (gte pending-count.state global-concurrency.limits))
    $(todo t.todo)
  =/  peer=@p  i.remaining.op
  =/  request=@uv  (end 6 next.state)
  =.  next.state  +(next.state)
  ?:  (~(has by pending.state) request)  $(todo todo)
  =/  advanced=operation  op
  =.  advanced  advanced(remaining t.remaining.op, in-flight +(in-flight.op))
  =.  operations.state  (~(put by operations.state) id advanced)
  =/  pen=pending-request
    [id peer (add now.bowl timeout.limits) ~ (read-rift our.bowl now.bowl peer) ~]
  =.  pending.state  (~(put by pending.state) request pen)
  =.  pending-count.state  +(pending-count.state)
  =/  message=message
    ?^  publication.op
      [%store request scheme:(publisher:records body.value.u.publication.op) (record-key:records body.value.u.publication.op) payload.u.publication.op]
    [%query request expected.op]
  $(todo (weld t.todo ~[i.todo]), responses (weld responses ~[[peer message]]))
--
