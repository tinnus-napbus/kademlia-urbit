/-  *content-scheme
/+  schemes=content-scheme, *test
|%
++  test-default-and-reserved-scheme
  =/  state=registry  default-registry:schemes
  ;:  weld
    (expect-eq !>(`registration`[1 ~ & ~]) !>((~(got by entries.state) %urbit)))
    (expect-eq !>(`registry-result`[%error %reserved]) !>((change:schemes state [%register %urbit %other])))
    (expect-eq !>(`registry-result`[%error %reserved]) !>((change:schemes state [%unregister %urbit])))
    (expect !>(!(authorized-verifier:schemes state %urbit 1 %urbit)))
  ==
::
++  test-registration-is-not-joining
  =/  result=registry-result
    (change:schemes default-registry:schemes [%register %test %verifier])
  ?>  ?=(%ok -.result)
  ;:  weld
    (expect-eq !>(`registration`[2 `%verifier | ~]) !>((~(got by entries.value.result) %test)))
    (expect !>((authorized-verifier:schemes value.result %test 2 %verifier)))
    (expect !>(!(authorized-verifier:schemes value.result %test 1 %verifier)))
    (expect !>(!(authorized-verifier:schemes value.result %test 2 %other)))
  ==
::
++  test-replacement-preserves-overlay-and-invalidates-old-generation
  =/  registered=registry-result
    (change:schemes default-registry:schemes [%register %test %old])
  ?>  ?=(%ok -.registered)
  =/  joined=registry-result  (change:schemes value.registered [%join %test])
  ?>  ?=(%ok -.joined)
  =/  seeded=registry-result
    (change:schemes value.joined [%set-seeds %test (silt ~[~zod ~nec])])
  ?>  ?=(%ok -.seeded)
  =/  renamed=registry-result  (change:schemes value.seeded [%register %test %new])
  ?>  ?=(%ok -.renamed)
  =/  entry=registration  (~(got by entries.value.renamed) %test)
  ;:  weld
    (expect !>(joined.entry))
    (expect-eq !>((silt ~[~zod ~nec])) !>(seeds.entry))
    (expect-eq !>(3) !>(generation.entry))
    (expect !>((authorized-verifier:schemes value.renamed %test 3 %new)))
    (expect !>(!(authorized-verifier:schemes value.renamed %test 2 %old)))
  ==
::
++  test-unregister-preserves-membership-and-seeds
  =/  registered=registry-result
    (change:schemes default-registry:schemes [%register %test %verifier])
  ?>  ?=(%ok -.registered)
  =/  joined=registry-result  (change:schemes value.registered [%join %test])
  ?>  ?=(%ok -.joined)
  =/  removed=registry-result  (change:schemes value.joined [%unregister %test])
  ?>  ?=(%ok -.removed)
  ;:  weld
    (expect-eq !>(`registration`[3 ~ & ~]) !>((~(got by entries.value.removed) %test)))
    (expect !>(!(authorized-verifier:schemes value.removed %test 2 %verifier)))
    (expect-eq !>(`registry-result`[%error %unregistered]) !>((change:schemes value.removed [%join %test])))
  ==
::
++  test-leave-does-not-unregister
  =/  registered=registry-result
    (change:schemes default-registry:schemes [%register %test %verifier])
  ?>  ?=(%ok -.registered)
  =/  left=registry-result  (change:schemes value.registered [%leave %test])
  ?>  ?=(%ok -.left)
  ;:  weld
    (expect-eq !>(value.registered) !>(value.left))
    (expect !>((authorized-verifier:schemes value.left %test 2 %verifier)))
    (expect-eq !>(`registry-result`[%error %unregistered]) !>((change:schemes value.left [%join %unknown])))
  ==
::
++  test-identity-boundaries
  ;:  weld
    (expect !>((identity-valid:schemes [%urbit ~zod])))
    (expect !>((identity-valid:schemes [%urbit (dec (bex 128))])))
    (expect !>(!(identity-valid:schemes [%urbit (bex 128)])))
    (expect !>((identity-valid:schemes [%test (bex 255)])))
    (expect !>(!(identity-valid:schemes [%$ 1])))
    (expect !>(!(identity-valid:schemes [%test (bex 524.288)])))
  ==
--
