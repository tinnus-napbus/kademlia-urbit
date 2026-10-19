::  content-client wrapper requests and persistent workflow state.
/-  *kademlia, *content-routing, *publication-ownership
/-  pub=content-publications
/-  cd=content-discovery, cra=content-routing-agent, cda=content-discovery-agent
|%
+$  content-client-request-1
  $%  [%put value=(cask) lifetime=(unit @dr)]
      [%remove content=digest]
      [%set-name namespace=@tas name=path policy=write-policy:metadata:cra expires=(unit @da) target=target]
      [%delete-name namespace=@tas name=path policy=write-policy:metadata:cra]
      [%read-name namespace=@tas name=path]
      [%set-topic topic=topic-path:cd policy=write-policy:metadata:cra catalog=catalog-reference:cd lifetime=(unit @dr)]
      [%delete-topic topic=topic-path:cd policy=write-policy:metadata:cra]
      [%read-topic topic=topic-path:cd]
      [%get query=content-client-query]
      [%search topic=topic-path:cd]
      [%set-config value=content-client-config]
      [%set-verbosity level=content-client-verbosity]
  ==
+$  local-content
  [value=(cask) expires=@da page=published-page]
+$  local-call
  $%  [%routing request=local-request:cra]
      [%discovery request=local-request:cda]
  ==
+$  local-operation
  $:  call=local-call
      content=(unit digest)
      stage=?(%queued %sent %committed)
      early=(unit content-client-result-1)
  ==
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
+$  content-client-result-1
  $%  [%committed revision=@ud]
      [%put content=digest revision=@ud]
      [%removed content=digest revision=@ud]
      [%name value=(unit name-head:metadata:cra)]
      [%topic value=(unit topic-head:metadata:cra)]
      [%revision-conflict current=@ud]
      [%replication-routing revision=@ud value=operation-result:cra]
      [%replication-discovery revision=@ud value=discovery-result:cda]
      [%get value=get-result]
      [%search value=search-result]
      [%failed reason=content-client-failure]
  ==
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
      local-content=(map digest local-content)
      local-operations=(map @uv local-operation)
      local-busy=(map digest @uv)
      local-queues=(map digest (qeu @uv))
  ==
+$  content-client-effect
  $%  [%complete id=@uv result=content-client-result]
      [%notify id=@uv result=content-client-result]
      [%complete-1 id=@uv result=content-client-result-1]
      [%notify-1 id=@uv result=content-client-result-1]
      card:agent:gall
  ==
+$  content-client-action
  [cards=(list content-client-effect) next=content-client-state]
--
