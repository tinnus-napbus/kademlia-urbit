::  Unified content publication, retrieval, and topic-search molds.
::
/-  *kademlia, *content-routing
/-  cd=content-discovery, cra=content-routing-agent, cda=content-discovery-agent
|%
+$  content-client-id  @uv
+$  content-client-verbosity  ?(%off %info %debug)
+$  content-client-config
  $:  request-timeout=@dr
      publication-lifetime=@dr
      max-content-bytes=@ud
  ==
+$  name-revision-policy
  revision-policy:cra
+$  content-client-request
  $%  [%put value=(cask) options=publication-options lifetime=(unit @dr)]
      [%pin content=digest lifetime=(unit @dr)]
      [%unpin content=digest]
      [%delete-name namespace=@tas name=path]
      [%get query=content-client-query]
      [%search topic=topic-path:cd]
      [%set-config value=content-client-config]
      [%set-verbosity level=content-client-verbosity]
  ==
+$  named-publication
  $:  namespace=@tas
      name=path
      revision=name-revision-policy
      lifetime=(unit @dr)
  ==
+$  topic-publication
  $:  topic=topic-path:cd
      format=@tas
      entries=@ud
      revision=@ud
  ==
+$  publication-options
  [name=(unit named-publication) topic=(unit topic-publication)]
+$  content-client-query
  $%  [%content digest=digest]
      [%name publisher=@p namespace=@tas name=path]
  ==
+$  content-client-failure
  ?(%invalid %too-large %revision-conflict %pointer-not-found %pointer-conflict %unverifiable-direct %provider-not-found %unsupported-locator %remote-scry-empty %remote-scry-too-large %digest-mismatch %request-timeout %provider-publication-failed %pointer-publication-failed %topic-publication-failed %dependency-failed)
+$  put-result
  $:  content=digest
      locator=locator
      provider=publication-result:cra
      pointer=(unit publication-result:cra)
      pointer-revision=(unit @ud)
      pointer-expires=(unit @da)
      topic=(unit advertisement-result:cda)
  ==
+$  get-result
  $:  content=digest
      value=(cask)
      source=(unit locator)
  ==
+$  pin-result
  $:  content=digest
      locator=locator
      revision=@ud
      expires=@da
      publication=publication-result:cra
      fetched=?
  ==
+$  search-result
  [value=browse-result:cda]
+$  content-client-result
  $%  [%put value=put-result]
      [%pin value=pin-result]
      [%unpin content=digest]
      $:  %delete-name
          namespace=@tas
          name=path
          revision=@ud
          publication=publication-result:cra
      ==
      [%get value=get-result]
      [%search value=search-result]
      [%failed reason=content-client-failure]
  ==
+$  content-client-notice
  [reply-path=path result=content-client-result]
+$  published-page
  [spur=path locator=locator]
+$  local-publication
  $:  locator=locator
      revision=@ud
      expires=@da
      pinned=?
      originated=?
      publication=publication-result:cra
  ==
::
::  internal operation phases.  local leg tokens are encoded in reply paths;
::  the shared agents allocate their own operation ids.
+$  put-operation
  $:  content=digest
      locator=locator
      provider-done=?
      provider=(unit publication-result:cra)
      pointer-done=?
      pointer=(unit publication-result:cra)
      pointer-revision=(unit @ud)
      pointer-expires=(unit @da)
      provider-revision=@ud
      provider-expires=@da
      topic-done=?
      topic=(unit advertisement-result:cda)
      failure=(unit content-client-failure)
  ==
+$  retrieval-purpose
  $%  [%get ~]
      [%pin lifetime=(unit @dr)]
  ==
+$  provider-query-operation
  [content=digest purpose=retrieval-purpose]
+$  scry-operation
  $:  content=digest
      source=locator
      deadline=@da
      purpose=retrieval-purpose
  ==
+$  pin-operation
  $:  content=digest
      locator=locator
      revision=@ud
      expires=@da
      fetched=?
  ==
+$  unpin-operation
  [content=digest]
+$  delete-name-operation
  [namespace=@tas name=path revision=@ud]
+$  content-client-operation
  $%  [%put value=put-operation]
      [%pin value=pin-operation]
      [%unpin value=unpin-operation]
      [%delete-name value=delete-name-operation]
      [%pointer query=content-client-query]
      [%providers value=provider-query-operation]
      [%scry value=scry-operation]
      [%search topic=topic-path:cd]
  ==
+$  content-client-view
  $%  [%running value=content-client-operation]
      [%complete value=content-client-result]
  ==
+$  content-client-state
  $:  config=content-client-config
      verbosity=content-client-verbosity
      values=(map digest (cask))
      pages=(map digest published-page)
      publications=(map digest local-publication)
      active=(map content-client-id content-client-operation)
      next-content=@uv
      next-discovery=@uv
  ==
--
