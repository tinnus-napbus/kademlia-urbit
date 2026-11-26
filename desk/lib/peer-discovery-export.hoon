/-  *peer-discovery-export, de=peer-discovery-export, pi=peer-introduction, ip=peer-introduction-policy
/+  intro=peer-introduction
|%
::  independent from the introduction/import budget. payloads are short-lived.
++  max-jobs  16
++  max-bytes  4.194.304
::
++  fresh
  |=  state=state:de
  ^-  [@uv state:de]
  =/  token=@uv  (mod next.state (bex 64))
  |-
  ?:  (~(has by jobs.state) token)
    $(token (mod +(token) (bex 64)))
  [token state(next (mod +(token) (bex 64)))]
::
::  each step gets a fresh token, including when a single adapter implements
::  multiple protocols or exports several peers. late replies cannot alias it.
++  pump
  |=  [state=state:de job=job]
  ^-  action
  ?~  candidates.request.job
    [state ~[[%respond [peer.request.job id.request.job scheme.request.job (flop contacts.job)]]]]
  ?~  todo.job
    %=  $
      job
        %=  job
          request   request.job(candidates t.candidates.request.job)
          contacts  [[id.i.candidates.request.job (flop proofs.job)] contacts.job]
          proofs    ~
          todo      adapters.job
        ==
    ==
  =^  token  state  (fresh state)
  :_  ~[[%export token agent.i.todo.job protocol.i.todo.job ship.i.candidates.request.job deadline.request.job]]
  state(jobs (~(put by jobs.state) token job))
::
++  submit
  |=  [now=@da policy=policy:ip state=state:de request=request]
  ^-  action
  ?:  (lte deadline.request now)  [state ~]
  ?:  (gth (met 0 peer.request) 128)  [state ~]
  ?:  (gth (met 0 id.request) 64)  [state ~]
  ?:  (gte ~(wyt by jobs.state) max-jobs)  [state ~]
  ::  retransmissions cannot multiply retained work for the same remote request.
  ?:  %+  lien  ~(val by jobs.state)
      |=(job=job =([peer.request id.request scheme.request] [peer.request.job id.request.job scheme.request.job]))
    [state ~]
  =/  protocols  ~(tap in (~(gut by required.policy) scheme.request *(set protocol:pi)))
  =/  adapters=(list [protocol=protocol:pi agent=@tas])  ~
  =.  request  request(candidates (scag 20 candidates.request), deadline (min deadline.request (add now ~m5)))
  |-
  ?~  protocols
    (pump state [request adapters adapters ~ ~ 0])
  =/  adapter  (~(get by adapters.policy) i.protocols)
  ?~  adapter
    [state ~[[%respond [peer.request id.request scheme.request ~]]]]
  $(protocols t.protocols, adapters [[i.protocols u.adapter] adapters])
::
::  failure omits this peer rather than advertising it without required proof.
++  reply
  |=  [now=@da state=state:de token=@uv agent=@tas protocol=protocol:pi result=result:pi]
  ^-  action
  =/  found  (~(get by jobs.state) token)
  ?~  found  [state ~]
  =/  job=job  u.found
  ?>  ?=(^ todo.job)
  ?.  =([agent protocol] [agent.i.todo.job protocol.i.todo.job])  [state ~]
  =.  jobs.state  (~(del by jobs.state) token)
  =/  released=effect  [%release token agent protocol]
  ?:  (lte deadline.request.job now)
    [state ~[released [%respond [peer.request.job id.request.job scheme.request.job (flop contacts.job)]]]]
  =/  proof=(unit evidence:pi)
    ?.  ?=(%exported -.result)  ~
    ?.  =(protocol protocol.value.result)  ~
    ?.  (evidence-valid:intro default-limits:intro value.result)  ~
    ?:  (gth (add bytes.job (met 3 payload.value.result)) max-bytes)  ~
    `value.result
  ?:  |(?=(^ proof) ?=(%ordinary -.result))
    =?  bytes.job  ?=(^ proof)  (add bytes.job (met 3 payload.u.proof))
    =?  proofs.job  ?=(^ proof)  [u.proof proofs.job]
    =/  next  (pump state job(todo t.todo.job))
    [state.next [released effects.next]]
  ::  reclaim this incomplete peer's evidence before proceeding to the next one.
  =/  used=@ud
    %+  roll  contacts.job
    |=  [contact=contact bytes=@ud]
    %+  add  bytes
    %+  roll  evidence.contact
    |=([proof=evidence:pi bytes=@ud] (add bytes (met 3 payload.proof)))
  =/  next
    %+  pump  state
    job(request request.job(candidates (slag 1 candidates.request.job)), todo adapters.job, proofs ~, bytes used)
  [state.next [released effects.next]]
::
::  expiry releases every outstanding watch and returns the usable prefix.
++  expire
  |=  [now=@da state=state:de]
  ^-  action
  =/  entries  ~(tap by jobs.state)
  =/  effects=(list effect)  ~
  |-
  ?~  entries  [state (flop effects)]
  =/  job  q.i.entries
  ?:  (lth now deadline.request.job)  $(entries t.entries)
  ?>  ?=(^ todo.job)
  %=  $
    entries  t.entries
    state    state(jobs (~(del by jobs.state) p.i.entries))
    effects
      :*  [%respond [peer.request.job id.request.job scheme.request.job (flop contacts.job)]]
          [%release p.i.entries agent.i.todo.job protocol.i.todo.job]
          effects
      ==
  ==
::
::  policy replacement/reset drops responses, but preserves generation tokens.
++  cancel
  |=  state=state:de
  ^-  action
  :_  %+  turn  ~(tap by jobs.state)
      |=  [token=@uv job=job]
      ^-  effect
      ?>  ?=(^ todo.job)
      [%release token agent.i.todo.job protocol.i.todo.job]
  state(jobs ~)
--
