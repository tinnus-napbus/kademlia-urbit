/-  *scheme-coordinator, cs=content-scheme, sv=scheme-verification, rb=record-budget, pool=shared-atoms
/+  schemes=content-scheme, queue=scheme-verification
/+  shared=shared-atoms, bounded=bounded-jam, budget=record-budget
=/  available=$-([our=@p now=@da agent=@tas] ?)
  |=  [our=@p now=@da agent=@tas]
  &
|_  [bowl=bowl:gall state=state]
++  agent-live
  |=  [our=@p now=@da agent=@tas]
  ^-  ?
  .^(? %gu (snoc `path`/(scot %p our)/[agent]/(scot %da now) %$))
::
++  initial
  ^-  _state
  [[1 default-registry:schemes] initial:queue ~ ~ 33.554.432 *state:pool ~]
::
++  configure-budget
  |=  request=command:rb
  ^-  _state
  ?>  !=(%urbit scheme.request)
  ?>  (~(has by entries.registry.snapshot.state) scheme.request)
  ?~  value.request
    state(budgets (~(del by budgets.state) scheme.request))
  ?>  (valid:budget u.value.request)
  state(budgets (~(put by budgets.state) scheme.request u.value.request))
::
::  adapt pure transitions to gall. subscriptions bind replies to the agent we
::  contacted; a poke claiming to be that agent is never accepted as a reply.
++  apply
  |=  transition=action:sv
  ^-  [(list card:agent:gall) _state]
  =.  state
    =/  todo  ~(tap by charges.state)
    |-
    ?~  todo  state
    ?:  (~(has by pending.state.transition) p.i.todo)  $(todo t.todo)
    %=  $
      todo  t.todo
      retained.state  (release:shared retained.state q.i.todo)
      charges.state  (~(del by charges.state) p.i.todo)
    ==
  ::  gall can retain pokes to stopped agents; never enqueue them knowingly.
  =^  transition=action:sv  state
    =/  remaining=(list effect:sv)  effects.transition
    =/  reversed=(list effect:sv)  ~
    |-
    ?~  remaining  [[state.transition (flop reversed)] state]
    =/  effect=effect:sv  i.remaining
    ?:  &(?=(%dispatch -.effect) !(~(has by charges.state) id.effect))
      =/  retained  (retain:shared retained.state input.value.effect max-evidence-bytes.state)
      ?~  retained
        =/  failed=action:sv  (finish:queue state.transition id.effect %busy)
        %=  $
          remaining  t.remaining
          state.transition  state.failed
          reversed  (weld (flop effects.failed) reversed)
        ==
      =.  retained.state  +.u.retained
      =.  charges.state  (~(put by charges.state) id.effect charge.-.u.retained)
      ::  retain once, and use the canonical noun in every surviving owner.
      =.  input.value.effect  ;;(verification:cs value.-.u.retained)
      =.  pending.state.transition  (~(put by pending.state.transition) id.effect value.effect)
      =.  proofs.state.transition
        (~(put by (~(del by proofs.state.transition) input.value.effect)) input.value.effect id.effect)
      $(remaining [effect t.remaining])
    ?:  ?&  ?=(%dispatch -.effect)
            !(available our.bowl now.bowl agent.value.effect)
        ==
      =/  failed=action:sv  (finish:queue state.transition id.effect %unavailable)
      %=  $
        remaining         t.remaining
        state.transition  state.failed
        reversed          (weld (flop effects.failed) reversed)
      ==
    $(remaining t.remaining, reversed [effect reversed])
  =/  cards=(list card:agent:gall)  ~
  =/  remaining=(list (pair request-id:sv job:sv))  ~(tap by pending.verification.state)
  =/  cleanup=(list card:agent:gall)
    |-
    ?~  remaining  (flop cards)
    =/  old=job:sv  q.i.remaining
    =/  next=(unit job:sv)  (~(get by pending.state.transition) p.i.remaining)
    ?:  ?&  ?=(^ next)
            =(agent.old agent.u.next)
            =(generation.old generation.u.next)
        ==
      $(remaining t.remaining)
    =/  wire=wire
      /scheme-verify/[agent.old]/(scot %uv p.i.remaining)/(scot %ud generation.old)
    $(remaining t.remaining, cards [[%pass wire %agent [our.bowl agent.old] %leave ~] cards])
  =/  effects=(list effect:sv)  effects.transition
  ::  unavailable-agent filtering can have completed a just-reserved job.
  =.  state
    =/  todo  ~(tap by charges.state)
    |-
    ?~  todo  state
    ?:  (~(has by pending.state.transition) p.i.todo)  $(todo t.todo)
    %=  $
      todo  t.todo
      retained.state  (release:shared retained.state q.i.todo)
      charges.state  (~(del by charges.state) p.i.todo)
    ==
  =/  emitted=(list card:agent:gall)
    =/  reversed=(list card:agent:gall)  ~
    |-
    ?~  effects  (flop reversed)
    =/  effect=effect:sv  i.effects
    ?-    -.effect
        %dispatch
      =/  wire=wire
        /scheme-verify/[agent.value.effect]/(scot %uv id.effect)/(scot %ud generation.value.effect)
      =/  path=path
        /scheme/verify/v1/(scot %uv id.effect)/(scot %ud generation.value.effect)
      =/  request=verifier-request
        [id.effect generation.value.effect deadline.value.effect input.value.effect]
      %=  $
        effects  t.effects
        reversed
          :*  [%pass wire %agent [our.bowl agent.value.effect] %poke %scheme-verifier-request-1 !>(request)]
              [%pass wire %agent [our.bowl agent.value.effect] %watch path]
              reversed
          ==
      ==
    ::
        %complete
      =/  response=result  [token.recipient.effect result.effect]
      =/  wire=wire  /scheme-result/(scot %uv token.recipient.effect)
      %=  $
        effects  t.effects
        reversed
          [[%pass wire %agent [our.bowl agent.recipient.effect] %poke %scheme-verification-result-1 !>(response)] reversed]
      ==
    ==
  =/  next-wake=(unit @da)  (wake:queue state.transition)
  =/  timer=(list card:agent:gall)
    ?:  =(next-wake wake.state)  ~
    %+  weld
      ?~  wake.state  ~
      ~[[%pass /scheme-timeout/(scot %da u.wake.state) %arvo %b %rest u.wake.state]]
    ^-  (list card:agent:gall)
    ?~  next-wake  ~
    ~[[%pass /scheme-timeout/(scot %da u.next-wake) %arvo %b %wait u.next-wake]]
  [(weld cleanup (weld emitted timer)) state(verification state.transition, wake next-wake)]
