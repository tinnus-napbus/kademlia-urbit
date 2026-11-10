/-  *kademlia, *content-routing, *content-discovery, *content-discovery-agent, *bounded-poke
/+  logic=content-discovery-agent-logic, discovery=content-discovery, *test
|%
++  now  ~2026.8.30
++  allow
  |=  [signer=node-id message=digest signature=*]
  &
++  initial
  ^-  discovery-state
  ~(init logic [~zod now *discovery-state allow])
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
    !>(count.scheme.state)
  ==
::
++  test-withdrawal-retains-prior-lifetime
  =/  state=discovery-state  initial
  =/  publisher=node-id  ~(self-id logic [~zod now state allow])
  =/  first=record  (catalog-record-for publisher 1 0v1)
  =.  state  (~(put-origin logic [~zod now state allow]) first)
  =/  second=record  (catalog-record-for publisher 2 0v2)
  ?>  ?=(%catalog -.second)
  =.  expires.body.value.second  ~2027.1.1
  =.  state  (~(put-origin logic [~zod now state allow]) second)
  =.  revisions.state  (~(put by revisions.state) /software/urbit/hoon 2)
  =/  bodies=unsigned-records:discovery
    (~(withdrawal-bodies logic [~zod now state allow]) /software/urbit/hoon)
  ?>  ?=(^ bodies)
  =/  leaf=unsigned-record:discovery  i.bodies
  ?>  ?=(%catalog -.leaf)
  ;:  weld
    (expect-eq !>(3) !>((lent bodies)))
    (expect-eq !>(3) !>(revision.body.leaf))
    (expect-eq !>(~2100.1.1) !>(expires.body.leaf))
    (expect !>(withdrawn.body.leaf))
    (expect-eq !>(`unsigned-records:discovery`~) !>((~(withdrawal-bodies logic [~zod now state allow]) /missing)))
  ==
::
++  test-expired-origins-are-not-refreshed
  =/  state=discovery-state  initial
  =.  state
    (~(put-origin logic [~zod now state allow]) (catalog-record-for 0x12 1 0v1))
  =/  refreshed=[(list card:agent:gall) discovery-state]
    ~(refresh-origins logic [~zod ~2100.1.1 state allow])
  ;:  weld
    (expect !>(?=(~ active.+.refreshed)))
    (expect-eq !>(1) !>((lent -.refreshed)))
  ==
::
++  test-multiple-origins-share-topic-key
  =/  state=discovery-state  initial
  =/  one=record  (edge-record-for 0x12 ~[%software %urbit %hoon] 1)
  =/  two=record  (edge-record-for 0x12 ~[%software %urbit %vere] 1)
  =.  state  (~(put-origin logic [~zod now state allow]) one)
  =.  state  (~(put-origin logic [~zod now state allow]) two)
  =/  key=key  (record-key:discovery one)
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent (~(values-for logic [~zod now state allow]) key)))
    %+  expect-eq  !>(2)
    !>((lent ~(tap by origins.state)))
  ==
::
++  test-origin-publisher-capacity
  =/  state=discovery-state  initial
  =.  config.state  config.state(max-records-per-publisher 1)
  =/  one=record  (edge-record-for 0x12 ~[%software %urbit %hoon] 1)
  =/  two=record  (edge-record-for 0x12 ~[%software %urbit %vere] 1)
  =.  state  (~(put-origin logic [~zod now state allow]) one)
  =/  attempt
    %-  mule
    |.  (~(put-origin logic [~zod now state allow]) two)
  ;:  weld
    (expect !>(?=(%| -.attempt)))
    %+  expect-eq  !>(1)
    !>((lent ~(tap by origins.state)))
  ==
::
++  test-responses-share-peer-gate
  =/  state=discovery-state  initial
  =/  message=discovery-message
    [%scheme-v1 %content-discovery-v2 [%stored 0v1 [%accepted ~]]]
  =/  first=[(list card:agent:gall) discovery-state]
    (~(send-response logic [~zod now state allow]) ~nec 0v1 message)
  =/  second=[(list card:agent:gall) discovery-state]
    (~(send-response logic [~zod now +.first allow]) ~nec 0v2 message)
  =/  peer=peer-delivery  (need (~(get by peers.outbound.+.second) ~nec))
  ;:  weld
    (expect !>(?=(^ active.peer)))
    %+  expect-eq  !>(1)
    !>((lent responses.peer))
    %+  expect-eq  !>(0)
    !>((lent requests.peer))
  ==
--
