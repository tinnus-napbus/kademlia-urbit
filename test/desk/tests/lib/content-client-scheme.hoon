/-  *content-client
/+  engine=content-client-engine, streaming=content-client-stream, cr=content-routing, selection=content-client-records, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.1)
++  initial  initial:engine
++  content  (digest-cask:cr [%noun 42])
++  pointer
  ^-  record:sr
  [[%pointer [%groundwire ~nec] %gemtext /index 1 ~ [%content content]] 42]
++  provider
  ^-  record:sr
  [[%provider [%groundwire ~nec] content 1 ~2027.1.1 [%serve ~[[%scry ~nec /page]]]] 42]
++  result
  |=  action=action:engine
  ^-  content-client-result-1
  =/  effects=(list effect:engine)  cards.action
  |-
  ?>  ?=(^ effects)
  ?:  ?=(%complete-1 -.i.effects)  result.i.effects
  $(effects t.effects)
++  receive
  |=  [state=content-client-state lower=@uv values=(list record:sr)]
  (~(scheme-result engine [state bowl]) [/scheme/0v1/(scot %uv lower) [%done ~ ~ ~ values |]])
++  receive-provider
  |=  [state=content-client-state lower=@uv value=record:sr]
  ?>  ?=(%provider -.body.value)
  (~(update streaming [state bowl]) [/scheme/0v1/(scot %uv lower) value.body.value])
::
++  test-pointer-provider-scry-stays-in-scheme
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%get [%name ~nec %gemtext /index]]])
  =/  resolved  (receive next.start 0v1 ~[pointer])
  =/  expected=expectation:sa  [%providers %groundwire content]
  =/  stale  (receive next.resolved 0v1 ~[pointer])
  =/  nack  (~(agent-sign engine [next.stale bowl]) /lower/scheme/0v1/0v1 [%poke-ack `~])
  =/  found  (receive-provider next.nack 0v2 provider)
  =/  op  (~(got by active.next.found) 0v1)
  ;:  weld
    (expect !>(?=([%stream *] (~(got by active.next.resolved) 0v1))))
    (expect-eq !>(next.resolved) !>(next.stale))
    (expect-eq !>(next.resolved) !>(next.nack))
    (expect !>(?=(%stream -.op)))
    (expect-eq !>(2) !>((lent cards.found)))
  ==
::
++  test-resolve-only-does-not-fetch-content
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%resolve-name ~nec %gemtext /index]])
  =/  resolved  (receive next.start 0v1 ~[pointer])
  =/  deleted=record:sr  [[%pointer [%groundwire ~nec] %gemtext /index 2 ~ [%deleted ~]] 42]
  =/  nack  (~(agent-sign engine [next.start bowl]) /lower/scheme/0v1/0v1 [%poke-ack `~])
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%resolved [%content content]]) !>((result resolved)))
    (expect-eq !>(~) !>(active.next.resolved))
    (expect-eq !>(1) !>((lent cards.resolved)))
    (expect-eq !>(`content-client-result-1`[%failed %pointer-not-found]) !>((result (receive next.start 0v1 ~[deleted]))))
    (expect-eq !>(`content-client-result-1`[%failed %dependency-failed]) !>((result nack)))
  ==
::
++  test-direct-pointer-fallback-keeps-scheme-and-digest
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%get [%name ~nec %gemtext /index]]])
  =/  direct=record:sr  [[%pointer [%groundwire ~nec] %gemtext /index 1 ~ [%direct `content ~[[%scry ~nec /hint]]]] 42]
  =/  resolved  (receive next.start 0v1 ~[direct])
  =/  good  (~(arvo-sign engine [next.resolved bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] [%noun 42]])
  =/  missed  (~(arvo-sign engine [next.resolved bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] ~])
  =/  found  (receive-provider next.missed 0v2 provider)
  =/  late  (~(arvo-sign engine [next.found bowl]) /direct-scry/0v1 [%ames %sage [~nec /hint] [%noun 43]])
  =/  done  (~(arvo-sign engine [next.late bowl]) /stream-scry/0v1/0v2/1 [%ames %sage [~nec /page] [%noun 42]])
  ;:  weld
    (expect-eq !>(2) !>((lent cards.resolved)))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /hint]]) !>((result good)))
    (expect !>(?=([%stream *] (~(got by active.next.missed) 0v1))))
    (expect-eq !>(next.found) !>(next.late))
    (expect-eq !>(`content-client-result-1`[%get content [%noun 42] `[%scry ~nec /page]]) !>((result done)))
  ==
::
++  test-unavailable-and-truncated-do-not-fall-back
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%get [%content content]]])
  =/  failed  (~(scheme-result engine [next.start bowl]) [/scheme/0v1/0v1 [%failed %unavailable]])
  =/  truncated  (~(scheme-result engine [next.start bowl]) [/scheme/0v1/0v1 [%done ~ ~ ~ ~[provider] &]])
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%failed %dependency-unavailable]) !>((result failed)))
    (expect-eq !>(`content-client-result-1`[%failed %dependency-failed]) !>((result truncated)))
    (expect !>(?=(~ active.next.failed)))
    (expect !>(?=(~ active.next.truncated)))
  ==
