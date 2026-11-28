/-  gr=groundwire-record, cs=content-scheme, sc=scheme-coordinator, pi=peer-introduction, gw=groundwire-introduction
/+  *test
/=  verifier  /app/groundwire-verifier
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %groundwire-verifier, now ~2026.11.25, eny `@uvJ`7)
++  initial
  ^-  agent:gall
  +:on-init:~(. verifier bowl)
++  request
  ^-  verifier-request:sc
  =/  key  (pit:nu:cric:crypto 512 42 %c 123)
  [0v17 3 ~2026.11.25..00.01.00 [[%groundwire ~marnec] 0v123 [%groundwire-1 [1 (sigh:as:key 0v123)] `(jam `bundle:gw`[%contact-bundle-1 ~marnec ~[[~marnec 42]] `~zod])]]]
++  started
  ^-  agent:gall
  +:(on-poke:initial %scheme-verifier-request-1 !>(request))
++  saved
  |=  app=agent:gall
  state:!<(state-v1:gr on-save:app)
++  with-world
  |=  [available=? test=(trap tang)]
  ^-  tang
  =/  key  (pit:nu:cric:crypto 512 42 %c 123)
  =/  result
    %+  mock  [test %9 2 %0 1]
    |=  [ref=* path=*]
    ^-  (unit (unit))
    ?:  ?=([%gu *] path)  ``available
    ?:  ?=([%j @ %puby @ @ @ ~] path)  ```[2 pub:ex:key]
    ~
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-scry p.result] !!)
    %2  p.result
  ==
++  terminal
  |=  [cards=(list card:agent:gall) verdict=verdict:cs]
  (expect !>((lien cards |=(card=card:agent:gall =(card `card:agent:gall`[%give %fact ~[/scheme/verify/v1/0v17/3] %scheme-verifier-result-1 !>(`verifier-result:sc`[0v17 3 verdict])])))))
++  reply
  |=  [app=agent:gall result=result:pi]
  (on-agent:app /peer-introduction/groundwire-introduction/groundwire-1/0v7/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v7 result])])
++  test-import-then-verify-and-cleanup
  %+  with-world  &
  |.
  =/  out  (reply started [%ready ~])
  ;:  weld
    (terminal -.out %valid)
    (expect-eq !>(~) !>(pending:(saved +.out)))
    (expect-eq !>(~) !>(pending.introductions:(saved +.out)))
  ==
++  own-request
  ^-  verifier-request:sc
  =/  req  request
  =/  proof  ;;(evidence:gr evidence.input.req)
  req(input input.req(publisher [%groundwire ~zod], evidence proof(bundle ~)))
++  test-own-publisher-verifies-without-import
  %+  with-world  |
  |.
  =/  app  initial
  =/  out  (on-poke:app %scheme-verifier-request-1 !>(own-request))
  ;:  weld
    (terminal -.out %valid)
    (expect-eq !>(1) !>((lent -.out)))
    (expect-eq !>((saved app)) !>((saved +.out)))
  ==
++  test-own-publisher-altered-message-is-invalid
  %+  with-world  |
  |.
  =/  req  own-request
  =/  out  (on-poke:initial %scheme-verifier-request-1 !>(req(input input.req(message 0v124))))
  ;:  weld
    (terminal -.out %invalid)
    (expect-eq !>(1) !>((lent -.out)))
  ==
++  test-own-publisher-with-bundle-verifies-without-import
  %+  with-world  |
  |.
  =/  req  own-request
  =/  proof  ;;(evidence:gr evidence.input.req)
  =/  bundle  (jam `bundle:gw`[%contact-bundle-1 ~zod ~[[~zod 42]] ~])
  =/  out  (on-poke:initial %scheme-verifier-request-1 !>(req(input input.req(evidence proof(bundle `bundle)))))
  ;:  weld
    (terminal -.out %valid)
    (expect-eq !>(1) !>((lent -.out)))
    (expect-eq !>((saved initial)) !>((saved +.out)))
  ==
++  test-own-publisher-malformed-evidence-is-invalid
  =/  req  own-request
  (terminal -:(on-poke:initial %scheme-verifier-request-1 !>(req(input input.req(evidence %bad)))) %invalid)
++  test-own-publisher-expired-request-is-unavailable
  =/  req  own-request
  (terminal -:(on-poke:initial %scheme-verifier-request-1 !>(req(deadline ~2026.11.24))) %unavailable)
