/-  *kademlia, *content-routing, *content-discovery, *content-discovery-agent, *bounded-poke
/+  logic=content-discovery-agent-logic, discovery=content-discovery, *test
|%
++  now  ~2026.8.30
++  test-many-topic-updates-retain-one-tombstone-until-signed-expiry
  =/  state=discovery-state  initial
  =/  revision=@ud  1
  |-
  ?:  =(revision 1.025)
    =/  leased=discovery-state
      ~(prune-all logic [~zod (add now ~d2) ~zod state allow])
    =/  old=record  (catalog-record-for 0x12 1 0v1)
    =/  stale
      (~(put-replica logic [~zod (add now ~d2) ~zod leased allow]) old)
    =/  expired=discovery-state
      ~(prune-all logic [~zod ~2101.1.1 ~zod leased allow])
    =/  replay
      (~(put-replica logic [~zod ~2101.1.1 ~zod expired allow]) old)
    ;:  weld
      (expect-eq !>(1) !>(replica-count.leased))
      (expect-eq !>(1) !>((lent (~(got by replicas.leased) (record-key:discovery old)))))
      (expect-eq !>(`store-status`[%rejected %stale]) !>(-.stale))
      (expect-eq !>(0) !>(replica-count.expired))
      (expect !>(?=(~ replicas.expired)))
      (expect-eq !>(`store-status`[%rejected %invalid]) !>(-.replay))
    ==
  =/  rec=record  (catalog-record-for 0x12 revision 0v1)
  ?>  ?=(%catalog -.rec)
  =.  withdrawn.body.value.rec  =(0 (mod revision 2))
  =^  status  state
    (~(put-replica logic [~zod now ~zod state allow]) rec)
  ?>  ?=(%accepted -.status)
  ?>  =(1 replica-count.state)
  $(revision +(revision))
::
++  test-many-publication-failures-preserve-outstanding-delivery
  =/  state=discovery-state  initial
  =/  id=operation-id  0v1
  |-
  ?:  =(id 513)
    ;:  weld
      (expect !>(?=(~ peers.outbound.state)))
      (expect !>(?=(~ completed.state)))
      (expect-eq !>(1) !>(~(wyt by origins.state)))
    ==
  =/  peer=node-id  ~(self-id logic [~nec now ~nec state allow])
  =/  started  (~(start-publish logic [~zod now ~zod state allow]) id (catalog-record-for 0x12 (add id 0) 0v1))
  =/  found  (~(receive-lookup logic [~zod now ~zod +.started allow]) id ~[peer])
  =.  state  state.+.found
  ?>  =(1 pending-count.state)
  =/  entry=[discovery-request-id pending-discovery-request]  (head ~(tap by pending.state))
  =/  request=discovery-request-id  -.entry
  =/  delivery=delivery-id  delivery.+.entry
  =/  mode=@ud  (mod id 3)
  =/  failed
    ?:  =(mode 1)
      (~(delivery-ack logic [~zod now ~zod state allow]) ~nec delivery `~)
    ?:  =(mode 2)
      (~(receive-stored logic [~zod now ~nec state allow]) request [%rejected %invalid])
    (~(fail-request logic [~zod deadline.+.entry ~zod state allow]) request |)
  ?>  =(1 (lent completions.+.failed))
  ?>  ?=(^ completions.+.failed)
  ?>  =(id id.i.completions.+.failed)
  =.  state  state.+.failed
  =/  result=operation-result  (~(got by completed.state) id)
  ?>  ?=(%published -.result)
  ?>  ?:  =(mode 2)
        =(`%invalid (~(get by rejected.value.result) peer))
      (~(has in timed-out.value.result) peer)
  ?>  =(~ pending.state)
  ?>  =(0 pending-count.state)
  ?>  =(~ active.state)
  ?>  =(~ queued.state)
  ?>  =(~ ready.state)
  =.  state  (~(forget logic [~zod now ~zod state allow]) id)
  =/  late  (~(receive-stored logic [~zod now ~nec state allow]) request [%accepted ~])
  ?>  =(state state.+.late)
  ?>  ?=(~ completions.+.late)
  ?:  =(mode 1)
    ?>  ?=(~ peers.outbound.state)
    $(id +(id))
  =/  outbound=peer-delivery  (~(got by peers.outbound.state) ~nec)
  ?>  ?=(^ active.outbound)
  ?>  ?=(~ requests.outbound)
  =/  acked  (~(delivery-ack logic [~zod now ~zod state allow]) ~nec delivery ~)
  =.  state  state.+.acked
  ?>  =(~ peers.outbound.state)
  =/  repeated  (~(delivery-ack logic [~zod now ~zod state allow]) ~nec delivery ~)
  ?>  =(state state.+.repeated)
  $(id +(id))
