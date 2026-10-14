/-  *content-client
|%
::
::  derive diagnostics without serializing pages or retaining another state map.
++  snapshot
  |=  state=content-client-state
  (summarize state entries.ledger.state)
::
::  look up only requested ledger entries; still scan the unindexed task map.
++  selected
  |=  [state=content-client-state ids=(set publication-id:pub)]
  ^-  (map publication-id:pub publication-detail)
  %+  summarize  state
  %+  roll  ~(tap in ids)
  |=  [id=publication-id:pub out=(map publication-id:pub publication:pub)]
  =/  entry  (~(get by entries.ledger.state) id)
  ?~  entry  out
  (~(put by out) id u.entry)
::
++  summarize
  |=  [state=content-client-state entries=(map publication-id:pub publication:pub)]
  ^-  (map publication-id:pub publication-detail)
  ?:  =(~ entries)  ~
  =/  out=(map publication-id:pub publication-detail)  ~
  =.  out
    %+  roll  ~(tap by entries)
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
  %-  ~(rep by tasks.state)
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
::  initial watches and scries must also avoid constructing unrelated summaries.
++  read-state
  |=  [pax=path state=content-client-state]
  ^-  (unit content-client-progress)
  =/  query  (read pax ~)
  ?~  query  ~
  ?:  ?=(%publications -.u.query)
    `[%publications (snapshot state)]
  (read pax (selected state (silt ~[id.u.query])))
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
  =/  all=?  (~(has in paths) /~/content-client/v1/publications)
  =/  ids=(set publication-id:pub)
    ?:  all  ~
    %+  roll  ~(tap in paths)
    |=  [pax=path out=(set publication-id:pub)]
    =/  query  (read pax ~)
    ?~  query  out
    ?.  ?=(%publication -.u.query)  out
    (~(put in out) id.u.query)
  ::  one pair of projections per event, reused across paths and subscribers.
  =/  old  ?:(all (snapshot before) (selected before ids))
  =/  new  ?:(all (snapshot after) (selected after ids))
  %+  roll  ~(tap in paths)
  |=  [path=path cards=(list card:agent:gall)]
  =/  value  (read path new)
  ?~  value  cards
  ?:  =(value (read path old))  cards
  [[%give %fact ~[path] %content-client-progress-1 !>(u.value)] cards]
--
