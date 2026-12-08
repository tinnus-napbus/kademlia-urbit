::  local, scheme-qualified metadata API; remote peers cannot call this surface.
/-  sm=scheme-metadata, ss=scheme-record-service, sr=scheme-record
/-  cs=content-scheme, rb=record-budget
|%
+$  command  [reply-path=path request=request:sm]
+$  failure  ?(%invalid %unsupported %unavailable %busy %too-large)
+$  result
  $%  [%name value=(unit name-head:md:sm)]
      [%topic value=(unit topic-head:md:sm)]
      [%revision-conflict current=@ud]
      [%committed revision=@ud]
      [%replication revision=@ud results=(list [key=@ux result=result:ss])]
      [%failed reason=failure]
  ==
+$  reply  [reply-path=path result=result]
+$  callback  [agent=@tas path=path]
+$  batch
  [callback=(unit callback) revision=@ud waiting=(set @uv) results=(list [key=@ux result=result:ss])]
+$  task  [batch=@uv key=@ux identity=* deadline=@da bytes=@ud]
+$  signed-record  [value=record:sr bytes=@ud body-bytes=@ud]
+$  origin  [body=body:sr bytes=@ud]
+$  state
  $:  metadata=state:sm
      origins=(map * origin)
      bytes=@ud
      next=$~(0v1 @uv)
      batches=(map @uv batch)
      tasks=(map @uv task)
      pending-bytes=@ud
      refresh-at=$~(`@da`0 @da)
      remaining=(list *)
      refresh-retry=$~(| ?)
      wake=(unit @da)
  ==
+$  state-v1
  $:  metadata=state-v1:sm
      origins=(map * origin)
      bytes=@ud
      next=$~(0v1 @uv)
      batches=(map @uv batch)
      tasks=(map @uv task)
      pending-bytes=@ud
      refresh-at=$~(`@da`0 @da)
      remaining=(list *)
      refresh-retry=$~(| ?)
      wake=(unit @da)
  ==
+$  settings
  [timeout=@dr refresh=@dr batch=@ud max-record-bytes=@ud budgets=(map @tas budget:rb) max-pending-bytes=@ud]
+$  action  [cards=(list card:agent:gall) state=state]
--
