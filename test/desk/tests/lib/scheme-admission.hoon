/-  *scheme-admission, cs=content-scheme, sr=scheme-record
/-  sc=scheme-coordinator, sa=scheme-admission
/+  admission=scheme-admission, records=scheme-record, schemes=content-scheme
/+  verifier=scheme-test-verifier, *test
/+  record-crypto=urbit-record-crypto, coordinator=scheme-coordinator
|%
++  now  ~2026.11.9
++  cfg  default-config:admission
++  registry
  ^-  registry:cs
  [2 (~(put by entries:default-registry:schemes) %test [2 `%verifier & ~])]
++  builtin
  |=  input=verification:cs
  ^-  verdict:cs
  !!
++  fake-builtin
  |=  input=verification:cs
  ^-  verdict:cs
  (check:record-crypto identifier.publisher.input message.input evidence.input ~ &)
++  value
  ^-  record:sr
  =/  body=body:sr  [%pointer [%test 42] %example /page 1 `~2027.1.1 [%content 0v42]]
  [body (sign:verifier [%test 42] (message:records body))]
++  expected
  ^-  expectation
  [%pointer [%test 42] %example /page]
++  started
  ^-  action
  (~(submit admission [now registry cfg *state builtin]) 0v7 expected %lookup (add now ~m1) (measure:admission value))
::
++  test-asynchronous-approval-and-cleanup
  =/  sent=action  started
  =/  done
    (~(finish admission [now registry cfg state.sent builtin]) 0v1 (verify:verifier (verification:records value)))
  ;:  weld
    (expect-eq !>(1) !>(count.state.sent))
    (expect-eq !>(`(list effect:sa)`~[[%verify 0v1 (add now ~s30) (verification:records value)]]) !>(effects.sent))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%approved value (fingerprint:records value)]]]) !>(effects.done))
    (expect-eq !>(`state:sa`[0v2 ~ ~ ~ 0]) !>(state.done))
    (expect-eq !>(`action`[state.done ~]) !>((~(finish admission [now registry cfg state.done builtin]) 0v1 %invalid)))
    (expect-eq !>(`(unit @da)`~) !>(~(wake admission [now registry cfg state.done builtin])))
  ==
::
++  test-context-and-size-checks-before-verification
  =/  sample=measured  (measure:admission value)
  =/  wrong=expectation  [%pointer [%test 42] %example /wrong]
  =/  rejected
    (~(submit admission [now registry cfg *state builtin]) 0v7 wrong %lookup (add now ~m1) sample)
  =/  large
    (~(submit admission [now registry cfg *state builtin]) 0v7 expected %lookup (add now ~m1) sample(bytes +(max-record-bytes:cfg)))
  ;:  weld
    (expect-eq !>(`action`[*state ~[[%complete 0v7 [%rejected %wrong-context]]]]) !>(rejected))
    (expect-eq !>(`action`[*state ~[[%complete 0v7 [%rejected %too-large]]]]) !>(large))
    (expect-eq !>(`(unit rejection)`[~ %wrong-context]) !>((~(precheck admission [now registry cfg *state builtin]) [%key %test (record-key:records body:value) %routing] %lookup sample)))
    (expect !>(!(matches:admission [%pointer [%test 43] %example /page] body:value)))
    (expect !>(!(matches:admission [%key %test (record-key:records body:value) %discovery] body:value)))
  ==
::
++  test-full-provider-and-topic-context
  =/  provider=body:sr  [%provider [%test 42] 0v42 1 ~2027.1.1 [%withdraw ~]]
  =/  catalog=body:sr  [%catalog [%test 42] /foo/bar 1 ~2027.1.1 | [%gmi 0v42 1]]
  =/  edge=body:sr  [%edge [%test 42] /foo %bar /foo/bar 1 ~2027.1.1 | [%gmi 0v42 1]]
  ;:  weld
    (expect !>((matches:admission [%providers %test 0v42] provider)))
    (expect !>(!(matches:admission [%providers %test 0v43] provider)))
    (expect !>(!(matches:admission [%providers %other 0v42] provider)))
    (expect !>((matches:admission [%topic %test /foo/bar] catalog)))
    (expect !>((matches:admission [%topic %test /foo] edge)))
    (expect !>(!(matches:admission [%topic %test /foo/bar] edge)))
    (expect !>(!(matches:admission [%topic %other /foo] edge)))
  ==
