::  shared-agent handoffs for the wrapper's versioned publication ledger.
/-  *content-client
/+  pubs=content-publications, kad=kademlia
|_  [state=content-client-state bowl=bowl:gall]
++  accounting
  [ledger.state now.bowl publication-lifetime.config.state max-content-bytes.config.state]
::
++  task-card
  |=  [id=@ud task=publication-task]
  ^-  card:agent:gall
  =/  intent=publication-intent
    [[dap.bowl publication.task] generation.task]
  =/  reply-path=path  /~/content-client/publication/(scot %ud id)
  =/  cage=cage
    ?-    -.call.task
        %control
      [%publication-control-1 !>(`ownership-command`[intent reply-path value.call.task])]
    ::
        %routing
      [%publication-routing-1 !>(`content-command:cra`[%owned intent reply-path value.call.task])]
    ::
        %discovery
      [%publication-discovery-1 !>(`discovery-command:cda`[%owned intent reply-path value.call.task])]
    ==
  [%pass /publication/(scot %ud id) %agent [our.bowl app.task] %poke cage]
::
++  enqueue
  |=  $:  publication=@uv
          generation=@ud
          app=@tas
          role=?(%reserve %release %publish %retire-reserve %retire)
          resource=(unit publication-resource:pub)
          call=publication-call
          expires=(unit @da)
      ==
  ^-  content-client-state
  =/  task=publication-task
    [publication generation app role resource call | %queued ~ `now.bowl ~s5 expires]
  %=  state
    tasks  (~(put by tasks.state) next-task.state task)
    next-task  +(next-task.state)
  ==
::
++  notify
  |=  [publication=@uv stage=publication-progress-stage terminal=? error=(unit content-client-failure)]
  ^-  content-client-action
  =/  session=(unit publication-session)  (~(get by sessions.state) publication)
  ?~  session  [~ state]
  =/  request=(unit @uv)  request.u.session
  =/  generation=@ud  generation.u.session
  =?  sessions.state  terminal  (~(del by sessions.state) publication)
  ?~  request  [~ state]
  =/  result=content-client-result  [%publication publication generation stage error]
  [~[?:(terminal [%complete u.request result] [%notify u.request result])] state]
::
::  rollback releases carry their original generation, even after supersession.
++  rollbacks
  ^-  content-client-state
  =/  abandoned=(list [p=[@uv @ud] q=(set publication-resource:pub)])
    ~(tap by abandoned.ledger.state)
  |-
  ?~  abandoned  state
  =/  intent=[publication=@uv generation=@ud]  p.i.abandoned
  =/  slots=(list publication-resource:pub)  ~(tap in q.i.abandoned)
  =.  state
    |-
    ?~  slots  state
    =/  existing=?
      =/  tasks  tasks.state
      |-
      ?~  tasks  |
      ?|  ?&  =(%release role.q.n.tasks)
              =(publication.intent publication.q.n.tasks)
              =(generation.intent generation.q.n.tasks)
              =(`i.slots resource.q.n.tasks)
          ==
          $(tasks l.tasks)
          $(tasks r.tasks)
      ==
    ?:  existing  $(slots t.slots)
    =.  state
      %-  enqueue
      :*  publication.intent
          generation.intent
          ?:(?=(%topic -.i.slots) %content-discovery %content-routing)
          %release
          `i.slots
          [%control [%release i.slots]]
          ~
      ==
    $(slots t.slots)
  $(abandoned t.abandoned)
::
++  reserve
  |=  [publication=@uv generation=@ud]
  ^-  content-client-state
  =/  entry=publication:pub  (~(got by entries.ledger.state) publication)
  =/  wanted=(set publication-resource:pub)
    ?~(pending.entry ~ (~(exclusive pubs accounting) (~(resources pubs accounting) spec.u.pending.entry)))
  =/  routing=(set *)  ~
  =/  discovery=(set *)  ~
  =/  slots=(list publication-resource:pub)  ~(tap in wanted)
  |-  ^-  content-client-state
  ?^  slots
    ?:  ?=(%topic -.i.slots)
      $(slots t.slots, discovery (~(put in discovery) i.slots))
    $(slots t.slots, routing (~(put in routing) i.slots))
  =.  state  (enqueue publication generation %content-routing %reserve ~ [%control [%reserve routing]] ~)
  (enqueue publication generation %content-discovery %reserve ~ [%control [%reserve discovery]] ~)
::
::  retract a page only when the ledger removed its last local reference.
++  delete-pages
  |=  contents=(set digest)
  ^-  content-client-action
  =/  remaining=(list digest)  ~(tap in contents)
  =/  cards=(list content-client-effect)  ~
  |-
  ?~  remaining  [cards state]
  =/  page=(unit published-page)  (~(get by pages.state) i.remaining)
  ?~  page  $(remaining t.remaining)
  =.  pages.state  (~(del by pages.state) i.remaining)
  %=  $
    remaining  t.remaining
    cards
      :*  [%pass /delete %tomb [%ud 1] spur.u.page]
          [%pass /delete %cull [%ud 1] spur.u.page]
          cards
      ==
  ==
::
++  begin
  |=  [request=@uv command=content-client-request]
  ^-  content-client-action
  =/  change=publication-change:pub
    ?-    -.command
        %create
      (~(stage pubs accounting) ~ value.command options.command)
    ::
        %update
      (~(stage pubs accounting) `publication.command value.command options.command)
    ::
        %remove
      (~(remove pubs accounting) publication.command mode.command)
    ::
        *
      !!
    ==
  ?:  ?=(%rejected -.result.change)
    [~[[%complete request [%failed ?:(?=(%stale reason.result.change) %superseded reason.result.change)]]] state]
  =/  publication=@uv  id.result.change
  =/  generation=@ud  generation.result.change
  =^  previous  state  (notify publication %superseded & `%superseded)
  =/  previous=(list content-client-effect)  previous
  =.  ledger.state  ledger.change
  =.  tasks.state
    %-  ~(rep by tasks.state)
    |=  [[id=@ud task=publication-task] out=(map @ud publication-task)]
    ?:  &(=(publication publication.task) !=(%release role.task))  out
    (~(put by out) id task)
  =.  sessions.state
    (~(put by sessions.state) publication [generation `request %reserve | ~])
  =.  state  rollbacks
  =.  state  (reserve publication generation)
  =^  removed  state  (delete-pages removed.change)
  =/  removed=(list content-client-effect)  removed
  =^  accepted  state  (notify publication %accepted | ~)
  =/  accepted=(list content-client-effect)  accepted
  =^  sent  state  pump
  =/  sent=(list content-client-effect)  sent
  [(weld previous (weld removed (weld accepted sent))) state]
