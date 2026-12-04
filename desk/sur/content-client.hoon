::  content-client wrapper requests and persistent workflow state.
/-  *kademlia, *content-routing
/-  cd=content-discovery, cra=content-routing-agent, cda=content-discovery-agent
/-  ms=scheme-metadata-service
/-  sa=scheme-admission, sr=scheme-record
|%
+$  content-client-local-request-1
  $%  [%put value=(cask) lifetime=(unit @dr)]
      [%remove content=digest]
      [%set-name namespace=@tas name=path policy=write-policy:metadata:cra expires=(unit @da) target=target]
      [%delete-name namespace=@tas name=path policy=write-policy:metadata:cra]
      [%read-name namespace=@tas name=path]
      [%set-topic topic=topic-path:cd policy=write-policy:metadata:cra catalog=catalog-reference:cd lifetime=(unit @dr)]
      [%delete-topic topic=topic-path:cd policy=write-policy:metadata:cra]
      [%read-topic topic=topic-path:cd]
  ==
+$  content-client-request-1
  $%  content-client-local-request-1
      [%scheme scheme=@tas request=content-client-scheme-request-1]
      [%get query=content-client-query]
      [%resolve-name publisher=@p namespace=@tas name=path]
      [%search topic=topic-path:cd]
      [%set-config value=content-client-config]
      [%set-verbosity level=content-client-verbosity]
  ==
+$  content-client-scheme-request-1
  $%  content-client-local-request-1
      [%get query=content-client-query]
      [%resolve-name publisher=@p namespace=@tas name=path]
      [%search topic=topic-path:cd]
  ==
+$  local-content
  [value=(cask) expires=@da page=published-page schemes=(map @tas @da)]
+$  local-call
  $%  [%routing request=local-request:cra]
      [%discovery request=local-request:cda]
      [%scheme family=?(%routing %discovery) request=request:sm:ms]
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
+$  content-client-query
  $%  [%content digest=digest]
      [%name publisher=@p namespace=@tas name=path]
      [%direct digest=digest locations=locators]
  ==
+$  content-client-failure
  ?(%invalid %too-large %unknown %expired %revision-conflict %conflict %superseded %pointer-not-found %pointer-conflict %unverifiable-direct %provider-not-found %unsupported-locator %remote-scry-empty %remote-scry-too-large %digest-mismatch %request-timeout %provider-publication-failed %pointer-publication-failed %topic-publication-failed %dependency-failed %dependency-unavailable %unsupported-scheme %busy)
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
      [%replication-scheme scheme=@tas revision=@ud results=(list [key=@ux result=result:ss:ms])]
      [%get value=get-result]
      [%resolved value=target]
      [%search value=search-result]
      [%search-scheme scheme=@tas topic=topic-path:cd records=(list record:sr) conflicts=(list record:sr) responders=(set @p) timed-out=(set @p)]
      [%failed reason=content-client-failure]
  ==
+$  published-page  [spur=path locator=locator]
+$  scry-operation
  [content=digest source=locator deadline=@da]
+$  provider-head
  [revision=@ud fingerprint=@uvI conflict=?]
+$  provider-candidate
  [publisher=@p revision=@ud fingerprint=@uvI expires=@da source=spar:ames bytes=@ud]
+$  provider-stream
  $:  scheme=@tas
      content=digest
      lower=@uv
      deadline=@da
      done=?
      failure=content-client-failure
      heads=(map @p provider-head)
      candidates=(list provider-candidate)
      queued-bytes=@ud
      tried=(set spar:ames)
      attempts=@ud
      flight=(unit [attempt=@ud source=spar:ames deadline=@da])
  ==
+$  content-client-operation
  $%  [%pointer query=content-client-query]
      [%resolve-pointer query=content-client-query]
      [%providers content=digest]
      [%providers-except content=digest avoided=locator]
      [%scry value=scry-operation]
      [%direct-scry scheme=@tas value=scry-operation]
      [%search topic=topic-path:cd]
      [%scheme-find lower=@uv expected=expectation:sa]
      [%scheme-find-except lower=@uv expected=expectation:sa avoided=locator]
      [%scheme-resolve lower=@uv expected=expectation:sa]
      [%stream value=provider-stream]
  ==
+$  content-client-view
  $%  [%running value=content-client-operation]
      [%complete value=content-client-result-1]
  ==
+$  content-client-state
  $:  config=content-client-config
      verbosity=content-client-verbosity
      active=(map content-client-id content-client-operation)
      next-content=@uv
      next-discovery=@uv
      local-content=(map digest local-content)
      local-operations=(map @uv local-operation)
      local-busy=(map digest @uv)
      local-queues=(map digest (qeu @uv))
  ==
+$  content-client-effect
  $%  [%complete-1 id=@uv result=content-client-result-1]
      [%notify-1 id=@uv result=content-client-result-1]
      card:agent:gall
  ==
+$  content-client-action
  [cards=(list content-client-effect) next=content-client-state]
--