::
++  test-completion-rechecks-signed-expiry
  =/  rec=record:sr  value
  ?>  ?=(%pointer -.body.rec)
  =.  expires.value.body.rec  `(add now ~s1)
  =/  sent
    (~(submit admission [now registry cfg *state builtin]) 0v7 expected %lookup (add now ~m1) (measure:admission rec))
  =/  done
    (~(finish admission [(add now ~s1) registry cfg state.sent builtin]) 0v1 %valid)
  ;:  weld
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %expired]]]) !>(effects.done))
    (expect-eq !>(0) !>(count.state.done))
  ==
::
++  test-timeouts-unavailable-and-invalid-are-distinct
  =/  state=state  state:started
  =/  late  (~(finish admission [(add now ~s30) registry cfg state builtin]) 0v1 %valid)
  =/  invalid  (~(finish admission [now registry cfg state builtin]) 0v1 %invalid)
  =/  offline  (~(finish admission [now registry cfg state builtin]) 0v1 %unavailable)
  =/  busy  (~(finish admission [now registry cfg state builtin]) 0v1 %busy)
  ;:  weld
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %timeout]]]) !>(effects.late))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %invalid]]]) !>(effects.invalid))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %unavailable]]]) !>(effects.offline))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %busy]]]) !>(effects.busy))
    (expect-eq !>(`(unit @da)`[~ (add now ~s30)]) !>(~(wake admission [now registry cfg state builtin])))
  ==
::
++  test-client-only-versus-replica-admission-and-leave
  =/  left=registry-result:cs  (change:schemes registry [%leave %test])
  ?>  ?=(%ok -.left)
  =/  key=expectation  [%key %test (record-key:records body:value) %routing]
  =/  sent
    (~(submit admission [now registry cfg *state builtin]) 0v7 key %replica (add now ~m1) (measure:admission value))
  =/  cleared  ~(reconcile admission [now value.left cfg state.sent builtin])
  ;:  weld
    (expect-eq !>(`(unit rejection)`~) !>((~(precheck admission [now value.left cfg *state builtin]) expected %lookup (measure:admission value))))
    (expect-eq !>(`(unit rejection)`~) !>((~(precheck admission [now value.left cfg *state builtin]) key %origin (measure:admission value))))
    (expect-eq !>(`(unit rejection)`[~ %not-joined]) !>((~(precheck admission [now value.left cfg *state builtin]) key %replica (measure:admission value))))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %not-joined]]]) !>(effects.cleared))
    (expect-eq !>(`action`[state.cleared ~]) !>((~(finish admission [now registry cfg state.cleared builtin]) 0v1 %valid)))
  ==
::
++  test-registration-outage-does-not-mean-invalid
  =/  removed=registry-result:cs  (change:schemes registry [%unregister %test])
  ?>  ?=(%ok -.removed)
  =/  renamed=registry-result:cs  (change:schemes registry [%register %test %new])
  ?>  ?=(%ok -.renamed)
  ;:  weld
    (expect-eq !>(`action`[state:started ~]) !>(~(reconcile admission [now value.renamed cfg state:started builtin])))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %unavailable]]]) !>(effects:~(reconcile admission [now value.removed cfg state:started builtin])))
    (expect-eq !>(`(unit rejection)`[~ %unsupported]) !>((~(precheck admission [now default-registry:schemes cfg *state builtin]) expected %lookup (measure:admission value))))
  ==
::
++  test-builtin-verification-is-synchronous
  =/  cub  (pit:nu:cric:crypto 512 ~nec %b ~)
  =/  body=body:sr  [%pointer [%urbit ~nec] %example /page 1 ~ [%content 0v42]]
  =/  rec=record:sr  [body [1 (sigh:as:cub (message:records body))]]
  =/  desired=expectation  [%pointer [%urbit ~nec] %example /page]
  =/  good
    (~(submit admission [now registry cfg *state fake-builtin]) 0v7 desired %lookup (add now ~m1) (measure:admission rec))
  =/  bad
    (~(submit admission [now registry cfg *state fake-builtin]) 0v7 desired %lookup (add now ~m1) (measure:admission rec(evidence [1 0])))
  ;:  weld
    (expect-eq !>(*state) !>(state.good))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%approved rec (fingerprint:records rec)]]]) !>(effects.good))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%rejected %invalid]]]) !>(effects.bad))
  ==
::
++  test-capacity-and-caller-deadline
  =/  state=state  *state
  =/  n=@ud  0
  =/  deadline=@da  (add now ~s5)
  =.  state
    |-
    ?:  =(n 8)  state
    =/  sent
      (~(submit admission [now registry cfg state builtin]) `@uv`n expected %lookup deadline (measure:admission value))
    $(n +(n), state state.sent)
  =/  full
    (~(submit admission [now registry cfg state builtin]) 0v9 expected %lookup deadline (measure:admission value))
  =/  duplicate
    (~(submit admission [now registry cfg state builtin]) 0v0 expected %lookup deadline (measure:admission value))
  =/  expired  ~(reconcile admission [deadline registry cfg state builtin])
  ;:  weld
    (expect-eq !>(8) !>(count.state))
    (expect-eq !>(state) !>(state.full))
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v9 [%rejected %busy]]]) !>(effects.full))
    (expect-eq !>(`action`[state ~]) !>(duplicate))
    (expect-eq !>(`deadline) !>(~(wake admission [now registry cfg state builtin])))
    (expect-eq !>(8) !>((lent effects.expired)))
    (expect-eq !>(`state:sa`[0v9 ~ ~ ~ 0]) !>(state.expired))
  ==
