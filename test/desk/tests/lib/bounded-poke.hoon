/-  *bounded-poke
/+  delivery=bounded-poke, *test
|%
++  now  ~2026.9.2..12.00.00
::
++  note
  |=  [peer=@p value=@ud]
  ^-  note:agent:gall
  [%agent [peer %sink] %poke %noun !>(value)]
::
++  initial
  ^-  delivery-state
  ~(init delivery [now *delivery-state])
::
++  test-response-accounting-churn
  =/  state=delivery-state  initial
  =.  limits.state  [(mul 4 (met 3 (jam 42))) (mul 6 (met 3 (jam 42)))]
  =/  cycle  0
  |-  ^-  tang
  ~|  [%response-accounting cycle]
  ?>  =(0 response-bytes.state)
  ?:  =(64 cycle)  ~
  =.  state
    =/  item=@uv  0v0
    |-
    ?:  =(20 item)  state
    =/  peer=@p  ?:(=(0 (mod item 2)) ~nec ~bud)
    =/  sent=[delivery-id delivery-update]
      (~(enqueue delivery [now state]) peer (add now ~s1) ?:(=(0 (mod item 5)) [%request item] [%response item]) (note peer 42))
    $(item +(item), state (check-accounting state.+.sent))
  =/  active  (need active:(peer-state ~nec state))
  =/  acked  (~(acknowledge delivery [now state]) ~nec id.active ~)
  =.  state  (check-accounting state.acked)
  =/  late  (~(acknowledge delivery [now state]) ~nec id.active ~)
  ?>  =(state state.late)
  =/  expired  (~(expire delivery [(add now ~s1) state]) ~nec (add now ~s1))
  =.  state  (check-accounting state.expired)
  =/  reset  ~(reset delivery [now state])
  =.  state  (check-accounting +.reset)
  =/  cleared  (~(breach delivery [now state]) ~nec)
  =.  state  (check-accounting +.cleared)
  =/  cleared  (~(breach delivery [now state]) ~bud)
  $(cycle +(cycle), state (check-accounting +.cleared))
++  check-accounting
  |=  state=delivery-state
  ^-  delivery-state
  ::  all fixture payloads are 42; derive ownership from live deliveries.
  =|  expected=(map delivery-id [peer=@p bytes=@ud])
  =|  totals=(map @p @ud)
  =/  peers  ~(tap by peers.state)
  =/  rebuilt
    |-
    ?~  peers  [expected totals]
    =/  peer  p.i.peers
    =/  queued  q.i.peers
    =/  ids  (turn responses.queued |=(item=queued-delivery id.item))
    =?  ids  ?&(?=(^ active.queued) ?=(%response -.context.u.active.queued))
      [id.u.active.queued ids]
    =.  expected
      =/  todo  ids
      |-
      ?~  todo  expected
      $(todo t.todo, expected (~(put by expected) i.todo [peer (met 3 (jam 42))]))
    =?  totals  !?=(~ ids)
      (~(put by totals) peer (mul (lent ids) (met 3 (jam 42))))
    $(peers t.peers)
  ?>  =(-.rebuilt response-charges.state)
  ?>  =(+.rebuilt response-peer-bytes.state)
  ?>  =((mul ~(wyt by -.rebuilt) (met 3 (jam 42))) response-bytes.state)
  state
::
++  test-response-bytes-include-active-and-release-on-ack
  =/  size=@ud  (met 3 (jam 42))
  =/  configured=delivery-state  initial
  =/  first=[delivery-id delivery-update]  (~(enqueue delivery [now configured(limits [size size])]) ~nec (add now ~s1) [%response 0v1] (note ~nec 42))
  =/  rejected=[delivery-id delivery-update]  (~(enqueue delivery [now state.+.first]) ~nec (add now ~s1) [%response 0v2] (note ~nec 42))
  =/  other=[delivery-id delivery-update]  (~(enqueue delivery [now state.+.rejected]) ~bud (add now ~s1) [%response 0v3] (note ~bud 42))
  =/  expired  (~(expire delivery [(add now ~m1) state.+.other]) ~nec (add now ~s1))
  =/  cancelled  (~(cancel delivery [now state.expired]) ~nec -.first)
  =/  done  (~(acknowledge delivery [now state.cancelled]) ~nec -.first ~)
  ;:  weld
    (expect-eq !>(size) !>(response-bytes.state.cancelled))
    (expect-eq !>(2) !>(byte-dropped.state.cancelled))
    (expect-eq !>(0) !>(response-bytes.state.done))
    (expect !>(?&(?=(~ response-charges.state.done) ?=(~ response-peer-bytes.state.done))))
  ==
