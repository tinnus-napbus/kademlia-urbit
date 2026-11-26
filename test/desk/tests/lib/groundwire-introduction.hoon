/-  gw=groundwire-introduction, pi=peer-introduction
/+  *test, bridge=groundwire-introduction
|%
++  proof
  |=  value=bundle:gw
  ^-  evidence:pi
  [%groundwire-1 (jam value)]
++  point
  |=  sponsor=(unit @p)
  ^-  point:gw
  [0 1 (~(put by *(map @ud [suite=@ud pass=@])) 1 [1 42]) sponsor ~]
++  test-public-bundle
  =/  value=bundle:gw  [%contact-bundle-1 ~zod ~ `~zod]
  (expect-eq !>(`value) !>((decode:bridge ~zod (proof value))))
++  test-confidential-bundle
  =/  value=bundle:gw  [%contact-bundle-1 ~nec ~[[~nec 42]] `~zod]
  (expect-eq !>(`value) !>((decode:bridge ~nec (proof value))))
++  test-wrong-target
  (expect-eq !>(~) !>((decode:bridge ~bud (proof [%contact-bundle-1 ~nec ~[[~nec 42]] `~zod]))))
++  test-wrong-protocol
  (expect-eq !>(~) !>((decode:bridge ~nec [%other 0])))
++  test-malformed
  (expect-eq !>(~) !>((decode:bridge ~nec [%groundwire-1 0])))
++  test-impossible-atom-length
  (expect-eq !>(~) !>((decode:bridge ~nec [%groundwire-1 (bex 128)])))
++  test-duplicate-attestation
  (expect-eq !>(~) !>((decode:bridge ~nec (proof [%contact-bundle-1 ~nec ~[[~nec 42] [~nec 43]] `~zod]))))
++  test-public-boundary-duplicate
  (expect-eq !>(~) !>((decode:bridge ~nec (proof [%contact-bundle-1 ~nec ~[[~nec 42]] `~nec]))))
++  test-absent-target
  (expect-eq !>(~) !>((decode:bridge ~nec (proof [%contact-bundle-1 ~nec ~[[~bud 42]] `~zod]))))
++  test-oversized-evidence
  (expect-eq !>(~) !>((decode:bridge ~nec [%groundwire-1 (bex 8.388.608)])))
++  test-too-many-attestations
  =/  entries=(list [who=@p pass=@])
    (turn (gulf 1 65) |=(n=@ud [`@p`n 42]))
  (expect-eq !>(~) !>((decode:bridge `@p`65 (proof [%contact-bundle-1 `@p`65 entries `~zod]))))
++  test-current-chain-ready
  =/  points=(map @p point:gw)
    (my ~[[~marnec (point `~marbud)] [~marbud (point `~zod)] [~zod (point ~)]])
  (expect !>((ready:bridge ~marnec |=(who=@p (~(get by points) who)))))
++  test-missing-sponsor
  =/  points=(map @p point:gw)  (my ~[[~marnec (point `~marbud)]])
  (expect !>(!(ready:bridge ~marnec |=(who=@p (~(get by points) who)))))
++  test-cycle
  =/  points=(map @p point:gw)  (my ~[[~marnec (point `~marbud)] [~marbud (point `~marnec)]])
  (expect !>(!(ready:bridge ~marnec |=(who=@p (~(get by points) who)))))
++  test-current-life-required
  =/  stale  (point ~)
  (expect !>(!(ready:bridge ~zod |=(who=@p `stale(life 2)))))
++  test-domain-root
  =/  root  (point ~)
  =.  root  root(fief `[%turf ~[~['example' 'org']] 443])
  (expect !>((ready:bridge ~marnec |=(who=@p `root))))
++  test-root-without-route
  (expect !>(!(ready:bridge ~marnec |=(who=@p `(point ~)))))
--
