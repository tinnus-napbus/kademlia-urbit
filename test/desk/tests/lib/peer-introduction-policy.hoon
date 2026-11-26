/-  *peer-introduction-policy, ip=peer-introduction-policy, cs=content-scheme
/+  *test, policy=peer-introduction-policy, schemes=content-scheme
|%
++  registry  default-registry:schemes
++  configured
  ^-  policy:ip
  =/  first  (change:policy registry *policy:ip [%adapter %groundwire-1 `%bridge])
  ?>  ?=(%ok -.first)
  =/  second  (change:policy registry value.first [%require %urbit (silt ~[%groundwire-1])])
  ?>  ?=(%ok -.second)
  value.second
++  test-no-requirements
  (expect-eq !>(`plan:ip`[%ok ~]) !>((plan:policy *policy:ip %urbit ~nec ~)))
++  test-missing-adapter-is-not-ready
  =/  changed  (change:policy registry configured [%adapter %groundwire-1 ~])
  ?>  ?=(%ok -.changed)
  (expect-eq !>(`plan:ip`[%failed %unsupported]) !>((plan:policy value.changed %urbit ~nec ~)))
++  test-known-peer-export-plan
  (expect-eq !>(`plan:ip`[%ok ~[[%groundwire-1 %bridge ~]]]) !>((plan:policy configured %urbit ~nec ~)))
++  test-seed-evidence-and-supplied-replacement
  =/  changed
    (change:policy registry configured [%seed %urbit ~nec `(my ~[[%groundwire-1 42]])])
  ?>  ?=(%ok -.changed)
  ;:  weld
    (expect-eq !>(`plan:ip`[%ok ~[[%groundwire-1 %bridge `[%groundwire-1 42]]]]) !>((plan:policy value.changed %urbit ~nec ~)))
    (expect-eq !>(`plan:ip`[%ok ~[[%groundwire-1 %bridge `[%groundwire-1 43]]]]) !>((plan:policy value.changed %urbit ~nec ~[[%groundwire-1 43]])))
  ==
++  test-duplicate-protocol-rejected
  (expect-eq !>(`plan:ip`[%failed %invalid]) !>((plan:policy configured %urbit ~nec ~[[%groundwire-1 42] [%groundwire-1 43]])))
++  test-no-other-overlay-fallback
  (expect-eq !>(`plan:ip`[%ok ~]) !>((plan:policy configured %other ~nec ~)))
++  test-unknown-scheme-configuration
  %+  expect-eq  !>(`changed`[%error %unregistered])
  !>((change:policy registry *policy:ip [%require %unknown (silt ~[%groundwire-1])]))
++  test-bad-agent-name
  (expect-eq !>(`changed`[%error %invalid]) !>((change:policy registry *policy:ip [%adapter %groundwire-1 `%$])))
++  test-idempotent-config
  (expect-eq !>(`changed`[%ok configured]) !>((change:policy registry configured [%adapter %groundwire-1 `%bridge])))
++  test-evidence-size-limit
  =/  changed
    (change:policy registry configured [%seed %urbit ~nec `(my ~[[%groundwire-1 (bex 8.388.608)]])])
  (expect-eq !>(`changed:ip`[%error %invalid]) !>(changed))
++  test-remove-seed
  =/  added  (change:policy registry configured [%seed %urbit ~nec `(my ~[[%groundwire-1 42]])])
  ?>  ?=(%ok -.added)
  =/  removed  (change:policy registry value.added [%seed %urbit ~nec ~])
  ?>  ?=(%ok -.removed)
  ;:  weld
    (expect-eq !>(0) !>((bytes:policy value.removed)))
    (expect-eq !>(`plan:ip`[%ok ~[[%groundwire-1 %bridge ~]]]) !>((plan:policy value.removed %urbit ~nec ~)))
  ==
--
