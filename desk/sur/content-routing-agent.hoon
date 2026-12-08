::  Content-record transport protocol and persistent-state molds.
::
/-  *kademlia, *kademlia-agent, *content-routing, *bounded-poke
/-  metadata=content-metadata, ss=scheme-record-service, ms=scheme-metadata-service
|%
+$  local-request
  $%  [%read-name namespace=@tas name=path]
      [%write-name namespace=@tas name=path write=name-write:metadata]
      [%claim content=digest expires=@da locations=locators]
      [%release content=digest]
  ==
+$  local-command  [reply-path=path request=local-request]
+$  local-result
  $%  [%name value=(unit name-head:metadata)]
      [%committed revision=@ud]
      [%revision-conflict current=@ud]
      [%replication revision=@ud value=operation-result]
  ==
+$  local-reply  [reply-path=path result=local-result]
+$  content-version  @tas
+$  operation-id     @uv
+$  content-request-id  @uv
+$  operation-callback  [recipient=@tas reply-path=path]
+$  operation-notice  [reply-path=path result=operation-result]
+$  revision-policy
  $%  [%auto ~]
      [%set value=@ud]
      [%cas expected=@ud value=@ud]
  ==
+$  client-request
  $%  [%pointer namespace=@tas name=path revision=revision-policy expires=(unit @da) target=target]
      [%claim content=digest expires=@da locations=locators]
      [%release content=digest]
      [%find-pointer namespace=@tas publisher=node-id name=path]
      [%find-providers content=digest]
  ==
+$  client-result
  $%  [%accepted revision=(unit @ud)]
      [%done revision=(unit @ud) value=operation-result]
      [%failed reason=?(%invalid %revision-conflict %dependency-failed %conflict %superseded)]
  ==
+$  client-reply  [reply-path=path result=client-result]
+$  provider-claim  [expires=@da locations=locators]
+$  content-config
  $:  replication=@ud
      concurrency=@ud
      global-concurrency=@ud
      request-timeout=@dr
      lease=@dr
      refresh=@dr
      refresh-batch=@ud
      max-record-bytes=@ud
      max-providers=@ud
      max-replica-keys=@ud
  ==
+$  record
  $%  [%pointer value=pointer]
      [%provider value=provider]
  ==
+$  records  (list record)
::  A decoded record paired with its already-validated encoded byte size.
+$  sized-record  [value=record bytes=@ud]
+$  query
  $%  [%pointer key=key]
      [%providers content=digest]
  ==
+$  reject-reason
  failure:ss
+$  content-message
  [%scheme-v1 version=content-version message=message:ss]
+$  content-command
  $%  [%reset ~]
      [%request recipient=@tas reply-path=path request=client-request]
      $:  %publish-pointer
          id=operation-id
          namespace=@tas
          name=path
          revision=@ud
          expires=(unit @da)
          target=target
      ==
      $:  %publish-provider
          id=operation-id
          content=digest
          revision=@ud
          expires=@da
          locations=locators
      ==
      $:  %withdraw-provider
          id=operation-id
          content=digest
          revision=@ud
          expires=@da
      ==
      [%find-pointer id=operation-id namespace=@tas publisher=node-id name=path]
      [%find-providers id=operation-id content=digest]
      [%observe id=operation-id recipient=@tas reply-path=path]
      [%forget id=operation-id]
      [%set-config value=content-config]
      [%set-verbosity level=verbosity]
  ==
+$  leased-record
  [value=record lease-until=@da]
+$  leased-records  (list leased-record)
+$  publication-result
  $:  key=key
      accepted=(set node-id)
      rejected=(map node-id reject-reason)
      timed-out=(set node-id)
  ==
+$  pointer-result
  $:  selection=pointer-selection
      responders=(set node-id)
      timed-out=(set node-id)
  ==
+$  providers-result
  $:  selection=provider-selection
      responders=(set node-id)
      timed-out=(set node-id)
  ==
+$  operation-result
  $%  [%published value=publication-result]
      [%pointer value=pointer-result]
      [%providers value=providers-result]
      [%failed reason=%dependency-failed]
  ==
+$  operation-completion
  [id=operation-id result=operation-result]
+$  operation-kind
  $%  [%publish value=record key=key]
      [%find-pointer namespace=@tas publisher=node-id key=key name=path]
      [%find-providers content=digest key=key]
  ==
+$  operation  kind=operation-kind
+$  operation-view
  $%  [%running value=operation]
      [%complete value=operation-result]
  ==
+$  content-state
  $:  config=content-config
      origins=(map key record)
      active=(map operation-id operation)
      completed=(map operation-id operation-result)
      refresh-at=@da
      next-operation=operation-id
      background=(set operation-id)
      callbacks=(map operation-id operation-callback)
      refresh-queue=(list key)
      outbound=delivery-state
      managed=(map operation-id (unit @ud))
      pointer-revisions=(map [namespace=@tas name=path] @ud)
      name-heads=(map [namespace=@tas name=path] name-head:metadata)
      local-revisions=(map operation-id @ud)
      provider-revisions=(map digest @ud)
      claims=(map digest (map @tas provider-claim))
      claim-wake=(unit @da)
      claim-horizons=(map digest @da)
      scheme-local=state:ms
      scheme=state:ss
  ==
+$  operation-update
  [completions=(list operation-completion) state=content-state]
+$  content-state-v1
  [%1 state=content-data-v1 verbosity=verbosity]
+$  content-data-v1
  $:  config=content-config
      origins=(map key record)
      active=(map operation-id operation)
      completed=(map operation-id operation-result)
      refresh-at=@da
      next-operation=operation-id
      background=(set operation-id)
      callbacks=(map operation-id operation-callback)
      refresh-queue=(list key)
      outbound=delivery-state
      managed=(map operation-id (unit @ud))
      pointer-revisions=(map [namespace=@tas name=path] @ud)
      name-heads=(map [namespace=@tas name=path] name-head:metadata)
      local-revisions=(map operation-id @ud)
      provider-revisions=(map digest @ud)
      claims=(map digest (map @tas provider-claim))
      claim-wake=(unit @da)
      claim-horizons=(map digest @da)
      scheme-local=state-v1:ms
      scheme=state-v1:ss
  ==
+$  content-state-v2
  [%2 state=content-data-v2 verbosity=verbosity]
+$  content-data-v2
  $:  config=content-config
      origins=(map key record)
      active=(map operation-id operation)
      completed=(map operation-id operation-result)
      refresh-at=@da
      next-operation=operation-id
      background=(set operation-id)
      callbacks=(map operation-id operation-callback)
      refresh-queue=(list key)
      outbound=delivery-state
      managed=(map operation-id (unit @ud))
      pointer-revisions=(map [namespace=@tas name=path] @ud)
      name-heads=(map [namespace=@tas name=path] name-head:metadata)
      local-revisions=(map operation-id @ud)
      provider-revisions=(map digest @ud)
      claims=(map digest (map @tas provider-claim))
      claim-wake=(unit @da)
      claim-horizons=(map digest @da)
      scheme-local=state-v1:ms
      scheme=state:ss
  ==
+$  content-state-v3
  [%3 state=content-state verbosity=verbosity]
+$  content-versioned-state
  $%  content-state-v1
      content-state-v2
      content-state-v3
  ==
+$  content-saved-state  content-state-v3
--