::
++  write-resource
  |=  [publication=@uv generation=@ud resource=publication-resource:pub retire=?]
  ^-  content-client-state
  =/  entry=publication:pub  (~(got by entries.ledger.state) publication)
  =/  role=?(%publish %retire)  ?:(retire %retire %publish)
  =/  expires=(unit @da)
    (~(gut by horizons.entry) [resource ~])
  ?:  retire
    ?-    -.resource
        %provider
      (enqueue publication generation %content-routing role `resource [%routing [%release content.resource]] expires)
    ::
        %name
      (enqueue publication generation %content-routing role `resource [%routing [%pointer namespace.resource name.resource [%auto ~] ~ [%deleted ~]]] ~)
    ::
        %topic
      (enqueue publication generation %content-discovery role `resource [%discovery [%withdraw topic.resource]] expires)
    ==
  =/  spec=publication-spec:pub  (need committed.entry)
  ?-    -.resource
      %provider
    =/  page=published-page  (~(got by pages.state) content.resource)
    (enqueue publication generation %content-routing role `resource [%routing [%claim content.resource expires.spec ~[locator.page]]] `expires.spec)
  ::
      %name
    (enqueue publication generation %content-routing role `resource [%routing [%pointer namespace.resource name.resource [%auto ~] name-expires.spec [%content content.spec]]] name-expires.spec)
  ::
      %topic
    =/  topic  (need topic.settings.spec)
    (enqueue publication generation %content-discovery role `resource [%discovery [%advertise topic.resource format.topic content.spec entries.topic ~ expires.spec]] `expires.spec)
  ==
