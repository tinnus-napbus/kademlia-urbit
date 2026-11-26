/-  *scheme-coordinator, sc=scheme-coordinator, cs=content-scheme, sv=scheme-verification
/+  coordinator=scheme-coordinator, budget=record-budget, oracle=resource-accounting-oracle, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %kademlia, now ~2026.1.1)
::
++  registered
  ^-  state
  =/  state=state  ~(initial coordinator [bowl *state])
  +:(~(configure coordinator [bowl state]) [%register %test %verifier])
::
::  replacement and restore must not acquire another ownership receipt.
++  test-accounting-mixed-verifier-lifecycle
  =/  state=state  registered
  =/  cycle  0
  |-  ^-  tang
  ~|  [%verifier-accounting cycle]
  ?>  =(0 bytes.retained.state)
  ?>  =(~ charges.state)
  ?:  =(32 cycle)  ~
  =/  first  next.verification.state
  =.  state
    =/  item  0
    |-
    ?:  =(6 item)  state
    =/  request=request  sample-request
    =.  request
      request(token (add first item), input [[%test 42] (add first item) (add (bex 40.000) (mod item 2))])
    =/  sent  (~(submit coordinator [bowl state]) request)
    =/  duplicate  (~(submit coordinator [bowl +.sent]) request)
    ?>  =(+.sent +.duplicate)
    $(item +(item), state (check-accounting +.sent))
  =/  replaced  (~(configure coordinator [bowl state]) [%register %test %verifier])
  =.  state  (check-accounting +.replaced)
  =/  restored  ~(restore coordinator [bowl state])
  ?>  =(state +.restored)
  =/  generation  generation.registry.snapshot.state
  =.  state
    =/  item  0
    |-
    ?:  =(4 item)  state
    =/  id=@uv  (add first item)
    =/  wire  /scheme-verify/verifier/(scot %uv id)/(scot %ud generation)
    =/  sign=sign:agent:gall
      ?:  =(0 (mod item 2))
        [%fact %scheme-verifier-result-1 !>(`verifier-result`[id generation %invalid])]
      [%kick ~]
    =/  done  (~(sign coordinator [bowl state]) wire sign)
    =/  late  (~(sign coordinator [bowl +.done]) wire sign)
    ?>  =(+.done +.late)
    $(item +(item), state (check-accounting +.done))
  =/  deadline  (need wake.state)
  =/  expired  (~(timeout coordinator [%*(. bowl now deadline) state]) deadline)
  =.  state  (check-accounting +.expired)
  =/  reset  ~(reset coordinator [bowl state])
  =.  state  (check-accounting +.reset)
  =/  configured  (~(configure coordinator [bowl state]) [%register %test %verifier])
  $(cycle +(cycle), state +.configured)
++  check-accounting
  |=  state=state
  ^-  state:sc
  =/  jobs  ~(tap by pending.verification.state)
  ?>  =((lent jobs) ~(wyt by charges.state))
  ?>  =((lent jobs) count.verification.state)
  ?>  (levy jobs |=([id=@uv job=job:sv] =((receipt:oracle input.job) (~(got by charges.state) id))))
  ?>  =((rebuild:oracle (turn jobs |=([id=@uv job=job:sv] input.job))) retained.state)
  state
::
++  test-unavailable-agent-does-not-receive-a-watch-or-poke
  =/  offline  coordinator(available |=(sample=[our=@p now=@da agent=@tas] |))
  =/  rejected  (~(submit offline [bowl registered]) sample-request)
  ;:  weld
    (expect-eq !>(0) !>(count.verification.+.rejected))
    (expect-eq !>(`(unit @da)`~) !>(wake.+.rejected))
    (expect-eq !>(`(list card:agent:gall)`~[[%pass /scheme-result/0v5 %agent [~zod %client] %poke %scheme-verification-result-1 !>(`result:sc`[0v5 %unavailable])]]) !>(-.rejected))
  ==
::
++  sample-request
  ^-  request
  [%client 0v5 ~2027.1.1 [[%test 42] 0v123 456]]
::
++  started
  ^-  [(list card:agent:gall) state]
  (~(submit coordinator [bowl registered]) sample-request)
