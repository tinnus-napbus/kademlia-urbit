/-  *peer-introduction-coordinator, ic=peer-introduction-coordinator
/-  ip=peer-introduction-policy, pi=peer-introduction, cs=content-scheme
/+  policy=peer-introduction-policy, schemes=content-scheme, intro=peer-introduction
::  tests inject availability; live users install +agent-live.
=/  available=$-([our=@p now=@da agent=@tas] ?)
  |=  [our=@p now=@da agent=@tas]
  &
|_  [bowl=bowl:gall state=state:ic]
++  agent-live
  |=  [our=@p now=@da agent=@tas]
  ^-  ?
  .^(? %gu /(scot %p our)/[agent]/(scot %da now)/$)
::
++  retained
  |=  jobs=(list job)
  ^-  @ud
  %+  roll  jobs
  |=  [job=job bytes=@ud]
  %+  add  bytes
  %+  roll  steps.job
  |=  [step=step:ip total=@ud]
  (add total ?~(evidence.step 0 (met 3 payload.u.evidence.step)))
::
::  one result fact per caller; no unbounded completed-result cache.
++  notify
  |=  [who=recipient result=result:pi]
  ^-  card:agent:gall
  [%give %fact ~[/introductions/v1/[agent.who]/(scot %uv token.who)] %peer-introduction-result-1 !>(`reply`[token.who result])]
::
++  worker-wire
  |=  [id=@uv job=job]
  ?>  ?=(^ steps.job)
  /peer-introduction/[agent.i.steps.job]/[protocol.i.steps.job]/(scot %uv id)/[phase.job]
::
::  phase is part of the wire: an export cannot complete an import, including
::  when the same agent serves multiple introduction protocols.
++  dispatch
  |=  [id=@uv job=job]
  ^-  (list card:agent:gall)
  ?>  ?=(^ steps.job)
  =/  target=step:ip  i.steps.job
  =/  request=request:pi
    ?:  =(%export phase.job)  [%export id target.job deadline.job]
    [%introduce id target.job (need evidence.target) deadline.job]
  :~  :*  %pass  (worker-wire id job)  %agent  [our.bowl agent.target]
          %watch  /peer-introduction/v1/[dap.bowl]/(scot %uv id)
      ==
      :*  %pass  (worker-wire id job)  %agent  [our.bowl agent.target]
          %poke  %peer-introduction-request-1  !>(`command:pi`[dap.bowl request])
      ==
  ==
::
++  release
  |=  [id=@uv job=job cancel=?]
  ^-  (list card:agent:gall)
  ?>  ?=(^ steps.job)
  =/  leave=card:agent:gall
    [%pass (worker-wire id job) %agent [our.bowl agent.i.steps.job] %leave ~]
  ?.  &(cancel =(%introduce phase.job))  ~[leave]
  :~  :*  %pass  (worker-wire id job)  %agent  [our.bowl agent.i.steps.job]
          %poke  %peer-introduction-request-1  !>(`command:pi`[dap.bowl [%cancel id]])
      ==
      leave
  ==
::
++  schedule
  ^-  [(list card:agent:gall) state:ic]
  =/  jobs  pending.state
  =/  next=(unit @da)  ~
  =.  next
    |-
    ?~  jobs  next
    =.  next  $(jobs l.jobs)
    =.  next  `?~(next deadline.q.n.jobs (min u.next deadline.q.n.jobs))
    $(jobs r.jobs)
  ?:  =(next wake.state)  [~ state]
  :_  state(wake next)
  %+  weld
    ?~  wake.state  ~
    ~[[%pass /introduction-timeout/(scot %da u.wake.state) %arvo %b %rest u.wake.state]]
  ^-  (list card:agent:gall)
  ?~  next  ~
  ~[[%pass /introduction-timeout/(scot %da u.next) %arvo %b %wait u.next]]
::
++  finish
  |=  [id=@uv result=result:pi]
  ^-  [(list card:agent:gall) state:ic]
  =/  job  (~(get by pending.state) id)
  ?~  job  [~ state]
  =.  pending.state  (~(del by pending.state) id)
  =/  timer  schedule
  :_  +.timer
  %+  weld  (release id u.job &)
  [(notify recipient.u.job result) -.timer]
::
::  cancellation and late replies are isolated by the monotonic worker token.
++  cancel
  |=  who=recipient
  ^-  [(list card:agent:gall) state:ic]
  =/  jobs  ~(tap by pending.state)
  |-
  ?~  jobs  [~ state]
  ?:  =(who recipient.q.i.jobs)  (finish p.i.jobs [%failed %cancelled])
  $(jobs t.jobs)
::
++  expire
  ^-  [(list card:agent:gall) state:ic]
  (finish-batch | [%failed %timeout])
::
::  release a batch in order, then reconcile the single timer once.
++  finish-batch
  |=  [all=? result=result:pi]
  ^-  [(list card:agent:gall) state:ic]
  =/  jobs  ~(tap by pending.state)
  =/  reversed=(list card:agent:gall)  ~
  |-
  ?~  jobs
    =/  timer  schedule
    [(weld (flop reversed) -.timer) +.timer]
  ?:  &(!all (lth now.bowl deadline.q.i.jobs))  $(jobs t.jobs)
  =.  pending.state  (~(del by pending.state) p.i.jobs)
  =.  reversed  (weld (flop (release p.i.jobs q.i.jobs &)) reversed)
  $(jobs t.jobs, reversed [(notify recipient.q.i.jobs result) reversed])
::
::  gall persists watches and pokes; renew only the deadline on reload.
++  restore
  ^-  [(list card:agent:gall) state:ic]
  =^  cards  state  expire
  ?~  wake.state  [cards state]
  :_  state
  [[%pass /introduction-timeout/(scot %da u.wake.state) %arvo %b %wait u.wake.state] cards]
::
::  a development reset cancels work but cannot reuse live worker tokens.
++  reset
  ^-  [(list card:agent:gall) state:ic]
  =^  cards  state  (finish-batch & [%failed %cancelled])
  [cards state(policy *policy:ip)]
::
++  submit
  |=  [registry=registry:cs request=request:ic]
  ^-  [(list card:agent:gall) state:ic]
  ::  a duplicate token is a nack, not a second terminal fact for a live caller.
  ?>  !(lien ~(val by pending.state) |=(job=job =(recipient.request recipient.job)))
  =/  invalid=(unit failure:pi)
    ?.  &((lte (met 0 token.recipient.request) 64) (lte (met 0 target.request) 128))  `%invalid
    ?.  (scheme-valid:schemes agent.recipient.request)  `%invalid
    ?.  (~(has by entries.registry) scheme.request)  `%unsupported
    ?.  (lth now.bowl deadline.request)  `%timeout
    ?:  (gte ~(wyt by pending.state) 32)  `%busy
    ~
  ?^  invalid  [~[(notify recipient.request [%failed u.invalid])] state]
  =/  planned  (plan:policy policy.state scheme.request target.request evidence.request)
  ?:  ?=(%failed -.planned)
    [~[(notify recipient.request planned)] state]
  ?~  steps.planned  [~[(notify recipient.request [%ready ~])] state]
  ?.  %+  levy  `(list step:ip)`steps.planned
      |=(step=step:ip (available our.bowl now.bowl agent.step))
    [~[(notify recipient.request [%failed %unresolved])] state]
  =/  job=job
    :*  recipient.request  target.request
        (min deadline.request (add now.bowl ~m5))
        steps.planned  ?~(evidence.i.steps.planned %export %introduce)
    ==
  ::  retain no more than 64 mib across all jobs, independent of record traffic.
  ?:  (gth (retained [job ~(val by pending.state)]) 67.108.864)
    [~[(notify recipient.request [%failed %busy])] state]
  =/  id=@uv
    =/  candidate=@uv  (mod next.state (bex 64))
    |-
    ?.  (~(has by pending.state) candidate)  candidate
    $(candidate (mod +(candidate) (bex 64)))
  =.  next.state  (mod +(id) (bex 64))
  =.  pending.state  (~(put by pending.state) id job)
  =/  timer  schedule
  [(weld (dispatch id job) -.timer) +.timer]
