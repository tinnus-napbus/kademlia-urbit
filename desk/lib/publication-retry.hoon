::  one durable retry timer per shared agent, with bounded exponential backoff.
/-  *publication-retry
/+  ownership=publication-ownership
|_  [now=@da owners=ownership-state state=publication-retries]
::
++  live
  |=  job=publication-retry
  ^-  ?
  ?&  (~(current ownership owners) intent.job)
      ?~(expires.job & (lth now u.expires.job))
  ==
::
++  begin
  |=  $:  id=@uv
          prior=(unit @uv)
          intent=publication-intent
          slot=ownership-slot
          reply-path=path
          expires=(unit @da)
      ==
  ^-  publication-retries
  =/  old=(unit publication-retry)
    ?~(prior ~ (~(get by jobs.state) u.prior))
  =?  jobs.state  ?=(^ prior)  (~(del by jobs.state) u.prior)
  %=  state
    jobs
      (~(put by jobs.state) id [intent slot reply-path expires ?~(old ~s5 delay.u.old) ~])
  ==
::
++  settle
  |=  [id=@uv replicated=?]
  ^-  publication-retries
  =/  found=(unit publication-retry)  (~(get by jobs.state) id)
  ?~  found  state
  ::  duplicate completions cannot postpone an already scheduled retry.
  ?^  due.u.found  state
  =/  job=publication-retry  u.found
  ?:  |(replicated !(live job))
    state(jobs (~(del by jobs.state) id))
  =.  due.job  `(add now delay.job)
  =.  delay.job  (min ~m5 (mul 2 delay.job))
  state(jobs (~(put by jobs.state) id job))
::
++  ready
  ^-  (list @uv)
  %-  ~(rep by jobs.state)
  |=  [[id=@uv job=publication-retry] out=(list @uv)]
  ?~  due.job  out
  ?.  (lte u.due.job now)  out
  [id out]
::
++  schedule
  ^-  [(list card:agent:gall) publication-retries]
  =/  jobs=(map @uv publication-retry)
    %-  ~(rep by jobs.state)
    |=  [[id=@uv job=publication-retry] out=(map @uv publication-retry)]
    ?.  (live job)  out
    (~(put by out) id job)
  =.  jobs.state  jobs
  =/  deadline=(unit @da)
    %-  ~(rep by jobs.state)
    |=  [[id=@uv job=publication-retry] out=(unit @da)]
    ?~  due.job  out
    `?~(out u.due.job (min u.out u.due.job))
  ?:  =(deadline wake.state)  [~ state]
  =/  cards=(list card:agent:gall)
    ?~  wake.state  ~
    ~[[%pass /publication-retry/(scot %da u.wake.state) %arvo %b %rest u.wake.state]]
  =?  cards  ?=(^ deadline)
    (snoc cards [%pass /publication-retry/(scot %da u.deadline) %arvo %b %wait u.deadline])
  [cards state(wake deadline)]
--
