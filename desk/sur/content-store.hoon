::  Unified content publication, retrieval, and topic-search molds.
::
/-  *kademlia, *content-routing
/-  cd=content-discovery, cra=content-routing-agent, cda=content-discovery-agent
|%
+$  content-store-id  @uv
+$  content-store-verbosity  ?(%off %info %debug)
+$  content-store-config
  $:  request-timeout=@dr
      publication-lifetime=@dr
      max-content-bytes=@ud
  ==
+$  name-key
  [namespace=@tas name=path]
+$  name-revision-policy
  revision-policy:cra
+$  content-store-request
  $%  [%put value=(cask) options=publication-options lifetime=(unit @dr)]
      [%pin content=digest lifetime=(unit @dr)]
      [%unpin content=digest]
      [%delete-name namespace=@tas name=path]
      [%get query=content-store-query]
      [%search topic=topic-path:cd]
      [%set-config value=content-store-config]
      [%set-verbosity level=content-store-verbosity]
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
+$  content-store-query
  $%  [%content digest=digest]
      [%name publisher=@p namespace=@tas name=path]
  ==
+$  content-store-command
  ::  private engine commands; clients use content-store-request and a wire.
  $%  $:  %put
          id=content-store-id
          value=(cask)
          options=publication-options
          lifetime=(unit @dr)
      ==
      [%pin id=content-store-id content=digest lifetime=(unit @dr)]
      [%unpin id=content-store-id content=digest]
      [%delete-name id=content-store-id namespace=@tas name=path]
      [%get id=content-store-id query=content-store-query]
      [%search id=content-store-id topic=topic-path:cd]
      [%observe id=content-store-id recipient=@tas reply-path=path]
      [%forget id=content-store-id]
      [%set-config value=content-store-config]
      [%set-verbosity level=content-store-verbosity]
  ==
+$  content-store-failure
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
+$  content-store-result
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
      [%failed reason=content-store-failure]
  ==
+$  content-store-callback
  [recipient=@tas reply-path=path]
+$  content-store-notice
  [reply-path=path result=content-store-result]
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
::  Internal operation phases.  Lower-layer operation IDs are encoded in
::  callback paths, so no separate correlation map is required.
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
      failure=(unit content-store-failure)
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
+$  content-store-operation
  $%  [%put value=put-operation]
      [%pin value=pin-operation]
      [%unpin value=unpin-operation]
      [%delete-name value=delete-name-operation]
      [%pointer query=content-store-query]
      [%providers value=provider-query-operation]
      [%scry value=scry-operation]
      [%search topic=topic-path:cd]
  ==
+$  content-store-view
  $%  [%running value=content-store-operation]
      [%complete value=content-store-result]
  ==
+$  content-store-state
  $:  config=content-store-config
      values=(map digest (cask))
      pages=(map digest published-page)
      publications=(map digest local-publication)
      provider-revisions=(map digest @ud)
      pointer-revisions=(map name-key @ud)
      active=(map content-store-id content-store-operation)
      completed=(map content-store-id content-store-result)
      callbacks=(map content-store-id content-store-callback)
      next-content=@uv
      next-discovery=@uv
  ==
+$  content-store-saved-state
  [state=content-store-state verbosity=content-store-verbosity]
--
