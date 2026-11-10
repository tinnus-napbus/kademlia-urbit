/-  *scheme-verification, sv=scheme-verification, cs=content-scheme
/+  queue=scheme-verification, schemes=content-scheme, *test
|%
++  registry
  ^-  registry:cs
  =/  result=registry-result:cs
    (change:schemes default-registry:schemes [%register %test %verifier])
  ?>  ?=(%ok -.result)
  value.result
::
++  input
  ^-  verification:cs
  [[%test 42] 0v123 456]
::
++  started
  ^-  action
  (submit:queue initial:queue registry default-config:queue ~2026.1.1 ~2027.1.1 [%app 0v1] input)
::
++  test-submit-and-valid-reply
  =/  sent=action  started
  =/  done=action
    (reply:queue state.sent registry ~2026.1.1 0v1 %verifier 2 %valid)
  ;:  weld
    (expect-eq !>(1) !>(count.state.sent))
    (expect-eq !>(`(unit @da)`[~ (add ~2026.1.1 ~s30)]) !>((wake:queue state.sent)))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v1] %valid]]) !>(effects.done))
    (expect-eq !>(`state`[~ ~ ~ 0 0 0v2]) !>(state.done))
  ==
::
++  test-deduplication-and-idempotent-waiter
  =/  one=action  started
  =/  same=action
    (submit:queue state.one registry default-config:queue ~2026.1.1 ~2027.1.1 [%app 0v1] input)
  =/  two=action
    (submit:queue state.same registry default-config:queue ~2026.1.1 ~2027.1.1 [%other 0v2] input)
  =/  done=action
    (reply:queue state.two registry ~2026.1.1 0v1 %verifier 2 %invalid)
  ;:  weld
    (expect-eq !>(state.one) !>(state.same))
    (expect-eq !>(1) !>(count.state.two))
    (expect-eq !>(2) !>(waiter-count.state.two))
    (expect-eq !>(`(list effect)`~) !>(effects.two))
    (expect-eq !>(2) !>((lent effects.done)))
    (expect-eq !>(`state`[~ ~ ~ 0 0 0v2]) !>(state.done))
  ==
::
++  test-wrong-agent-generation-and-late-replies
  =/  sent=action  started
  =/  late=action
    (reply:queue state.sent registry (add ~2026.1.1 ~s30) 0v1 %verifier 2 %valid)
  ;:  weld
    (expect-eq !>(`action`[state.sent ~]) !>((reply:queue state.sent registry ~2026.1.1 0v1 %other 2 %valid)))
    (expect-eq !>(`action`[state.sent ~]) !>((reply:queue state.sent registry ~2026.1.1 0v1 %verifier 1 %valid)))
    (expect-eq !>(`action`[state.sent ~]) !>((reply:queue state.sent registry ~2026.1.1 0v2 %verifier 2 %valid)))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v1] %unavailable]]) !>(effects.late))
    (expect-eq !>(`action`[state.late ~]) !>((reply:queue state.late registry ~2026.1.1 0v1 %verifier 2 %valid)))
  ==
::
++  test-replacement-retries-with-original-deadline
  =/  sent=action  started
  =/  replacement=registry-result:cs  (change:schemes registry [%register %test %renamed])
  ?>  ?=(%ok -.replacement)
  =/  next=action  (reconcile:queue state.sent value.replacement (add ~2026.1.1 ~s10))
  =/  job=job  (~(got by pending.state.next) 0v1)
  =/  done=action
    (reply:queue state.next value.replacement (add ~2026.1.1 ~s11) 0v1 %renamed 3 %valid)
  ;:  weld
    (expect-eq !>(%renamed) !>(agent.job))
    (expect-eq !>(3) !>(generation.job))
    (expect-eq !>((add ~2026.1.1 ~s30)) !>(deadline.job))
    (expect-eq !>(1) !>((lent effects.next)))
    (expect-eq !>(`action`[state.next ~]) !>((reply:queue state.next value.replacement ~2026.1.1 0v1 %verifier 2 %invalid)))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v1] %valid]]) !>(effects.done))
  ==
::
++  test-unregistration-and-expiry-are-unavailable
  =/  sent=action  started
  =/  removed=registry-result:cs  (change:schemes registry [%unregister %test])
  ?>  ?=(%ok -.removed)
  =/  missing=action  (reconcile:queue state.sent value.removed ~2026.1.1)
  =/  expired=action  (reconcile:queue state.sent registry (add ~2026.1.1 ~s30))
  ;:  weld
    (expect-eq !>(missing) !>(expired))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v1] %unavailable]]) !>(effects.missing))
    (expect-eq !>(`state`[~ ~ ~ 0 0 0v2]) !>(state.missing))
  ==
::
++  test-capacity-does-not-accumulate-work
  =/  input=verification:cs  input
  =/  sent=action  started
  =/  config=config  [1 1 1 ~s30]
  =/  other=action
    (submit:queue state.sent registry config ~2026.1.1 ~2027.1.1 [%app 0v2] input(message 0v124))
  =/  waiter=action
    (submit:queue state.sent registry config ~2026.1.1 ~2027.1.1 [%other 0v2] input)
  ;:  weld
    (expect-eq !>(state.sent) !>(state.other))
    (expect-eq !>(state.sent) !>(state.waiter))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v2] %busy]]) !>(effects.other))
    (expect-eq !>(`(list effect)`~[[%complete [%other 0v2] %busy]]) !>(effects.waiter))
  ==
