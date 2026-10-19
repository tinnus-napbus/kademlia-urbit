/-  *content-client
/+  local=content-client-local, engine=content-client-engine, cr=content-routing, *test
|%
++  bowl
  ^-  bowl:gall
  %*  .  *bowl:gall
    our  ~zod
    src  ~zod
    dap  %example
    now  ~2026.10.20
  ==
::
++  initial  initial:engine
::
++  content  (digest-cask:cr [%noun 42])
::
++  test-put-retains-on-nack-and-remove-retries-when-absent
  =/  put  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  failed  (~(nack local [next.put bowl]) 0v1)
  =/  removed  (~(begin local [next.failed bowl]) 0v2 [%remove content])
  =/  rejected  (~(nack local [next.removed bowl]) 0v2)
  =/  retry  (~(begin local [next.rejected bowl]) 0v3 [%remove content])
  ;:  weld
    (expect !>((~(has by local-content.next.failed) content)))
    (expect !>(?=(~ local-content.next.removed)))
    (expect-eq !>(3) !>((lent cards.removed)))
    (expect-eq !>(1) !>((lent cards.retry)))
    (expect-eq !>(`(list content-client-effect)`~[[%complete-1 0v1 [%failed %dependency-failed]]]) !>(cards.failed))
    (expect !>(?=(~ local-operations.next.rejected)))
  ==
::
++  test-repeat-put-reuses-page-and-updates-lifetime
  =/  first  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] `~h1])
  =/  second  (~(begin local [next.first bowl]) 0v2 [%put [%noun 42] `~h2])
  =/  value=local-content  (~(got by local-content.next.second) content)
  =/  committed  (~(routing local [next.second bowl]) 0v1 [%committed 1])
  =/  sent=local-operation  (~(got by local-operations.next.committed) 0v2)
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by local-content.next.second)))
    (expect-eq !>((add now:bowl ~h2)) !>(expires.value))
    (expect !>(?=(~ cards.second)))
    (expect-eq !>(2) !>((lent cards.committed)))
    (expect-eq !>(%sent) !>(stage.sent))
    (expect-eq !>(`0v2) !>((~(get by local-busy.next.committed) content)))
  ==
::
++  test-remove-is-immediate-even-behind-pending-claim
  =/  put  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  removed  (~(begin local [next.put bowl]) 0v2 [%remove content])
  =/  committed  (~(routing local [next.removed bowl]) 0v1 [%committed 1])
  =/  sent=local-operation  (~(got by local-operations.next.committed) 0v2)
  ;:  weld
    (expect !>(?=(~ local-content.next.removed)))
    (expect-eq !>(2) !>((lent cards.removed)))
    (expect !>(?=(~ local-content.next.committed)))
    (expect-eq !>(`local-call`[%routing [%release content]]) !>(call.sent))
  ==
::
++  test-replication-before-commit-and-late-nack
  =/  put  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  replicated
    (~(routing local [next.put bowl]) 0v1 [%replication 1 [%published [0x1 ~ ~ ~]]])
  =/  committed  (~(routing local [next.replicated bowl]) 0v1 [%committed 1])
  =/  stale  (~(nack local [next.committed bowl]) 0v1)
  ;:  weld
    (expect !>(?=(~ cards.replicated)))
    (expect-eq !>(`(list content-client-effect)`~[[%notify-1 0v1 [%put content 1]] [%complete-1 0v1 [%replication-routing 1 [%published [0x1 ~ ~ ~]]]]]) !>(cards.committed))
    (expect !>(?=(~ local-operations.next.committed)))
    (expect !>(?=(~ local-busy.next.committed)))
    (expect-eq !>(next.committed) !>(next.stale))
    (expect !>(?=(~ cards.stale)))
  ==
::
++  test-commit-releases-gate-before-replication
  =/  first  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  second  (~(begin local [next.first bowl]) 0v2 [%remove content])
  =/  committed  (~(routing local [next.second bowl]) 0v1 [%committed 1])
  =/  stale  (~(nack local [next.committed bowl]) 0v1)
  =/  replicated
    (~(routing local [next.stale bowl]) 0v1 [%replication 1 [%published [0x1 ~ ~ ~]]])
  ;:  weld
    (expect-eq !>(next.committed) !>(next.stale))
    (expect-eq !>(`0v2) !>((~(get by local-busy.next.replicated) content)))
    (expect !>((~(has by local-operations.next.replicated) 0v2)))
    (expect !>(!(~(has by local-operations.next.replicated) 0v1)))
  ==
::
++  test-independent-digests-and-metadata
  =/  first  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  second  (~(begin local [next.first bowl]) 0v2 [%put [%noun 43] ~])
  =/  name  (~(begin local [next.second bowl]) 0v3 [%delete-name %example /test [%cas 2]])
  =/  conflict  (~(routing local [next.name bowl]) 0v3 [%revision-conflict 3])
  ;:  weld
    (expect-eq !>(2) !>(~(wyt by local-busy.next.second)))
    (expect-eq !>(2) !>((lent cards.second)))
    (expect-eq !>(1) !>((lent cards.name)))
    (expect-eq !>(`(list content-client-effect)`~[[%complete-1 0v3 [%revision-conflict 3]]]) !>(cards.conflict))
    (expect-eq !>(2) !>(~(wyt by local-operations.next.conflict)))
  ==
::
++  test-local-get-and-reload-do-not-cache-or-replay
  =/  put  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  got  (~(request engine [next.put bowl]) 0v2 [%get [%content content]])
  =/  loaded  ~(reload engine [next.got bowl])
  ;:  weld
    (expect-eq !>(next.put) !>(next.got))
    (expect-eq !>(next.put) !>(next.loaded))
    (expect !>(?=(~ cards.loaded)))
    (expect-eq !>(1) !>((lent cards.got)))
  ==
::
++  test-new-page-after-remove
  =/  first  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  removed  (~(begin local [next.first bowl]) 0v2 [%remove content])
  =/  second  (~(begin local [next.removed bowl]) 0v3 [%put [%noun 42] ~])
  =/  a=local-content  (~(got by local-content.next.first) content)
  =/  b=local-content  (~(got by local-content.next.second) content)
  (expect !>(!=(spur.page.a spur.page.b)))
--
