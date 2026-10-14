/-  *content-client
/+  engine=content-client-engine, driver=content-client-publications, cr=content-routing, kad=kademlia, *test
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.11)
++  initial  initial:engine
++  content  (digest-cask:cr [%noun 42])
::
++  reserve-all
  |=  [state=content-client-state conflict=(unit @tas)]
  ^-  content-client-action
  =/  tasks=(list [p=@ud q=publication-task])  ~(tap by tasks.state)
  =/  cards=(list content-client-effect)  ~
  |-
  ?~  tasks  [cards state]
  =/  id=@ud  p.i.tasks
  =/  task=publication-task  q.i.tasks
  ?.  &(=(%reserve role.task) =(%sent status.task))  $(tasks t.tasks)
  =/  reply=ownership-notice
    [/publication/(scot %ud id) [[%example publication.task] generation.task] ?:(=(`app.task conflict) `%conflict ~)]
  =/  action=content-client-action  (~(ownership engine [state bowl]) reply)
  $(tasks t.tasks, state next.action, cards (weld cards.action cards))
::
++  complete-all
  |=  state=content-client-state
  ^-  content-client-action
  =/  tasks=(list [p=@ud q=publication-task])  ~(tap by tasks.state)
  =/  cards=(list content-client-effect)  ~
  |-
  ?~  tasks  [cards state]
  =/  task=publication-task  q.i.tasks
  ?.  ?=(?(%publish %retire) role.task)  $(tasks t.tasks)
  =/  action=content-client-action
    (~(write-reply driver [state bowl]) p.i.tasks & &)
  $(tasks t.tasks, state next.action, cards (weld cards.action cards))
::
++  controls
  |=  [state=content-client-state role=?(%release %retire-reserve)]
  ^-  content-client-action
  =/  tasks=(list [p=@ud q=publication-task])  ~(tap by tasks.state)
  =/  cards=(list content-client-effect)  ~
  |-
  ?~  tasks  [cards state]
  =/  task=publication-task  q.i.tasks
  ?.  &(=(role role.task) =(%sent status.task))  $(tasks t.tasks)
  =/  action=content-client-action
    %-  ~(ownership engine [state bowl])
    [/publication/(scot %ud p.i.tasks) [[%example publication.task] generation.task] ~]
  $(tasks t.tasks, state next.action, cards (weld cards.action cards))
::
++  stages
  |=  effects=(list content-client-effect)
  ^-  (list publication-progress-stage)
  ?~  effects  ~
  =/  effect=content-client-effect  i.effects
  ?.  ?=(?(%notify %complete) -.effect)  $(effects t.effects)
  ?.  ?=(%publication -.result.effect)  $(effects t.effects)
  [stage.value.result.effect $(effects t.effects)]
::
++  created
  ^-  content-client-action
  =/  started=content-client-action
    (~(request engine [initial bowl]) 0v1 [%create [%noun 42] [~ ~ ~]])
  (reserve-all next.started ~)
::
++  test-reserve-before-local-commit
  =/  started=content-client-action
    (~(request engine [initial bowl]) 0v1 [%create [%noun 42] [~ ~ ~]])
  =/  reserved=content-client-action  (reserve-all next.started ~)
  =/  handed=content-client-action
    (~(routing engine [next.reserved bowl]) [/publication/3 [%accepted `1]])
  =/  finished=content-client-action
    (~(routing engine [next.handed bowl]) [/publication/3 [%done `1 [%published 0x1 (silt ~[0x1]) ~ ~]]])
  ;:  weld
    (expect-eq !>(`(list publication-progress-stage)`~[%accepted]) !>((stages cards.started)))
    (expect !>(?=(~ values.ledger.next.started)))
    (expect !>(?=(~ pages.next.started)))
    (expect-eq !>(2) !>(~(wyt by tasks.next.started)))
    (expect !>((~(has by values.ledger.next.reserved) content)))
    (expect-eq !>(`(list publication-progress-stage)`~[%committed]) !>((stages cards.reserved)))
    (expect-eq !>(`(list publication-progress-stage)`~[%handed-off]) !>((stages cards.handed)))
    (expect-eq !>(`(list publication-progress-stage)`~[%replicated]) !>((stages cards.finished)))
    (expect !>(?=(~ sessions.next.finished)))
    (expect !>(?=(~ tasks.next.finished)))
  ==
::
++  test-supersession-fences-old-responses
  =/  first=content-client-action
    (~(request engine [initial bowl]) 0v1 [%create [%noun 42] [~ ~ ~]])
  =/  second=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%update 0v1 [%noun 43] [~ ~ ~]])
  =/  late=content-client-action
    (~(ownership engine [next.second bowl]) [/publication/1 [[%example 0v1] 1] ~])
  =/  completed=content-client-action  (reserve-all next.late ~)
  ;:  weld
    (expect-eq !>(`(list publication-progress-stage)`~[%superseded %accepted]) !>((stages cards.second)))
    (expect-eq !>(next.second) !>(next.late))
    (expect !>(!(~(has by values.ledger.next.completed) content)))
    (expect !>((~(has by values.ledger.next.completed) (digest-cask:cr [%noun 43]))))
  ==
