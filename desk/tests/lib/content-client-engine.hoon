/-  *content-client, *content-routing, cra=content-routing-agent
/-  cd=content-discovery, cda=content-discovery-agent
/+  cr=content-routing, engine=content-client-engine, *test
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
  ^-  content-client-result
  =/  effects=(list effect:engine)  cards.action
  |-
  ?>  ?=(^ effects)
  ?:  ?=(%complete -.i.effects)  result.i.effects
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
++  test-put-and-local-get
  =/  started
    (~(request engine [initial bowl]) 0v1 [%put [%noun 42] [~ ~] ~])
  =/  command  (routing-command cards.started)
  ?>  ?=(%request -.command)
  =/  finished
    (~(routing engine [next.started bowl]) [/put/provider/0v1/0v1 [%done `7 [%published publication]]])
  =/  got
    (~(request engine [next.finished bowl]) 0v2 [%get [%content content]])
  =/  status=local-publication  (~(got by publications.next.finished) content)
  ;:  weld
    (expect-eq !>(2) !>((lent cards.started)))
    (expect-eq !>(%example) !>(recipient.command))
    (expect-eq !>(/~/content-client/put/provider/0v1/0v1) !>(reply-path.command))
    (expect !>(?=(%claim -.request.command)))
    (expect !>(?=([%put *] (result finished))))
    (expect-eq !>(7) !>(revision.status))
    (expect !>(originated.status))
    (expect !>(?=(~ active.next.finished)))
    (expect-eq !>(`content-client-result`[%get content [%noun 42] `locator.status]) !>((result got)))
  ==
::
++  test-repeat-put-reuses-page
  =/  first
    (~(request engine [initial bowl]) 0v1 [%put [%noun 42] [~ ~] ~])
  =/  second
    (~(request engine [next.first bowl]) 0v2 [%put [%noun 42] [~ ~] ~])
  ;:  weld
    (expect-eq !>(1) !>((lent cards.second)))
    (expect-eq !>(1) !>(~(wyt by pages.next.second)))
  ==
