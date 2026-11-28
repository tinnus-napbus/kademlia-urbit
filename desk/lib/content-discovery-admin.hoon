/-  *content-discovery-agent, *kademlia, cd=content-discovery
/-  bp=bounded-poke, ss=scheme-record-service, rb=record-budget
/+  a=kademlia-admin-common, kad=kademlia
/+  adapter=content-record-adapter
/+  service=scheme-record-service
=/  cfg=config  [20 20 3 12 %kademlia-urbit-v1]
|%
++  peer
  |=  id=@ux
  ^-  json
  (text:a %p (~(node-to-ship kad cfg) id))
++  settings
  |=  [state=discovery-state level=@tas]
  ^-  json
  %-  pairs:enjs:format
  :~  ['verbosity' [%s level]]
      ['replication' (text:a %ud replication.config.state)]
      ['concurrency' (text:a %ud concurrency.config.state)]
      ['global-concurrency' (text:a %ud global-concurrency.config.state)]
      ['request-timeout' (text:a %dr request-timeout.config.state)]
      ['lease' (text:a %dr lease.config.state)]
      ['refresh' (text:a %dr refresh.config.state)]
      ['refresh-batch' (text:a %ud refresh-batch.config.state)]
      ['max-record-bytes' (text:a %ud max-record-bytes.config.state)]
      ['max-records-per-key' (text:a %ud max-records-per-key.config.state)]
      ['max-records-per-publisher' (text:a %ud max-records-per-publisher.config.state)]
      ['max-replica-keys' (text:a %ud max-replica-keys.config.state)]
      ['response-peer-bytes' (text:a %ud per-peer.limits.outbound.state)]
      ['response-total-bytes' (text:a %ud total.limits.outbound.state)]
      ['pending-bytes' (text:a %ud pending-bytes.resources.scheme.state)]
      ['lookup-bytes' (text:a %ud lookup-bytes.resources.scheme.state)]
      ['results-bytes' (text:a %ud results-bytes.resources.scheme.state)]
      ['replica-bytes' (text:a %ud replica-bytes.resources.scheme.state)]
  ==
++  decode
  |=  value=json
  ^-  discovery-config
  :*  (atom:a value 'replication' %ud)
      (atom:a value 'concurrency' %ud)
      (atom:a value 'global-concurrency' %ud)
      (atom:a value 'request-timeout' %dr)
      (atom:a value 'lease' %dr)
      (atom:a value 'refresh' %dr)
      (atom:a value 'refresh-batch' %ud)
      (atom:a value 'max-record-bytes' %ud)
      (atom:a value 'max-records-per-key' %ud)
      (atom:a value 'max-records-per-publisher' %ud)
      (atom:a value 'max-replica-keys' %ud)
  ==
++  summary
  |=  [state=discovery-state now=@da]
  ^-  json
  %-  pairs:enjs:format
  :~  ['origins' (text:a %ud ~(wyt by origins.state))]
      ['all-origin-records' (text:a %ud (add ~(wyt by origins.state) ~(wyt by origins.scheme-local.state)))]
      ['metadata-tasks' (text:a %ud ~(wyt by tasks.scheme-local.state))]
      ['replica-keys' (text:a %ud count.scheme.state)]
      ['scheme-replica-keys' (text:a %ud count.scheme.state)]
      ['scheme-admissions' (text:a %ud count.admissions.scheme.state)]
      ['scheme-active' (text:a %ud ~(wyt by operations.scheme.state))]
      ['scheme-pending' (text:a %ud pending-count.scheme.state)]
      ['replica-bytes' (text:a %ud bytes.replica-pool.scheme.state)]
      ['result-bytes' (text:a %ud bytes.result-pool.scheme.state)]
      ['pending-bytes' (text:a %ud (pending-size:service scheme.state))]
      ['capacity' (text:a %ud max-replica-keys.config.state)]
      ['active' (text:a %ud ~(wyt by operations.scheme.state))]
      ['pending' (text:a %ud pending-count.scheme.state)]
      ['completed' (text:a %ud ~(wyt by completed-public.state))]
      ['delivery' (delivery-counts:a now outbound.state)]
      ['refresh-at' (text:a %da refresh-at.state)]
  ==