::
++  apply-publication
  |=  publication=@uv
  ^-  content-client-action
  =/  entry=publication:pub  (~(got by entries.ledger.state) publication)
  =/  generation=@ud  generation.entry
  =/  cards=(list content-client-effect)  ~
  =?  state  ?=(^ pending.entry)
    =/  change=publication-change:pub  (~(commit pubs accounting) publication generation)
    state(ledger ledger.change)
  ::  compare page keys to retained casks: only last-reference pages disappear.
  =/  obsolete=(set digest)
    %-  ~(rep by pages.state)
    |=  [[content=digest page=published-page] out=(set digest)]
    ?:  (~(has by values.ledger.state) content)  out
    (~(put in out) content)
  =^  deleted  state  (delete-pages obsolete)
  =/  deleted=(list content-client-effect)  deleted
  =.  cards  deleted
  =/  current=publication:pub  (~(got by entries.ledger.state) publication)
  =?  state  ?=(^ committed.current)
    =/  content=digest  content.u.committed.current
    ?:  (~(has by pages.state) content)  state
    =/  spur=path
      /~/content-client/content/(scot %uv content)/(scot %uv publication)/(scot %ud generation)
    =/  exact=path
      /g/x/1/[dap.bowl]//1/~/content-client/content/(scot %uv content)/(scot %uv publication)/(scot %ud generation)
    state(pages (~(put by pages.state) content [spur [%scry our.bowl exact]]))
  ::  emit grow only for the page first allocated by this publication generation.
  =?  cards  ?=(^ committed.current)
    =/  content=digest  content.u.committed.current
    =/  page=published-page  (~(got by pages.state) content)
    ?.  =(spur.page /~/content-client/content/(scot %uv content)/(scot %uv publication)/(scot %ud generation))
      cards
    =/  value=publication-value:pub  (~(got by values.ledger.state) content)
    [[%pass /publish %grow spur.page value.value] cards]
  =/  desired=(set publication-resource:pub)  (~(committed-resources pubs accounting) current)
  =/  items=(list publication-resource:pub)  ~(tap in inventory.current)
  =.  state
    |-
    ?~  items  state
    =/  resource=publication-resource:pub  i.items
    =.  state
      ?:  (~(has in desired) resource)
        (write-resource publication generation resource |)
      ?:  ?=(%provider -.resource)
        (write-resource publication generation resource &)
      %-  enqueue
      :*  publication
          generation
          ?:(?=(%topic -.resource) %content-discovery %content-routing)
          %retire-reserve
          `resource
          [%control [%reserve (~(put in *(set *)) resource)]]
          ~
      ==
    $(items t.items)
  =/  session=publication-session  (~(got by sessions.state) publication)
  =.  sessions.state  (~(put by sessions.state) publication session(phase %apply))
  =^  notice  state  (notify publication %committed | ~)
  =/  notice=(list content-client-effect)  notice
  [(weld cards notice) state]
::
::  reconcile one session after a task changes.  callbacks never mutate other
::  generations, and reservation errors do not commit the staged value.
++  advance
  |=  publication=@uv
  ^-  content-client-action
  =/  found=(unit publication-session)  (~(get by sessions.state) publication)
  ?~  found  [~ state]
  =/  session=publication-session  u.found
  =/  tasks=(list publication-task)
    %-  ~(rep by tasks.state)
    |=  [[id=@ud task=publication-task] out=(list publication-task)]
    ?.  &(=(publication publication.task) =(generation.session generation.task))  out
    [task out]
  ?:  =(%reserve phase.session)
    =/  reservations=(list publication-task)
      (skim tasks |=(task=publication-task =(%reserve role.task)))
    ?.  (levy reservations |=(task=publication-task ?=(?(%done %conflict %failed) status.task)))
      [~ state]
    =/  failed=?  (lien reservations |=(task=publication-task ?=(?(%conflict %failed) status.task)))
    ?:  failed
      =/  reason=(unit content-client-failure)
        %+  roll  reservations
        |=  [task=publication-task reason=(unit content-client-failure)]
        ?^  reason  reason
        error.task
      =/  change=publication-change:pub  (~(reject pubs accounting) publication generation.session)
      =.  ledger.state  ledger.change
      =.  sessions.state
        (~(put by sessions.state) publication session(phase %rollback, failure reason))
      =.  state  rollbacks
      (advance publication)
    =^  committed  state  (apply-publication publication)
    =/  committed=(list content-client-effect)  committed
    =/  advanced=content-client-action  (advance publication)
    [(weld committed cards.advanced) next.advanced]
  ?:  =(%rollback phase.session)
    ?.  (levy tasks |=(task=publication-task |(!=(%release role.task) =(%done status.task))))
      [~ state]
    =^  notice  state  (notify publication %failed & failure.session)
    =/  notice=(list content-client-effect)  notice
    ::  advancing the shared epoch fenced the old replication attempts too.
    ::  re-adopt the committed specification, without changing its lifetimes.
    =/  entry=publication:pub  (~(got by entries.ledger.state) publication)
    ?~  committed.entry  [notice state]
    ?~  request.session  [notice state]
    =/  spec=publication-spec:pub  u.committed.entry
    =/  value=publication-value:pub  (~(got by values.ledger.state) content.spec)
    =/  entry=publication:pub
      entry(generation +(generation.entry), pending `[spec value.value phase.entry], phase %reserving)
    =.  entries.ledger.state  (~(put by entries.ledger.state) publication entry)
    =.  sessions.state
      (~(put by sessions.state) publication [generation.entry ~ %reserve | ~])
    [notice (reserve publication generation.entry)]
  =/  writes=(list publication-task)
    (skim tasks |=(task=publication-task ?=(?(%publish %retire %retire-reserve) role.task)))
  ?:  (lien writes |=(task=publication-task ?=(?(%conflict %failed) status.task)))
    (notify publication %failed & failure.session)
  =/  handed=?
    (levy writes |=(task=publication-task ?:(=(%retire-reserve role.task) =(%done status.task) handed.task)))
  =/  cards=(list content-client-effect)  ~
  =?  state  &(handed !handed-off.session)
    state(sessions (~(put by sessions.state) publication session(handed-off &)))
  =?  cards  &(handed !handed-off.session)
    ?~  request.session  ~
    ~[[%notify u.request.session [%publication publication generation.session %handed-off ~]]]
  ?.  (levy writes |=(task=publication-task ?=(?(%done %expired) status.task)))
    [cards state]
  =/  expired=?  (lien writes |=(task=publication-task =(%expired status.task)))
  =.  ledger.state  (~(replicated pubs accounting) publication generation.session)
  =/  entry=publication:pub  (~(got by entries.ledger.state) publication)
  =?  entries.ledger.state  expired
    (~(put by entries.ledger.state) publication entry(phase %expired))
  =/  stage=publication-progress-stage
    ?:  expired  %expired
    ?~  removal.entry  %replicated
    ?:(=(%delete u.removal.entry) %deleted %unpublished)
  =^  notice  state  (notify publication stage & ?:(expired `%expired ~))
  =/  notice=(list content-client-effect)  notice
  [(weld cards notice) state]
::
++  control-reply
  |=  [id=@ud notice=ownership-notice]
  ^-  content-client-action
  =/  found=(unit publication-task)  (~(get by tasks.state) id)
  ?~  found  [~ state]
  =/  task=publication-task  u.found
  ?.  ?=(%control -.call.task)  [~ state]
  ?.  =(intent.notice [[dap.bowl publication.task] generation.task])  [~ state]
  ?:  ?=(?(%done %conflict %failed) status.task)  [~ state]
  =/  task=publication-task  task
  =.  task
    task(status ?~(error.notice %done ?:(=(%conflict u.error.notice) %conflict %failed)), error error.notice, due ~)
  =.  tasks.state  (~(put by tasks.state) id task)
  ?:  =(%release role.task)
    =.  ledger.state  (~(released pubs accounting) publication.task generation.task (need resource.task))
    =.  tasks.state  (~(del by tasks.state) id)
    =^  out  state  (advance publication.task)
    =/  out=(list content-client-effect)  out
    =^  sent  state  pump
    =/  sent=(list content-client-effect)  sent
    [(weld out sent) state]
  =?  state  =(%retire-reserve role.task)
    ?^  error.notice
      ::  a different owner now controls the slot; never overwrite its record.
      =.  ledger.state  (~(retired pubs accounting) publication.task generation.task (need resource.task))
      state(tasks (~(put by tasks.state) id task(status %done)))
    (write-resource publication.task generation.task (need resource.task) &)
  =^  out  state  (advance publication.task)
  =/  out=(list content-client-effect)  out
  =/  pumped=content-client-action  pump
  [(weld out cards.pumped) next.pumped]
::
++  write-reply
  |=  [id=@ud accepted=? replicated=?]
  ^-  content-client-action
  =/  found=(unit publication-task)  (~(get by tasks.state) id)
  ?~  found  [~ state]
  =/  task=publication-task  u.found
  ?:  ?=(?(%done %expired %conflict %failed) status.task)  [~ state]
  ?.  ?=(?(%publish %retire) role.task)  [~ state]
  ?.  |(accepted replicated)  [~ state]
  =/  task=publication-task  task
  =/  done=?
    ?|  replicated
        ?&  =(%retire role.task)
            ?=(^ expires.task)
            (lte u.expires.task now.bowl)
        ==
    ==
  =.  task  task(handed &, status ?:(done %done %accepted), due ~)
  =.  tasks.state  (~(put by tasks.state) id task)
  =?  ledger.state  &(done =(%retire role.task))
    (~(retired pubs accounting) publication.task generation.task (need resource.task))
  =^  out  state  (advance publication.task)
  =/  out=(list content-client-effect)  out
  =/  pumped=content-client-action  pump
  [(weld out cards.pumped) next.pumped]
::
++  nack
  |=  id=@ud
  ^-  content-client-action
  =/  found=(unit publication-task)  (~(get by tasks.state) id)
  ?~  found  [~ state]
  =/  task=publication-task  u.found
  ?.  =(%sent status.task)  [~ state]
  =/  task=publication-task  task
  =.  task
    task(status %queued, due `(add now.bowl delay.task), delay (min ~m5 (mul 2 delay.task)))
  =.  tasks.state  (~(put by tasks.state) id task)
  pump
::
++  failed-reply
  |=  [id=@ud reason=content-client-failure]
  ^-  content-client-action
  =/  found=(unit publication-task)  (~(get by tasks.state) id)
  ?~  found  [~ state]
  =/  task=publication-task  u.found
  ?:  ?=(?(%accepted %done %expired %conflict %failed) status.task)  [~ state]
  ?:  =(%dependency-failed reason)  (nack id)
  =.  tasks.state
    (~(put by tasks.state) id task(status ?:(=(%conflict reason) %conflict %failed), error `reason, due ~))
  =/  session=(unit publication-session)  (~(get by sessions.state) publication.task)
  ?~  session  [~ state]
  ?.  =(generation.task generation.u.session)  [~ state]
  =.  sessions.state
    (~(put by sessions.state) publication.task u.session(failure `reason))
  =^  out  state  (advance publication.task)
  =/  out=(list content-client-effect)  out
  =/  pumped=content-client-action  pump
  [(weld out cards.pumped) next.pumped]
::
::  one local handoff/expiry timer; accepted work is retried by shared agents.
++  pump
  ^-  content-client-action
  =/  entries=(list [p=@ud q=publication-task])  ~(tap by tasks.state)
  =/  cards=(list content-client-effect)  ~
  =/  changed=(set @uv)  ~
  |-
  ?^  entries
    =/  id=@ud  p.i.entries
    =/  task=publication-task  q.i.entries
    =/  expiring=?
      ?&  ?=(^ expires.task)
          (lte u.expires.task now.bowl)
          ?|  =(%publish role.task)
              &(=(%retire role.task) =(%accepted status.task))
          ==
          !?=(?(%done %expired %conflict %failed) status.task)
      ==
    ?:  expiring
      =.  tasks.state  (~(put by tasks.state) id task(status %expired, due ~))
      =?  ledger.state  =(%retire role.task)
        (~(retired pubs accounting) publication.task generation.task (need resource.task))
      $(entries t.entries, changed (~(put in changed) publication.task))
    ?.  =(%queued status.task)  $(entries t.entries)
    ?~  due.task  $(entries t.entries)
    ?.  (lte u.due.task now.bowl)  $(entries t.entries)
    =.  tasks.state  (~(put by tasks.state) id task(status %sent, due ~))
    $(entries t.entries, cards [(task-card id task) cards])
  =/  publications=(list @uv)  ~(tap in changed)
  =^  cards  state
    |-
    ^-  content-client-action
    ?~  publications  [cards state]
    =^  notices  state  (advance i.publications)
    =/  notices=(list content-client-effect)  notices
    $(publications t.publications, cards (weld (flop notices) cards))
  =/  cards=(list content-client-effect)  cards
  ::  retain terminal failures for the current intent, without retrying them.
  ::  a newer generation replaces this diagnostic history.
  =.  tasks.state
    %-  ~(rep by tasks.state)
    |=  [[id=@ud task=publication-task] out=(map @ud publication-task)]
    =/  session=(unit publication-session)  (~(get by sessions.state) publication.task)
    =/  entry=(unit publication:pub)  (~(get by entries.ledger.state) publication.task)
    ?:  &(?=(?(%conflict %failed) status.task) ?~(entry | =(generation.u.entry generation.task)))
      (~(put by out) id task)
    ?.  |(=(%release role.task) ?~(session | =(generation.u.session generation.task)))  out
    (~(put by out) id task)
  =/  deadline=(unit @da)
    %-  ~(rep by tasks.state)
    |=  [[id=@ud task=publication-task] out=(unit @da)]
    =/  due=(unit @da)  due.task
    =?  due  ?&  ?=(^ expires.task)
                 !?=(?(%done %expired %conflict %failed) status.task)
                 |(=(%publish role.task) &(=(%retire role.task) =(%accepted status.task)))
             ==
      `?~(due u.expires.task (min u.due u.expires.task))
    ?~  due  out
    `?~(out u.due (min u.out u.due))
  ?:  =(deadline wake.state)  [(flop cards) state]
  =?  cards  ?=(^ wake.state)
    [[%pass /publication-wake/(scot %da u.wake.state) %arvo %b %rest u.wake.state] cards]
  =?  cards  ?=(^ deadline)
    [[%pass /publication-wake/(scot %da u.deadline) %arvo %b %wait u.deadline] cards]
  [(flop cards) state(wake deadline)]
::
++  reload
  ^-  content-client-action
  =.  wake.state  ~
  =.  tasks.state
    %-  ~(run by tasks.state)
    |=  task=publication-task
    ?.  =(%sent status.task)  task
    task(status %queued, due `now.bowl)
  pump
--
