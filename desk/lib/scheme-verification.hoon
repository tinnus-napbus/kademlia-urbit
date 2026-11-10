/-  *scheme-verification, cs=content-scheme
/+  schemes=content-scheme
|%
++  default-config
  ^-  config
  [64 8 256 ~s30]
::
++  initial
  ^-  state
  [~ ~ ~ 0 0 0v1]
::
::  complete once, removing both deduplication and capacity accounting.
++  finish
  |=  [state=state id=request-id result=result]
  ^-  action
  =/  found=(unit job)  (~(get by pending.state) id)
  ?~  found  [state ~]
  =/  value=job  u.found
  =/  scheme=scheme:cs  scheme.publisher.input.value
  =/  count=@ud  (~(got by per-scheme.state) scheme)
  :_  %+  turn  ~(tap in waiters.value)
      |=(recipient=waiter [%complete recipient result])
  %=  state
    pending       (~(del by pending.state) id)
    proofs        (~(del by proofs.state) input.value)
    per-scheme    ?:  =(1 count)
                    (~(del by per-scheme.state) scheme)
                  (~(put by per-scheme.state) scheme (dec count))
    count         (dec count.state)
    waiter-count  (sub waiter-count.state ~(wyt in waiters.value))
  ==
::
::  no outage queue: admission either dispatches, joins an existing proof, or fails.
::  the caller has already bounded the encoded record before supplying evidence.
++  submit
  |=  $:  state=state
          registry=registry:cs
          config=config
          now=@da
          deadline=@da
          recipient=waiter
          input=verification:cs
      ==
  ^-  action
  ?.  ?&  (identity-valid:schemes publisher.input)
          (lte (met 0 message.input) 256)
      ==
    [state ~[[%complete recipient %invalid]]]
  =/  scheme=scheme:cs  scheme.publisher.input
  =/  registered=(unit registration:cs)  (~(get by entries.registry) scheme)
  ?~  registered  [state ~[[%complete recipient %unavailable]]]
  ?~  verifier.u.registered  [state ~[[%complete recipient %unavailable]]]
  ?.  (lth now deadline)  [state ~[[%complete recipient %unavailable]]]
  =/  existing=(unit request-id)  (~(get by proofs.state) input)
  ?^  existing
    =/  value=job  (~(got by pending.state) u.existing)
    ?.  ?&  =(generation.value generation.u.registered)
            =(agent.value u.verifier.u.registered)
            (lth now deadline.value)
        ==
      [state ~[[%complete recipient %unavailable]]]
    ?:  (~(has in waiters.value) recipient)  [state ~]
    ?:  (gte waiter-count.state max-waiters.config)
      [state ~[[%complete recipient %busy]]]
    :_  ~
    %=  state
      pending
        %+  ~(put by pending.state)  u.existing
        value(deadline (min deadline deadline.value), waiters (~(put in waiters.value) recipient))
      waiter-count  +(waiter-count.state)
    ==
  =/  per=@ud  (~(gut by per-scheme.state) scheme 0)
  ?:  ?|  (gte count.state max-pending.config)
          (gte per max-per-scheme.config)
          (gte waiter-count.state max-waiters.config)
      ==
    [state ~[[%complete recipient %busy]]]
  =/  id=request-id  next.state
  =/  value=job
    :*  input
        u.verifier.u.registered
        generation.u.registered
        (min deadline (add now timeout.config))
        (silt ~[recipient])
    ==
  :_  ~[[%dispatch id value]]
  %=  state
    pending       (~(put by pending.state) id value)
    proofs        (~(put by proofs.state) input id)
    per-scheme    (~(put by per-scheme.state) scheme +(per))
    count         +(count.state)
    waiter-count  +(waiter-count.state)
    next          +(id)
  ==
::
::  caller has authenticated the local transport source; registry generation and
::  agent are checked here as well. wrong and obsolete replies have no effect.
++  reply
  |=  $:  state=state
          registry=registry:cs
          now=@da
          id=request-id
          agent=@tas
          generation=@ud
          verdict=verdict:cs
      ==
  ^-  action
  =/  found=(unit job)  (~(get by pending.state) id)
  ?~  found  [state ~]
  ?.  ?&  =(agent agent.u.found)
          =(generation generation.u.found)
          (authorized-verifier:schemes registry scheme.publisher.input.u.found generation agent)
      ==
    [state ~]
  ?.  (lth now deadline.u.found)  (finish state id %unavailable)
  (finish state id verdict)
::
::  bounded by max-pending, not by stored record count. also used after reload.
::  replacing a verifier preserves the original deadline and deduplication key.
++  reconcile
  |=  [state=state registry=registry:cs now=@da]
  ^-  action
  =/  remaining=(list (pair request-id job))  ~(tap by pending.state)
  =/  effects=(list effect)  ~
  |-
  ?~  remaining  [state (flop effects)]
  =/  id=request-id  p.i.remaining
  =/  value=job  q.i.remaining
  =/  registered=(unit registration:cs)
    (~(get by entries.registry) scheme.publisher.input.value)
  ?:  ?|  (gte now deadline.value)
          ?~(registered & ?=(~ verifier.u.registered))
      ==
    =/  done=action  (finish state id %unavailable)
    $(remaining t.remaining, state state.done, effects (weld (flop effects.done) effects))
  ?>  ?=(^ registered)
  ?>  ?=(^ verifier.u.registered)
  ?:  &(=(generation.value generation.u.registered) =(agent.value u.verifier.u.registered))
    $(remaining t.remaining)
  =/  next=job
    value(agent u.verifier.u.registered, generation generation.u.registered)
  %=  $
    remaining  t.remaining
    state      state(pending (~(put by pending.state) id next))
    effects    [[%dispatch id next] effects]
  ==
::
::  one timer covers all pending verification deadlines.
++  wake
  |=  state=state
  ^-  (unit @da)
  =/  remaining=(list (pair request-id job))  ~(tap by pending.state)
  =/  earliest=(unit @da)  ~
  |-
  ?~  remaining  earliest
  $(remaining t.remaining, earliest `?~(earliest deadline.q.i.remaining (min u.earliest deadline.q.i.remaining)))
--