::
++  allow
  |=  [signer=node-id message=digest signature=*]
  &
++  test-lookup-failure-phase-and-background
  =/  started
    (~(start-operation logic [~zod now ~zod initial allow]) 0v1 [%browse /software 0x1])
  =/  waiting=discovery-state  +.started
  =/  failed
    (~(fail-lookup logic [~zod now ~zod waiting allow]) 0v1)
  =/  background=discovery-state
    waiting(background (~(put in background.waiting) 0v1))
  =/  refreshed
    (~(fail-lookup logic [~zod now ~zod background allow]) 0v1)
  =/  op=operation  (~(got by active.waiting) 0v1)
  =/  requesting=discovery-state
    waiting(active (~(put by active.waiting) 0v1 op(phase &)))
  =/  stale
    (~(fail-lookup logic [~zod now ~zod requesting allow]) 0v1)
  =/  unknown
    (~(fail-lookup logic [~zod now ~zod waiting allow]) 0v2)
  =/  late
    (~(receive-lookup logic [~zod now ~zod state.+.failed allow]) 0v1 ~)
  ;:  weld
    (expect-eq !>(`(list operation-completion)`~[[0v1 [%failed %dependency-failed]]]) !>(completions.+.failed))
    (expect-eq !>(`operation-result`[%failed %dependency-failed]) !>((~(got by completed.state.+.failed) 0v1)))
    (expect !>(?=(~ active.state.+.failed)))
    (expect !>(?=(~ active.state.+.refreshed)))
    (expect !>(?=(~ background.state.+.refreshed)))
    (expect !>(?=(~ completed.state.+.refreshed)))
    (expect !>(?=(~ completions.+.refreshed)))
    (expect-eq !>(`[(list card:agent:gall) operation-update]`[~ ~ requesting]) !>(stale))
    (expect-eq !>(`[(list card:agent:gall) operation-update]`[~ ~ waiting]) !>(unknown))
    (expect-eq !>(`[(list card:agent:gall) operation-update]`[~ ~ state.+.failed]) !>(late))
  ==
::
++  initial
  ^-  discovery-state
  ~(init logic [~zod now ~zod *discovery-state allow])
::
++  catalog-record-for
  |=  [publisher=node-id revision=@ud digest=@uvI]
  ^-  record
  =/  topic=topic-path  ~[%software %urbit %hoon]
  =/  body=catalog-body
    [topic (topic-key:discovery topic) publisher revision ~2100.1.1 | [%demo digest 1]]
  [%catalog body [1 `@ux`revision]]
::
++  edge-record-for
  |=  [publisher=node-id source=topic-path revision=@ud]
  ^-  record
  =/  parent=topic-path  ~[%software]
  =/  body=edge-body
    [parent (topic-key:discovery parent) %urbit source publisher revision ~2100.1.1 | [%demo 0v1 1]]
  [%edge body [1 `@ux`revision]]
::
++  test-default-config-and-state
  =/  state=discovery-state  initial
  ;:  weld
    %+  expect-eq  !>(20)
    !>(replication.config.state)
    %+  expect-eq  !>(64)
    !>(max-records-per-key.config.state)
    %+  expect-eq  !>(8)
    !>(max-records-per-publisher.config.state)
    %+  expect-eq  !>(0)
    !>(replica-count.state)
  ==