::
++  test-delete-and-unpublish
  =/  first=content-client-action  created
  =/  removed=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%remove 0v1 %delete])
  =/  kept=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%remove 0v1 %unpublish])
  =/  reserved=content-client-action  (reserve-all next.removed ~)
  =/  finished=content-client-action  (complete-all next.reserved)
  ;:  weld
    (expect !>(?=(~ values.ledger.next.removed)))
    (expect !>(?=(~ pages.next.removed)))
    (expect !>((~(has by values.ledger.next.kept) content)))
    (expect-eq !>(pages.next.first) !>(pages.next.kept))
    (expect-eq !>(`(list publication-progress-stage)`~[%handed-off %deleted]) !>((stages cards.finished)))
    (expect !>((lien cards.removed |=(effect=content-client-effect ?=([%pass * %tomb * *] effect)))))
    (expect !>((lien cards.removed |=(effect=content-client-effect ?=([%pass * %cull * *] effect)))))
  ==
::
++  test-shared-cask-last-reference
  =/  first=content-client-action  created
  =/  second=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%create [%noun 42] [~ ~ ~]])
  =.  second  (reserve-all next.second ~)
  =/  removed=content-client-action
    (~(request engine [next.second bowl]) 0v3 [%remove 0v1 %delete])
  =/  page=published-page  (~(got by pages.next.second) content)
  ;:  weld
    (expect !>((~(has by values.ledger.next.removed) content)))
    (expect-eq !>(`page) !>((~(get by pages.next.removed) content)))
    (expect !>(!(lien cards.second |=(effect=content-client-effect ?=([%pass * %grow * *] effect)))))
    (expect !>(!(lien cards.removed |=(effect=content-client-effect ?=([%pass * %tomb * *] effect)))))
  ==
::
++  test-local-handoff-nack-retries-and-load-replays
  =/  first=content-client-action  created
  =/  rejected=content-client-action
    (~(agent-sign engine [next.first bowl]) /publication/3 [%poke-ack `~])
  =/  late=bowl:gall  bowl
  =.  now.late  (add now.late ~s5)
  =/  retry=content-client-action
    (~(arvo-sign engine [next.rejected late]) /publication-wake/(scot %da now.late) [%behn %wake ~])
  =/  reloaded=content-client-action  ~(reload engine [next.retry late])
  =/  before=publication-task  (~(got by tasks.next.first) 3)
  =/  after=publication-task  (~(got by tasks.next.retry) 3)
  ;:  weld
    (expect-eq !>(`now.late) !>(wake.next.rejected))
    (expect-eq !>(call.before) !>(call.after))
    (expect-eq !>(%sent) !>(status.after))
    (expect !>((lien cards.retry |=(effect=content-client-effect ?=([%pass * %agent * %poke %publication-routing-1 *] effect)))))
    (expect !>((lien cards.reloaded |=(effect=content-client-effect ?=([%pass * %agent * %poke %publication-routing-1 *] effect)))))
  ==
::
++  test-reservation-conflict-rolls-back-without-new-content
  =/  first=content-client-action  created
  =/  staged=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%update 0v1 [%noun 43] [~ `[%example /new ~] `[/new %gmi 1]]])
  =/  failed=content-client-action  (reserve-all next.staged `%content-discovery)
  =/  entry=publication:pub  (~(got by entries.ledger.next.failed) 0v1)
  ;:  weld
    (expect !>((~(has by values.ledger.next.failed) content)))
    (expect !>(!(~(has by values.ledger.next.failed) (digest-cask:cr [%noun 43]))))
    (expect-eq !>(`content) !>(retained.entry))
    (expect-eq !>(2) !>(~(wyt in (~(got by abandoned.ledger.next.failed) [0v1 2]))))
    (expect !>((lien cards.failed |=(effect=content-client-effect ?=([%pass * %agent * %poke %publication-control-1 *] effect)))))
  ==
::
++  test-local-get-and-new-page-after-deletion
  =/  first=content-client-action  created
  =/  got=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%get [%content content]])
  =/  removed=content-client-action
    (~(request engine [next.first bowl]) 0v3 [%remove 0v1 %delete])
  =/  staged=content-client-action
    (~(request engine [next.removed bowl]) 0v4 [%update 0v1 [%noun 42] [~ ~ ~]])
  =/  republished=content-client-action  (reserve-all next.staged ~)
  ;:  weld
    (expect !>((lien cards.got |=(effect=content-client-effect ?=([%complete * [%get *]] effect)))))
    (expect !>(!=(pages.next.first pages.next.republished)))
    (expect !>((lien cards.republished |=(effect=content-client-effect ?=([%pass * %grow * *] effect)))))
  ==
::
++  test-names-topics-and-withdrawals-use-owned-commands
  =/  first=content-client-action
    (~(request engine [initial bowl]) 0v1 [%create [%noun 42] [~ `[%demo /latest `~h1] `[/software %gmi 1]]])
  =.  first  (reserve-all next.first ~)
  =/  publish=(list publication-task)  ~(val by tasks.next.first)
  =/  finished=content-client-action  (complete-all next.first)
  =/  removed=content-client-action
    (~(request engine [next.finished bowl]) 0v2 [%remove 0v1 %delete])
  =.  removed  (reserve-all next.removed ~)
  =.  removed  (controls next.removed %retire-reserve)
  =/  retired=(list publication-task)  ~(val by tasks.next.removed)
  =/  complete=content-client-action  (complete-all next.removed)
  =/  entry=publication:pub  (~(got by entries.ledger.next.complete) 0v1)
  ;:  weld
    (expect !>((lien publish |=(task=publication-task ?=([%routing [%pointer %demo * [%auto ~] ^ [%content *]]] call.task)))))
    (expect !>((lien publish |=(task=publication-task ?=([%discovery [%advertise * %gmi * @ ~ *]] call.task)))))
    (expect !>((lien retired |=(task=publication-task ?=([%routing [%pointer %demo * [%auto ~] ~ [%deleted ~]]] call.task)))))
    (expect !>((lien retired |=(task=publication-task =([%discovery [%withdraw /software]] call.task)))))
    (expect !>(?=(~ inventory.entry)))
    (expect !>(?=(~ tasks.next.complete)))
    (expect !>(?=(~ sessions.next.complete)))
  ==
::
++  test-conflict-restores-old-replication-under-new-epoch
  =/  first=content-client-action  created
  =/  staged=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%update 0v1 [%noun 43] [~ `[%demo /new ~] `[/software %gmi 1]]])
  =/  failed=content-client-action  (reserve-all next.staged `%content-discovery)
  =/  rolled=content-client-action  (controls next.failed %release)
  =/  restored=content-client-action  (reserve-all next.rolled ~)
  =/  session=publication-session  (~(got by sessions.next.restored) 0v1)
  =/  entry=publication:pub  (~(got by entries.ledger.next.restored) 0v1)
  ;:  weld
    (expect-eq !>(`(list publication-progress-stage)`~[%failed]) !>((stages cards.rolled)))
    (expect-eq !>(3) !>(generation.entry))
    (expect !>(?=(~ request.session)))
    (expect-eq !>(`content) !>(retained.entry))
    (expect !>(?=(~ abandoned.ledger.next.restored)))
    (expect !>((levy ~(val by tasks.next.restored) |=(task=publication-task =(3 generation.task)))))
    (expect !>((lien ~(val by tasks.next.restored) |=(task=publication-task ?=([%routing [%claim * * *]] call.task)))))
  ==
