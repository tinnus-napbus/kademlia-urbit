::  local verifier; registered automatically only with a compatible worker.
/-  gr=groundwire-record, cs=content-scheme, sc=scheme-coordinator
/-  ic=peer-introduction-coordinator, pi=peer-introduction
/+  records=groundwire-record, coordinator=peer-introduction-coordinator, default-agent
=/  coordinator  coordinator(available agent-live:coordinator)
=|  state=state:gr
=>  |%
++  registry
  ^-  registry:cs
  [1 (my ~[[%groundwire [1 `%groundwire-verifier & ~]]])]
++  result
  |=  [request=verifier-request:sc verdict=verdict:cs]
  ^-  card:agent:gall
  [%give %fact ~[/scheme/verify/v1/(scot %uv id.request)/(scot %ud generation.request)] %scheme-verifier-result-1 !>(`verifier-result:sc`[id.request generation.request verdict])]
::
::  consume only our own coordinator's completion cards, never a reply poke.
++  finish
  |=  [bowl=bowl:gall cards=(list card:agent:gall)]
  ^-  [(list card:agent:gall) state:gr]
  =|  out=(list card:agent:gall)
  |-
  ?~  cards  [(flop out) state]
  ?.  ?=([%give %fact * %peer-introduction-result-1 *] i.cards)
    $(cards t.cards, out [i.cards out])
  =/  fact=[%give %fact paths=(list path) cage=cage]  i.cards
  =/  reply  !<(reply:ic q.cage.fact)
  =/  request  (~(get by pending.state) token.reply)
  ?~  request  $(cards t.cards)
  =.  pending.state  (~(del by pending.state) token.reply)
  =/  verdict=verdict:cs
    ?.  &(?=(%ready -.result.reply) (lth now.bowl deadline.u.request))  %unavailable
    (verify:records our.bowl now.bowl input.u.request)
  $(cards t.cards, out [(result u.request verdict) out])
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init
  ^-  (quip card:agent:gall _this)
  =.  next.state  (max 1 (mod eny.bowl (bex 64)))
  =.  next.introductions.state  next.state
  =.  policy.introductions.state
    [1 (my ~[[%groundwire-1 %groundwire-introduction]]) (my ~[[%groundwire (silt ~[%groundwire-1])]]) ~]
  `this
++  on-save  !>(`state-v1:gr`[%1 state])
++  on-load
  |=  old=vase
  ^-  (quip card:agent:gall _this)
  =/  loaded  !<(versioned-state:gr old)
  =.  state
    ?-  -.loaded
      %1  state.loaded
    ==
  =^  cards  introductions.state  ~(restore coordinator [bowl introductions.state])
  =^  cards  state  (finish bowl cards)
  [cards this]
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card:agent:gall _this)
  ?>  =(src.bowl our.bowl)
  ?:  =(%groundwire-verifier-config-1 mark)
    =^  cards  introductions.state
      (~(configure coordinator [bowl introductions.state]) registry [%adapter %groundwire-1 `!<(@tas vase)])
    =^  cards  state  (finish bowl cards)
    [cards this]
  ?.  =(%scheme-verifier-request-1 mark)  (on-poke:def mark vase)
  =/  request  !<(verifier-request:sc vase)
  ?>  (lte (met 0 id.request) 64)
  ::  conflicting live ids nack rather than producing two terminal verdicts.
  ?>  !(lien ~(val by pending.state) |=(old=verifier-request:sc =([id.old generation.old] [id.request generation.request])))
  =/  proof  (parse:records input.request)
  ?~  proof  [~[(result request %invalid)] this]
  ?:  |((gte ~(wyt by pending.state) 32) (lte deadline.request now.bowl))
    [~[(result request %unavailable)] this]
  ::  our keys are already authoritative in jael. importing our own bundle
  ::  cannot establish anything and the worker deliberately refuses it.
  ::  still authenticate the record; local identity is not signature validity.
  ?:  =(our.bowl identifier.publisher.input.request)
    [~[(result request (verify:records our.bowl now.bowl input.request))] this]
  =/  token  next.state
  =.  token
    |-
    ?.  (~(has by pending.state) token)  token
    $(token (mod +(token) (bex 64)))
  =.  next.state  (mod +(token) (bex 64))
  ::  only signature and identity are needed after introduction; the coordinator
  ::  owns the bounded bundle while waiting, rather than retaining a second copy.
  =.  pending.state
    (~(put by pending.state) token request(input input.request(evidence u.proof(bundle ~))))
  =^  cards  introductions.state
    %+  ~(submit coordinator [bowl introductions.state])  registry
    :*  [dap.bowl token]  %groundwire  identifier.publisher.input.request
        ?~(bundle.u.proof ~ ~[[%groundwire-1 u.bundle.u.proof]])
        deadline.request
    ==
  =^  cards  state  (finish bowl cards)
  [cards this]
++  on-watch
  |=  =path
  ^-  (quip card:agent:gall _this)
  ?>  =(src.bowl our.bowl)
  ?>  ?=([%scheme %verify %v1 @ @ ~] path)
  `this
++  on-leave  on-leave:def
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?.  =(src.bowl our.bowl)  ~
  ?.  =(/x/status path)  (on-peek:def path)
  ``noun+!>([policy.introductions.state ~(wyt by pending.state) wake.introductions.state])
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card:agent:gall _this)
  ?.  ?=([%peer-introduction @ @ @ @ ~] wire)  (on-agent:def wire sign)
  =^  cards  introductions.state  (~(sign coordinator [bowl introductions.state]) wire sign)
  =^  cards  state  (finish bowl cards)
  [cards this]
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card:agent:gall _this)
  ?.  ?=([%introduction-timeout @ ~] wire)  (on-arvo:def wire sign-arvo)
  ?>  ?=([%behn %wake *] sign-arvo)
  ?.  =(wake.introductions.state (slaw %da i.t.wire))  `this
  =^  cards  introductions.state  ~(expire coordinator [bowl introductions.state])
  =^  cards  state  (finish bowl cards)
  [cards this]
++  on-fail  on-fail:def
--
