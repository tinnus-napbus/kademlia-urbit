/-  *scheme-admission, sa=scheme-admission, cs=content-scheme, sr=scheme-record
/-  sv=scheme-verification
/+  records=scheme-record
=>
|%
++  default-config  ^-  config  [64 8 65.536 ~s30 ~]
::
::  only the decoder/local publication boundary measures records. never accept
::  a peer-supplied size or fingerprint as a measured record.
++  measure
  |=  value=record:sr
  ^-  measured
  =/  encoded  (jam value)
  [value (met 3 encoded) (shax encoded)]
::
::  lookup context uses the full name/content/topic, not just its 128-bit key.
++  matches
  |=  [expected=expectation body=body:sr]
  ^-  ?
  ?-    -.expected
      %pointer
    ?&  ?=(%pointer -.body)
        =(publisher.expected publisher.value.body)
        =(namespace.expected namespace.value.body)
        =(name.expected name.value.body)
    ==
  ::
      %providers
    ?&  ?=(%provider -.body)
        =(scheme.expected scheme.publisher.value.body)
        =(content.expected content.value.body)
    ==
  ::
      %topic
    ?+  -.body  |
      %catalog  &(=(scheme.expected scheme.publisher.value.body) =(topic.expected topic.value.body))
      %edge     &(=(scheme.expected scheme.publisher.value.body) =(topic.expected parent.value.body))
    ==
  ::
      %key
    ?&  =(scheme.expected scheme:(publisher:records body))
        =(key.expected (record-key:records body))
        ?:  =(%routing family.expected)
          |(?=(%pointer -.body) ?=(%provider -.body))
        |(?=(%catalog -.body) ?=(%edge -.body))
    ==
  ==
--
|_  $:  now=@da
        registry=registry:cs
        cfg=config
        state=state:sa
        builtin=$-(verification:cs verdict:cs)
    ==
::
::  this is a prerequisite for new admissions, not a reason to erase old records.
++  available
  |=  [tag=scheme:cs use=purpose]
  ^-  (unit rejection)
  =/  entry=(unit registration:cs)  (~(get by entries.registry) tag)
  ?~  entry  `%unsupported
  ?:  &(!joined.u.entry =(%replica use))  `%not-joined
  ?:  &(=(~ verifier.u.entry) !=(%urbit tag))  `%unavailable
  ~
::
::  pure structural and context checks precede any cryptographic work.
++  precheck
  |=  [expected=expectation use=purpose record=measured]
  ^-  (unit rejection)
  =/  budget  (~(get by budgets.cfg) scheme:(publisher:records body.value.record))
  ?:  (gth bytes.record ?~(budget max-record-bytes.cfg record-bytes.u.budget))
    `%too-large
  ?.  ?~  budget  &
      &((lte (met 3 (jam body.value.record)) body-bytes.u.budget) (lte (met 3 (jam evidence.value.record)) evidence-bytes.u.budget))
    `%too-large
  ?.  (body-valid:records body.value.record)  `%invalid
  ?:  &(?=(%key -.expected) =(%lookup use))  `%wrong-context
  ?.  (matches expected body.value.record)  `%wrong-context
  ?.  (fresh:records now body.value.record)  `%expired
  (available scheme:(publisher:records body.value.record) use)
::
++  submit
  |=  [token=@uv expected=expectation use=purpose deadline=@da record=measured]
  ^-  action
  ?:  (~(has by owners.state) token)
    [state ~]
  =/  denied=(unit rejection)  (precheck expected use record)
  ?^  denied  [state ~[[%complete token [%rejected u.denied]]]]
  ?.  (lth now deadline)  [state ~[[%complete token [%rejected %timeout]]]]
  =/  input=verification:cs  (verification:records value.record)
  ?:  =(%urbit scheme.publisher.input)
    =/  verdict=verdict:cs  (builtin input)
    :_  ~[[%complete token ?:(?=(%valid verdict) [%approved value.record fingerprint.record] [%rejected verdict])]]
    state
  =/  tag=scheme:cs  scheme.publisher.input
  =/  count=@ud  (~(gut by per-scheme.state) tag 0)
  ?:  |((gte count.state max-pending.cfg) (gte count max-per-scheme.cfg))
    [state ~[[%complete token [%rejected %busy]]]]
  =/  id=@uv  next.state
  =/  until=@da  (min deadline (add now timeout.cfg))
  =.  state
    %=  state
      next        +(id)
      count       +(count.state)
      per-scheme  (~(put by per-scheme.state) tag +(count))
      pending     (~(put by pending.state) id [token expected use until record])
      owners      (~(put by owners.state) token id)
    ==
  [state ~[[%verify id until input]]]
::
::  the gall adapter authenticates coordinator callbacks before entering here.
::  pending entries own the original record; a reply never supplies replacement data.
++  finish
  |=  [id=@uv result=result:sv]
  ^-  action
  =/  found=(unit job)  (~(get by pending.state) id)
  ?~  found  [state ~]
  =/  job=job  u.found
  =/  tag=scheme:cs  scheme:(publisher:records body.value.record.job)
  =/  count=@ud  (~(got by per-scheme.state) tag)
  =.  state
    %=  state
      count       (dec count.state)
      pending     (~(del by pending.state) id)
      owners      (~(del by owners.state) token.job)
      per-scheme
        ?:  =(count 1)  (~(del by per-scheme.state) tag)
        (~(put by per-scheme.state) tag (dec count))
    ==
  =/  denied=(unit rejection)
    ?.  (lth now deadline.job)  `%timeout
    ?.  (fresh:records now body.value.record.job)  `%expired
    (available tag purpose.job)
  =/  decision=outcome
    ?^  denied  [%rejected u.denied]
    ?.  ?=(%valid result)  [%rejected result]
    [%approved value.record.job fingerprint.record.job]
  [state ~[[%complete token.job decision]]]
::
::  call on deadline wakes and every registry fact, including transient leaves.
::  verifier replacement preserves pending work; the coordinator redispatches it.
++  reconcile
  ^-  action
  =/  pending  pending.state
  =/  effects=(list effect)  ~
  |-
  ?~  pending  [state effects]
  =/  left=action  $(pending l.pending)
  =.  state  state.left
  =.  effects  effects.left
  =/  denied=(unit rejection)
    ?.  (lth now deadline.q.n.pending)  `%timeout
    ?.  (fresh:records now body.value.record.q.n.pending)  `%expired
    (available scheme:(publisher:records body.value.record.q.n.pending) purpose.q.n.pending)
  =/  next=action
    ?~  denied  [state ~]
    (finish p.n.pending %unavailable)
  $(pending r.pending, state state.next, effects (weld effects effects.next))
::
::  one timer can cover all local pending admissions, bounded by max-pending.
++  wake
  ^-  (unit @da)
  =/  pending  pending.state
  =/  earliest=(unit @da)  ~
  |-
  ?~  pending  earliest
  =.  earliest  $(pending l.pending)
  =?  earliest  ?~(earliest & (lth deadline.q.n.pending u.earliest))
    `deadline.q.n.pending
  $(pending r.pending)
--