::
++  test-expiry-before-handoff-is-not-reported-as-handoff
  =/  first=content-client-action
    (~(request engine [initial bowl]) 0v1 [%create [%noun 42] [`~s1 ~ ~]])
  =.  first  (reserve-all next.first ~)
  =/  rejected=content-client-action
    (~(agent-sign engine [next.first bowl]) /publication/3 [%poke-ack `~])
  =/  late=bowl:gall  bowl
  =.  now.late  (add now.late ~s1)
  =/  expired=content-client-action
    (~(arvo-sign engine [next.rejected late]) /publication-wake/(scot %da now.late) [%behn %wake ~])
  =/  entry=publication:pub  (~(got by entries.ledger.next.expired) 0v1)
  ;:  weld
    (expect-eq !>(`(list publication-progress-stage)`~[%expired]) !>((stages cards.expired)))
    (expect-eq !>(%expired) !>(phase.entry))
    (expect !>((~(has by values.ledger.next.expired) content)))
    (expect !>(?=(~ sessions.next.expired)))
  ==
::
++  test-release-nack-retains-rollback-until-retried
  =/  first=content-client-action
    (~(request engine [initial bowl]) 0v1 [%create [%noun 42] [~ `[%demo /latest ~] ~]])
  =/  failed=content-client-action  (reserve-all next.first `%content-discovery)
  =/  rejected=content-client-action
    (~(agent-sign engine [next.failed bowl]) /publication/3 [%poke-ack `~])
  =/  reloaded=content-client-action  ~(reload engine [next.rejected bowl])
  =/  late=bowl:gall  bowl
  =.  now.late  (add now.late ~s5)
  =/  retried=content-client-action
    (~(arvo-sign engine [next.reloaded late]) /publication-wake/(scot %da now.late) [%behn %wake ~])
  =/  complete=content-client-action  (controls next.retried %release)
  ;:  weld
    (expect !>(?=(^ abandoned.ledger.next.rejected)))
    (expect !>((~(has by sessions.next.reloaded) 0v1)))
    (expect-eq !>(`(list publication-progress-stage)`~[%failed]) !>((stages cards.complete)))
    (expect !>(?=(~ abandoned.ledger.next.complete)))
    (expect-eq !>(1) !>(~(wyt by tasks.next.complete)))
    (expect !>((levy ~(val by tasks.next.complete) |=(task=publication-task &(=(%conflict status.task) =(`%conflict error.task))))))
    (expect !>(?=(~ sessions.next.complete)))
  ==
