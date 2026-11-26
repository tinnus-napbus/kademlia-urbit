/-  *introduction-queue, iq=introduction-queue, pi=peer-introduction
/+  queue=introduction-queue, *test
=/  cfg  default-config:queue
=/  now  ~2026.11.24
=/  first=evidence:pi  [%groundwire-contact-1 1]
=/  second=evidence:pi  [%groundwire-contact-1 2]
|%
++  test-configured-timeout-caps-waiter
  =/  out  (~(submit queue [now cfg(timeout ~s2) *state]) [%app 0v1] ~wet first (add now ~h1))
  =/  done  ~(prune queue [(add now ~s2) cfg state.out])
  ;:  weld
    (expect-eq !>((add now ~s2)) !>((~(got by waiters:(~(got by jobs.state.out) ~wet)) [%app 0v1])))
    (expect-eq !>(`(list effect)`~[[%notify [%app 0v1] [%failed %timeout]]]) !>(effects.done))
    (expect-eq !>(`[0v1 ~wet]) !>(active.state.done))
  ==
++  started
  ^-  action
  (~(submit queue [now cfg *state]) [%app 0v1] ~wet first (add now ~m1))
++  shared
  ^-  action
  (~(submit queue [now cfg state:started]) [%other 0v1] ~wet first (add now ~m2))
++  alternate
  ^-  action
  (~(submit queue [now cfg state:started]) [%other 0v1] ~wet second (add now ~m2))
++  test-first-dispatch
  ;:  weld
    (expect-eq !>(`(list effect)`~[[%start 0v1 ~wet first (add now ~m1)]]) !>(effects:started))
    (expect-eq !>([1 1 1]) !>((usage:queue state:started)))
  ==
++  test-coalesce-waiters
  =/  done  (~(finish queue [now cfg state:shared]) 0v1 [%ready ~])
  ;:  weld
    (expect-eq !>(`(list effect)`~) !>(effects:shared))
    (expect-eq !>([1 2 1]) !>((usage:queue state:shared)))
    (expect-eq !>(2) !>((lent effects.done)))
    (expect-eq !>([0 0 0]) !>((usage:queue state.done)))
  ==
++  test-idempotent-caller
  =/  next  (~(submit queue [now cfg state:started]) [%app 0v1] ~wet first (add now ~h1))
  (expect-eq !>(`action`[state:started ~]) !>(next))
++  test-token-cannot-change-target
  =/  next  (~(submit queue [now cfg state:started]) [%app 0v1] ~nut first (add now ~m1))
  (expect-eq !>(`action`[state:started ~[[%notify [%app 0v1] [%failed %busy]]]]) !>(next))
::
++  test-same-caller-can-refresh-without-extending-deadline
  =/  next  (~(submit queue [now cfg(max-waiters 1) state:started]) [%app 0v1] ~wet second (add now ~h1))
  =/  retry  (~(finish queue [now cfg state.next]) 0v1 [%failed %unresolved])
  ;:  weld
    (expect-eq !>([1 1 2]) !>((usage:queue state.next)))
    (expect-eq !>(`(list effect)`~[[%start 0v2 ~wet second (add now ~m1)]]) !>(effects.retry))
  ==
++  test-target-cap
  =/  next  (~(submit queue [now cfg(max-targets 1) state:started]) [%app 0v2] ~nut first (add now ~m1))
  (expect-eq !>(`action`[state:started ~[[%notify [%app 0v2] [%failed %busy]]]]) !>(next))
++  test-waiter-cap
  =/  next  (~(submit queue [now cfg(max-waiters 1) state:started]) [%other 0v1] ~wet first (add now ~m1))
  (expect-eq !>(`action`[state:started ~[[%notify [%other 0v1] [%failed %busy]]]]) !>(next))
++  test-byte-cap-includes-alternate
  =/  next  (~(submit queue [now cfg(max-bytes 1) state:started]) [%other 0v1] ~wet second (add now ~m1))
  (expect-eq !>(`action`[state:started ~[[%notify [%other 0v1] [%failed %busy]]]]) !>(next))
++  test-replacement-on-failure
  =/  next  (~(finish queue [now cfg state:alternate]) 0v1 [%failed %unresolved])
  ;:  weld
    (expect-eq !>(`(list effect)`~[[%start 0v2 ~wet second (add now ~m2)]]) !>(effects.next))
    (expect-eq !>([1 2 1]) !>((usage:queue state.next)))
    (expect-eq !>(`action`[state.next ~]) !>((~(finish queue [now cfg state.next]) 0v1 [%ready ~])))
  ==
++  test-success-discards-alternate
  =/  done  (~(finish queue [now cfg state:alternate]) 0v1 [%ready ~])
  ;:  weld
    (expect-eq !>(2) !>((lent effects.done)))
    (expect-eq !>([0 0 0]) !>((usage:queue state.done)))
  ==
++  test-only-one-alternate
  =/  next  (~(submit queue [now cfg state:alternate]) [%third 0v1] ~wet [%groundwire-contact-1 3] (add now ~m2))
  (expect-eq !>(`second) !>(replacement:(~(got by jobs.state.next) ~wet)))
++  test-cancel-active-drains-before-next
  =/  queued  (~(submit queue [now cfg state:started]) [%app 0v2] ~nut first (add now ~m1))
  =/  cancelled  (~(cancel queue [now cfg state.queued]) [%app 0v1])
  =/  next  (~(finish queue [now cfg state.cancelled]) 0v1 [%ready ~])
  ;:  weld
    (expect-eq !>(`(list effect)`~) !>(effects.cancelled))
    (expect-eq !>(`(list effect)`~[[%start 0v2 ~nut first (add now ~m1)]]) !>(effects.next))
  ==
++  test-cancel-last-queued-waiter
  =/  queued  (~(submit queue [now cfg state:started]) [%app 0v2] ~nut first (add now ~m1))
  =/  cancelled  (~(cancel queue [now cfg state.queued]) [%app 0v2])
  ;:  weld
    (expect-eq !>([1 1 1]) !>((usage:queue state.cancelled)))
    (expect-eq !>(`(list @p)`~) !>(queued.state.cancelled))
  ==
++  test-expired-callers-notified-once
  =/  expired  ~(prune queue [(add now ~m1) cfg state:started])
  =/  again  ~(prune queue [(add now ~m1) cfg state.expired])
  =/  done  (~(finish queue [(add now ~m1) cfg state.again]) 0v1 [%ready ~])
  ;:  weld
    (expect-eq !>(`(list effect)`~[[%notify [%app 0v1] [%failed %timeout]]]) !>(effects.expired))
    (expect-eq !>(`(list effect)`~) !>(effects.again))
    (expect-eq !>(`(list effect)`~) !>(effects.done))
    (expect-eq !>([0 0 0]) !>((usage:queue state.done)))
  ==
++  test-finish-respects-waiter-deadline
  =/  done  (~(finish queue [(add now ~m1) cfg state:started]) 0v1 [%ready ~])
  (expect-eq !>(`(list effect)`~[[%notify [%app 0v1] [%failed %timeout]]]) !>(effects.done))
++  test-expired-submission
  =/  next  (~(submit queue [now cfg *state]) [%app 0v1] ~wet first now)
  (expect-eq !>(`action`[*state ~[[%notify [%app 0v1] [%failed %timeout]]]]) !>(next))
++  test-worker-timeout-bound
  =/  next  (~(submit queue [now cfg *state]) [%app 0v1] ~wet first (add now ~d1))
  (expect-eq !>(`(list effect)`~[[%start 0v1 ~wet first (add now ~m5)]]) !>(effects.next))
--
