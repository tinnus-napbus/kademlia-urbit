/-  *kademlia, *content-routing, *content-routing-agent, *bounded-poke
/+  logic=content-routing-agent-logic, cr=content-routing, *test
|%
++  now  ~2026.8.10..12.00.00
::
++  allow
  |=  [signer=node-id message=digest signature=*]
  ^-  ?
  &
::
++  initial
  ^-  content-state
  ~(init logic [~zod now *content-state allow])
::
++  content-id
  ^-  digest
  (digest-cask:cr `(cask)`[%noun 42])
::
++  provider-for
  |=  [content=digest who=node-id revision=@ud address=*]
  ^-  record
  =/  body=provider-body
    [content who revision ~2026.8.12 [%serve [[%custom %test address] ~]]]
  [%provider body [1 `@ux`revision]]
::
++  provider
  |=  [who=node-id revision=@ud address=*]
  ^-  record
  (provider-for content-id who revision address)
::
++  pointer-for
  |=  [namespace=@tas publisher=node-id name=path revision=@ud expires=(unit @da)]
  ^-  record
  =/  target=target  [%content content-id]
  =/  key=key  (pointer-key:cr namespace publisher name)
  [%pointer [namespace name key publisher revision expires target] [1 `@ux`revision]]
::
++  test-default-config
  =/  state=content-state  initial
  ;:  weld
    %+  expect-eq  !>(20)
    !>(replication.config.state)
    %+  expect-eq  !>(3)
    !>(concurrency.config.state)
    %+  expect-eq  !>(12)
    !>(global-concurrency.config.state)
    %+  expect-eq  !>(~m5)
    !>(request-timeout.config.state)
    %+  expect-eq  !>(~d1)
    !>(lease.config.state)
    %+  expect-eq  !>(~h12)
    !>(refresh.config.state)
    %+  expect-eq  !>(8)
    !>(refresh-batch.config.state)
    %+  expect-eq  !>(0)
    !>(count.scheme.state)
    %+  expect-eq  !>(0)
    !>(pending-count.scheme.state)
  ==
::
++  test-config-cannot-exceed-wire-limits
  =/  state=content-state  initial
  =/  engine  [~zod now state allow]
  ;:  weld
    (expect !>(!(~(config-valid logic engine) config.state(max-record-bytes 65.537))))
    (expect !>(!(~(config-valid logic engine) config.state(max-providers 65))))
    (expect !>(!(~(config-valid logic engine) config.state(global-concurrency 0))))
    (expect !>(!(~(config-valid logic engine) config.state(refresh-batch 0))))
  ==
::
++  test-id-boundaries
  =/  state=content-state  initial
  =/  engine  [~zod now state allow]
  ;:  weld
    (expect !>((~(valid-id logic engine) (dec (pow 2 64)))))
    (expect !>(!(~(valid-id logic engine) (pow 2 64))))
    %-  expect-fail
    |.  (~(start-find-providers logic engine) ;;(@uv (pow 2 64)) content-id)
  ==
::
++  test-operation-id-wrap-skips-owned-ids
  =/  state=content-state  initial
  =/  max=operation-id  ;;(@uv (dec (pow 2 64)))
  =/  callback=operation-callback  [%sink /result]
  =.  callbacks.state  (~(put by callbacks.state) max callback)
  =.  callbacks.state  (~(put by callbacks.state) ;;(@uv 0) callback)
  =.  background.state  (~(put in background.state) ;;(@uv 1))
  =.  next-operation.state  max
  =/  out=[operation-id content-state]
    ~(next-operation-id logic [~zod now state allow])
  ;:  weld
    %+  expect-eq  !>(;;(@uv 2))
    !>(-.out)
    %+  expect-eq  !>(;;(@uv 3))
    !>(next-operation.+.out)
  ==
::
++  test-origin-refresh-is-background
  =/  state=content-state  initial
  =/  rec=record  (provider 0x12 1 'https://one.test')
  =.  state  (~(put-origin logic [~zod now state allow]) rec)
  =/  later=@da  (add ~h12 now)
  =/  refreshed=[(list card:agent:gall) content-state]
    ~(refresh-origins logic [~zod later state allow])
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent -.refreshed))
    %+  expect-eq  !>(1)
    !>((lent ~(tap in background.+.refreshed)))
    %+  expect-eq  !>(1)
    !>((lent ~(tap by active.+.refreshed)))
    %+  expect-eq  !>((add ~h12 later))
    !>(refresh-at.+.refreshed)
  ==
