/-  *peer-discovery-export-agent, ea=peer-discovery-export-agent
/-  de=peer-discovery-export, pi=peer-introduction, ip=peer-introduction-policy
/+  export=peer-discovery-export
=/  available=$-([our=@p now=@da agent=@tas] ?)
  |=  [our=@p now=@da agent=@tas]
  &
|_  [bowl=bowl:gall state=state:ea]
++  agent-live
  |=  [our=@p now=@da agent=@tas]
  ^-  ?
  .^(? %gu /(scot %p our)/[agent]/(scot %da now)/$)
::
++  worker-wire
  |=  [token=@uv agent=@tas protocol=protocol:pi]
  /peer-export/[agent]/[protocol]/(scot %uv token)
::
::  export and import coordinators allocate independent tokens. their adapter
::  subscriptions must not share the same recipient/id namespace.
++  recipient
  ^-  @tas
  (cat 3 dap.bowl '--discovery-export')
::
::  keep response values separate from cards so the host can apply its own
::  encoding, outbound-byte admission, and membership checks before sending.
++  apply
  |=  transition=action:de
  ^-  update
  =.  exports.state  state.transition
  =/  effects  effects.transition
  =/  cards=(list card:agent:gall)  ~
  =/  responses=(list response:de)  ~
  |-
  ?~  effects
    =/  entries  jobs.exports.state
    =/  next=(unit @da)  ~
    =.  next
      |-
      ?~  entries  next
      =.  next  $(entries l.entries)
      =.  next  `?~(next deadline.request.q.n.entries (min u.next deadline.request.q.n.entries))
      $(entries r.entries)
    ?:  =(next wake.state)  [(flop cards) (flop responses) state]
    =?  cards  ?=(^ wake.state)
      [[%pass /peer-export-timeout/(scot %da u.wake.state) %arvo %b %rest u.wake.state] cards]
    =?  cards  ?=(^ next)
      [[%pass /peer-export-timeout/(scot %da u.next) %arvo %b %wait u.next] cards]
    [(flop cards) (flop responses) state(wake next)]
  =/  effect  i.effects
  ?-    -.effect
      %respond
    $(effects t.effects, responses [response.effect responses])
  ::
      %release
    %=  $
      effects  t.effects
      cards    [[%pass (worker-wire token.effect agent.effect protocol.effect) %agent [our.bowl agent.effect] %leave ~] cards]
    ==
  ::
      %export
    ?.  (available our.bowl now.bowl agent.effect)
      =/  failed  (reply:export now.bowl exports.state token.effect agent.effect protocol.effect [%failed %unresolved])
      $(effects (weld effects.failed t.effects), state state(exports state.failed))
    %=  $
      effects  t.effects
      cards
        :*  :*  %pass  (worker-wire token.effect agent.effect protocol.effect)
                %agent  [our.bowl agent.effect]  %poke  %peer-introduction-request-1
                !>(`command:pi`[recipient [%export token.effect ship.effect deadline.effect]])
            ==
            :*  %pass  (worker-wire token.effect agent.effect protocol.effect)
                %agent  [our.bowl agent.effect]
                %watch  /peer-introduction/v1/[recipient]/(scot %uv token.effect)
            ==
            cards
        ==
    ==
  ==
::
++  submit
  |=  [policy=policy:ip request=request:de]
  ^-  update
  (apply (submit:export now.bowl policy exports.state request))
::
++  sign
  |=  [wire=wire sign=sign:agent:gall]
  ^-  update
  ?.  ?=([%peer-export @ @ @ ~] wire)  [~ ~ state]
  =/  token  (slaw %uv i.t.t.t.wire)
  ?~  token  [~ ~ state]
  =/  job  (~(get by jobs.exports.state) u.token)
  ?~  job  [~ ~ state]
  ?>  ?=(^ todo.u.job)
  ?.  =([i.t.wire i.t.t.wire] [agent.i.todo.u.job protocol.i.todo.u.job])
    [~ ~ state]
  ?:  (lte deadline.request.u.job now.bowl)
    (apply (expire:export now.bowl exports.state))
  =/  result=(unit result:pi)
    ?-    -.sign
        %watch-ack
      ?~(p.sign ~ `[%failed %unresolved])
    ::
        %poke-ack
      ?~(p.sign ~ `[%failed %unresolved])
    ::
        %kick
      `[%failed %unresolved]
    ::
        %fact
      ?.  =(%peer-introduction-reply-1 p.cage.sign)  ~
      =/  reply  !<(reply:pi q.cage.sign)
      ?.  =(u.token id.reply)  ~
      `result.reply
    ==
  ?~  result  [~ ~ state]
  (apply (reply:export now.bowl exports.state u.token i.t.wire i.t.t.wire u.result))
::
++  timeout
  |=  deadline=@da
  ^-  update
  ?.  =(`deadline wake.state)  [~ ~ state]
  (apply (expire:export now.bowl exports.state))
::
++  restore
  ^-  update
  =/  restored  (apply (expire:export now.bowl exports.state))
  ?:  !=(wake.state wake.state.restored)  restored
  ?~  wake.state.restored  restored
  %=  restored
    cards  [[%pass /peer-export-timeout/(scot %da u.wake.state.restored) %arvo %b %wait u.wake.state.restored] cards.restored]
  ==
::
++  cancel
  ^-  update
  (apply (cancel:export exports.state))
--
