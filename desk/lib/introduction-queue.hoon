/-  *introduction-queue, iq=introduction-queue, pi=peer-introduction
/+  intro=peer-introduction
|%
++  default-config
  ^-  config
  [32 256 67.108.864 ~m5]
++  config-valid
  |=  value=config
  &((gth max-targets.value 0) (lte max-targets.value 10.000) (gth max-waiters.value 0) (lte max-waiters.value 100.000) (gth max-bytes.value 0) (lte max-bytes.value 1.073.741.824) (gte timeout.value ~s1) (lte timeout.value ~d1))
::
::  only 32 jobs and 256 waiters by default; no separate accounting to drift.
++  usage
  |=  state=state:iq
  ^-  [targets=@ud waiters=@ud bytes=@ud]
  =/  jobs  jobs.state
  =/  total=[targets=@ud waiters=@ud bytes=@ud]  [0 0 0]
  |-
  ?~  jobs  total
  =.  total  $(jobs l.jobs)
  =.  total
    :*  +(targets.total)
        (add waiters.total ~(wyt by waiters.q.n.jobs))
        %+  add  bytes.total
        %+  add  (met 3 payload.evidence.q.n.jobs)
        ?~  replacement.q.n.jobs  0
        (met 3 payload.u.replacement.q.n.jobs)
    ==
  $(jobs r.jobs)
--
|_  [now=@da cfg=config state=state:iq]
::
::  one importer at a time. callers' deadlines do not extend the worker timeout.
++  pump
  ^-  action
  ?^  active.state  [state ~]
  ?~  queued.state  [state ~]
  =/  target  i.queued.state
  =/  job  (~(got by jobs.state) target)
  =/  until=@da
    %+  roll  ~(val by waiters.job)
    |=  [deadline=@da latest=@da]
    (max deadline latest)
  =.  until  (min until (add now timeout.cfg))
  =/  token  next.state
  :_  ~[[%start token target evidence.job until]]
  %=  state
    next    +(token)
    active  `[token target]
    queued  t.queued.state
  ==
::
::  expired callers receive one notification. an orphaned active import drains
::  before starting another: gw-btc has no cancellation primitive.
++  prune
  ^-  action
  =/  remaining  ~(tap by jobs.state)
  =/  effects=(list effect)  ~
  |-
  ?~  remaining
    =/  sent  pump
    [state.sent (weld effects effects.sent)]
  =/  target=@p  p.i.remaining
  =/  job=job  q.i.remaining
  =/  waiters  ~(tap by waiters.job)
  =.  job  job(waiters ~)
  =^  more  job
    |-
    ?~  waiters  [effects job]
    ?:  (lte q.i.waiters now)
      $(waiters t.waiters, effects [[%notify p.i.waiters [%failed %timeout]] effects])
    $(waiters t.waiters, job job(waiters (~(put by waiters.job) p.i.waiters q.i.waiters)))
  =.  effects  more
  ?:  &(=(~ waiters.job) !=(`target (bind active.state |=(a=[token=@uv target=@p] target.a))))
    %=  $
      remaining  t.remaining
      state      state(jobs (~(del by jobs.state) target), queued (skip queued.state |=(peer=@p =(peer target))))
    ==
  $(remaining t.remaining, state state(jobs (~(put by jobs.state) target job)))
::
::  identical callers are idempotent. a live token cannot name another target.
::  the first distinct replacement wins; incoming evidence cannot restart work.
++  submit
  |=  [recipient=waiter target=@p evidence=evidence:pi deadline=@da]
  ^-  action
  =.  deadline  (min deadline (add now timeout.cfg))
  =/  denied=(unit failure:pi)
    ?.  &((lte (met 0 target) 128) (lte (met 0 id.recipient) 64))  `%invalid
    ?.  (evidence-valid:intro default-limits:intro evidence)  `%too-large
    ?.  (lth now deadline)  `%timeout
    ~
  ?^  denied  [state ~[[%notify recipient [%failed u.denied]]]]
  =/  old  (~(get by jobs.state) target)
  =/  subscribed=?
    ?~  old  |
    (~(has by waiters.u.old) recipient)
  ?:  ?&  !subscribed
          %+  lien  ~(val by jobs.state)
          |=(job=job (~(has by waiters.job) recipient))
      ==
    [state ~[[%notify recipient [%failed %busy]]]]
  =/  total  (usage state)
  ?:  ?|  &(!subscribed (gte waiters.total max-waiters.cfg))
          &(?=(~ old) (gte targets.total max-targets.cfg))
      ==
    [state ~[[%notify recipient [%failed %busy]]]]
  =/  job=job
    ?~  old  [evidence ~ ~]
    ?:  |(=(evidence evidence.u.old) ?=(^ replacement.u.old))  u.old
    u.old(replacement `evidence)
  =?  job  !subscribed
    job(waiters (~(put by waiters.job) recipient deadline))
  =/  next=state:iq  state(jobs (~(put by jobs.state) target job))
  ?:  (gth bytes:(usage next) max-bytes.cfg)
    [state ~[[%notify recipient [%failed %busy]]]]
  =.  state  next
  =?  queued.state  ?=(~ old)  (snoc queued.state target)
  pump
::
::  detach just this caller; an active verification remains serialized until it
::  finishes even if nobody is waiting. queued work without callers is removed.
++  cancel
  |=  recipient=waiter
  ^-  action
  =.  jobs.state
    %-  ~(run by jobs.state)
    |=(job=job job(waiters (~(del by waiters.job) recipient)))
  prune
::
::  terminal worker results must correspond to the currently active generation.
++  finish
  |=  [token=@uv result=result:pi]
  ^-  action
  ?:  =(~ active.state)  [state ~]
  =/  current  (need active.state)
  ?.  =(token token.current)  [state ~]
  ?.  |(?=(%ready -.result) ?=(%failed -.result))  [state ~]
  =/  target  target.current
  =/  job  (~(got by jobs.state) target)
  =.  active.state  ~
  ?:  &(?=(%failed -.result) ?=(^ replacement.job))
    =.  jobs.state
      (~(put by jobs.state) target job(evidence u.replacement.job, replacement ~))
    =.  queued.state  [target queued.state]
    prune
  =.  jobs.state  (~(del by jobs.state) target)
  =/  effects=(list effect)
    %+  turn  ~(tap by waiters.job)
    |=  [recipient=waiter deadline=@da]
    [%notify recipient ?:((lte deadline now) [%failed %timeout] result)]
  =/  next  prune
  [state.next (weld effects effects.next)]
--