::
++  test-large-evidence-needs-explicit-opt-in
  =/  request=request  sample-request
  =.  input.request  [[%test 42] 0v123 (bex 600.000)]
  =/  rejected  (~(submit coordinator [bowl registered]) request)
  =/  configured  (~(configure-budget coordinator [bowl registered]) %test `groundwire:budget)
  =/  admitted  (~(submit coordinator [bowl configured]) request)
  =/  reset  ~(reset coordinator [bowl +.admitted])
  ;:  weld
    (expect-eq !>(0) !>(count.verification.+.rejected))
    (expect-eq !>(1) !>(count.verification.+.admitted))
    (expect !>((gth bytes.retained.+.admitted 65.536)))
    (expect-eq !>(0) !>(bytes.retained.+.reset))
    (expect !>(?=(~ charges.+.reset)))
  ==
::
++  test-shared-evidence-and-capacity-rejection
  =/  first=request  sample-request
  =.  input.first  [[%test 42] 0v123 (bex 40.000)]
  =/  admitted  (~(submit coordinator [bowl registered]) first)
  =/  limited=state  +.admitted
  =.  max-evidence-bytes.limited  (add bytes.retained.limited 1.024)
  =/  shared  (~(submit coordinator [bowl limited]) first(token 0v6, message.input 0v124))
  =/  rejected  (~(submit coordinator [bowl +.shared]) first(token 0v7, evidence.input (bex 40.001)))
  =/  reset  ~(reset coordinator [bowl +.rejected])
  ;:  weld
    (expect-eq !>(2) !>(count.verification.+.shared))
    (expect-eq !>(2) !>(count.verification.+.rejected))
    (expect-eq !>(bytes.retained.+.shared) !>(bytes.retained.+.rejected))
    (expect-eq !>(0) !>(bytes.retained.+.reset))
  ==
::
++  test-duplicate-at-full-budget-does-not-reserve-again
  =/  sent  started
  =/  full=state  +.sent
  =.  max-evidence-bytes.full  bytes.retained.full
  =/  req  sample-request
  =/  joined  (~(submit coordinator [bowl full]) req(token 0v6))
  =/  rejected  (~(submit coordinator [bowl +.joined]) req(token 0v7, message.input 0v124))
  =/  done  ~(reset coordinator [bowl +.rejected])
  ;:  weld
    (expect-eq !>(2) !>(waiter-count.verification.+.joined))
    (expect-eq !>(1) !>(count.verification.+.rejected))
    (expect-eq !>(retained.full) !>(retained.+.rejected))
    (expect-eq !>(charges.full) !>(charges.+.rejected))
    (expect-eq !>(0) !>(bytes.retained.+.done))
    (expect-eq !>(0) !>(waiter-count.verification.+.done))
  ==
::
++  test-batch-reset-releases-all-proofs-with-one-timer-cancel
  =/  req  sample-request
  =/  first  started
  =/  second  (~(submit coordinator [bowl +.first]) req(token 0v6, message.input 0v124))
  =/  third  (~(submit coordinator [bowl +.second]) req(token 0v7, message.input 0v125))
  =/  done  ~(reset coordinator [bowl +.third])
  ;:  weld
    (expect-eq !>(0) !>(count.verification.+.done))
    (expect-eq !>(0) !>(bytes.retained.+.done))
    (expect-eq !>(~) !>(proofs.verification.+.done))
    (expect-eq !>(~) !>(charges.+.done))
    (expect-eq !>(0v4) !>(next.verification.+.done))
    (expect-eq !>(8) !>((lent -.done)))
    (expect-eq !>(1) !>((lent (skim -.done |=(card=card:agent:gall ?=([%pass * %arvo %b *] card))))))
  ==
::
++  test-registry-facts-and-routing-only-revisions
  =/  old=state  registered
  =/  seeded
    (~(configure coordinator [bowl old]) [%set-seeds %test (silt ~[~nec])])
  =/  snapshot=snapshot  snapshot.+.seeded
  ;:  weld
    (expect-eq !>(3) !>(revision.snapshot))
    (expect-eq !>(2) !>(generation.registry.snapshot))
    (expect-eq !>(`(list card:agent:gall)`~[[%give %fact ~[/schemes/v1] %scheme-registry-1 !>(snapshot)]]) !>(-.seeded))
  ==
::
++  test-watch-before-poke-and-single-deadline
  =/  sent  started
  =/  deadline=@da  (add now:bowl ~s30)
  =/  expected=verifier-request  [0v1 2 deadline input:sample-request]
  ;:  weld
    %+  expect-eq
      !>  ^-  (list card:agent:gall)
          :~  [%pass /scheme-verify/verifier/0v1/2 %agent [~zod %verifier] %watch /scheme/verify/v1/0v1/2]
              [%pass /scheme-verify/verifier/0v1/2 %agent [~zod %verifier] %poke %scheme-verifier-request-1 !>(expected)]
              [%pass /scheme-timeout/(scot %da deadline) %arvo %b %wait deadline]
          ==
    !>(-.sent)
    (expect-eq !>(`deadline) !>(wake.+.sent))
    (expect-eq !>(`(list card:agent:gall)`~) !>(-:(~(submit coordinator [bowl +.sent]) sample-request)))
  ==
::
++  test-success-releases-watch-and-timer
  =/  sent  started
  =/  done
    (~(sign coordinator [bowl +.sent]) /scheme-verify/verifier/0v1/2 [%fact %scheme-verifier-result-1 !>(`verifier-result`[0v1 2 %valid])])
  =/  deadline=@da  (add now:bowl ~s30)
  ;:  weld
    %+  expect-eq
      !>  ^-  (list card:agent:gall)
          :~  [%pass /scheme-verify/verifier/0v1/2 %agent [~zod %verifier] %leave ~]
              [%pass /scheme-result/0v5 %agent [~zod %client] %poke %scheme-verification-result-1 !>(`result:sc`[0v5 %valid])]
              [%pass /scheme-timeout/(scot %da deadline) %arvo %b %rest deadline]
          ==
    !>(-.done)
    (expect-eq !>(0) !>(count.verification.+.done))
    (expect-eq !>(`(unit @da)`~) !>(wake.+.done))
  ==