::
++  test-scheme-cap-does-not-block-other-schemes
  =/  input=verification:cs  input
  =/  sent=action  started
  =/  registered=registry-result:cs  (change:schemes registry [%register %other %other-verifier])
  ?>  ?=(%ok -.registered)
  =/  limited=config  [64 1 256 ~s30]
  =/  blocked=action
    (submit:queue state.sent value.registered limited ~2026.1.1 ~2027.1.1 [%app 0v2] input(message 0v124))
  =/  allowed=action
    (submit:queue state.blocked value.registered limited ~2026.1.1 ~2027.1.1 [%app 0v3] input(scheme.publisher %other))
  ;:  weld
    (expect-eq !>(state.sent) !>(state.blocked))
    (expect-eq !>(2) !>(count.state.allowed))
    (expect-eq !>(1) !>((~(got by per-scheme.state.allowed) %test)))
    (expect-eq !>(1) !>((~(got by per-scheme.state.allowed) %other)))
  ==
::
++  test-caller-deadline-and-no-unknown-scheme-queue
  =/  input=verification:cs  input
  =/  short=action
    (submit:queue initial:queue registry default-config:queue ~2026.1.1 (add ~2026.1.1 ~s5) [%app 0v1] input)
  =/  unknown=action
    (submit:queue initial:queue registry default-config:queue ~2026.1.1 ~2027.1.1 [%app 0v1] input(scheme.publisher %unknown))
  ;:  weld
    (expect-eq !>(`(unit @da)`[~ (add ~2026.1.1 ~s5)]) !>((wake:queue state.short)))
    (expect-eq !>(initial:queue) !>(state.unknown))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v1] %unavailable]]) !>(effects.unknown))
  ==
::
++  test-repeated-completion-reclaims-all-indexes
  =/  state=state  initial:queue
  =/  number=@  0
  |-
  ?:  =(number 256)
    ;:  weld
      (expect-eq !>(`state:sv`[~ ~ ~ 0 0 0v81]) !>(state))
      (expect-eq !>(`(unit @da)`~) !>((wake:queue state)))
    ==
  =/  id=request-id  next.state
  =/  sent=action
    (submit:queue state registry default-config:queue ~2026.1.1 ~2027.1.1 [%app number] input)
  =/  done=action
    (reply:queue state.sent registry ~2026.1.1 id %verifier 2 ?:(=(0 (mod number 2)) %valid %invalid))
  $(state state.done, number +(number))
::
++  test-waiter-cap-at-default-boundary
  =/  sent=action  started
  =/  state=state  state.sent
  =/  number=@  2
  |-
  ?:  =(number 257)
    =/  refused=action
      (submit:queue state registry default-config:queue ~2026.1.1 ~2027.1.1 [%app number] input)
    =/  done=action  (finish:queue state 0v1 %valid)
    ;:  weld
      (expect-eq !>(256) !>(waiter-count.state))
      (expect-eq !>(1) !>(count.state))
      (expect-eq !>(state) !>(state.refused))
      (expect-eq !>(`(list effect)`~[[%complete [%app 0v81] %busy]]) !>(effects.refused))
      (expect-eq !>(256) !>((lent effects.done)))
      (expect-eq !>(`state:sv`[~ ~ ~ 0 0 0v2]) !>(state.done))
    ==
  =/  sent=action
    (submit:queue state registry default-config:queue ~2026.1.1 ~2027.1.1 [%app number] input)
  $(state state.sent, number +(number))
::
++  test-expired-jobs-do-not-restart-on-replacement
  =/  sent=action  started
  =/  replacement=registry-result:cs  (change:schemes registry [%register %test %renamed])
  ?>  ?=(%ok -.replacement)
  =/  expired=action
    (reconcile:queue state.sent value.replacement (add ~2026.1.1 ~s31))
  ;:  weld
    (expect-eq !>(`state`[~ ~ ~ 0 0 0v2]) !>(state.expired))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v1] %unavailable]]) !>(effects.expired))
  ==
::
++  test-built-in-verification-does-not-enter-external-queue
  =/  input=verification:cs  input
  =/  refused=action
    (submit:queue initial:queue registry default-config:queue ~2026.1.1 ~2027.1.1 [%app 0v1] input(publisher [%urbit ~zod]))
  ;:  weld
    (expect-eq !>(initial:queue) !>(state.refused))
    (expect-eq !>(`(list effect)`~[[%complete [%app 0v1] %unavailable]]) !>(effects.refused))
  ==
::
++  test-global-limit-and-expiry-across-eight-schemes
  =/  state=state  initial:queue
  =/  registry=registry:cs  registry
  =/  number=@  0
  |-
  ?:  =(number 64)
    =/  extra=registry-result:cs  (change:schemes registry [%register %extra %verifier])
    ?>  ?=(%ok -.extra)
    =/  refused=action
      (submit:queue state value.extra default-config:queue ~2026.1.1 ~2027.1.1 [%app 0v100] [[%extra 42] 0v123 456])
    =/  expired=action  (reconcile:queue state value.extra (add ~2026.1.1 ~s30))
    ;:  weld
      (expect-eq !>(64) !>(count.state))
      (expect-eq !>(8) !>(~(wyt by per-scheme.state)))
      (expect-eq !>(state) !>(state.refused))
      (expect-eq !>(`(list effect)`~[[%complete [%app 0v100] %busy]]) !>(effects.refused))
      (expect-eq !>(64) !>((lent effects.expired)))
      (expect-eq !>(`state:sv`[~ ~ ~ 0 0 0v21]) !>(state.expired))
    ==
  =/  tag=scheme:cs  (cat 3 %test (scot %ud (div number 8)))
  =?  registry  =(0 (mod number 8))
    =/  added=registry-result:cs  (change:schemes registry [%register tag %verifier])
    ?>  ?=(%ok -.added)
    value.added
  =/  sent=action
    (submit:queue state registry default-config:queue ~2026.1.1 ~2027.1.1 [%app number] [[tag 42] number 456])
  $(state state.sent, registry registry, number +(number))
--