::
++  test-pointer-policy-and-lifetime
  =/  options=publication-options
    [`[%demo /latest [%cas 4 5] `~h6] ~]
  =/  started
    (~(request engine [initial bowl]) 0v1 [%put [%noun 42] options ~])
  =/  commands=(list effect:engine)  cards.started
  ?>  ?=(^ commands)
  ?>  ?=(^ t.commands)
  =/  command  (routing-command t.t.commands)
  ?>  ?=(%request -.command)
  =/  invalid=publication-options
    [`[%demo /latest [%auto ~] `~s0] ~]
  =/  rejected
    (~(request engine [initial bowl]) 0v2 [%put [%noun 42] invalid ~])
  ;:  weld
    (expect-eq !>(`client-request:cra`[%pointer %demo /latest [%cas 4 5] `(add now:bowl ~h6) [%content content]]) !>(request.command))
    (expect-eq !>(`content-client-result`[%failed %invalid]) !>((result rejected)))
  ==
::
++  test-put-waits-for-all-legs
  =/  options=publication-options
    [`[%demo /latest [%auto ~] ~] `[/software %example 1 1]]
  =/  started
    (~(request engine [initial bowl]) 0v1 [%put [%noun 42] options ~])
  =/  pointer
    (~(routing engine [next.started bowl]) [/put/pointer/0v1/0v2 [%done `12 [%published publication]]])
  =/  provider
    (~(routing engine [next.pointer bowl]) [/put/provider/0v1/0v1 [%done `7 [%published publication]]])
  =/  advertised=advertisement-result:cda
    *advertisement-result:cda
  =.  records.advertised
    ~[[[%catalog 0x1] 0x1 (~(put in *(set @ux)) 0x1) ~ ~]]
  =/  finished
    (~(discovery-result engine [next.provider bowl]) [/put/topic/0v1/0v1 [%advertised advertised]])
  =/  value=content-client-result  (result finished)
  ?>  ?=(%put -.value)
  ;:  weld
    (expect-eq !>(4) !>((lent cards.started)))
    (expect !>(?=(~ cards.pointer)))
    (expect !>(?=(~ cards.provider)))
    (expect !>(?=(~ active.next.finished)))
    (expect-eq !>(`12) !>(pointer-revision.value.value))
    (expect-eq !>(7) !>(revision:(~(got by publications.next.finished) content)))
  ==
::
++  test-pin-and-unpin
  =/  cached=content-client-state
    %*(. initial values (~(put by values:initial) content [%noun 42]))
  =/  started
    (~(request engine [cached bowl]) 0v1 [%pin content ~])
  =/  finished
    (~(routing engine [next.started bowl]) [/pin/provider/0v1/0v1 [%done `9 [%published publication]]])
  =/  status=local-publication  (~(got by publications.next.finished) content)
  =/  unpinned
    (~(request engine [next.finished bowl]) 0v2 [%unpin content])
  =/  command  (routing-command cards.unpinned)
  ?>  ?=(%request -.command)
  =/  withdrawn
    (~(routing engine [next.unpinned bowl]) [/unpin/provider/0v2/0v2 [%done `10 [%published publication]]])
  ;:  weld
    (expect !>(pinned.status))
    (expect !>(!originated.status))
    (expect-eq !>((add now:bowl ~d1)) !>(expires.status))
    (expect-eq !>(9) !>(revision.status))
    (expect-eq !>(`client-request:cra`[%release content]) !>(request.command))
    (expect-eq !>(`content-client-result`[%unpin content]) !>((result withdrawn)))
    (expect !>(!pinned:(~(got by publications.next.withdrawn) content)))
  ==
::
++  test-delete-name
  =/  started
    (~(request engine [initial bowl]) 0v1 [%delete-name %demo /latest])
  =/  command  (routing-command cards.started)
  ?>  ?=(%request -.command)
  =/  finished
    (~(routing engine [next.started bowl]) [/delete-name/pointer/0v1/0v1 [%done `8 [%published publication]]])
  ;:  weld
    (expect-eq !>(`client-request:cra`[%pointer %demo /latest [%auto ~] ~ [%deleted ~]]) !>(request.command))
    (expect-eq !>(`content-client-result`[%delete-name %demo /latest 8 publication]) !>((result finished)))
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
    (expect-eq !>(`content-client-result`[%search browse]) !>((result finished)))
  ==
::
++  test-immediate-completion-is-an-effect
  =/  cached=content-client-state
    %*(. initial values (~(put by values:initial) content [%noun 42]))
  =/  finished
    (~(request engine [cached bowl]) 0v9 [%get [%content content]])
  ;:  weld
    (expect-eq !>(cached) !>(next.finished))
    (expect-eq !>(`(list effect:engine)`~[[%complete 0v9 [%get content [%noun 42] ~]]]) !>(cards.finished))
  ==
::
++  test-rejected-requests
  =/  configured=content-client-state  %*(. initial config [~s1 ~d1 1])
  ;:  weld
    (expect-eq !>(`content-client-result`[%failed %too-large]) !>((result (~(request engine [configured bowl]) 0v1 [%put [%noun 42] [~ ~] ~]))))
    (expect-eq !>(`content-client-result`[%failed %invalid]) !>((result (~(request engine [initial bowl]) 0v1 [%put [%noun 42] [~ ~] `~s0]))))
    (expect-eq !>(`content-client-result`[%failed %invalid]) !>((result (~(request engine [initial bowl]) 0v1 [%pin content `~s0]))))
    (expect-eq !>(`content-client-result`[%failed %invalid]) !>((result (~(request engine [initial bowl]) 0v1 [%get [%name ~zod %demo ~]]))))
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
    (expect-eq !>(`content-client-result`[%failed %dependency-failed]) !>((result failed)))
    (expect-eq !>(next.failed) !>(next.late))
    (expect !>(?=(~ cards.late)))
  ==
::
++  test-scry-timeout
  =/  started
    (~(begin-scry engine [initial bowl]) bowl 0v1 content [%scry ~nec /example] [%get ~])
  =/  stale
    (~(arvo-sign engine [next.started bowl]) /scry-timeout/0v1/(scot %da now:bowl) [%behn %wake ~])
  =/  failed
    (~(arvo-sign engine [next.started bowl]) /scry-timeout/0v1/(scot %da (add now:bowl ~s30)) [%behn %wake ~])
  ;:  weld
    (expect-eq !>(next.started) !>(next.stale))
    (expect !>(?=(~ cards.stale)))
    (expect-eq !>(`content-client-result`[%failed %request-timeout]) !>((result failed)))
    (expect !>(?=(~ active.next.failed)))
  ==
::
++  test-scry-integrity-and-cache
  =/  started
    (~(begin-scry engine [initial bowl]) bowl 0v1 content [%scry ~nec /example] [%get ~])
  =/  good
    (~(arvo-sign engine [next.started bowl]) /scry/0v1 [%ames %sage [~nec /example] [%noun 42]])
  =/  bad
    (~(arvo-sign engine [next.started bowl]) /scry/0v1 [%ames %sage [~nec /example] [%noun 43]])
  ;:  weld
    (expect-eq !>(`content-client-result`[%get content [%noun 42] `[%scry ~nec /example]]) !>((result good)))
    (expect-eq !>(`(cask)`[%noun 42]) !>((~(got by values.next.good) content)))
    (expect-eq !>(`content-client-result`[%failed %digest-mismatch]) !>((result bad)))
    (expect !>(?=(~ values.next.bad)))
  ==
--