::
::  changing policy invalidates pending work, not verifier generations/records.
++  configure
  |=  [registry=registry:cs command=command:ip]
  ^-  [(list card:agent:gall) state:ic]
  =/  changed  (change:policy registry policy.state command)
  ?>  ?=(%ok -.changed)
  ?:  =(value.changed policy.state)  [~ state]
  =.  policy.state  value.changed
  (finish-batch & [%failed %cancelled])
::
++  sign
  |=  [wire=wire sign=sign:agent:gall]
  ^-  [(list card:agent:gall) state:ic]
  ?.  ?=([%peer-introduction @ @ @ @ ~] wire)  [~ state]
  =/  id  (slaw %uv i.t.t.t.wire)
  ?~  id  [~ state]
  =/  found  (~(get by pending.state) u.id)
  ?~  found  [~ state]
  =/  job=job  u.found
  ?.  =(wire (worker-wire u.id job))  [~ state]
  ?:  (lte deadline.job now.bowl)  (finish u.id [%failed %timeout])
  ?.  ?=(%fact -.sign)
    ?-  -.sign
      %watch-ack  ?~(p.sign [~ state] (finish u.id [%failed %unresolved]))
      %poke-ack   ?~(p.sign [~ state] (finish u.id [%failed %unresolved]))
      %kick      (finish u.id [%failed %unresolved])
    ==
  ?.  =(%peer-introduction-reply-1 p.cage.sign)  [~ state]
  =/  reply  !<(reply:pi q.cage.sign)
  ?.  =(u.id id.reply)  [~ state]
  =/  result  result.reply
  ?:  ?=(%failed -.result)  (finish u.id result)
  ?>  ?=(^ steps.job)
  ?:  =(%export phase.job)
    ?:  ?=(%exported -.result)
      ?.  =(protocol.value.result protocol.i.steps.job)  (finish u.id [%failed %invalid])
      ?.  (evidence-valid:intro default-limits:intro value.result)  (finish u.id [%failed %too-large])
      =.  job  job(phase %introduce, evidence.i.steps `[protocol.value.result payload.value.result])
      ?:  (gth (retained [job ~(val by (~(del by pending.state) u.id))]) 67.108.864)
        (finish u.id [%failed %busy])
      =.  pending.state  (~(put by pending.state) u.id job)
      [(weld (release u.id u.found |) (dispatch u.id job)) state]
    ?.  ?=(%ordinary -.result)  [~ state]
    (next-step u.id job)
  ?.  ?=(%ready -.result)  [~ state]
  (next-step u.id job)
::
++  next-step
  |=  [id=@uv job=job]
  ^-  [(list card:agent:gall) state:ic]
  ?>  ?=(^ steps.job)
  =/  old  job
  =/  remaining  t.steps.job
  ?~  remaining  (finish id [%ready ~])
  ?.  (available our.bowl now.bowl agent.i.remaining)
    (finish id [%failed %unresolved])
  =.  steps.job  remaining
  =.  phase.job  ?~(evidence.i.steps.job %export %introduce)
  =.  pending.state  (~(put by pending.state) id job)
  [(weld (release id old |) (dispatch id job)) state]
--
