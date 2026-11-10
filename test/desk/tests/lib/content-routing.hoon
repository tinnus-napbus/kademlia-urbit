/-  *kademlia, *content-routing
/+  content-routing, *test
|%
::
++  pointer-key
  (pointer-key:content-routing %app 0x34 /item)
::
++  test-pointer-key-must-match-signed-name
  =/  record=pointer
    [[%app /item pointer-key 0x34 1 ~ [%content 0v42]] [1 0x1]]
  ;:  weld
    (expect !>((pointer-valid:content-routing ~2026.11.9 %app pointer-key 0x34 allow record)))
    (expect !>(!(pointer-valid:content-routing ~2026.11.9 %app pointer-key 0x34 allow record(key.body 0x12))))
    (expect !>(!(pointer-valid:content-routing ~2026.11.9 %app pointer-key 0x34 allow record(name.body /elsewhere))))
  ==
::
++  allow
  |=  [signer=node-id message=digest signature=*]
  ^-  ?
  &
::
++  deny
  |=  [signer=node-id message=digest signature=*]
  ^-  ?
  |
::
++  custom
  |=  address=*
  ^-  locator
  [%custom %test address]
::
++  test-cask-digest
  =/  a=(cask)  [%noun 42]
  =/  b=(cask)  [%json 42]
  =/  dig=digest  (digest-cask:content-routing a)
  ;:  weld
    (expect !>((digest-valid:content-routing dig)))
    (expect !>((verify-cask:content-routing dig a)))
    %+  expect-eq  !>(%.n)
    !>((verify-cask:content-routing dig b))
    (expect !>(!=((digest-cask:content-routing a) (digest-cask:content-routing b))))
    %+  expect-eq  !>(%.n)
    !>((digest-valid:content-routing (@uvI (pow 2 256))))
  ==
::
++  test-key-derivation
  =/  publisher=node-id  0x1234
  =/  a=key  (pointer-key:content-routing %app publisher ~[%name])
  =/  b=key  (pointer-key:content-routing %other publisher ~[%name])
  =/  c=key  (pointer-key:content-routing %app publisher ~[%name %child])
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  providers=key  (provider-key:content-routing dig)
  ;:  weld
    (expect !>((identity-valid:content-routing a)))
    (expect !>((identity-valid:content-routing providers)))
    (expect !>(!=(a b)))
    (expect !>(!=(a c)))
    (expect !>(!=(a providers)))
  ==
::
++  test-mutable-name-validation
  =/  sixteen=path
    ~[%a %b %c %d %e %f %g %h %i %j %k %l %m %n %o %p]
  =/  seventeen=path
    ~[%a %b %c %d %e %f %g %h %i %j %k %l %m %n %o %p %q]
  =/  long=@ta  (fil 3 65 'a')
  ;:  weld
    (expect !>((name-valid:content-routing ~[%packages %kademlia %latest])))
    (expect !>((name-valid:content-routing sixteen)))
    (expect !>(!(name-valid:content-routing ~)))
    (expect !>(!(name-valid:content-routing seventeen)))
    (expect !>(!(name-valid:content-routing ~[%packages %$ %latest])))
    (expect !>(!(name-valid:content-routing [long ~])))
  ==
::
++  test-locators
  =/  scry=locator  [%scry [~zod /g/x/1/example]]
  =/  application=locator  (custom [%cid 0x1234])
  =/  custom=locator  [%custom %ipfs [%cid 0x1234]]
  =/  wide=locator  [%scry [(@p (pow 2 128)) /foo]]
  ;:  weld
    (expect !>((locator-valid:content-routing scry)))
    (expect !>((locator-valid:content-routing application)))
    (expect !>((locator-valid:content-routing custom)))
    %+  expect-eq  !>(%.n)
    !>((locator-valid:content-routing `locator`[%custom %$ 0]))
    %+  expect-eq  !>(%.n)
    !>((locator-valid:content-routing wide))
    (expect !>((locators-valid:content-routing [scry application custom ~])))
    %+  expect-eq  !>(%.n)
    !>((locators-valid:content-routing ~))
  ==
