/-  *content-client, *content-routing, cra=content-routing-agent
/-  cd=content-discovery, cda=content-discovery-agent
/+  cr=content-routing, kad=kademlia, engine=content-client-engine, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.1)
::
++  initial  initial:engine
++  content  (digest-cask:cr [%noun 42])
++  publication
  ^-  publication-result:cra
  [0x1 (~(put in *(set @ux)) 0x1) ~ ~]
::
++  result
  |=  action=action:engine
  ^-  content-client-result-1
  =/  effects=(list effect:engine)  cards.action
  |-
  ?>  ?=(^ effects)
  ?:  ?=(%complete-1 -.i.effects)  result.i.effects
  $(effects t.effects)
::
++  routing-command
  |=  effects=(list effect:engine)
  ^-  content-command:cra
  |-
  ?>  ?=(^ effects)
  =/  effect=effect:engine  i.effects
  ?:  ?=([%pass * %agent * %poke %content-routing-command *] effect)
    !<(content-command:cra +>+>+>.effect)
  $(effects t.effects)
::
++  test-initial-settings
  =/  settings=(unit (unit cage))
    (~(peek engine [initial bowl]) /x/settings)
  (expect-eq !>(config:initial) q:(need (need settings)))
::
++  test-urbit-resolve-only
  =/  started  (~(request engine [initial bowl]) 0v1 [%resolve-name ~nec %gemtext /index])
  =/  pointer=pointer  [[%gemtext /index 0x1 0x2 1 ~ [%content content]] [1 0x1]]
  =/  resolved
    (~(routing-result engine [next.started bowl]) [/get/pointer/0v1/0v1 [%pointer [%found pointer] ~ ~]])
  =/  deleted
    (~(routing-result engine [next.started bowl]) [/get/pointer/0v1/0v1 [%pointer [%found pointer(body body.pointer(target [%deleted ~]))] ~ ~]])
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%resolved [%content content]]) !>((result resolved)))
    (expect-eq !>(1) !>((lent cards.resolved)))
    (expect-eq !>(~) !>(active.next.resolved))
    (expect-eq !>(`content-client-result-1`[%failed %pointer-not-found]) !>((result deleted)))
  ==
::
++  test-search
  =/  started
    (~(request engine [initial bowl]) 0v1 [%search /software])
  =/  browse=browse-result:cda  [/software [~ ~ ~] ~ ~]
  =/  finished
    (~(discovery-result engine [next.started bowl]) [/search/0v1/0v1 [%topic browse]])
  ;:  weld
    (expect-eq !>(1) !>((lent cards.started)))
    (expect-eq !>(`content-client-result-1`[%search browse]) !>((result finished)))
  ==
::
++  test-rejected-requests
  =/  configured=content-client-state  %*(. initial config [~s1 ~d1 1])
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%failed %too-large]) !>((result (~(request engine [configured bowl]) 0v1 [%put [%noun 42] ~]))))
    (expect-eq !>(`content-client-result-1`[%failed %invalid]) !>((result (~(request engine [initial bowl]) 0v1 [%put [%noun 42] `~s0]))))
    (expect-eq !>(`content-client-result-1`[%failed %invalid]) !>((result (~(request engine [initial bowl]) 0v1 [%get [%name ~zod %demo ~]]))))
  ==
::
++  test-nack-and-late-reply
  =/  started
    (~(request engine [initial bowl]) 0v1 [%get [%content content]])
  =/  failed
    (~(agent-sign engine [next.started bowl]) /lower/content/0v1/0v1 [%poke-ack `~])
  =/  late
    (~(routing engine [next.failed bowl]) [/retrieve/providers/0v1/0v1 [%failed %invalid]])
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%failed %dependency-failed]) !>((result failed)))
    (expect-eq !>(next.failed) !>(next.late))
    (expect !>(?=(~ cards.late)))
  ==
::
++  test-scry-timeout
  =/  started
    (~(begin-scry engine [initial bowl]) bowl 0v1 content [%scry ~nec /example])
  =/  stale
    (~(arvo-sign engine [next.started bowl]) /scry-timeout/0v1/(scot %da now:bowl) [%behn %wake ~])
  =/  failed
    (~(arvo-sign engine [next.started bowl]) /scry-timeout/0v1/(scot %da (add now:bowl ~s30)) [%behn %wake ~])
  ;:  weld
    (expect-eq !>(next.started) !>(next.stale))
    (expect !>(?=(~ cards.stale)))
    (expect-eq !>(`content-client-result-1`[%failed %request-timeout]) !>((result failed)))
    (expect !>(?=(~ active.next.failed)))
  ==
