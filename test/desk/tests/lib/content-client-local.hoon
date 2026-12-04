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
++  test-expiry-renewal-and-explicit-removal
  =/  clock=bowl:gall  bowl
  =/  put  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] `~h1])
  =/  committed  (~(routing local [next.put bowl]) 0v1 [%committed 1])
  =/  done
    (~(routing local [next.committed bowl]) 0v1 [%replication 1 [%published [0x1 ~ ~ ~]]])
  =/  original=local-content  (~(got by local-content.next.done) content)
  =/  deadline=@da  (add now:bowl ~h1)
  ::  expiry is an advertising deadline, not a local-content ttl. test both
  ::  sides of the boundary and the exact instant without waiting on a timer.
  =/  reads=tang
    %-  zing
    %+  turn  `(list @da)`[(dec deadline) deadline (add deadline ~d1) ~]
    |=  time=@da
    =/  got  (~(request engine [next.done clock(now time)]) 0v2 [%get [%content content]])
    ;:  weld
      (expect-eq !>(next.done) !>(next.got))
      (expect-eq !>(`(list content-client-effect)`~[[%complete-1 0v2 [%get content [%noun 42] `locator.page.original]]]) !>(cards.got))
    ==
  =/  later=bowl:gall  clock(now (add deadline ~d1))
  =/  renewed  (~(begin local [next.done later]) 0v3 [%put [%noun 42] `~h2])
  =/  retained=local-content  (~(got by local-content.next.renewed) content)
  =/  call=local-operation  (~(got by local-operations.next.renewed) 0v3)
  =/  removed  (~(begin local [next.renewed later]) 0v4 [%remove content])
  =/  remote  (~(request engine [next.removed later]) 0v5 [%get [%content content]])
  =/  republished  (~(begin local [next.removed later]) 0v6 [%put [%noun 42] ~])
  =/  fresh=local-content  (~(got by local-content.next.republished) content)
  ;:  weld
    reads
    (expect-eq !>(deadline) !>(expires.original))
    (expect-eq !>(page.original) !>(page.retained))
    (expect-eq !>((add now.later ~h2)) !>(expires.retained))
    (expect-eq !>(`local-call`[%routing [%claim content expires.retained ~[locator.page.original]]]) !>(call.call))
    ::  renewal sends only the claim; it does not grow another page.
    (expect-eq !>(1) !>((lent cards.renewed)))
    (expect-eq !>(`(list content-client-effect)`~[[%pass /delete %tomb [%ud 1] spur.page.original] [%pass /delete %cull [%ud 1] spur.page.original]]) !>(cards.removed))
    (expect !>(?=(~ local-content.next.removed)))
    (expect !>(?=([[%pass *] [%pass *] ~] cards.remote)))
    (expect !>((~(has by active.next.remote) 0v5)))
    (expect !>(!=(spur.page.original spur.page.fresh)))
  ==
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
++  test-local-get-does-not-mutate-retained-content
  =/  put  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  got  (~(request engine [next.put bowl]) 0v2 [%get [%content content]])
  ;:  weld
    (expect-eq !>(next.put) !>(next.got))
    (expect-eq !>(1) !>((lent cards.got)))
  ==
::
++  test-schemes-share-page-but-remove-independently
  =/  first  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] `~h1])
  =/  second  (~(begin local [next.first bowl]) 0v2 [%scheme %groundwire [%put [%noun 42] `~h2]])
  =/  removed  (~(begin local [next.second bowl]) 0v3 [%remove content])
  =/  retained  (~(got by local-content.next.removed) content)
  =/  committed  (~(routing local [next.removed bowl]) 0v1 [%committed 1])
  =/  op  (~(got by local-operations.next.committed) 0v2)
  =/  last  (~(begin local [next.committed bowl]) 0v4 [%scheme %groundwire [%remove content]])
  ;:  weld
    (expect-eq !>(1) !>(~(wyt by schemes.retained)))
    (expect !>((~(has by schemes.retained) %groundwire)))
    (expect-eq !>((add now:bowl ~h2)) !>(expires.retained))
    (expect !>(?=(~ cards.second)))
    (expect !>(?=(~ cards.removed)))
    (expect !>(?=([%scheme %routing [%groundwire [%claim *]]] call.op)))
    (expect !>(?=(~ local-content.next.last)))
    (expect-eq !>(2) !>((lent cards.last)))
  ==
::
++  test-scheme-replication-before-commit-and-late-replies
  =/  put  (~(begin local [initial bowl]) 0v1 [%scheme %groundwire [%put [%noun 42] ~]])
  =/  early  (~(scheme-reply local [next.put bowl]) 0v1 [%replication 2 ~])
  =/  commit  (~(scheme-reply local [next.early bowl]) 0v1 [%committed 2])
  =/  late  (~(scheme-reply local [next.commit bowl]) 0v1 [%committed 2])
  ;:  weld
    (expect !>(?=(~ cards.early)))
    (expect-eq !>(`(list content-client-effect)`~[[%notify-1 0v1 [%put content 2]] [%complete-1 0v1 [%replication-scheme %groundwire 2 ~]]]) !>(cards.commit))
    (expect !>(?=(~ local-operations.next.commit)))
    (expect !>(?=(~ local-busy.next.commit)))
    (expect-eq !>(next.commit) !>(next.late))
    (expect !>(?=(~ cards.late)))
  ==
::
++  test-scheme-unavailable-does-not-fall-back
  =/  put  (~(begin local [initial bowl]) 0v1 [%scheme %groundwire [%put [%noun 42] ~]])
  =/  failed  (~(scheme-reply local [next.put bowl]) 0v1 [%failed %unavailable])
  =/  retry  (~(begin local [next.failed bowl]) 0v2 [%scheme %groundwire [%remove content]])
  =/  op  (~(got by local-operations.next.retry) 0v2)
  ;:  weld
    (expect-eq !>(`(list content-client-effect)`~[[%complete-1 0v1 [%failed %dependency-unavailable]]]) !>(cards.failed))
    (expect !>((~(has by local-content.next.failed) content)))
    (expect !>(?=(~ local-busy.next.failed)))
    (expect-eq !>(`local-call`[%scheme %routing [%groundwire [%release content]]]) !>(call.op))
  ==
::
++  test-scheme-topic-and-name-dispatch
  =/  name  (~(begin local [initial bowl]) 0v1 [%scheme %groundwire [%read-name %gemtext /index]])
  =/  topic  (~(begin local [next.name bowl]) 0v2 [%scheme %groundwire [%read-topic /foo]])
  =/  a  (~(got by local-operations.next.topic) 0v1)
  =/  b  (~(got by local-operations.next.topic) 0v2)
  =/  wrong  (~(routing local [next.topic bowl]) 0v1 [%name ~])
  =/  reply  (~(scheme-reply local [next.wrong bowl]) 0v1 [%name ~])
  ;:  weld
    (expect-eq !>(`local-call`[%scheme %routing [%groundwire [%read-name %gemtext /index]]]) !>(call.a))
    (expect-eq !>(`local-call`[%scheme %discovery [%groundwire [%read-topic /foo]]]) !>(call.b))
    (expect-eq !>(next.topic) !>(next.wrong))
    (expect-eq !>(`(list content-client-effect)`~[[%complete-1 0v1 [%name ~]]]) !>(cards.reply))
  ==
::
++  test-explicit-urbit-and-unknown-scheme
  =/  old  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  explicit  (~(begin local [initial bowl]) 0v1 [%scheme %urbit [%put [%noun 42] ~]])
  =/  invalid  (~(begin local [initial bowl]) 0v1 [%scheme %unknown [%put [%noun 42] ~]])
  ;:  weld
    (expect-eq !>(old) !>(explicit))
    (expect-eq !>(initial) !>(next.invalid))
    (expect-eq !>(`(list content-client-effect)`~[[%complete-1 0v1 [%failed %unsupported-scheme]]]) !>(cards.invalid))
  ==
::
++  test-shorter-renewal-updates-expiry
  =/  first  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] `~h2])
  =/  second  (~(begin local [next.first bowl]) 0v2 [%put [%noun 42] `~h1])
  (expect-eq !>((add now:bowl ~h1)) !>(expires:(~(got by local-content.next.second) content)))
::
++  test-new-page-after-remove
  =/  first  (~(begin local [initial bowl]) 0v1 [%put [%noun 42] ~])
  =/  removed  (~(begin local [next.first bowl]) 0v2 [%remove content])
  =/  second  (~(begin local [next.removed bowl]) 0v3 [%put [%noun 42] ~])
  =/  a=local-content  (~(got by local-content.next.first) content)
  =/  b=local-content  (~(got by local-content.next.second) content)
  (expect !>(!=(spur.page.a spur.page.b)))
--
