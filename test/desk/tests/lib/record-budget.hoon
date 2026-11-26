/-  rb=record-budget, cs=content-scheme, sr=scheme-record
/-  sa=scheme-admission, ss=scheme-record-service
/+  budget=record-budget, schemes=content-scheme, admission=scheme-admission
/+  records=scheme-record, service=scheme-record-service, *test
=>
|%
++  known-rift
  |=  [our=@p now=@da peer=@p]
  ^-  (unit @ud)
  `0
--
=/  service  service(read-rift known-rift)
=/  profile  groundwire:budget
|%
++  builtin
  |=  input=verification:cs
  ^-  verdict:cs
  !!
++  now  ~2026.11.24
++  registry
  ^-  registry:cs
  [2 (~(put by entries:default-registry:schemes) %test [2 `%verifier & ~])]
++  cfg
  ^-  config:sa
  [64 8 65.536 ~s30 (~(put by *(map scheme:cs budget:rb)) %test profile)]
++  value
  ^-  record:sr
  [[%pointer [%test 42] %test /page 1 `~2027.1.1 [%content 0v42]] (bex 600.000)]
++  expected
  ^-  expectation:sa
  [%pointer [%test 42] %test /page]
++  clock
  ^-  bowl:gall
  =|  bowl=bowl:gall
  bowl(our ~zod, src ~nec, dap %content-routing, now now)
++  limits
  ^-  limits:ss
  [~d1 10 64 2 65.536 ~s30 20 3 12]
++  ready
  ^-  state:ss
  =|  state=state:ss
  state(snapshot [2 registry], ready &)
++  test-profile-validation
  ;:  weld
    (expect !>((valid:budget profile)))
    (expect !>(!(valid:budget profile(body-bytes 0))))
    (expect !>(!(valid:budget profile(evidence-bytes +(evidence-bytes.profile)))))
    (expect !>(!(valid:budget profile(record-bytes 1))))
    (expect !>(!(valid:budget profile(response-bytes 1))))
    (expect !>(!(valid:budget profile(response-bytes +(response-bytes.profile)))))
  ==
++  test-json-budget-roundtrip
  =/  encoded=json  (inspect:budget `profile)
  ;:  weld
    (expect-eq !>(`command:rb`[%test `profile]) !>((decode:budget (pairs:enjs:format ~[['scheme' [%s 'test']] ['value' encoded]]))))
    (expect-eq !>(`command:rb`[%test ~]) !>((decode:budget (pairs:enjs:format ~[['scheme' [%s 'test']] ['value' ~]]))))
  ==
++  test-default-rejects-large-evidence
  (expect-eq !>(`(unit rejection:sa)`[%~ %too-large]) !>((~(precheck admission [now registry default-config:admission *state:sa builtin]) expected %lookup (measure:admission value))))
++  test-opt-in-accepts-large-evidence
  (expect-eq !>(`(unit rejection:sa)`~) !>((~(precheck admission [now registry cfg *state:sa builtin]) expected %lookup (measure:admission value))))
++  test-evidence-budget-is-independent
  =/  cfg=config:sa  cfg
  =.  budgets.cfg  (~(put by budgets.cfg) %test profile(evidence-bytes 16))
  (expect-eq !>(`(unit rejection:sa)`[%~ %too-large]) !>((~(precheck admission [now registry cfg *state:sa builtin]) expected %lookup (measure:admission value))))
++  test-body-budget-is-independent
  =/  cfg=config:sa  cfg
  =.  budgets.cfg  (~(put by budgets.cfg) %test profile(body-bytes 16))
  (expect-eq !>(`(unit rejection:sa)`[%~ %too-large]) !>((~(precheck admission [now registry cfg *state:sa builtin]) expected %lookup (measure:admission value))))
++  test-policy-install-and-removal
  =/  installed
    (need (~(configure-budget service [clock %routing limits ready builtin]) %test `profile))
  =/  removed
    (need (~(configure-budget service [clock %routing limits installed builtin]) %test ~))
  ;:  weld
    (expect-eq !>(`profile) !>((~(get by budgets.installed) %test)))
    (expect-eq !>(ready) !>(removed))
    (expect-eq !>(`(unit state:ss)`~) !>((~(configure-budget service [clock %routing limits ready builtin]) %urbit `profile)))
    (expect-eq !>(`(unit state:ss)`~) !>((~(configure-budget service [clock %routing limits ready builtin]) %unknown `profile)))
    (expect-eq !>(`(unit state:ss)`~) !>((~(configure-budget service [clock %routing limits ready builtin]) %test `profile(body-bytes 0))))
  ==
++  test-wire-limit-before-cue
  =/  rejected
    (~(receive-store service [clock %routing limits ready builtin]) 0v1 %test 0x1 (bex 600.000))
  (expect-eq !>(`(list response:ss)`~[[~nec [%stored 0v1 [%rejected %too-large]]]]) !>(responses.rejected))
++  test-large-store-dispatches-only-with-opt-in
  =/  installed
    (need (~(configure-budget service [clock %routing limits ready builtin]) %test `profile))
  =/  started
    (~(receive-store service [clock %routing limits installed builtin]) 0v1 %test (record-key:records body:value) (jam value))
  ;:  weld
    (expect-eq !>(1) !>(count.admissions.state.started))
    (expect-eq !>(`(list response:ss)`~) !>(responses.started))
    (expect-eq !>(response-bytes.profile) !>((~(wire-response-limit service [clock %routing limits installed builtin]) %test)))
    (expect-eq !>(262.144) !>((~(wire-response-limit service [clock %routing limits installed builtin]) %other)))
  ==
--