::
++  test-response-reset-and-breach-accounting
  =/  size=@ud  (met 3 (jam 42))
  =/  first=[delivery-id delivery-update]  (~(enqueue delivery [now initial]) ~nec (add now ~m1) [%response 0v1] (note ~nec 42))
  =/  second=[delivery-id delivery-update]  (~(enqueue delivery [now state.+.first]) ~nec (add now ~m1) [%response 0v2] (note ~nec 42))
  =/  reset  ~(reset delivery [now state.+.second])
  =/  cleared  (~(breach delivery [now +.reset]) ~nec)
  ;:  weld
    (expect-eq !>((mul 2 size)) !>(response-bytes.state.+.second))
    (expect-eq !>(size) !>(response-bytes.+.reset))
    (expect-eq !>(0) !>(response-bytes.+.cleared))
    (expect !>(?=(~ response-charges.+.cleared)))
  ==
::
++  test-requests-exempt-and-expired-response-releases-charge
  =/  size=@ud  (met 3 (jam 42))
  =/  configured=delivery-state  initial
  =/  first=[delivery-id delivery-update]  (~(enqueue delivery [now configured(limits [size size])]) ~nec (add now ~m1) [%request 0v1] (note ~nec 42))
  =/  second=[delivery-id delivery-update]  (~(enqueue delivery [now state.+.first]) ~nec (add now ~s1) [%response 0v2] (note ~nec 42))
  =/  expired  (~(expire delivery [(add now ~s1) state.+.second]) ~nec (add now ~s1))
  ;:  weld
    (expect-eq !>(0) !>(response-bytes.state.+.first))
    (expect-eq !>(size) !>(response-bytes.state.+.second))
    (expect-eq !>(0) !>(response-bytes.state.expired))
    (expect-eq !>(1) !>((lent expired.expired)))
  ==
::
++  peer-state
  |=  [peer=@p state=delivery-state]
  ^-  peer-delivery
  (need (~(get by peers.state) peer))
::
++  test-first-poke-sends-immediately
  =/  out=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  remote=card:agent:gall
    [%pass /delivery/~nec/0 %agent [~nec %sink] %poke %noun !>(1)]
  =/  got=peer-delivery  (peer-state ~nec state.+.out)
  ;:  weld
    %+  expect-eq  !>(0)
    !>(-.out)
    %+  expect-eq  !>(~[remote])
    !>(cards.+.out)
    %+  expect-eq  !>(`(unit active-delivery)`[~ [0 [%request 0v1]]])
    !>(active.got)
    (expect !>(?&(?=(~ responses.got) ?=(~ requests.got) ?=(~ wake.got))))
  ==
::
++  test-responses-promote-before-requests
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  second=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.first]) ~nec (add ~m1 now) [%request 0v2] (note ~nec 2))
  =/  third=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.second]) ~nec (add ~m1 now) [%response 0v9] (note ~nec 9))
  =/  before=delivery-summary
    ~(summary delivery [now state.+.third])
  =/  acked=delivery-update
    (~(acknowledge delivery [now state.+.third]) ~nec -.first ~)
  =/  got=peer-delivery  (peer-state ~nec state.acked)
  =/  after=delivery-summary
    ~(summary delivery [now state.acked])
  ;:  weld
    %+  expect-eq  !>(`delivery-summary`[1 1 1 1 0 0 (met 3 (jam 9)) 0])
    !>(before)
    %+  expect-eq  !>(`(unit delivery-ack)`[~ [[%request 0v1] ~]])
    !>(acked.acked)
    %+  expect-eq  !>(`(unit active-delivery)`[~ [-.third [%response 0v9]]])
    !>(active.got)
    %+  expect-eq  !>(1)
    !>((lent requests.got))
    (expect !>(?=(~ responses.got)))
    %+  expect-eq  !>(`delivery-summary`[1 1 0 1 0 0 (met 3 (jam 9)) 0])
    !>(after)
  ==
