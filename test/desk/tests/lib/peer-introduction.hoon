/-  *peer-introduction, pi=peer-introduction
/+  intro=peer-introduction, *test
=/  cfg  default-limits:intro
|%
++  proof  ^-  evidence  [%groundwire-contact-1 123]
++  contacts
  ^-  (list contact)
  ~[[0x0 ~] [0x1 ~[proof]] [0x2 ~[proof]]]
++  test-roundtrip-and-deduplication
  (expect-eq !>(`(unit page:pi)`[~ [~[[0x0 ~] [0x1 ~[0]] [0x2 ~[0]]] ~[proof]]]) !>((decode:intro cfg (need (encode:intro cfg contacts)))))
++  test-empty-response
  (expect-eq !>(`(unit page:pi)`[~ [~ ~]]) !>((decode:intro cfg (need (encode:intro cfg ~)))))
++  test-id-width
  ;:  weld
    (expect !>(?=(^ (encode:intro cfg ~[[(dec (bex 128)) ~]]))))
    (expect-eq !>(`(unit @)`~) !>((encode:intro cfg ~[[(bex 128) ~]])))
  ==
++  test-duplicate-peer
  (expect-eq !>(`(unit @)`~) !>((encode:intro cfg ~[[0x1 ~] [0x1 ~]])))
++  test-peer-cap
  (expect-eq !>(`(unit @)`~) !>((encode:intro cfg(max-peers 2) contacts)))
++  test-evidence-cap
  ;:  weld
    (expect !>((evidence-valid:intro cfg(max-evidence-bytes 1) [%test 255])))
    (expect !>(!(evidence-valid:intro cfg(max-evidence-bytes 1) [%test 256])))
    (expect-eq !>(`(unit @)`~) !>((encode:intro cfg(max-evidence-bytes 0) contacts)))
  ==
++  test-response-cap
  =/  packed  (need (encode:intro cfg contacts))
  ;:  weld
    (expect !>(?=(^ (decode:intro cfg(max-response-bytes (met 3 packed)) packed))))
    (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg(max-response-bytes (dec (met 3 packed))) packed)))
    (expect-eq !>(`(unit @)`~) !>((encode:intro cfg(max-response-bytes 0) contacts)))
  ==
++  test-malformed-cue
  (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg 0)))
++  test-malformed-length-does-not-allocate
  (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg (bex 128))))
++  test-preflight-accepts-encoded-values
  (expect !>((levy (gulf 0 256) |=(n=@ud (encoded-valid:intro (jam [n [n n] [~ n] ~]))))))
++  test-preflight-bounds-structural-work
  =/  value  (reap 5.001 0)
  (expect !>(!(encoded-valid:intro (jam value))))
++  test-multiple-protocols
  =/  values=(list contact)  ~[[0x1 ~[proof [%other 456]]] [0x2 ~[proof]]]
  =/  decoded  (need (decode:intro cfg (need (encode:intro cfg values))))
  ;:  weld
    (expect-eq !>(2) !>((lent evidence.decoded)))
    (expect-eq !>(values) !>((contacts:intro decoded)))
  ==
++  test-duplicate-protocol
  (expect-eq !>(`(unit @)`~) !>((encode:intro cfg ~[[0x1 ~[proof [%groundwire-contact-1 456]]]])))
++  test-too-many-protocols
  =/  proofs  (turn (gulf 1 21) |=(n=@ud `evidence`[(cat 3 'scheme-' (scot %ud n)) n]))
  (expect-eq !>(`(unit @)`~) !>((encode:intro cfg ~[[0x1 proofs]])))
++  test-wrong-shape
  (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg (jam 42))))
++  test-invalid-reference
  (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg (jam `wire-page`[~[[0x1 ~[1]]] ~[(wire-proof:intro proof)]]))))
++  test-unused-evidence
  (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg (jam `wire-page`[~[[0x1 ~]] ~[(wire-proof:intro proof)]]))))
++  test-duplicate-evidence
  (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg (jam `wire-page`[~[[0x1 ~[0]] [0x2 ~[1]]] ~[(wire-proof:intro proof) (wire-proof:intro proof)]]))))
++  shared-bundles
  ^-  (list contact)
  =/  sponsor  (dec (bex 32.768))
  %+  turn  (gulf 1 10)
  |=  n=@ud
  ^-  contact
  [`@ux`n ~[[%groundwire-1 (jam [%contact-bundle-1 n ~[[n n] [256 sponsor] [512 sponsor]] `~zod])]]]
++  test-shared-sponsors-shrink-response
  =/  values  shared-bundles
  =/  packed  (need (encode:intro cfg values))
  =/  raw  (jam (turn values |=(value=contact evidence.value)))
  ;:  weld
    (expect !>((lth (mul 4 (met 3 packed)) (met 3 raw))))
    (expect-eq !>(values) !>((contacts:intro (need (decode:intro cfg packed)))))
  ==
++  test-canonical-evidence-is-shared
  (expect-eq !>(`wire-evidence`[%test %jam [42 43]]) !>((wire-proof:intro [%test (jam [42 43])])))
++  test-opaque-evidence-remains-raw
  (expect-eq !>(`wire-evidence`[%test %raw (bex 128)]) !>((wire-proof:intro [%test (bex 128)])))
++  test-noncanonical-evidence-remains-raw
  ::  repeat an atom explicitly instead of using jam's canonical backreference.
  =/  original=@  (mix 1 (lsh [0 2] (cat 0 (jam 256) (jam 256))))
  =/  value=evidence  [%test original]
  ;:  weld
    (expect !>((encoded-valid:intro original)))
    (expect-eq !>([256 256]) !>((cue original)))
    (expect-eq !>(`wire-evidence`[%test %raw original]) !>((wire-proof:intro value)))
    (expect-eq !>(`(list contact)`~[[0x1 ~[value]]]) !>((contacts:intro (need (decode:intro cfg (need (encode:intro cfg ~[[0x1 ~[value]]])))))))
  ==
++  test-expanded-evidence-limit
  =/  value=wire-page
    [~[[0x1 ~[0]]] ~[[%test %jam (dec (bex 8.388.608))]]]
  (expect-eq !>(`(unit page:pi)`~) !>((decode:intro cfg (jam value))))
++  test-expanded-aggregate-limit
  =/  small  intro(max-expanded-bytes 32)
  =/  values=(list contact)
    ~[[0x1 ~[[%test (jam [1 (bex 160)])]]] [0x2 ~[[%test (jam [2 (bex 160)])]]]]
  =/  packed  (need (encode:intro cfg values))
  ;:  weld
    (expect-eq !>(`(unit page:pi)`~) !>((decode:small cfg packed)))
    (expect-eq !>(`(unit @)`~) !>((encode:small cfg values)))
  ==
++  test-structured-budget-falls-back-to-raw
  =/  values=(list contact)
    %+  turn  (gulf 1 10)
    |=  n=@ud
    [`@ux`n ~[[%test (jam (reap 600 n))]]]
  =/  packed  (need (encode:intro cfg values))
  =/  wire  ;;(wire-page (cue packed))
  ;:  weld
    (expect !>((levy evidence.wire |=(proof=wire-evidence ?=(%raw -.payload.proof)))))
    (expect-eq !>(values) !>((contacts:intro (need (decode:intro cfg packed)))))
  ==
++  test-empty-protocol
  (expect !>(!(evidence-valid:intro cfg [%$ 0])))
++  test-protocol-tag-cap
  (expect !>(!(evidence-valid:intro cfg [`@tas`(bex 512) 0])))
--
