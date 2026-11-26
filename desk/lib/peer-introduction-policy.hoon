/-  *peer-introduction-policy, ip=peer-introduction-policy, pi=peer-introduction, cs=content-scheme
/+  intro=peer-introduction, schemes=content-scheme
|%
::  local configuration has a separate budget from remote discovery responses.
++  bytes
  |=  value=policy
  ^-  @ud
  =/  total=@ud  0
  =/  overlays  seeds.value
  |-
  ?~  overlays  total
  =.  total  $(overlays l.overlays)
  =/  ships  q.n.overlays
  =.  total
    |-
    ?~  ships  total
    =.  total  $(ships l.ships)
    =/  proofs  q.n.ships
    =.  total
      |-
      ?~  proofs  total
      =.  total  $(proofs l.proofs)
      $(proofs r.proofs, total (add total (met 3 q.n.proofs)))
    $(ships r.ships)
  $(overlays r.overlays)
::
::  configuration is local; adapter names are not network scheme identifiers.
++  change
  |=  [registry=registry:cs old=policy command=command]
  ^-  changed
  =/  next=policy
    ?-    -.command
        %adapter
      ?.  (scheme-valid:schemes protocol.command)  old
      ?~  agent.command
        old(adapters (~(del by adapters.old) protocol.command))
      ?.  (scheme-valid:schemes u.agent.command)  old
      old(adapters (~(put by adapters.old) protocol.command u.agent.command))
    ::
        %require
      old(required (~(put by required.old) scheme.command protocols.command))
    ::
        %seed
      =/  seeds  (~(gut by seeds.old) scheme.command *(map @p proofs))
      =.  seeds
        ?~  evidence.command  (~(del by seeds) ship.command)
        (~(put by seeds) ship.command u.evidence.command)
      old(seeds (~(put by seeds.old) scheme.command seeds))
    ==
  =/  bad=(unit error)
    ?-    -.command
        %adapter
      ?.  (scheme-valid:schemes protocol.command)  `%invalid
      ?~  agent.command  ~
      ?:  (scheme-valid:schemes u.agent.command)  ~
      `%invalid
    ::
        %require
      ?.  (~(has by entries.registry) scheme.command)  `%unregistered
      ?:  (gth ~(wyt in protocols.command) 20)  `%too-large
      ?.  (levy ~(tap in protocols.command) scheme-valid:schemes)  `%invalid
      ~
    ::
        %seed
      ?.  (~(has by entries.registry) scheme.command)  `%unregistered
      ?:  (gth (met 0 ship.command) 128)  `%invalid
      ?~  evidence.command  ~
      ?:  (gth ~(wyt by u.evidence.command) 20)  `%too-large
      ?.  %+  levy  ~(tap by u.evidence.command)
          |=(proof=evidence:pi (evidence-valid:intro default-limits:intro proof))
        `%invalid
      ~
    ==
  ?^  bad  [%error u.bad]
  ?:  (gth (bytes next) 67.108.864)  [%error %too-large]
  ?:  =(old next)  [%ok old]
  [%ok next(revision +(revision.old))]
::
::  missing evidence means ask the adapter whether this peer is already known.
::  missing adapters fail closed. never try a different scheme as a fallback.
++  plan
  |=  [value=policy scheme=scheme:cs target=@p supplied=(list evidence:pi)]
  ^-  plan:ip
  ?:  (gth (met 0 target) 128)  [%failed %invalid]
  =/  proofs  (~(gut by (~(gut by seeds.value) scheme *(map @p proofs))) target *proofs)
  =/  seen=(set protocol:pi)  ~
  =/  count=@ud  0
  |-
  ?^  supplied
    ?:  (gte count 20)  [%failed %too-large]
    ?.  (evidence-valid:intro default-limits:intro i.supplied)  [%failed %invalid]
    ?:  (~(has in seen) protocol.i.supplied)  [%failed %invalid]
    %=  $
      supplied  t.supplied
      seen      (~(put in seen) protocol.i.supplied)
      count     +(count)
      proofs    (~(put by proofs) protocol.i.supplied payload.i.supplied)
    ==
  =/  required  ~(tap in (~(gut by required.value) scheme *(set protocol:pi)))
  =/  steps=(list step)  ~
  |-
  ?~  required  [%ok (flop steps)]
  =/  agent  (~(get by adapters.value) i.required)
  ?~  agent  [%failed %unsupported]
  =/  proof  (~(get by proofs) i.required)
  %=  $
    required  t.required
    steps     [[i.required u.agent ?~(proof ~ `[i.required u.proof])] steps]
  ==
--