::
++  test-global-cap-across-schemes
  =/  state=state  *state
  =/  reg=registry:cs  registry
  =/  n=@ud  0
  |-
  ?:  =(n 65)
    ;:  weld
      (expect-eq !>(64) !>(count.state))
      (expect-eq !>(64) !>(~(wyt by pending.state)))
      (expect-eq !>(64) !>(~(wyt by owners.state)))
    ==
  =/  tag=@tas  (cat 3 %test (scot %ud n))
  =.  entries.reg  (~(put by entries.reg) tag [2 `%verifier & ~])
  =/  body=body:sr  [%pointer [tag 42] %example /page 1 ~ [%content 0v42]]
  =/  sent
    (~(submit admission [now reg cfg state builtin]) `@uv`n [%pointer [tag 42] %example /page] %lookup (add now ~m1) (measure:admission [body 0]))
  ?>  ?:  =(n 64)
        =(effects.sent ~[[%complete `@uv`n [%rejected %busy]]])
      =(count.state.sent +(n))
  $(n +(n), state state.sent)
::
++  test-repeated-admissions-do-not-retain-records-or-alias-late-replies
  =/  state=state  *state
  =/  n=@ud  0
  |-
  ?:  =(n 256)
    ;:  weld
      (expect-eq !>(`state:sa`[0v81 ~ ~ ~ 0]) !>(state))
      (expect-eq !>(`(unit @da)`~) !>(~(wake admission [now registry cfg state builtin])))
    ==
  =/  id=@uv  next.state
  =/  sent
    (~(submit admission [now registry cfg state builtin]) 0v7 expected %lookup (add now ~m1) (measure:admission value))
  =/  late
    (~(finish admission [now registry cfg state.sent builtin]) (dec id) %valid)
  ?>  =(state.sent state.late)
  =/  done
    (~(finish admission [now registry cfg state.sent builtin]) id ?:(=(0 (mod n 2)) %valid %unavailable))
  ?>  =(0 count.state.done)
  $(n +(n), state state.done)
::
++  callback
  |=  cards=(list card:agent:gall)
  ^-  result:sc
  ?~  cards  !!
  ?:  ?=([%pass * %agent * %poke %scheme-verification-result-1 *] i.cards)
    !<(result:sc q.cage.task.q.i.cards)
  $(cards t.cards)
::
++  test-coordinator-protocol-roundtrip
  =/  bowl=bowl:gall
    %*(. *bowl:gall our ~zod, src ~zod, dap %kademlia, now now)
  =/  co=state:sc  ~(initial coordinator [bowl *state:sc])
  =^  cards  co  (~(configure coordinator [bowl co]) [%register %test %verifier])
  =/  sent=action  started
  =/  effect=effect  (head effects.sent)
  ?>  ?=(%verify -.effect)
  =^  cards  co
    (~(submit coordinator [bowl co]) [%content-routing id.effect deadline.effect input.effect])
  =/  returned
    (~(sign coordinator [bowl co]) /scheme-verify/verifier/0v1/2 [%fact %scheme-verifier-result-1 !>(`verifier-result:sc`[0v1 2 (verify:verifier input.effect)])])
  =/  response=result:sc  (callback -.returned)
  =/  done
    (~(finish admission [now registry cfg state.sent builtin]) token.response result.response)
  ;:  weld
    (expect-eq !>(`(list effect:sa)`~[[%complete 0v7 [%approved value (fingerprint:records value)]]]) !>(effects.done))
    (expect-eq !>(0) !>(count.state.done))
    (expect-eq !>(0) !>(count.verification.+.returned))
  ==
--
