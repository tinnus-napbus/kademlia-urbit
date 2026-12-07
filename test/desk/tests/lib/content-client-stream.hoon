/-  *content-client
/+  stream=content-client-stream, engine=content-client-engine, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.1)
++  content  (shax (jam [%noun 42]))
++  started  (~(start stream [initial:engine bowl]) 0v1 %groundwire content ~)
++  notice
  |=  [peer=@p revision=@ud source=path]
  ^-  provider-update:ss:ms
  [/scheme/0v1/0v1 [[%groundwire peer] content revision ~2027.1.1 [%serve ~[[%scry peer source]]]]]
++  found  (~(update stream [next:started bowl]) (notice ~nec 1 /page))
++  operation
  |=  state=content-client-state
  ^-  provider-stream
  =/  op  (~(got by active.state) 0v1)
  ?>  ?=(%stream -.op)
  value.op
++  result
  |=  action=content-client-action
  ^-  content-client-result-1
  =/  effects  cards.action
  |-
  ?>  ?=(^ effects)
  ?:  ?=(%complete-1 -.i.effects)  result.i.effects
  $(effects t.effects)
::
++  test-fetch-before-discovery-completion-and-cancel
  =/  op  (operation next:found)
  =/  completed
    (~(arvo stream [next:found bowl]) /stream-scry/0v1/0v1/1 [%ames %sage [~nec /page] [%noun 42]])
  =/  late  (~(update stream [next.completed bowl]) (notice ~bud 1 /page))
  ;:  weld
    (expect !>(!done.op))
    (expect !>(?=(^ flight.op)))
    (expect-eq !>(2) !>((lent cards:found)))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /page]]) !>((result completed)))
    (expect !>(?=(~ active.next.completed)))
    (expect !>((lien cards.completed |=(effect=content-client-effect ?=([%pass [%cancel %stream *] *] effect)))))
    (expect-eq !>(`content-client-action`[~ next.completed]) !>(late))
  ==
::
++  test-retries-sequentially-and-fences-old-flight
  =/  queued  (~(update stream [next:found bowl]) (notice ~bud 1 /copy))
  =/  failed
    (~(arvo stream [next.queued bowl]) /stream-scry/0v1/0v1/1 [%ames %sage [~nec /page] [%noun 43]])
  =/  late
    (~(arvo stream [next.failed bowl]) /stream-scry/0v1/0v1/1 [%ames %sage [~nec /page] [%noun 42]])
  =/  finished  (~(done stream [next.late bowl]) 0v1 0v1 [%done ~ ~ ~ ~ |])
  =/  completed
    (~(arvo stream [next.finished bowl]) /stream-scry/0v1/0v1/2 [%ames %sage [~bud /copy] [%noun 42]])
  ;:  weld
    (expect-eq !>(~) !>(cards.queued))
    (expect-eq !>(1) !>((lent candidates:(operation next.queued))))
    (expect-eq !>(2) !>(attempts:(operation next.failed)))
    (expect-eq !>(`content-client-action`[~ next.failed]) !>(late))
    (expect !>(done:(operation next.finished)))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~bud /copy]]) !>((result completed)))
  ==
::
++  test-discovery-failure-does-not-discard-active-fetch
  =/  stopped  (~(done stream [next:found bowl]) 0v1 0v1 [%failed %timeout])
  =/  good
    (~(arvo stream [next.stopped bowl]) /stream-scry/0v1/0v1/1 [%ames %sage [~nec /page] [%noun 42]])
  =/  bad
    (~(arvo stream [next.stopped bowl]) /stream-scry/0v1/0v1/1 [%ames %sage [~nec /page] ~])
  =/  op  (operation next.stopped)
  ;:  weld
    (expect !>(?=(^ flight.op)))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /page]]) !>((result good)))
    (expect-eq !>(`content-client-result-1`[%failed %remote-scry-empty]) !>((result bad)))
  ==
::
++  test-failed-local-hint-waits-for-network-provider
  =/  failed
    (~(arvo stream [next:found bowl]) /stream-scry/0v1/0v1/1 [%ames %sage [~nec /page] ~])
  =/  arrived  (~(update stream [next.failed bowl]) (notice ~bud 1 /copy))
  =/  completed
    (~(arvo stream [next.arrived bowl]) /stream-scry/0v1/0v1/2 [%ames %sage [~bud /copy] [%noun 42]])
  ;:  weld
    (expect !>(!done:(operation next.failed)))
    (expect-eq !>(~) !>(flight:(operation next.failed)))
    (expect-eq !>(2) !>(attempts:(operation next.arrived)))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~bud /copy]]) !>((result completed)))
  ==
::
++  test-revisions-conflicts-and-withdrawal
  =/  queued  (~(update stream [next:found bowl]) (notice ~bud 2 /copy))
  =/  stale  (~(update stream [next.queued bowl]) (notice ~bud 1 /old))
  =/  conflict  (~(update stream [next.stale bowl]) (notice ~bud 2 /other))
  =/  fresh  (~(update stream [next.conflict bowl]) (notice ~bud 3 /new))
  =/  withdrawn
    (~(update stream [next.fresh bowl]) [/scheme/0v1/0v1 [[%groundwire ~bud] content 4 ~2027.1.1 [%withdraw ~]]])
  ;:  weld
    (expect-eq !>(next.queued) !>(next.stale))
    (expect-eq !>(~) !>(candidates:(operation next.conflict)))
    (expect-eq !>(1) !>((lent candidates:(operation next.fresh))))
    (expect-eq !>(~) !>(candidates:(operation next.withdrawn)))
    (expect-eq !>(0) !>(queued-bytes:(operation next.withdrawn)))
  ==
::
++  test-timeouts-and-late-generation
  =/  notice  (notice ~nec 1 /page)
  =/  stale  (~(update stream [next:started bowl]) notice(reply-path /scheme/0v1/0v2))
  =/  timed
    (~(arvo stream [next:started bowl]) /stream-discovery/0v1/0v1/(scot %da (add now:bowl ~s30)) [%behn %wake ~])
  =/  waiting
    (~(arvo stream [next:found bowl]) /stream-flight/0v1/0v1/1/(scot %da (add now:bowl ~s30)) [%behn %wake ~])
  =/  ended  (~(done stream [next.waiting bowl]) 0v1 0v1 [%done ~ ~ ~ ~ |])
  ;:  weld
    (expect-eq !>(next:started) !>(next.stale))
    (expect-eq !>(`content-client-result-1`[%failed %request-timeout]) !>((result timed)))
    (expect-eq !>(~) !>(flight:(operation next.waiting)))
    (expect-eq !>(`content-client-result-1`[%failed %request-timeout]) !>((result ended)))
  ==
::
++  test-queue-and-attempt-bounds
  =/  queued
    =/  action  found
    =/  n=@ud  1
    |-
    ?:  =(n 80)  action
    $(n +(n), action (~(update stream [next.action bowl]) (notice `@p`n 1 /page)))
  =/  op  (operation next.queued)
  =/  exhausted  (~(pump stream [next.queued bowl]) 0v1 op(flight ~, attempts 16))
  ;:  weld
    (expect-eq !>(16) !>((lent candidates.op)))
    (expect-eq !>(64) !>(~(wyt by heads.op)))
    (expect !>((lte queued-bytes.op 65.536)))
    (expect !>(?=(~ active.next.exhausted)))
  ==
--
