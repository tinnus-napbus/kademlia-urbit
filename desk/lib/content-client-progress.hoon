/-  *content-client
|%
::
::  derive diagnostics without serializing pages or retaining another state map.
++  snapshot
  |=  state=content-client-state
  ^-  (map publication-id:pub publication-detail)
  =/  out=(map publication-id:pub publication-detail)  ~
  =.  out
    %+  roll  ~(tap by entries.ledger.state)
    |=  [[id=publication-id:pub entry=publication:pub] acc=_out]
    =/  session  (~(get by sessions.state) id)
    %+  ~(put by acc)  id
    :*  generation.entry
        phase.entry
        retained.entry
        ?~(pending.entry ~ `content.spec.u.pending.entry)
        ?~(session ~ `[phase.u.session failure.u.session])
        ~
    ==
  %+  roll  ~(tap by tasks.state)
  |=  [[id=@ud task=publication-task] acc=_out]
  ?:  ?=(%done status.task)  acc
  =/  entry  (~(get by acc) publication.task)
  ?~  entry  acc
  =/  stage
    ?-  status.task
      %queued    %queued
      %sent      %awaiting-local
      %accepted  %awaiting-replication
      %conflict  %conflict
      %failed    %failed
      %expired   %expired
    ==
  =/  resources=(set publication-resource:pub)
    ?:  ?=([%control %reserve *] call.task)
      ((set publication-resource:pub) slots.value.call.task)
    ?~  resource.task  ~
    (silt ~[u.resource.task])
  %+  ~(put by acc)  publication.task
  u.entry(tasks (~(put by tasks.u.entry) id [generation.task app.task role.task resources stage error.task due.task expires.task]))
::
::  reserved paths are versioned; unknown paths are not silently accepted.
++  read
  |=  [path=path values=(map publication-id:pub publication-detail)]
  ^-  (unit content-client-progress)
  ?:  =(path /~/content-client/v1/publications)
    `[%publications values]
  ?.  ?=([%126 %content-client %v1 %publication @ ~] path)  ~
  =/  id  (slaw %uv i.t.t.t.t.path)
  ?~  id  ~
  `[%publication u.id (~(get by values) u.id)]
::
::  gall owns subscriptions; coalesce paths shared by several local watchers.
++  changes
  |=  [before=content-client-state after=content-client-state bowl=bowl:gall]
  ^-  (list card:agent:gall)
  ?:  =(before after)  ~
  =/  paths=(set path)
    %+  roll  ~(tap by sup.bowl)
    |=  [[duct=* who=@p pax=path] acc=(set path)]
    ?.  &(=(who our.bowl) ?=([%126 %content-client %v1 *] pax))  acc
    (~(put in acc) (path pax))
  ?:  =(~ paths)  ~
  =/  old  (snapshot before)
  =/  new  (snapshot after)
  %+  roll  ~(tap in paths)
  |=  [path=path cards=(list card:agent:gall)]
  =/  value  (read path new)
  ?~  value  cards
  ?:  =(value (read path old))  cards
  [[%give %fact ~[path] %content-client-progress-1 !>(u.value)] cards]
--
