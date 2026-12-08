/-  sm=scheme-metadata, ms=scheme-metadata-service
/+  migrate=scheme-metadata-migrate, metadata=scheme-metadata, *test
|%
++  test-rebuild-preserves-expired-claims-and-history
  =/  first  (~(apply metadata [*state:sm ~zod ~2026.1.1]) %one [%urbit [%claim 0v42 ~2027.1.1 ~[[%custom %test 1]]]])
  =/  second  (~(apply metadata [state.first ~zod ~2026.1.1]) %two [%urbit [%claim 0v42 ~2028.1.1 ~[[%custom %test 2]]]])
  =/  third  (~(apply metadata [state.second ~zod ~2026.1.1]) %one [%groundwire [%release 0v43]])
  =/  old  *state-v1:ms
  =.  metadata.old  [names.state.third topics.state.third providers.state.third]
  =.  next.old  0v123
  =.  wake.old  `~2027.1.1
  =/  new  (upgrade:migrate old)
  ;:  weld
    (expect-eq !>(state.third) !>(metadata.new))
    (expect-eq !>(0v123) !>(next.new))
    (expect-eq !>(wake.old) !>(wake.new))
    (expect-eq !>(`(list provider-key:sm)`~[[%urbit 0v42]]) !>(~(due metadata [metadata.new ~zod ~2029.1.1])))
  ==
::
++  test-empty-upgrade
  (expect-eq !>(*state:ms) !>((upgrade:migrate *state-v1:ms)))
--
