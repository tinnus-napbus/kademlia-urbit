/-  cs=content-scheme, sr=scheme-record, sa=scheme-admission, sc=scheme-coordinator
/-  rb=record-budget, pool=shared-atoms
|%
+$  status
  $%  [%accepted ~]
      [%rejected reason=?(rejection:sa %stale %capacity %conflict-cap %record-cap)]
  ==
+$  message
  $%  [%store id=@uv scheme=scheme:cs key=@ux payload=@]
      [%stored id=@uv status=status]
      [%query id=@uv expected=expectation:sa]
      [%records id=@uv count=@ud payload=@]
  ==
+$  entry
  [value=record:sr fingerprint=@uvI until=@da checked=@uv]
+$  replica-key  [scheme=scheme:cs key=@ux]
+$  recheck-item  [fingerprint=@uvI checked=@uv until=@da]
+$  recheck-progress  [examined=@ud valid=@ud invalid=@ud unavailable=@ud skipped=@ud]
+$  recheck-job
  $:  id=@uv
      request=recheck-request:cs
      generation=@ud
      deadline=@da
      cursor=(unit replica-key)
      remaining=(list recheck-item)
      pending=(unit [token=@uv key=replica-key item=recheck-item])
      resume=(unit @da)
      progress=recheck-progress
  ==
+$  recheck-summary
  [id=@uv request=recheck-request:cs status=?(%complete %interrupted %timeout) progress=recheck-progress]
+$  limits
  $:  lease=@dr
      max-keys=@ud
      max-records=@ud
      max-per-publisher=@ud
      max-bytes=@ud
      timeout=@dr
      replication=@ud
      concurrency=@ud
      global-concurrency=@ud
  ==
+$  command
  $:  recipient=@tas
      reply-path=path
      request=$%([%publish value=record:sr] [%find expected=expectation:sa] [%stream-providers scheme=scheme:cs content=@uvI] [%cancel-stream ~])
  ==
::  local, authenticated progress; evidence stays in the admitting service.
+$  provider-update
  [reply-path=path provider=provider-body:sr]
+$  result
  $%  [%failed reason=?(rejection:sa %dependency-failed)]
      $:  %done
          accepted=(set @p)
          rejected=(map @p failure)
          timed-out=(set @p)
          records=(list record:sr)
          truncated=?
      ==
  ==
+$  failure  ?(rejection:sa %dependency-failed %stale %capacity %conflict-cap %record-cap)
+$  reply  [reply-path=path result=result]
+$  operation
  $:  recipient=@tas
      reply-path=path
      expected=expectation:sa
      publication=(unit [value=record:sr payload=@])
      phase=?(%auth %lookup %overlap %requests %stream-lookup %stream-overlap %stream-requests)
      deadline=@da
      remaining=(list @p)
      in-flight=@ud
      accepted=(set @p)
      rejected=(map @p failure)
      timed-out=(set @p)
      records=(map @uvI record:sr)
      truncated=?
      retained=state:pool
      charges=(map @uvI charge:pool)
  ==
+$  pending-request
  $:  operation=@uv
      ship=@p
      deadline=@da
      delivery=(unit @ud)
      rift=(unit @ud)
      values=(unit [retained=state:pool remaining=(list [record=measured:sa charge=charge:pool])])
  ==
+$  state
  $~  [[0 [0 ~]] | *state:sa ~ ~ 0v1 ~ 0 ~ ~ ~ ~ 0 ~ ~ ~ ~ ~ *resources:rb *state:pool ~ *state:pool]
  $:  snapshot=snapshot:sc
      ready=?
      admissions=state:sa
      destinations=(map @uv [ship=@p id=@uv rift=(unit @ud)])
      owners=(map [ship=@p id=@uv] @uv)
      next=@uv
      replicas=(map [scheme=scheme:cs key=@ux] (list entry))
      count=@ud
      wake=(unit @da)
      operations=(map @uv operation)
      jobs=(map @uv [operation=@uv request=(unit @uv)])
      pending=(map @uv pending-request)
      pending-count=@ud
      cancelled=(list [ship=@p id=@ud])
      quarantine=quarantine:cs
      recheck=(unit recheck-job)
      last-recheck=(unit recheck-summary)
      budgets=(map scheme:cs budget:rb)
      resources=resources:rb
      replica-pool=state:pool
      replica-charges=(map @uvI charge:pool)
      result-pool=state:pool
  ==
+$  response  [ship=@p message=message]
+$  pending-request-v1
  $:  operation=@uv
      ship=@p
      deadline=@da
      delivery=(unit @ud)
      rift=(unit @ud)
      values=(unit [payload=@ cursor=@ud remaining=(list [bytes=@ud fingerprint=@uvI])])
  ==
+$  state-v1
  $:  snapshot=snapshot:sc
      ready=?
      admissions=state:sa
      destinations=(map @uv [ship=@p id=@uv rift=(unit @ud)])
      owners=(map [ship=@p id=@uv] @uv)
      next=@uv
      replicas=(map [scheme=scheme:cs key=@ux] (list entry))
      count=@ud
      wake=(unit @da)
      operations=(map @uv operation)
      jobs=(map @uv [operation=@uv request=(unit @uv)])
      pending=(map @uv pending-request-v1)
      pending-count=@ud
      cancelled=(list [ship=@p id=@ud])
      quarantine=quarantine:cs
      recheck=(unit recheck-job)
      last-recheck=(unit recheck-summary)
      budgets=(map scheme:cs budget:rb)
      resources=resources:rb
      replica-pool=state:pool
      replica-charges=(map @uvI charge:pool)
      result-pool=state:pool
  ==
+$  action
  [state=state cards=(list card:agent:gall) responses=(list response)]
--