::
++  test-withdrawal-retains-prior-lifetime
  =/  state=discovery-state  initial
  =/  publisher=node-id  ~(self-id logic [~zod now ~zod state allow])
  =/  first=record  (catalog-record-for publisher 1 0v1)
  =.  state  (~(put-origin logic [~zod now ~zod state allow]) first)
  =/  second=record  (catalog-record-for publisher 2 0v2)
  ?>  ?=(%catalog -.second)
  =.  expires.body.value.second  ~2027.1.1
  =.  state  (~(put-origin logic [~zod now ~zod state allow]) second)
  =.  revisions.state  (~(put by revisions.state) /software/urbit/hoon 2)
  =/  bodies=unsigned-records:discovery
    (~(withdrawal-bodies logic [~zod now ~zod state allow]) /software/urbit/hoon)
  ?>  ?=(^ bodies)
  =/  leaf=unsigned-record:discovery  i.bodies
  ?>  ?=(%catalog -.leaf)
  ;:  weld
    (expect-eq !>(3) !>((lent bodies)))
    (expect-eq !>(3) !>(revision.body.leaf))
    (expect-eq !>(~2100.1.1) !>(expires.body.leaf))
    (expect !>(withdrawn.body.leaf))
    (expect-eq !>(`unsigned-records:discovery`~) !>((~(withdrawal-bodies logic [~zod now ~zod state allow]) /missing)))
  ==
::
++  test-replica-withdrawal-fences-stale-record
  =/  state=discovery-state  initial
  =/  live=record  (catalog-record-for 0x12 1 0v1)
  =/  dead=record  (catalog-record-for 0x12 2 0v1)
  ?>  ?=(%catalog -.dead)
  =.  withdrawn.body.value.dead  &
  =^  status  state  (~(put-replica logic [~zod now ~zod state allow]) live)
  =^  withdrawn  state  (~(put-replica logic [~zod now ~zod state allow]) dead)
  =/  stale=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod state allow]) live)
  =/  values=records
    (~(values-for logic [~zod now ~zod state allow]) (record-key:discovery live))
  =/  selected=topic-selection
    (select-admitted:discovery now /software/urbit/hoon values)
  =/  much-later=[store-status discovery-state]
    (~(put-replica logic [~zod ~2027.1.1 ~zod state allow]) live)
  ;:  weld
    (expect-eq !>(`store-status`[%accepted ~]) !>(status))
    (expect-eq !>(`store-status`[%accepted ~]) !>(withdrawn))
    (expect-eq !>(`store-status`[%rejected %stale]) !>(-.stale))
    (expect-eq !>(`store-status`[%rejected %stale]) !>(-.much-later))
    (expect !>(?=(~ catalogs.selected)))
  ==
::
++  test-expired-origins-are-not-refreshed
  =/  state=discovery-state  initial
  =.  state
    (~(put-origin logic [~zod now ~zod state allow]) (catalog-record-for 0x12 1 0v1))
  =/  refreshed=[(list card:agent:gall) discovery-state]
    ~(refresh-origins logic [~zod ~2100.1.1 ~zod state allow])
  ;:  weld
    (expect !>(?=(~ active.+.refreshed)))
    (expect-eq !>(1) !>((lent -.refreshed)))
  ==
::
++  test-record-wire-round-trip
  =/  state=discovery-state  initial
  =/  engine  [~zod now ~zod state allow]
  =/  rec=record  (catalog-record-for 0x12 1 0v42)
  =/  payload=@  (~(pack-record logic engine) rec)
  =/  decoded=sized-record  (need (~(unpack-record logic engine) payload))
  ;:  weld
    %+  expect-eq  !>(rec)
    !>(value.decoded)
    %+  expect-eq  !>((met 3 payload))
    !>(bytes.decoded)
  ==
