/-  cs=content-scheme
/+  record-crypto=urbit-record-crypto, *test
|%
++  with-public
  |=  [raw=* fake=? test=(trap tang)]
  ^-  tang
  =/  result
    %+  mock  [test %9 2 %0 1]
    |=  [ref=* desk=*]
    ^-  (unit (unit))
    ?:  ?=([%j @ %puby @ @ @ ~] desk)  ``raw
    ?:  ?=([%j @ %fake @ ~] desk)  ``fake
    ~
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-scry p.result] !!)
    %2  p.result
  ==
::
++  test-jael-verification-boundary
  =/  c  (pit:nu:cric:crypto 512 42 %c 123)
  =/  input=verification:cs  [[%urbit ~nec] 0v123 [2 (sigh:as:c 0v123)]]
  ;:  weld
    (with-public `[2 pub:ex:c] | |.((expect-eq !>(%valid) !>((verify:record-crypto ~zod ~2026.1.1 input)))))
    (with-public ~ | |.((expect-eq !>(%unavailable) !>((verify:record-crypto ~zod ~2026.1.1 input)))))
    (with-public ~ & |.((expect-eq !>(%unavailable) !>((verify:record-crypto ~zod ~2026.1.1 input)))))
  ==
::
++  test-both-cric-suites
  =/  b  (pit:nu:cric:crypto 512 42 %b ~)
  =/  c  (pit:nu:cric:crypto 512 42 %c 123)
  ;:  weld
    (expect-eq !>(%valid) !>((check:record-crypto ~nec 0v123 [1 (sigh:as:b 0v123)] `[1 pub:ex:b] |)))
    (expect-eq !>(%valid) !>((check:record-crypto ~nec 0v123 [2 (sigh:as:c 0v123)] `[2 pub:ex:c] |)))
    (expect-eq !>(%invalid) !>((check:record-crypto ~nec 0v124 [2 (sigh:as:c 0v123)] `[2 pub:ex:c] |)))
    (expect-eq !>(%invalid) !>((check:record-crypto ~nec 0v123 [2 (sigh:as:b 0v123)] `[2 pub:ex:c] |)))
  ==
::
++  test-missing-keys-and-unsupported-suite-are-unavailable
  =/  b  (pit:nu:cric:crypto 512 ~nec %b ~)
  ;:  weld
    (expect-eq !>(%unavailable) !>((check:record-crypto ~nec 0v123 [1 (sigh:as:b 0v123)] ~ |)))
    (expect-eq !>(%unavailable) !>((check:record-crypto ~nec 0v123 [1 (sigh:as:b 0v123)] `[3 pub:ex:b] |)))
    (expect-eq !>(%unavailable) !>((check:record-crypto ~nec 0v123 [2 (sigh:as:b 0v123)] ~ &)))
    (expect-eq !>(%valid) !>((check:record-crypto ~nec 0v123 [1 (sigh:as:b 0v123)] ~ &)))
    (expect-eq !>(%invalid) !>((check:record-crypto ~bud 0v123 [1 (sigh:as:b 0v123)] ~ &)))
  ==
::
++  test-public-key-normalization
  =/  public=pass  (fake-public:record-crypto ~nec)
  ;:  weld
    (expect-eq !>(`(unit [@ud pass])`[~ 1 public]) !>((normalize-public:record-crypto `public)))
    (expect-eq !>(`(unit [@ud pass])`[~ 2 public]) !>((normalize-public:record-crypto `[2 public])))
    (expect-eq !>(`(unit [@ud pass])`~) !>((normalize-public:record-crypto ~)))
    (expect-eq !>(`(unit [@ud pass])`~) !>((normalize-public:record-crypto [1 public])))
    (expect-eq !>(`(unit [@ud pass])`~) !>((normalize-public:record-crypto [~ [1 2] public])))
  ==
::
++  test-malformed-evidence-and-domains
  ;:  weld
    (expect-eq !>(%invalid) !>((check:record-crypto ~nec 0v123 ~ ~ |)))
    (expect-eq !>(%invalid) !>((check:record-crypto ~nec 0v123 [1 [2 3]] ~ |)))
    (expect-eq !>(%invalid) !>((check:record-crypto (bex 128) 0v123 [1 2] ~ |)))
    (expect-eq !>(%invalid) !>((check:record-crypto ~nec (bex 256) [1 2] ~ |)))
    (expect-eq !>(%invalid) !>((verify:record-crypto ~zod ~2026.1.1 [[%test 42] 0v123 [1 2]])))
  ==
--