::
++  test-targets
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  application=locator  (custom [%cid 0x1234])
  ;:  weld
    (expect !>((target-valid:content-routing `target`[%content dig])))
    (expect !>((target-valid:content-routing `target`[%direct ~ [application ~]])))
    (expect !>((target-valid:content-routing `target`[%direct `dig [application ~]])))
    %+  expect-eq  !>(%.n)
    !>((target-valid:content-routing `target`[%direct ~ ~]))
  ==
::
++  test-signing-domains
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  pointer-body=pointer-body  [%app /item pointer-key 0x34 1 ~ [%content dig]]
  =/  provider-body=provider-body
    [dig 0x34 1 ~2026.8.5 [%serve ~[(custom [%cid 0x1234])]]]
  ;:  weld
    (expect !>(!=((pointer-message:content-routing pointer-body) dig)))
    (expect !>(!=((provider-message:content-routing provider-body) dig)))
    %+  expect-eq  !>((pointer-message:content-routing pointer-body))
    !>((pointer-message:content-routing pointer-body))
  ==
::
++  test-pointer-selection
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  old=pointer  [[%app /item pointer-key 0x34 1 ~ [%content dig]] [1 0x1]]
  =/  newest=pointer  [[%app /item pointer-key 0x34 2 `~2026.8.5 [%content dig]] [1 0x2]]
  =/  wrong=pointer  [[%other /item pointer-key 0x34 9 ~ [%content dig]] [1 0x3]]
  ;:  weld
    %+  expect-eq  !>(`pointer-selection`[%found newest])
    !>((select-pointer:content-routing now %app pointer-key 0x34 allow [old wrong newest ~]))
    %+  expect-eq  !>(`pointer-selection`[%none ~])
    !>((select-pointer:content-routing now %app pointer-key 0x34 deny [newest ~]))
    (expect !>((pointer-valid:content-routing now %app pointer-key 0x34 allow newest)))
    %+  expect-eq  !>(%.n)
    !>((pointer-valid:content-routing ~2026.8.5 %app pointer-key 0x34 allow newest))
    (expect !>((pointer-valid:content-routing ~2100.1.1 %app pointer-key 0x34 allow old)))
  ==
::
++  test-pointer-conflict
  =/  now=@da  ~2026.8.4
  =/  a=digest  (digest-cask:content-routing `(cask)`[%noun 1])
  =/  b=digest  (digest-cask:content-routing `(cask)`[%noun 2])
  =/  one=pointer  [[%app /item pointer-key 0x34 7 ~ [%content a]] [1 0x1]]
  =/  duplicate=pointer  [[%app /item pointer-key 0x34 7 ~ [%content a]] [1 0x2]]
  =/  conflict=pointer  [[%app /item pointer-key 0x34 7 ~ [%content b]] [1 0x3]]
  ;:  weld
    %+  expect-eq  !>(`pointer-selection`[%found one])
    !>((select-pointer:content-routing now %app pointer-key 0x34 allow [duplicate one ~]))
    %+  expect-eq  !>(`pointer-selection`[%conflict 7])
    !>((select-pointer:content-routing now %app pointer-key 0x34 allow [one conflict ~]))
  ==
::
++  test-pointer-newer-revision-supersedes-conflict
  =/  now=@da  ~2026.8.4
  =/  a=digest  (digest-cask:content-routing `(cask)`[%noun 1])
  =/  b=digest  (digest-cask:content-routing `(cask)`[%noun 2])
  =/  old-a=pointer  [[%app /item pointer-key 0x34 7 ~ [%content a]] [1 0x3]]
  =/  old-b=pointer  [[%app /item pointer-key 0x34 7 ~ [%content b]] [1 0x2]]
  =/  newest=pointer  [[%app /item pointer-key 0x34 8 ~ [%content a]] [1 0x1]]
  =/  out=pointer-selection
    (select-pointer:content-routing now %app pointer-key 0x34 allow [old-a newest old-b ~])
  =/  reordered=pointer-selection
    (select-pointer:content-routing now %app pointer-key 0x34 allow [newest old-b old-a ~])
  ;:  weld
    %+  expect-eq  !>(`pointer-selection`[%found newest])
    !>(out)
    %+  expect-eq  !>(out)
    !>(reordered)
  ==
::
++  test-admitted-pointer-selection-rechecks-only-expiry
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  live=pointer  [[%app /item pointer-key 0x34 2 `~2026.8.5 [%content dig]] [1 0x2]]
  ;:  weld
    %+  expect-eq  !>(`pointer-selection`[%found live])
    !>((select-admitted-pointer:content-routing now [live ~]))
    %+  expect-eq  !>(`pointer-selection`[%none ~])
    !>((select-admitted-pointer:content-routing ~2026.8.5 [live ~]))
  ==
::
++  test-provider-selection
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  low=provider
    [[dig 0x20 1 ~2026.8.5 [%serve ~[(custom %old)]]] [1 0x1]]
  =/  high=provider
    [[dig 0x20 2 ~2026.8.6 [%serve ~[(custom %new)]]] [1 0x2]]
  =/  other=provider
    [[dig 0x10 1 ~2026.8.5 [%serve ~[[%custom %ipfs [%cid 42]]]]] [1 0x3]]
  =/  expired=provider
    [[dig 0x30 1 now [%serve ~[(custom %expired)]]] [1 0x4]]
  =/  out=provider-selection
    (select-providers:content-routing now dig allow [low other expired high ~])
  =/  reordered=provider-selection
    (select-providers:content-routing now dig allow [high expired other low ~])
  ;:  weld
    %+  expect-eq  !>(`providers`[other high ~])
    !>(records.out)
    %+  expect-eq  !>(records.out)
    !>(records.reordered)
    %+  expect-eq  !>(`(set node-id)`~)
    !>(conflicts.out)
  ==
::
++  test-admitted-provider-selection-rechecks-only-expiry
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  live=provider
    [[dig 0x20 2 ~2026.8.5 [%serve ~[(custom %live)]]] [1 0x2]]
  =/  expired=provider
    [[dig 0x10 1 now [%serve ~[(custom %expired)]]] [1 0x1]]
  =/  out=provider-selection
    (select-admitted-providers:content-routing now [expired live ~])
  ;:  weld
    %+  expect-eq  !>(`providers`[live ~])
    !>(records.out)
    %+  expect-eq  !>(`(set node-id)`~)
    !>(conflicts.out)
  ==
::
++  test-provider-conflict-isolated
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  a=provider
    [[dig 0x20 4 ~2026.8.6 [%serve ~[(custom %a)]]] [1 0x1]]
  =/  b=provider
    [[dig 0x20 4 ~2026.8.6 [%serve ~[(custom %b)]]] [1 0x2]]
  =/  good=provider
    [[dig 0x10 1 ~2026.8.5 [%serve ~[(custom %good)]]] [1 0x3]]
  =/  out=provider-selection
    (select-providers:content-routing now dig allow [a good b ~])
  ;:  weld
    %+  expect-eq  !>(`providers`[good ~])
    !>(records.out)
    (expect !>((~(has in conflicts.out) 0x20)))
    (expect !>(!(~(has in conflicts.out) 0x10)))
  ==
::
++  test-provider-newer-revision-supersedes-conflict
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  old-a=provider
    [[dig 0x20 4 ~2026.8.6 [%serve ~[(custom %old-a)]]] [1 0x3]]
  =/  old-b=provider
    [[dig 0x20 4 ~2026.8.6 [%serve ~[(custom %old-b)]]] [1 0x2]]
  =/  newest=provider
    [[dig 0x20 5 ~2026.8.7 [%serve ~[(custom %new)]]] [1 0x1]]
  =/  out=provider-selection
    (select-providers:content-routing now dig allow [old-a newest old-b ~])
  =/  reordered=provider-selection
    (select-providers:content-routing now dig allow [newest old-b old-a ~])
  ;:  weld
    %+  expect-eq  !>(`providers`[newest ~])
    !>(records.out)
    %+  expect-eq  !>(out)
    !>(reordered)
    %+  expect-eq  !>(`(set node-id)`~)
    !>(conflicts.out)
  ==
::
++  test-provider-withdrawal-and-restoration
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  served=provider
    [[dig 0x20 4 ~2026.8.7 [%serve ~[(custom %old)]]] [1 0x1]]
  =/  withdrawn=provider
    [[dig 0x20 5 ~2026.8.7 [%withdraw ~]] [1 0x2]]
  =/  restored=provider
    [[dig 0x20 6 ~2026.8.8 [%serve ~[(custom %new)]]] [1 0x3]]
  =/  hidden=provider-selection
    (select-providers:content-routing now dig allow [served withdrawn ~])
  =/  visible=provider-selection
    (select-providers:content-routing now dig allow [withdrawn restored served ~])
  ;:  weld
    %+  expect-eq  !>(`providers`~)
    !>(records.hidden)
    %+  expect-eq  !>(`providers`[restored ~])
    !>(records.visible)
  ==
::
++  test-pointer-deletion-wins-by-revision
  =/  now=@da  ~2026.8.4
  =/  dig=digest  (digest-cask:content-routing `(cask)`[%noun 42])
  =/  live=pointer  [[%app /item pointer-key 0x34 4 ~ [%content dig]] [1 0x1]]
  =/  deleted=pointer  [[%app /item pointer-key 0x34 5 ~ [%deleted ~]] [1 0x2]]
  %+  expect-eq  !>(`pointer-selection`[%found deleted])
  !>((select-pointer:content-routing now %app pointer-key 0x34 allow [live deleted ~]))
--
