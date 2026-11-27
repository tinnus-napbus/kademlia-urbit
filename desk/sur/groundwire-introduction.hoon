::  wire-only groundwire types; no dependency on its internal agent state.
/-  iq=introduction-queue
|%
+$  bundle
  [%contact-bundle-1 target=@p attestations=(list [who=@p pass=@]) public=(unit @p)]
+$  exported
  $%  [%bundle value=bundle]
      [%failed who=@p reason=?(%missing %unverified %invalid %cycle %unroutable)]
  ==
+$  import-request
  [id=@uv bundle=bundle notify=(unit [recipient=@tas reply-path=path])]
+$  status
  $:  id=@uv
      target=@p
      installed=@ud
      skipped=@ud
      phase=$%([%verifying who=@p] [%complete ~] [%unresolved who=@p reason=@tas] [%rejected who=@p reason=@tas])
      checks=(list [name=@t ok=?])
  ==
+$  route
  $%  [%turf p=(list (list @t)) q=@ud]
      [%if p=@ q=@ud]
      [%is p=@ q=@ud]
  ==
+$  point
  [rift=@ud life=@ud keys=(map @ud [suite=@ud pass=@]) sponsor=(unit @p) fief=(unit route)]
+$  state
  $:  %0
      queue=state:iq
      connected=?
      reconciling=?
      checking=(unit @da)
      wake=(unit @da)
      config=$~([32 256 67.108.864 ~m5] config:iq)
      failures=(map @tas @ud)
      last-failure=(unit [at=@da reason=@tas])
      worker=(unit [at=@da target=@p phase=@tas reason=(unit @tas)])
  ==
+$  state-v1  [%1 state=state]
+$  versioned-state
  $%  state-v1
  ==
--