::
++  test-provider-context-and-host-must-match
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%get [%content content]]])
  =/  wrong=record:sr  [[%provider [%urbit ~nec] content 1 ~2027.1.1 [%serve ~[[%scry ~nec /page]]]] 42]
  =/  foreign=record:sr  [[%provider [%groundwire ~nec] content 1 ~2027.1.1 [%serve ~[[%scry ~bud /page]]]] 42]
  =/  ignored  (receive-provider next.start 0v1 wrong)
  =/  unsupported  (receive-provider next.start 0v1 foreign)
  ;:  weld
    (expect-eq !>(next.start) !>(next.ignored))
    (expect-eq !>(`content-client-result-1`[%failed %provider-not-found]) !>((result (receive next.ignored 0v1 ~))))
    (expect-eq !>(`content-client-result-1`[%failed %unsupported-locator]) !>((result (receive next.unsupported 0v1 ~))))
  ==
::
++  test-pointer-conflict-and-tombstone
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%get [%name ~nec %gemtext /index]]])
  =/  conflict=record:sr  [[%pointer [%groundwire ~nec] %gemtext /index 1 ~ [%content 0v43]] 42]
  =/  deleted=record:sr  [[%pointer [%groundwire ~nec] %gemtext /index 2 ~ [%deleted ~]] 42]
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%failed %pointer-conflict]) !>((result (receive next.start 0v1 ~[pointer conflict]))))
    (expect-eq !>(`content-client-result-1`[%failed %pointer-not-found]) !>((result (receive next.start 0v1 ~[pointer deleted]))))
  ==
::
++  test-provider-conflicts-expiry-and-withdrawal
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%get [%content content]]])
  =/  conflict=record:sr  [[%provider [%groundwire ~nec] content 1 ~2027.1.1 [%serve ~[[%scry ~nec /different]]]] 42]
  =/  expired=record:sr  [[%provider [%groundwire ~nec] content 1 ~2026.1.1 [%serve ~[[%scry ~nec /page]]]] 42]
  =/  withdrawn=record:sr  [[%provider [%groundwire ~nec] content 2 ~2027.1.1 [%withdraw ~]] 42]
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%failed %provider-not-found]) !>((result (receive next.start 0v1 ~[provider conflict]))))
    (expect-eq !>(`content-client-result-1`[%failed %provider-not-found]) !>((result (receive next.start 0v1 ~[expired]))))
    (expect-eq !>(`content-client-result-1`[%failed %provider-not-found]) !>((result (receive next.start 0v1 ~[provider withdrawn]))))
  ==
::
++  test-selection-deduplicates-evidence-and-keeps-highest-revision
  =/  original=record:sr  pointer
  =/  refreshed=record:sr  [body.original 99]
  =/  selected  (select:selection ~[pointer refreshed])
  ;:  weld
    (expect-eq !>(1) !>((lent records.selected)))
    (expect !>(?=(~ conflicts.selected)))
  ==
::
++  test-search-retains-scheme-and-excludes-withdrawn-records
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%search /foo]])
  =/  live=record:sr  [[%catalog [%groundwire ~nec] /foo 1 ~2027.1.1 | [%gmi content 1]] 42]
  =/  dead=record:sr  [[%catalog [%groundwire ~bud] /foo 1 ~2027.1.1 & [%gmi content 1]] 42]
  =/  found  (receive next.start 0v1 ~[live dead])
  ;:  weld
    (expect-eq !>(`content-client-result-1`[%search-scheme %groundwire /foo ~[live] ~ ~ ~]) !>((result found)))
    (expect !>(?=(~ active.next.found)))
  ==
::
++  test-explicit-urbit-retains-old-get-and-search
  ;:  weld
    (expect-eq !>((~(request engine [initial bowl]) 0v1 [%get [%content content]])) !>((~(request engine [initial bowl]) 0v1 [%scheme %urbit [%get [%content content]]])))
    (expect-eq !>((~(request engine [initial bowl]) 0v1 [%search /foo])) !>((~(request engine [initial bowl]) 0v1 [%scheme %urbit [%search /foo]])))
  ==
::
++  test-newer-revision-clears-old-conflict
  =/  conflict=record:sr  [[%pointer [%groundwire ~nec] %gemtext /index 1 ~ [%content 0v43]] 42]
  =/  newer=record:sr  [[%pointer [%groundwire ~nec] %gemtext /index 2 ~ [%content content]] 42]
  =/  selected  (select:selection ~[pointer newer conflict])
  ;:  weld
    (expect-eq !>(`(list record:sr)`~[newer]) !>(records.selected))
    (expect !>(?=(~ conflicts.selected)))
  ==
::
++  test-direct-pointer-requires-digest
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%get [%name ~nec %gemtext /index]]])
  =/  unsafe=record:sr  [[%pointer [%groundwire ~nec] %gemtext /index 1 ~ [%direct ~ ~[[%scry ~bud /page]]]] 42]
  (expect-eq !>(`content-client-result-1`[%failed %unverifiable-direct]) !>((result (receive next.start 0v1 ~[unsafe]))))
::
++  test-search-edges-and-conflicts-remain-distinct
  =/  start  (~(request engine [initial bowl]) 0v1 [%scheme %groundwire [%search /foo]])
  =/  edge=record:sr  [[%edge [%groundwire ~nec] /foo %bar /foo/bar 1 ~2027.1.1 | [%gmi content 1]] 42]
  =/  live=record:sr  [[%catalog [%groundwire ~nec] /foo 1 ~2027.1.1 | [%gmi content 1]] 42]
  =/  other=record:sr  [[%catalog [%groundwire ~nec] /foo 1 ~2027.1.1 | [%gmi 0v43 1]] 42]
  =/  found  (result (receive next.start 0v1 ~[edge live other]))
  ?>  ?=(%search-scheme -.found)
  ;:  weld
    (expect-eq !>(`(list record:sr)`~[edge]) !>(records.found))
    (expect-eq !>(2) !>((lent conflicts.found)))
  ==
--