::
++  test-semantic-rejection-finishes-but-keeps-local-publication
  =/  first=content-client-action  created
  =/  failed=content-client-action
    (~(routing engine [next.first bowl]) [/publication/3 [%failed %invalid]])
  =/  task=publication-task  (~(got by tasks.next.failed) 3)
  =/  loaded=content-client-action  ~(reload driver [next.failed bowl])
  =/  late=bowl:gall  bowl
  =.  now.late  (add now.late ~d2)
  =/  expired=content-client-action  ~(pump driver [next.loaded late])
  =/  duplicate=content-client-action
    (~(write-reply driver [next.failed bowl]) 3 & &)
  ;:  weld
    (expect-eq !>(`(list publication-progress-stage)`~[%failed]) !>((stages cards.failed)))
    (expect !>((~(has by values.ledger.next.failed) content)))
    (expect !>(?=(~ sessions.next.failed)))
    (expect-eq !>(%failed) !>(status.task))
    (expect-eq !>(`%invalid) !>(error.task))
    (expect-eq !>(tasks.next.failed) !>(tasks.next.loaded))
    (expect-eq !>(tasks.next.failed) !>(tasks.next.expired))
    (expect-eq !>(~) !>(wake.next.loaded))
    (expect-eq !>(next.failed) !>(next.duplicate))
  ==
::
++  test-delete-after-unpublish-needs-no-network-writes
  =/  first=content-client-action  created
  =.  first  (complete-all next.first)
  =/  removing=content-client-action
    (~(request engine [next.first bowl]) 0v2 [%remove 0v1 %unpublish])
  =/  reserved=content-client-action  (reserve-all next.removing ~)
  =/  unpublished=content-client-action  (complete-all next.reserved)
  =/  deleting=content-client-action
    (~(request engine [next.unpublished bowl]) 0v3 [%remove 0v1 %delete])
  =/  done=content-client-action  (reserve-all next.deleting ~)
  ;:  weld
    (expect-eq !>(`(list publication-progress-stage)`~[%committed %handed-off %deleted]) !>((stages cards.done)))
    (expect !>(?=(~ sessions.next.done)))
    (expect !>(?=(~ tasks.next.done)))
    (expect !>(?=(~ values.ledger.next.done)))
  ==
::
++  test-self-acceptance-is-not-remote-replication
  =/  first=content-client-action  created
  =/  self=@ux  (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~zod)
  =/  local=content-client-action
    (~(routing engine [next.first bowl]) [/publication/3 [%done `1 [%published [0x1 (silt ~[self]) ~ ~]]]])
  =/  remote=content-client-action
    (~(routing engine [next.local bowl]) [/publication/3 [%done `1 [%published [0x1 (silt ~[self 0x1]) ~ ~]]]])
  ;:  weld
    (expect-eq !>(`(list publication-progress-stage)`~[%handed-off]) !>((stages cards.local)))
    (expect !>((~(has by sessions.next.local) 0v1)))
    (expect-eq !>(`(list publication-progress-stage)`~[%replicated]) !>((stages cards.remote)))
  ==
--
