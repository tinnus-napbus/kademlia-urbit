::  live two-ship retrieval probe; no directory agents are required for success.
::  locally poke [~peer /g/x/1/content-client-direct-probe//1/fixture] with %noun.
::  inspect /x/status/json for passed, or /x/result/noun for the full result.
/-  *content-client
/+  engine=content-client-engine, default-agent
=/  state=content-client-state  initial:engine
=|  last=(unit content-client-result-1)
=>  |%
++  collect
  |=  action=action:engine
  ^-  [(list card:agent:gall) content-client-state (unit content-client-result-1)]
  =/  cards=(list card:agent:gall)  ~
  =/  effects  cards.action
  |-
  ?~  effects  [(flop cards) next.action last]
  =/  effect  i.effects
  ?:  ?=(?(%complete-1 %notify-1) -.effect)
    $(effects t.effects, last `result.effect)
  $(effects t.effects, cards [effect cards])
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init
  [~[[%pass /publish %grow /fixture [%noun 42]]] this]
++  on-save  !>([%1 state last])
++  on-load
  |=  old=vase
  =/  saved  !<([%1 content-client-state (unit content-client-result-1)] old)
  `this(state +<.saved, last +>.saved)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  =/  source=spar:ames  !<(spar:ames vase)
  =.  last  ~
  =/  out
    %-  collect
    (~(request engine [state bowl]) 0v1 [%get [%direct (shax (jam [%noun 42])) ~[[%scry source]]]])
  [-.out this(state +<.out, last +>.out)]
++  on-arvo
  |=  [=wire =sign-arvo]
  =/  out
    (collect (~(arvo-sign engine [state bowl]) wire sign-arvo))
  [-.out this(state +<.out, last +>.out)]
++  on-peek
  |=  =path
  ?:  =(path /x/status)
    ?.  =(src.bowl our.bowl)  ~
    ``json+!>(s+?~(last 'pending' ?:(?=(%get -.u.last) 'passed' 'failed')))
  ?:  =(path /x/result)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>(last)
  (on-peek:def path)
++  on-agent  on-agent:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