::
++  test-origin-refresh-skips-signed-expiry-but-keeps-permanent-pointer
  =/  state=content-state  initial
  =.  state
    (~(put-origin logic [~zod now state allow]) (provider 0x1 1 42))
  =/  permanent=record  (pointer-for %test 0x1 /permanent 1 ~)
  =.  state  (~(put-origin logic [~zod now state allow]) permanent)
  =^  cards  state
    ~(refresh-origins logic [~zod ~2026.8.13 state allow])
  =/  active=(list [operation-id operation])  ~(tap by active.state)
  ?>  ?=(^ active)
  =/  op=operation  +.i.active
  ?>  ?=(%publish -.kind.op)
  ;:  weld
    (expect-eq !>(1) !>((lent active)))
    (expect-eq !>(permanent) !>(value.kind.op))
  ==
::
++  test-origin-refresh-is-batched
  =/  state=content-state  initial
  =.  state
    (~(set-config logic [~zod now state allow]) config.state(refresh-batch 1))
  =/  one=digest  (digest-cask:cr `(cask)`[%noun 1])
  =/  two=digest  (digest-cask:cr `(cask)`[%noun 2])
  =/  three=digest  (digest-cask:cr `(cask)`[%noun 3])
  =.  state
    (~(put-origin logic [~zod now state allow]) (provider-for one 0x11 1 %one))
  =.  state
    (~(put-origin logic [~zod now state allow]) (provider-for two 0x12 1 %two))
  =.  state
    (~(put-origin logic [~zod now state allow]) (provider-for three 0x13 1 %three))
  =/  first-now=@da  (add ~h12 now)
  =/  first=[(list card:agent:gall) content-state]
    ~(refresh-origins logic [~zod first-now state allow])
  =/  second-now=@da  (add ~s1 first-now)
  =/  second=[(list card:agent:gall) content-state]
    ~(refresh-origins logic [~zod second-now +.first allow])
  =/  third-now=@da  (add ~s1 second-now)
  =/  third=[(list card:agent:gall) content-state]
    ~(refresh-origins logic [~zod third-now +.second allow])
  ;:  weld
    %+  expect-eq  !>(1)
    !>(~(wyt by active.+.first))
    %+  expect-eq  !>(2)
    !>((lent refresh-queue.+.first))
    %+  expect-eq  !>((add ~s1 first-now))
    !>(refresh-at.+.first)
    %+  expect-eq  !>(2)
    !>(~(wyt by active.+.second))
    %+  expect-eq  !>(1)
    !>((lent refresh-queue.+.second))
    %+  expect-eq  !>(3)
    !>(~(wyt by active.+.third))
    %+  expect-eq  !>(0)
    !>((lent refresh-queue.+.third))
    %+  expect-eq  !>((add ~h12 third-now))
    !>(refresh-at.+.third)
  ==
::
++  test-origin-refresh-skips-active-publication-key
  =/  state=content-state  initial
  =/  other-content=digest  (digest-cask:cr `(cask)`[%noun 43])
  =/  one=record  (provider-for content-id 0x12 1 'https://one.test')
  =/  two=record  (provider-for other-content 0x13 1 'https://two.test')
  =/  active-publish=[(list card:agent:gall) content-state]
    (~(start-publish logic [~zod now state allow]) 0v9 one)
  =.  state  +.active-publish
  =.  state  (~(put-origin logic [~zod now state allow]) two)
  =/  later=@da  (add ~h12 now)
  =/  refreshed=[(list card:agent:gall) content-state]
    ~(refresh-origins logic [~zod later state allow])
  =/  publishing=(set key)
    ~(publishing-keys logic [~zod later +.refreshed allow])
  ;:  weld
    %+  expect-eq  !>(2)
    !>((lent ~(tap by active.+.refreshed)))
    %+  expect-eq  !>(1)
    !>((lent ~(tap in background.+.refreshed)))
    %+  expect-eq  !>(2)
    !>((lent ~(tap in publishing)))
    %+  expect-eq  !>(2)
    !>((lent -.refreshed))
  ==
::
++  test-responses-share-peer-gate-and-reset-drops-queue
  =/  state=content-state  initial
  =/  message=content-message
    [%scheme-v1 %content-routing-v2 [%stored 0v1 [%accepted ~]]]
  =/  first=[(list card:agent:gall) content-state]
    (~(send-response logic [~zod now state allow]) ~nec 0v1 message)
  =/  second=[(list card:agent:gall) content-state]
    (~(send-response logic [~zod now +.first allow]) ~nec 0v2 message)
  =/  before=peer-delivery  (need (~(get by peers.outbound.+.second) ~nec))
  =/  reset=[(list card:agent:gall) content-state]
    ~(reset-state logic [~zod now +.second allow])
  =/  after=peer-delivery  (need (~(get by peers.outbound.+.reset) ~nec))
  ;:  weld
    %+  expect-eq  !>(1)
    !>((lent responses.before))
    %+  expect-eq  !>(active.before)
    !>(active.after)
    (expect !>(?&(?=(~ responses.after) ?=(~ requests.after) ?=(~ wake.after))))
  ==
--