::
++  test-queued-deliveries-expire-while-active-remains
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  deadline=@da  (add ~s5 now)
  =/  second=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.first]) ~nec deadline [%request 0v2] (note ~nec 2))
  =/  expired=delivery-update
    (~(expire delivery [deadline state.+.second]) ~nec deadline)
  =/  got=peer-delivery  (peer-state ~nec state.expired)
  =/  summary=delivery-summary
    ~(summary delivery [deadline state.expired])
  ;:  weld
    %+  expect-eq  !>(~[[%request 0v2]])
    !>(expired.expired)
    %+  expect-eq  !>(`(unit active-delivery)`[~ [-.first [%request 0v1]]])
    !>(active.got)
    (expect !>(?&(?=(~ requests.got) ?=(~ wake.got))))
    %+  expect-eq  !>(`delivery-summary`[1 1 0 0 1 0 0 0])
    !>(summary)
  ==
::
++  test-cancel-never-releases-active-delivery
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  canceled=delivery-update
    (~(cancel delivery [now state.+.first]) ~nec -.first)
  =/  got=peer-delivery  (peer-state ~nec state.canceled)
  %+  expect-eq  !>(`(unit active-delivery)`[~ [-.first [%request 0v1]]])
  !>(active.got)
::
++  test-response-queue-is-capped-at-thirty-two
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  filled=delivery-state
    =/  left=@ud  32
    =/  state=delivery-state  state.+.first
    |-
    ?:  =(0 left)  state
    =/  id=@uv  ;;(@uv left)
    =/  sent=[delivery-id delivery-update]
      (~(enqueue delivery [now state]) ~nec (add ~m1 now) [%response id] (note ~nec left))
    $(left (dec left), state state.+.sent)
  =/  overflow=[delivery-id delivery-update]
    (~(enqueue delivery [now filled]) ~nec (add ~m1 now) [%response 0v99] (note ~nec 99))
  =/  summary=delivery-summary
    ~(summary delivery [now state.+.overflow])
  ;:  weld
    %+  expect-eq  !>(`delivery-summary`[1 1 32 0 0 1 response-bytes.filled 0])
    !>(summary)
    %+  expect-eq  !>(0)
    !>((lent cards.+.overflow))
    %+  expect-eq  !>(0)
    !>((lent expired.+.overflow))
  ==
::
++  test-response-cap-prunes-expired-before-dropping
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  deadline=@da  (add ~s1 now)
  =/  filled=delivery-state
    =/  left=@ud  32
    =/  state=delivery-state  state.+.first
    |-
    ?:  =(0 left)  state
    =/  id=@uv  ;;(@uv left)
    =/  sent=[delivery-id delivery-update]
      (~(enqueue delivery [now state]) ~nec deadline [%response id] (note ~nec left))
    $(left (dec left), state state.+.sent)
  =/  later=@da  (add ~s2 now)
  =/  replacement=[delivery-id delivery-update]
    (~(enqueue delivery [later filled]) ~nec (add ~m1 later) [%response 0v99] (note ~nec 99))
  =/  summary=delivery-summary
    ~(summary delivery [later state.+.replacement])
  ;:  weld
    %+  expect-eq  !>(`delivery-summary`[1 1 1 0 32 0 (met 3 (jam 99)) 0])
    !>(summary)
    %+  expect-eq  !>(32)
    !>((lent expired.+.replacement))
  ==
