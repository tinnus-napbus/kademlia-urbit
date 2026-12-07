::  Gall command, peer protocol, and persistent-state molds.
::
/-  *kademlia, *bounded-poke
/-  coordinator=scheme-coordinator
/-  sr=scheme-routing, cs=content-scheme
/-  ic=peer-introduction-coordinator, pi=peer-introduction
/-  ea=peer-discovery-export-agent
|%
+$  protocol-version  @tas
+$  lookup-id         @uv
+$  request-id        @uv
+$  verbosity         ?(%off %info %debug)
+$  log-level         ?(%info %debug)
+$  command
  $%  [%reset ~]
      [%set-seeds ships=(list @p)]
      [%set-request-timeout duration=@dr]
      [%set-refresh-interval duration=@dr]
      [%set-verbosity level=verbosity]
      [%find id=lookup-id target=node-id]
      [%find-for target=node-id recipient=@tas reply-path=path]
      [%find-scheme scheme=scheme:cs id=lookup-id target=node-id]
      [%find-scheme-for scheme=scheme:cs target=node-id recipient=@tas reply-path=path]
      [%find-scheme-progress-for scheme=scheme:cs target=node-id recipient=@tas reply-path=path]
      [%forget id=lookup-id]
  ==
+$  peer-message
  $%  [%find-node version=protocol-version scheme=scheme:cs joined=? id=request-id target=node-id]
      $:  %nodes
          version=protocol-version
          scheme=scheme:cs
          id=request-id
          count=@ud
          packed=@
      ==
  ==
+$  pending-request
  $:  lookup=lookup-id
      peer=node-id
      sent=@da
      deadline=@da
      delivery=delivery-id
      rift=(unit @ud)
  ==
+$  lookup-result
  [target=node-id contacts=(list node-id)]
+$  lookup-callback
  [recipient=@tas reply-path=path]
+$  lookup-listener
  $%  lookup-callback
      [%progress callback=lookup-callback seen=(set node-id)]
  ==
+$  lookup-notice
  [reply-path=path result=lookup-result]
+$  lookup-view
  $%  [%running state=lookup]
      [%complete result=lookup-result]
  ==
+$  summary
  $:  self=node-id
      seeds=@ud
      active=@ud
      pending=@ud
      completed=@ud
      refresh-at=(unit @da)
      maintenance=(unit lookup-id)
  ==
+$  settings
  [request-timeout=@dr refresh-interval=@dr]
+$  introduction-gate
  $:  approved=(set node-id)
      waiting=(map node-id @uv)
      failed=(map node-id failure:pi)
      evidence=(map node-id (list evidence:pi))
  ==
+$  agent-state
  $:  routing=state:sr
      registry=registry:cs
      contexts=(map lookup-id [scheme=scheme:cs epoch=(unit @ud)])
      active=(map lookup-id lookup)
      pending=(map request-id pending-request)
      completed=(map lookup-id lookup-result)
      next-request=request-id
      settings=settings
      callbacks=(map lookup-id lookup-listener)
      next-lookup=lookup-id
      refresh-at=(unit @da)
      maintenance=(unit lookup-id)
      outbound=delivery-state
      introductions=state:ic
      gates=(map lookup-id introduction-gate)
      introducing=(map @uv [lookup=lookup-id peer=node-id])
      next-introduction=@uv
      exports=state:ea
  ==
+$  lookup-update
  [completion=(unit lookup-id) state=agent-state]
+$  kademlia-state-v1
  [%1 state=agent-state verbosity=verbosity schemes=state:coordinator]
+$  kademlia-versioned-state
  $%  kademlia-state-v1
  ==
+$  kademlia-saved-state  kademlia-state-v1
--