::
++  test-replica-revision-and-conflict
  =/  state=discovery-state  initial
  =/  low=record  (catalog-record-for 0x12 1 0v1)
  =/  high=record  (catalog-record-for 0x12 2 0v2)
  =/  conflict=record  (catalog-record-for 0x12 2 0v3)
  =/  one=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod state allow]) low)
  =/  two=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod +.one allow]) high)
  =/  three=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod +.two allow]) conflict)
  =/  key=key  (record-key:discovery high)
  =/  values=records  (~(values-for logic [~zod now ~zod +.three allow]) key)
  ;:  weld
    %+  expect-eq  !>(`store-status`[%accepted ~])
    !>(-.one)
    %+  expect-eq  !>(`store-status`[%accepted ~])
    !>(-.two)
    %+  expect-eq  !>(`store-status`[%accepted ~])
    !>(-.three)
    %+  expect-eq  !>(2)
    !>((lent values))
  ==
::
++  test-topic-capacity
  =/  state=discovery-state  initial
  =.  config.state  config.state(max-records-per-key 1)
  =/  one=record  (edge-record-for 0x12 ~[%software %urbit %hoon] 1)
  =/  two=record  (edge-record-for 0x13 ~[%software %urbit %vere] 1)
  =/  first=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod state allow]) one)
  =/  second=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod +.first allow]) two)
  ;:  weld
    %+  expect-eq  !>(`store-status`[%accepted ~])
    !>(-.first)
    %+  expect-eq  !>(`store-status`[%rejected %capacity])
    !>(-.second)
  ==
::
++  test-publisher-capacity
  =/  state=discovery-state  initial
  =.  config.state  config.state(max-records-per-publisher 1)
  =/  one=record  (edge-record-for 0x12 ~[%software %urbit %hoon] 1)
  =/  two=record  (edge-record-for 0x12 ~[%software %urbit %vere] 1)
  =/  first=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod state allow]) one)
  =/  second=[store-status discovery-state]
    (~(put-replica logic [~zod now ~zod +.first allow]) two)
  ;:  weld
    %+  expect-eq  !>(`store-status`[%accepted ~])
    !>(-.first)
    %+  expect-eq  !>(`store-status`[%rejected %publisher-cap])
    !>(-.second)
  ==
::
++  test-multiple-origins-share-topic-key
  =/  state=discovery-state  initial
  =/  one=record  (edge-record-for 0x12 ~[%software %urbit %hoon] 1)
  =/  two=record  (edge-record-for 0x12 ~[%software %urbit %vere] 1)
  =.  state  (~(put-origin logic [~zod now ~zod state allow]) one)
  =.  state  (~(put-origin logic [~zod now ~zod state allow]) two)
  =/  key=key  (record-key:discovery one)
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent (~(values-for logic [~zod now ~zod state allow]) key)))
    %+  expect-eq  !>(2)
    !>((lent ~(tap by origins.state)))
  ==
::
++  test-origin-publisher-capacity
  =/  state=discovery-state  initial
  =.  config.state  config.state(max-records-per-publisher 1)
  =/  one=record  (edge-record-for 0x12 ~[%software %urbit %hoon] 1)
  =/  two=record  (edge-record-for 0x12 ~[%software %urbit %vere] 1)
  =.  state  (~(put-origin logic [~zod now ~zod state allow]) one)
  =/  attempt
    %-  mule
    |.  (~(put-origin logic [~zod now ~zod state allow]) two)
  ;:  weld
    (expect !>(?=(%| -.attempt)))
    %+  expect-eq  !>(1)
    !>((lent ~(tap by origins.state)))
  ==
::
++  test-responses-share-peer-gate
  =/  state=discovery-state  initial
  =/  message=discovery-message
    [%stored %content-discovery-v2 0v1 [%accepted ~]]
  =/  first=[(list card:agent:gall) discovery-state]
    (~(send-response logic [~zod now ~zod state allow]) ~nec 0v1 message)
  =/  second=[(list card:agent:gall) discovery-state]
    (~(send-response logic [~zod now ~zod +.first allow]) ~nec 0v2 message)
  =/  peer=peer-delivery  (need (~(get by peers.outbound.+.second) ~nec))
  ;:  weld
    (expect !>(?=(^ active.peer)))
    %+  expect-eq  !>(1)
    !>((lent responses.peer))
    %+  expect-eq  !>(0)
    !>((lent requests.peer))
  ==
--