::
++  test-stale-ack-is-a-no-op
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  stale=delivery-update
    (~(acknowledge delivery [now state.+.first]) ~nec +(-.first) ~)
  ;:  weld
    %+  expect-eq  !>(`(list card:agent:gall)`~)
    !>(cards.stale)
    %+  expect-eq  !>(`(unit delivery-ack)`~)
    !>(acked.stale)
    %+  expect-eq  !>(state.+.first)
    !>(state.stale)
  ==
::
++  test-reset-keeps-active-and-discards-queues
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  second=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.first]) ~nec (add ~m1 now) [%request 0v2] (note ~nec 2))
  =/  third=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.second]) ~nec (add ~m1 now) [%response 0v9] (note ~nec 9))
  =/  reset=[(list card:agent:gall) delivery-state]
    ~(reset delivery [now state.+.third])
  =/  got=peer-delivery  (peer-state ~nec +.reset)
  =/  summary=delivery-summary
    ~(summary delivery [now +.reset])
  ;:  weld
    %+  expect-eq  !>(`(unit active-delivery)`[~ [-.first [%request 0v1]]])
    !>(active.got)
    (expect !>(?&(?=(~ responses.got) ?=(~ requests.got) ?=(~ wake.got))))
    %+  expect-eq  !>(1)
    !>((lent -.reset))
    %+  expect-eq  !>(`delivery-summary`[1 1 0 0 0 0 0 0])
    !>(summary)
  ==
::
++  test-breach-discards-queue-and-isolates-late-acks
  =/  first=[delivery-id delivery-update]
    (~(enqueue delivery [now initial]) ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  second=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.first]) ~nec (add ~m1 now) [%request 0v2] (note ~nec 2))
  =/  third=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.second]) ~nec (add ~m1 now) [%response 0v3] (note ~nec 3))
  =/  other=[delivery-id delivery-update]
    (~(enqueue delivery [now state.+.third]) ~bud (add ~m1 now) [%request 0v4] (note ~bud 4))
  =/  cleared=[(list card:agent:gall) delivery-state]
    (~(breach delivery [now state.+.other]) ~nec)
  =/  fresh=[delivery-id delivery-update]
    (~(enqueue delivery [now +.cleared]) ~nec (add ~m1 now) [%request 0v5] (note ~nec 5))
  =/  stale=delivery-update
    (~(acknowledge delivery [now state.+.fresh]) ~nec -.first ~)
  ;:  weld
    (expect-eq !>(%.n) !>((~(has by peers.+.cleared) ~nec)))
    (expect-eq !>((peer-state ~bud state.+.other)) !>((peer-state ~bud +.cleared)))
    (expect-eq !>(next-id.state.+.other) !>(next-id.+.cleared))
    (expect-eq !>(1) !>((lent -.cleared)))
    (expect-eq !>(state.+.fresh) !>(state.stale))
    (expect-eq !>(~) !>(cards.stale))
    (expect-eq !>([~ +.cleared]) !>((~(breach delivery [now +.cleared]) ~nec)))
  ==
::
++  test-rift-baseline-is-not-overwritten-by-new-enqueues
  =/  first=[delivery-id delivery-update]
    (~(enqueue-at delivery [now initial]) `3 ~nec (add ~m1 now) [%request 0v1] (note ~nec 1))
  =/  second=[delivery-id delivery-update]
    (~(enqueue-at delivery [now state.+.first]) `4 ~nec (add ~m1 now) [%request 0v2] (note ~nec 2))
  =/  acked=delivery-update
    (~(acknowledge delivery [now state.+.second]) ~nec -.first ~)
  ;:  weld
    (expect-eq !>(`(unit @ud)`[~ 3]) !>(rift:(peer-state ~nec state.acked)))
    (expect !>((stale-rift:delivery `3 `4)))
    (expect !>((stale-rift:delivery ~ `0)))
    (expect !>((stale-rift:delivery `0 ~)))
    (expect !>((stale-rift:delivery ~ ~)))
    (expect-eq !>(%.n) !>((stale-rift:delivery `0 `0)))
  ==
--
