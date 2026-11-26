/-  *kademlia-agent, k=kademlia, ic=peer-introduction-coordinator
/-  pi=peer-introduction, ip=peer-introduction-policy
/+  coord=peer-introduction-coordinator, kad=kademlia
=/  available=$-([our=@p now=@da agent=@tas] ?)
  |=  [our=@p now=@da agent=@tas]
  &
|_  [our=@p now=@da cfg=config:k state=agent-state]
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our our, src our, dap %kademlia, now now)
::
::  intercept only our coordinator's completion facts, not arbitrary pokes.
::  introduction rejection affects candidates, never routing-table liveness.
++  absorb
  |=  cards=(list card:agent:gall)
  ^-  [cards=(list card:agent:gall) changed=(set lookup-id) state=agent-state]
  =/  out=(list card:agent:gall)  ~
  =/  changed=(set lookup-id)  ~
  |-
  ?~  cards  [(flop out) changed state]
  ?.  ?=([%give %fact * %peer-introduction-result-1 *] i.cards)
    $(cards t.cards, out [i.cards out])
  =/  fact=[%give %fact paths=(list path) cage=cage]  i.cards
  =/  result  !<(reply:ic q.cage.fact)
  =/  work  (~(get by introducing.state) token.result)
  ?~  work  $(cards t.cards)
  =.  introducing.state  (~(del by introducing.state) token.result)
  =/  active  (~(get by active.state) lookup.u.work)
  ?~  active  $(cards t.cards)
  =/  gate  (~(gut by gates.state) lookup.u.work *introduction-gate)
  ?.  =(`token.result (~(get by waiting.gate) peer.u.work))
    $(cards t.cards)
  =.  waiting.gate  (~(del by waiting.gate) peer.u.work)
  ?:  ?=(%ready -.result.result)
    =.  approved.gate  (~(put in approved.gate) peer.u.work)
    %=  $
      cards    t.cards
      changed  (~(put in changed) lookup.u.work)
      state    state(gates (~(put by gates.state) lookup.u.work gate))
    ==
  =.  failed.gate
    (~(put by failed.gate) peer.u.work ?:(?=(%failed -.result.result) reason.result.result %invalid))
  =.  candidates.u.active
    %+  turn  candidates.u.active
    |=  candidate=lookup-candidate:k
    ?.  &(=(peer.u.work id.candidate) =(%unasked status.candidate))  candidate
    candidate(status %failed)
  %=  $
    cards    t.cards
    changed  (~(put in changed) lookup.u.work)
    state
      state(gates (~(put by gates.state) lookup.u.work gate), active (~(put by active.state) lookup.u.work u.active))
  ==
::
++  required
  |=  id=lookup-id
  ^-  ?
  =/  context  (~(get by contexts.state) id)
  ?~  context  |
  !=(~ (~(gut by required.policy.introductions.state) scheme.u.context *(set protocol:pi)))
::
++  ready
  |=  [id=lookup-id peer=node-id:k]
  ^-  ?
  ?.  (required id)  &
  (~(has in approved:(~(gut by gates.state) id *introduction-gate)) peer)
::
::  start introductions only for the current nonfailed k-candidate frontier.
++  prepare
  |=  id=lookup-id
  ^-  [(list card:agent:gall) agent-state]
  ?.  (required id)  [~ state]
  =/  active  (~(get by active.state) id)
  ?~  active  [~ state]
  =/  remaining  candidates.u.active
  =/  frontier=@ud  k.cfg
  =/  cards=(list card:agent:gall)  ~
  |-
  ?:  =(0 frontier)  [cards state]
  ?~  remaining  [cards state]
  =/  peer  id.i.remaining
  ?:  =(%failed status.i.remaining)  $(remaining t.remaining)
  =.  frontier  (dec frontier)
  ?.  =(%unasked status.i.remaining)  $(remaining t.remaining)
  =/  gate  (~(gut by gates.state) id *introduction-gate)
  ?:  |((~(has in approved.gate) peer) (~(has by waiting.gate) peer))
    $(remaining t.remaining)
  =/  token=@uv
    =/  token  next-introduction.state
    |-
    ?.  (~(has by introducing.state) token)  token
    $(token (mod +(token) (bex 64)))
  =.  next-introduction.state  (mod +(token) (bex 64))
  =.  introducing.state  (~(put by introducing.state) token [id peer])
  =.  gates.state
    (~(put by gates.state) id gate(waiting (~(put by waiting.gate) peer token), evidence (~(del by evidence.gate) peer)))
  =^  more  introductions.state
    %+  ~(submit coord(available available) [bowl introductions.state])  registry.state
    :*  [%kademlia token]
        scheme:(~(got by contexts.state) id)
        (~(node-to-ship kad cfg) peer)
        (~(gut by evidence.gate) peer *(list evidence:pi))
        (add now request-timeout.settings.state)
    ==
  =/  result  (absorb more)
  =/  rejected
    (~(has by failed:(~(gut by gates.state.result) id *introduction-gate)) peer)
  $(remaining t.remaining, frontier ?:(rejected +(frontier) frontier), state state.result, cards (weld cards cards.result))
::
::  cancel all unfinished introductions when a lookup completes, even if the
::  nearest frontier completed before a farther candidate's adapter replied.
++  cancel
  |=  id=lookup-id
  ^-  [(list card:agent:gall) agent-state]
  =/  work  ~(tap by introducing.state)
  =/  cards=(list card:agent:gall)  ~
  |-
  ?~  work
    =/  gate  (~(get by gates.state) id)
    ?~  gate  [cards state]
    [cards state(gates (~(put by gates.state) id u.gate(approved ~, waiting ~, evidence ~)))]
  ?.  =(id lookup.q.i.work)  $(work t.work)
  =^  more  introductions.state
    (~(cancel coord(available available) [bowl introductions.state]) [%kademlia p.i.work])
  =/  result  (absorb more)
  $(work t.work, state state.result, cards (weld cards cards.result))
::
++  sign
  |=  [wire=wire sign=sign:agent:gall]
  ^-  [cards=(list card:agent:gall) changed=(set lookup-id) state=agent-state]
  =^  cards  introductions.state
    (~(sign coord(available available) [bowl introductions.state]) wire sign)
  (absorb cards)
::
++  expire
  ^-  [cards=(list card:agent:gall) changed=(set lookup-id) state=agent-state]
  =^  cards  introductions.state  ~(expire coord(available available) [bowl introductions.state])
  (absorb cards)
::
++  restore
  ^-  [cards=(list card:agent:gall) changed=(set lookup-id) state=agent-state]
  ::  a suspended agent can miss breach gifts; do not reuse saved approvals.
  =.  gates.state
    (~(run by gates.state) |=(gate=introduction-gate gate(approved ~)))
  =^  cards  introductions.state  ~(restore coord(available available) [bowl introductions.state])
  =/  result  (absorb cards)
  [cards.result ~(key by active.state.result) state.result]
::
++  configure
  |=  command=command:ip
  ^-  [cards=(list card:agent:gall) changed=(set lookup-id) state=agent-state]
  =/  old  policy.introductions.state
  =^  cards  introductions.state
    (~(configure coord(available available) [bowl introductions.state]) registry.state command)
  ?:  =(old policy.introductions.state)  [cards ~ state]
  =.  gates.state
    (~(run by gates.state) |=(gate=introduction-gate gate(approved ~)))
  =/  result  (absorb cards)
  [cards.result ~(key by active.state.result) state.result]
::
++  reset
  ^-  [(list card:agent:gall) agent-state]
  =^  cards  introductions.state  ~(reset coord(available available) [bowl introductions.state])
  =.  introducing.state  ~
  =.  gates.state  ~
  =/  result  (absorb cards)
  [cards.result state.result]
--
