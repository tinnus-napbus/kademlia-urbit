::  content-client wrapper requests and persistent workflow state.
/-  *kademlia, *content-routing, *publication-ownership
/-  pub=content-publications
/-  cd=content-discovery, cra=content-routing-agent, cda=content-discovery-agent
|%
+$  content-client-id  @uv
+$  content-client-verbosity  ?(%off %info %debug)
+$  content-client-config
  [request-timeout=@dr publication-lifetime=@dr max-content-bytes=@ud]
+$  content-client-request
  $%  [%create value=(cask) options=publication-settings:pub]
      [%update publication=publication-id:pub value=(cask) options=publication-settings:pub]
      [%remove publication=publication-id:pub mode=publication-removal:pub]
      [%get query=content-client-query]
      [%search topic=topic-path:cd]
      [%set-config value=content-client-config]
      [%set-verbosity level=content-client-verbosity]
  ==
+$  content-client-query
  $%  [%content digest=digest]
      [%name publisher=@p namespace=@tas name=path]
  ==
+$  content-client-failure
  ?(%invalid %too-large %unknown %expired %revision-conflict %conflict %superseded %pointer-not-found %pointer-conflict %unverifiable-direct %provider-not-found %unsupported-locator %remote-scry-empty %remote-scry-too-large %digest-mismatch %request-timeout %provider-publication-failed %pointer-publication-failed %topic-publication-failed %dependency-failed %dependency-unavailable)
+$  publication-progress
  $:  publication=publication-id:pub
      generation=@ud
      stage=publication-progress-stage
      error=(unit content-client-failure)
  ==
+$  publication-progress-stage
  ?(%accepted %committed %handed-off %replicated %unpublished %deleted %expired %superseded %failed)
+$  get-result
  [content=digest value=(cask) source=(unit locator)]
+$  search-result  [value=browse-result:cda]
+$  content-client-result
  $%  [%publication value=publication-progress]
      [%get value=get-result]
      [%search value=search-result]
      [%failed reason=content-client-failure]
  ==
+$  content-client-notice
  [reply-path=path result=content-client-result]
+$  published-page  [spur=path locator=locator]
+$  scry-operation
  [content=digest source=locator deadline=@da]
+$  content-client-operation
  $%  [%pointer query=content-client-query]
      [%providers content=digest]
      [%scry value=scry-operation]
      [%search topic=topic-path:cd]
  ==
+$  content-client-view
  $%  [%running value=content-client-operation]
      [%complete value=content-client-result]
  ==
+$  publication-call
  $%  [%control value=ownership-action]
      [%routing value=client-request:cra]
      [%discovery value=client-request:cda]
  ==
+$  publication-task
  $:  publication=publication-id:pub
      generation=@ud
      app=@tas
      role=?(%reserve %release %publish %retire-reserve %retire)
      resource=(unit publication-resource:pub)
      call=publication-call
      handed=?
      status=?(%queued %sent %accepted %done %conflict %failed %expired)
      error=(unit content-client-failure)
      due=(unit @da)
      delay=@dr
      expires=(unit @da)
  ==
+$  publication-session
  $:  generation=@ud
      request=(unit content-client-id)
      phase=?(%reserve %apply %rollback)
      handed-off=?
      failure=(unit content-client-failure)
  ==
::
::  payload-free publication diagnostics; task ids are local to this wrapper.
+$  publication-task-progress
  $:  generation=@ud
      app=@tas
      role=?(%reserve %release %publish %retire-reserve %retire)
      resources=(set publication-resource:pub)
      stage=?(%queued %awaiting-local %awaiting-replication %conflict %failed %expired)
      error=(unit content-client-failure)
      retry-at=(unit @da)
      expires=(unit @da)
  ==
+$  publication-detail
  $:  generation=@ud
      phase=publication-phase:pub
      retained=(unit digest)
      pending=(unit digest)
      workflow=(unit [phase=?(%reserve %apply %rollback) failure=(unit content-client-failure)])
      tasks=(map @ud publication-task-progress)
  ==
+$  content-client-progress
  $%  [%publications values=(map publication-id:pub publication-detail)]
      [%publication id=publication-id:pub value=(unit publication-detail)]
  ==
+$  content-client-state
  $:  config=content-client-config
      verbosity=content-client-verbosity
      ledger=publication-ledger:pub
      pages=(map digest published-page)
      active=(map content-client-id content-client-operation)
      next-content=@uv
      next-discovery=@uv
      tasks=(map @ud publication-task)
      next-task=@ud
      sessions=(map publication-id:pub publication-session)
      wake=(unit @da)
  ==
+$  content-client-effect
  $%  [%complete id=@uv result=content-client-result]
      [%notify id=@uv result=content-client-result]
      card:agent:gall
  ==
+$  content-client-action
  [cards=(list content-client-effect) next=content-client-state]
--