++  test-own-publisher-missing-key-is-unavailable
  =/  outcome
    %+  mock
      :*  |.  (terminal -:(on-poke:initial %scheme-verifier-request-1 !>(own-request)) %unavailable)
          %9  2  %0  1
      ==
    |=  [ref=* path=*]
    ^-  (unit (unit))
    ?:  ?=([%j @ %puby @ @ @ ~] path)  ``~
    ~
  ?-  -.outcome
    %0  ;;(tang p.outcome)
    %1  ~|([%unexpected-scry p.outcome] !!)
    %2  p.outcome
  ==
++  test-introduction-failure-is-unavailable
  %+  with-world  &
  |.
  (terminal -:(reply started [%failed %invalid]) %unavailable)
++  test-missing-adapter-is-unavailable
  %+  with-world  |
  |.
  (terminal -:(on-poke:initial %scheme-verifier-request-1 !>(request)) %unavailable)
++  test-altered-signature-is-invalid-after-import
  %+  with-world  &
  |.
  =/  req  request
  =/  begun  (on-poke:initial %scheme-verifier-request-1 !>(req(input input.req(message 0v124))))
  (terminal -:(reply +.begun [%ready ~]) %invalid)
++  test-forged-adapter-wire-is-ignored
  %+  with-world  &
  |.
  =/  app  started
  =/  out  (on-agent:app /peer-introduction/other/groundwire-1/0v7/introduce [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v7 [%ready ~]])])
  (expect-eq !>((saved app)) !>((saved +.out)))
++  test-late-reply-does-not-reopen
  %+  with-world  &
  |.
  =/  out  (reply started [%failed %timeout])
  =/  late  (reply +.out [%ready ~])
  ;:  weld
    (expect-eq !>(~) !>(-.late))
    (expect-eq !>((saved +.out)) !>((saved +.late)))
  ==
++  test-timeout-notifies-and-cleans-up
  %+  with-world  &
  |.
  =/  host  bowl
  =/  app  ~(. started host(now ~2026.11.25..00.01.00))
  =/  out  (on-arvo:app /introduction-timeout/(scot %da ~2026.11.25..00.01.00) [%behn %wake ~])
  ;:  weld
    (terminal -.out %unavailable)
    (expect-eq !>(~) !>(pending:(saved +.out)))
  ==
++  test-renaming-adapter-cancels-old-work
  %+  with-world  &
  |.
  =/  out  (on-poke:started %groundwire-verifier-config-1 !>(%renamed))
  ;:  weld
    (terminal -.out %unavailable)
    (expect-eq !>(~) !>(pending:(saved +.out)))
  ==
++  test-reload-does-not-resend-import
  %+  with-world  &
  |.
  =/  app  started
  =/  out  (on-load:initial on-save:app)
  ;:  weld
    (expect-eq !>((saved app)) !>((saved +.out)))
    (expect !>(!(lien -.out |=(card=card:agent:gall ?=([%pass * %agent * %poke *] card)))))
  ==
++  test-duplicate-live-request-nacks
  %+  with-world  &
  |.
  (expect-fail |.((on-poke:started %scheme-verifier-request-1 !>(request))))
++  test-expired-request-is-unavailable
  =/  req  request
  (terminal -:(on-poke:initial %scheme-verifier-request-1 !>(req(deadline ~2026.11.24))) %unavailable)
++  test-ordinary-publisher-export-path
  %+  with-world  &
  |.
  =/  req  request
  =/  evidence  ;;(evidence:gr evidence.input.req)
  =/  out  (on-poke:initial %scheme-verifier-request-1 !>(req(input input.req(evidence evidence(bundle ~)))))
  =/  complete
    (on-agent:+.out /peer-introduction/groundwire-introduction/groundwire-1/0v7/export [%fact %peer-introduction-reply-1 !>(`reply:pi`[0v7 [%ordinary ~]])])
  (terminal -.complete %valid)
++  test-request-cap-is-bounded
  %+  with-world  &
  |.
  =/  app  initial
  =/  ids  (gulf 1 32)
  =.  app
    |-
    ?~  ids  app
    =/  req  request
    $(ids t.ids, app +:(on-poke:app %scheme-verifier-request-1 !>(req(id `@uv`i.ids))))
  =/  req  request
  =/  rejected  (on-poke:app %scheme-verifier-request-1 !>(req(id 0v100)))
  ;:  weld
    (expect-eq !>(32) !>(~(wyt by pending:(saved +.rejected))))
    (expect-eq !>((saved app)) !>((saved +.rejected)))
  ==
++  test-remote-cannot-request-or-watch
  =/  host  bowl
  =/  remote  ~(. initial host(src ~nec))
  ;:  weld
    (expect-fail |.((on-poke:remote %scheme-verifier-request-1 !>(request))))
    (expect-fail |.((on-watch:remote /scheme/verify/v1/0v17/3)))
    (expect-eq !>(~) !>((on-peek:remote /x/status)))
  ==
--