++  record-json
  |=  rec=record
  ^-  json
  ?-    -.rec
      %catalog
    %-  pairs:enjs:format
    :~  ['type' [%s 'catalog']]
        ['key' (text:a %ux key.body.value.rec)]
        ['publisher' (peer publisher.body.value.rec)]
        ['revision' (text:a %ud revision.body.value.rec)]
        ['expires' (text:a %da expires.body.value.rec)]
        ['withdrawn' [%b withdrawn.body.value.rec]]
        ['topic' (path-text:a topic.body.value.rec)]
        ['catalog' (text:a %uv digest.catalog.body.value.rec)]
        ['format' [%s format.catalog.body.value.rec]]
    ==
  ::
      %edge
    %-  pairs:enjs:format
    :~  ['type' [%s 'edge']]
        ['key' (text:a %ux key.body.value.rec)]
        ['publisher' (peer publisher.body.value.rec)]
        ['revision' (text:a %ud revision.body.value.rec)]
        ['expires' (text:a %da expires.body.value.rec)]
        ['withdrawn' [%b withdrawn.body.value.rec]]
        ['topic' (path-text:a parent.body.value.rec)]
        ['child' (path-text:a ~[child.body.value.rec])]
        ['source' (path-text:a source.body.value.rec)]
        ['catalog' (text:a %uv digest.catalog.body.value.rec)]
        ['format' [%s format.catalog.body.value.rec]]
    ==
  ==
++  inspect
  |=  [path=path state=discovery-state level=@tas now=@da]
  ^-  json
  =/  replicas=(map key leased-records)
    ?:  |(?=([%replicas *] path) ?=([%records *] path))
      (discovery-replicas:adapter now replicas.scheme.state)
    ~
  ?+    path  !!
      [%deliveries @ @ @ ~]
    (deliveries:a outbound.state (need (slaw %p i.t.path)) (need (slaw %ud i.t.t.path)) (need (slaw %ud i.t.t.t.path)))
  ::
      [%settings ~]  (settings state level)
      [%summary ~]  (summary state now)
  ::
      [%origins @ @ ~]
    =/  rows  (page:a origins.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=[key record-identity:cd] q=record]
      (record-json q.entry)
    ?~(rows ~ `p:(rear rows))
  ::
      [%replicas @ @ ~]
    =/  rows  (page:a replicas (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=key q=leased-records]
      (pairs:enjs:format ~[['key' (text:a %ux p.entry)] ['records' (text:a %ud (lent q.entry))]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%active @ @ ~]
    =/  rows  (page:a operations.scheme.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@uv q=operation:ss]
      (pairs:enjs:format ~[['id' (text:a %uv p.entry)] ['scheme' [%s ?:(?=(%pointer -.expected.q.entry) scheme.publisher.expected.q.entry scheme.expected.q.entry)]] ['kind' [%s ?:(?=(^ publication.q.entry) %publish %find)]] ['phase' [%s phase.q.entry]] ['in-flight' (text:a %ud in-flight.q.entry)] ['remaining' (text:a %ud (lent remaining.q.entry))]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%pending @ @ ~]
    =/  rows  (page:a pending.scheme.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@uv q=pending-request:ss]
      =/  op  (~(get by operations.scheme.state) operation.q.entry)
      (pairs:enjs:format ~[['id' (text:a %uv p.entry)] ['scheme' ?~(op ~ [%s ?:(?=(%pointer -.expected.u.op) scheme.publisher.expected.u.op scheme.expected.u.op)])] ['operation' (text:a %uv operation.q.entry)] ['peer' (text:a %p ship.q.entry)] ['deadline' (text:a %da deadline.q.entry)]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%completed @ @ ~]
    =/  rows  (page:a completed-public.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=operation-id q=discovery-result]
      (pairs:enjs:format ~[['id' (text:a %uv p.entry)] ['result' [%s -.q.entry]]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%delivery @ @ ~]
    =/  rows  (page:a peers.outbound.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@p q=peer-delivery:bp]
      (pairs:enjs:format ~[['peer' (text:a %p p.entry)] ['active' [%b ?=(^ active.q.entry)]] ['queued-requests' (text:a %ud (lent requests.q.entry))] ['queued-responses' (text:a %ud (lent responses.q.entry))] ['wake' (date:a wake.q.entry)]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%topics @ @ ~]
    =/  rows  (page:a topic-heads.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=topic-path:cd q=[revision=@ud expires=@da catalog=(unit catalog-reference:cd)]]
      (pairs:enjs:format ~[['topic' (path-text:a p.entry)] ['revision' (text:a %ud revision.q.entry)] ['expires' (text:a %da expires.q.entry)] ['withdrawn' [%b ?=(~ catalog.q.entry)]] ['catalog' ?~(catalog.q.entry ~ (text:a %uv digest.u.catalog.q.entry))]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%records @ @ @ ~]
    =/  values=leased-records  (~(gut by replicas) [(need (slaw %ux i.t.path)) ~])
    =/  offset=@ud  (need (slaw %ud i.t.t.path))
    =/  limit=@ud  (min 100 (need (slaw %ud i.t.t.t.path)))
    ?>  (gth limit 0)
    %-  pairs:enjs:format
    :~  ['items' [%a (turn (scag limit (slag offset values)) |=(entry=leased-record (pairs:enjs:format ~[['record' (record-json value.entry)] ['lease-until' (text:a %da lease-until.entry)]])))]]
        ['next' ?:((lth (add offset limit) (lent values)) (text:a %ud (add offset limit)) ~)]
    ==
  ==
--