::
::  publishing snapshots after every registry change includes routing-only edits,
::  which deliberately do not change the verifier registration generation.
++  configure
  |=  command=registry-command:cs
  ^-  [(list card:agent:gall) _state]
  =/  changed=registry-result:cs  (change:schemes registry.snapshot.state command)
  ~|  [%scheme-registration changed]
  ?>  ?=(%ok -.changed)
  =.  snapshot.state  [+(revision.snapshot.state) value.changed]
  =^  cards  state
    (apply (reconcile:queue verification.state registry.snapshot.state now.bowl))
  [[[%give %fact ~[/schemes/v1] %scheme-registry-1 !>(snapshot.state)] cards] state]
::
++  submit
  |=  request=request
  ^-  [(list card:agent:gall) _state]
  ?>  (scheme-valid:schemes recipient.request)
  =^  expired  state
    (apply (reconcile:queue verification.state registry.snapshot.state now.bowl))
  ::  cap local callers too, before hashing, retaining, or dispatching proofs.
  =/  limits  (~(get by budgets.state) scheme.publisher.input.request)
  ?:  ?|  !(structure-valid:bounded input.request 100.000)
          (gth (met 3 (jam input.request)) ?~(limits 65.536 record-bytes.u.limits))
          ?~  limits  |
          (gth (met 3 (jam evidence.input.request)) evidence-bytes.u.limits)
      ==
    =^  cards  state
      (apply [verification.state ~[[%complete [recipient.request token.request] %invalid]]])
    [(weld expired cards) state]
  =^  cards  state
    %-  apply
    %:  submit:queue
      verification.state
      registry.snapshot.state
      default-config:queue
      now.bowl
      deadline.request
      [recipient.request token.request]
      input.request
    ==
  [(weld expired cards) state]
::
::  persisted gall watches/pokes survive reload; only the deadline wake is renewed.
++  restore
  ^-  [(list card:agent:gall) _state]
  =/  restored=[(list card:agent:gall) _state]
    (apply (reconcile:queue verification.state registry.snapshot.state now.bowl))
  :_  +.restored
  ?:  !=(wake.state wake.+.restored)  -.restored
  ?~  wake.+.restored  -.restored
  %+  weld  -.restored
  ^-  (list card:agent:gall)
  ~[[%pass /scheme-timeout/(scot %da u.wake.+.restored) %arvo %b %wait u.wake.+.restored]]
::
++  timeout
  |=  deadline=@da
  ^-  [(list card:agent:gall) _state]
  ?.  =(wake.state `deadline)  [~ state]
  (apply (reconcile:queue verification.state registry.snapshot.state now.bowl))
::
::  explicit development reset fails pending callers and releases their watches.
::  preserve the request counter so old deliveries cannot alias new requests.
++  reset
  ^-  [(list card:agent:gall) _state]
  =/  requests=(list @uv)  ~(tap in ~(key by pending.verification.state))
  =/  transition=action:sv
    =/  pending  verification.state
    =/  effects=(list effect:sv)  ~
    |-
    ?~  requests  [pending (flop effects)]
    =/  done  (finish:queue pending i.requests %unavailable)
    $(requests t.requests, pending state.done, effects (weld (flop effects.done) effects))
  =^  cards  state  (apply transition)
  =.  snapshot.state  [+(revision.snapshot.state) default-registry:schemes]
  [[[%give %fact ~[/schemes/v1] %scheme-registry-1 !>(snapshot.state)] cards] state]
::
++  sign
  |=  [wire=wire sign=sign:agent:gall]
  ^-  [(list card:agent:gall) _state]
  ?.  ?=([%scheme-verify @ @ @ ~] wire)  [~ state]
  =/  id=(unit @uv)  (slaw %uv i.t.t.wire)
  =/  generation=(unit @ud)  (slaw %ud i.t.t.t.wire)
  ?~  id  [~ state]
  ?~  generation  [~ state]
  =/  found=(unit job:sv)  (~(get by pending.verification.state) u.id)
  ?~  found  [~ state]
  ?.  &(=(agent.u.found i.t.wire) =(generation.u.found u.generation))
    [~ state]
  =/  verdict=(unit verdict:cs)
    ?-    -.sign
        %watch-ack
      ?~(p.sign ~ `%unavailable)
    ::
        %poke-ack
      ?~(p.sign ~ `%unavailable)
    ::
        %kick
      `%unavailable
    ::
        %fact
      ?.  =(%scheme-verifier-result-1 p.cage.sign)  ~
      =/  response=verifier-result  !<(verifier-result q.cage.sign)
      ?.  &(=(id.response u.id) =(generation.response u.generation))  ~
      `verdict.response
    ==
  ?~  verdict  [~ state]
  %-  apply
  (reply:queue verification.state registry.snapshot.state now.bowl u.id i.t.wire u.generation u.verdict)
--
