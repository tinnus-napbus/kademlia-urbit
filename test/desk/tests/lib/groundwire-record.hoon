/-  gr=groundwire-record, cs=content-scheme, sr=scheme-record, gw=groundwire-introduction
/+  bridge=groundwire-record, records=scheme-record, *test
|%
++  input
  |=  suite=?
  ^-  verification:cs
  =/  key  ?:(suite (pit:nu:cric:crypto 512 42 %b ~) (pit:nu:cric:crypto 512 42 %c 123))
  [[%groundwire ~marnec] 0v123 [%groundwire-1 [1 (sigh:as:key 0v123)] ~]]
++  with-public
  |=  [public=* test=(trap tang)]
  ^-  tang
  =/  result
    %+  mock  [test %9 2 %0 1]
    |=  [ref=* path=*]
    ^-  (unit (unit))
    ?:  ?=([%j @ %life @ @ ~] path)  ``1
    ?:  ?=([%j @ %vein @ @ ~] path)
      =/  key  (pit:nu:cric:crypto 512 42 %c 123)
      ``sec:ex:key
    ?.  ?=([%j @ %puby @ @ @ ~] path)  ~
    ``public
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-scry p.result] !!)
    %2  p.result
  ==
++  test-both-crypto-suites
  =/  b  (pit:nu:cric:crypto 512 42 %b ~)
  =/  c  (pit:nu:cric:crypto 512 42 %c 123)
  ;:  weld
    (with-public `[1 pub:ex:b] |.((expect-eq !>(%valid) !>((verify:bridge ~zod ~2026.11.25 (input &))))))
    (with-public `[2 pub:ex:c] |.((expect-eq !>(%valid) !>((verify:bridge ~zod ~2026.11.25 (input |))))))
  ==
++  test-missing-keys-are-unavailable
  (with-public ~ |.((expect-eq !>(%unavailable) !>((verify:bridge ~zod ~2026.11.25 (input &))))))
++  test-altered-message-is-invalid
  =/  key  (pit:nu:cric:crypto 512 42 %b ~)
  =/  value  (input &)
  (with-public `[1 pub:ex:key] |.((expect-eq !>(%invalid) !>((verify:bridge ~zod ~2026.11.25 value(message 0v124))))))
++  test-wrong-domain-and-widths
  =/  value  (input &)
  ;:  weld
    (expect-eq !>(~) !>((parse:bridge value(publisher [%urbit ~marnec]))))
    (expect-eq !>(~) !>((parse:bridge value(publisher [%groundwire (bex 128)]))))
    (expect-eq !>(~) !>((parse:bridge value(message (bex 256)))))
    (expect-eq !>(~) !>((parse:bridge value(evidence [%groundwire-1 [(bex 32) 42] ~]))))
    (expect-eq !>(~) !>((parse:bridge value(evidence [%groundwire-1 [1 (bex 32.768)] ~]))))
  ==
++  test-malformed-and-wrong-target-bundles
  =/  value  (input &)
  ;:  weld
    (expect-eq !>(~) !>((parse:bridge value(evidence 42))))
    (expect-eq !>(~) !>((parse:bridge value(evidence [%groundwire-1 [1 42] `(bex 128)]))))
    (expect-eq !>(~) !>((parse:bridge value(evidence [%groundwire-1 [1 42] `(jam `bundle:gw`[%contact-bundle-1 ~marbud ~[[~marbud 42]] `~zod])]))))
  ==
++  test-refresh-preserves-signed-content
  =/  key  (pit:nu:cric:crypto 512 42 %b ~)
  =/  body=body:sr  [%pointer [%groundwire ~marnec] %example /page 1 ~ [%content 0v42]]
  =/  value=record:sr  [body [%groundwire-1 [1 (sigh:as:key (message:records body))] ~]]
  =/  bundle  (jam `bundle:gw`[%contact-bundle-1 ~marnec ~[[~marnec 123]] `~zod])
  =/  changed  (need (refresh:bridge value `bundle))
  ;:  weld
    (expect-eq !>(body.value) !>(body.changed))
    (expect-eq !>(signature:(need (parse:bridge (verification:records value)))) !>(signature:(need (parse:bridge (verification:records changed)))))
    (expect !>(!=((fingerprint:records value) (fingerprint:records changed))))
    (with-public `[1 pub:ex:key] |.((expect-eq !>(%valid) !>((verify:bridge ~zod ~2026.11.25 (verification:records changed))))))
  ==
++  test-refresh-rejects-wrong-publisher
  =/  value=record:sr  [[%pointer [%groundwire ~marnec] %example /page 1 ~ [%content 0v42]] [%groundwire-1 [1 42] ~]]
  (expect-eq !>(~) !>((refresh:bridge value `(jam `bundle:gw`[%contact-bundle-1 ~marbud ~[[~marbud 1]] `~zod]))))
++  test-sign-cannot-impersonate
  =/  body=body:sr  [%pointer [%groundwire ~marnec] %example /page 1 ~ [%content 0v42]]
  (expect-eq !>(~) !>((sign:bridge ~zod ~2026.11.25 body ~)))
++  test-sign-and-verify-local-record
  =/  key  (pit:nu:cric:crypto 512 42 %c 123)
  %+  with-public  `[2 pub:ex:key]
  |.
  =/  body=body:sr  [%pointer [%groundwire ~marnec] %example /page 1 ~ [%content 0v42]]
  =/  signed  (need (sign:bridge ~marnec ~2026.11.25 body ~))
  (expect-eq !>(%valid) !>((verify:bridge ~zod ~2026.11.25 (verification:records signed))))
--