::
++  test-wrong-wire-and-payload-are-ignored
  =/  sent  started
  =/  state=state  +.sent
  ;:  weld
    (expect-eq !>([~ state]) !>((~(sign coordinator [bowl state]) /scheme-verify/other/0v1/2 [%fact %scheme-verifier-result-1 !>(`verifier-result`[0v1 2 %invalid])])))
    (expect-eq !>([~ state]) !>((~(sign coordinator [bowl state]) /scheme-verify/verifier/0v1/1 [%fact %scheme-verifier-result-1 !>(`verifier-result`[0v1 1 %invalid])])))
    (expect-eq !>([~ state]) !>((~(sign coordinator [bowl state]) /scheme-verify/verifier/0v1/2 [%fact %scheme-verifier-result-1 !>(`verifier-result`[0v2 2 %invalid])])))
    (expect-eq !>([~ state]) !>((~(sign coordinator [bowl state]) /scheme-verify/verifier/0v1/2 [%fact %noun !>(42)])))
    (expect-eq !>([~ state]) !>((~(sign coordinator [bowl state]) /scheme-verify/verifier/0v1/2 [%watch-ack ~])))
  ==
::
++  test-nack-and-kick-fail-as-unavailable
  =/  sent  started
  =/  watch-nack  (~(sign coordinator [bowl +.sent]) /scheme-verify/verifier/0v1/2 [%watch-ack `~])
  =/  poke-nack  (~(sign coordinator [bowl +.sent]) /scheme-verify/verifier/0v1/2 [%poke-ack `~])
  =/  kick  (~(sign coordinator [bowl +.sent]) /scheme-verify/verifier/0v1/2 [%kick ~])
  ;:  weld
    (expect-eq !>(watch-nack) !>(poke-nack))
    (expect-eq !>(watch-nack) !>(kick))
    (expect-eq !>(0) !>(count.verification.+.kick))
    %-  expect
    !>  %+  lien  -.kick
        |=  card=card:agent:gall
        =(card [%pass /scheme-result/0v5 %agent [~zod %client] %poke %scheme-verification-result-1 !>(`result:sc`[0v5 %unavailable])])
  ==
::
++  test-replacement-leaves-old-watch-before-new-dispatch
  =/  sent  started
  =/  replaced  (~(configure coordinator [bowl +.sent]) [%register %test %renamed])
  =/  old-sign
    (~(sign coordinator [bowl +.replaced]) /scheme-verify/verifier/0v1/2 [%fact %scheme-verifier-result-1 !>(`verifier-result`[0v1 2 %invalid])])
  ;:  weld
    (expect-eq !>(wake.+.sent) !>(wake.+.replaced))
    (expect-eq !>([~ +.replaced]) !>(old-sign))
    (expect-eq !>(4) !>((lent -.replaced)))
    (expect-eq !>(`card:agent:gall`[%pass /scheme-verify/verifier/0v1/2 %agent [~zod %verifier] %leave ~]) !>((snag 1 -.replaced)))
    (expect-eq !>(`card:agent:gall`[%pass /scheme-verify/renamed/0v1/3 %agent [~zod %renamed] %watch /scheme/verify/v1/0v1/3]) !>((snag 2 -.replaced)))
  ==
::
++  test-reload-restores-only-the-timer
  =/  sent  started
  =/  loaded  ~(restore coordinator [bowl +.sent])
  =/  deadline=@da  (add now:bowl ~s30)
  ;:  weld
    (expect-eq !>(+.sent) !>(+.loaded))
    (expect-eq !>(`(list card:agent:gall)`~[[%pass /scheme-timeout/(scot %da deadline) %arvo %b %wait deadline]]) !>(-.loaded))
    (expect-eq !>([~ +.sent]) !>((~(timeout coordinator [bowl +.sent]) ~2025.1.1)))
  ==
::
++  test-timeout-and-reset-drain-pending
  =/  sent  started
  =/  deadline=@da  (add now:bowl ~s30)
  =/  expired  (~(timeout coordinator [%*(. bowl now deadline) +.sent]) deadline)
  =/  reset  ~(reset coordinator [bowl +.sent])
  ;:  weld
    (expect-eq !>(0) !>(count.verification.+.expired))
    (expect-eq !>(0) !>(count.verification.+.reset))
    (expect-eq !>(0v2) !>(next.verification.+.reset))
    (expect-eq !>(`(unit @da)`~) !>(wake.+.reset))
    (expect-eq !>(1) !>(~(wyt by entries.registry.snapshot.+.reset)))
  ==
--