::
++  test-scry-integrity-without-caching
  =/  started
    (~(begin-scry engine [initial bowl]) bowl 0v1 content [%scry ~nec /example])
  =/  good
    (~(arvo-sign engine [next.started bowl]) /scry/0v1 [%ames %sage [~nec /example] [%noun 42]])
  =/  bad
    (~(arvo-sign engine [next.started bowl]) /scry/0v1 [%ames %sage [~nec /example] [%noun 43]])
  =/  again
    (~(start-get engine [next.good bowl]) bowl 0v2 [%content content])
  =/  next-query=content-client-operation
    (~(got by active.next.again) 0v2)
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /example]]) !>((result good)))
    (expect !>(?=(~ local-content.next.good)))
    (expect-eq !>(1) !>((lent cards.again)))
    (expect !>(?=(%providers -.next-query)))
    (expect-eq !>(`content-client-result-1`[%failed %digest-mismatch]) !>((result bad)))
    (expect !>(?=(~ local-content.next.bad)))
  ==
::
++  test-scry-encoded-size-boundary
  =/  size=@ud  (met 3 (jam [%noun 42]))
  =/  configured=content-client-state
    %*(. initial config [~s30 ~d1 size])
  =/  started
    (~(begin-scry engine [configured bowl]) bowl 0v1 content [%scry ~nec /example])
  =/  good
    (~(arvo-sign engine [next.started bowl]) /scry/0v1 [%ames %sage [~nec /example] [%noun 42]])
  =/  limited=content-client-state  next.started
  =.  max-content-bytes.config.limited  (dec size)
  =/  large
    (~(arvo-sign engine [limited bowl]) /scry/0v1 [%ames %sage [~nec /example] [%noun 42]])
  =/  wrong-mark
    (~(arvo-sign engine [next.started bowl]) /scry/0v1 [%ames %sage [~nec /example] [%atom 42]])
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /example]]) !>((result good)))
    (expect-eq !>(`content-client-result-1`[%failed %remote-scry-too-large]) !>((result large)))
    (expect-eq !>(`content-client-result-1`[%failed %digest-mismatch]) !>((result wrong-mark)))
    (expect !>(?=(~ active.next.good)))
    (expect !>(?=(~ active.next.large)))
    (expect !>(?=(~ active.next.wrong-mark)))
  ==
::
++  test-direct-fetch-and-fallback
  =/  start  (~(request engine [initial bowl]) 0v1 [%get [%direct content ~[[%scry ~nec /hint]]]])
  =/  good  (~(arvo-sign engine [next.start bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] [%noun 42]])
  =/  bad  (~(arvo-sign engine [next.start bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] [%noun 43]])
  =/  empty  (~(arvo-sign engine [next.start bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] ~])
  =/  timeout  (~(arvo-sign engine [next.start bowl]) /direct-timeout/0v1/(scot %da (add now:bowl ~s30)) [%behn %wake ~])
  =/  late  (~(arvo-sign engine [next.bad bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] [%noun 42]])
  =/  small  next.start(config config.next.start(max-content-bytes 1))
  =/  large  (~(arvo-sign engine [small bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] [%noun 42]])
  ;:  weld
    (expect-eq !>(2) !>((lent cards.start)))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /hint]]) !>((result good)))
    (expect-eq !>(`content-client-operation`[%providers-except content [%scry ~nec /hint]]) !>((~(got by active.next.bad) 0v1)))
    (expect-eq !>(active.next.bad) !>(active.next.empty))
    (expect-eq !>(active.next.bad) !>(active.next.timeout))
    (expect-eq !>(active.next.bad) !>(active.next.large))
    (expect-eq !>(next.bad) !>(next.late))
    (expect-eq !>(~) !>(cards.late))
  ==
::
++  test-direct-fallback-skips-failed-source
  =/  start  (~(request engine [initial bowl]) 0v1 [%get [%direct content ~[[%scry ~nec /hint]]]])
  =/  missed  (~(arvo-sign engine [next.start bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] ~])
  =/  provider=provider
    [[content (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~nec) 1 ~2027.1.1 [%serve ~[[%scry ~nec /hint] [%scry ~nec /copy]]]] [1 0x1]]
  =/  found
    (~(routing-result engine [next.missed bowl]) [/retrieve/providers/0v1/0v1 [%providers [[~[provider] ~] ~ ~]]])
  =/  late  (~(arvo-sign engine [next.found bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] [%noun 42]])
  =/  done  (~(arvo-sign engine [next.late bowl]) /scry/0v1 [%ames %sage [~nec /copy] [%noun 42]])
  ;:  weld
    (expect-eq !>(next.found) !>(next.late))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /copy]]) !>((result done)))
  ==
--
