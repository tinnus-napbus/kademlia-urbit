::  local bridge to gw-btc; idle until its dependency becomes available.
/-  gw=groundwire-introduction, pi=peer-introduction, iq=introduction-queue
/+  bridge=groundwire-introduction, queue=introduction-queue, default-agent
/+  admin=introduction-admin
|%
+$  card  card:agent:gall
--
=|  state=state:gw
=>  |%
++  result-path
  |=  recipient=waiter:iq
  /peer-introduction/v1/[agent.recipient]/(scot %uv id.recipient)
::
++  apply
  |=  [bowl=bowl:gall action=action:iq]
  ^-  [(list card) state:gw]
  =.  queue.state  state.action
  =/  effects  effects.action
  =/  cards=(list card)  ~
  |-
  ?~  effects
    =/  next=(unit @da)  checking.state
    =/  jobs  ~(val by jobs.queue.state)
    =.  next
      |-
      ?~  jobs  next
      =/  deadlines  ~(val by waiters.i.jobs)
      =.  next
        |-
        ?~  deadlines  next
        $(deadlines t.deadlines, next `?~(next i.deadlines (min u.next i.deadlines)))
      $(jobs t.jobs)
    ?:  =(next wake.state)  [(flop cards) state]
    =?  cards  ?=(^ wake.state)
      [[%pass /timer/(scot %da u.wake.state) %arvo %b %rest u.wake.state] cards]
    =?  cards  ?=(^ next)
      [[%pass /timer/(scot %da u.next) %arvo %b %wait u.next] cards]
    [(flop cards) state(wake next)]
  ?-    -.i.effects
      %notify
    =?  state  ?=(%failed -.result.i.effects)
      %=  state
        failures  (~(put by failures.state) reason.result.i.effects +((~(gut by failures.state) reason.result.i.effects 0)))
        last-failure  `[now.bowl reason.result.i.effects]
      ==
    =/  recipient  recipient.i.effects
    %=  $
      effects  t.effects
      cards
        [[%give %fact ~[(result-path recipient)] %peer-introduction-reply-1 !>(`reply:pi`[id.recipient result.i.effects])] cards]
    ==
  ::
      %start
    ::  queued evidence is byte-bounded; decode only when its import starts.
    =/  value  (decode:bridge target.i.effects evidence.i.effects)
    ?~  value
      =/  failed
        (~(finish queue [now.bowl config.state queue.state]) token.i.effects [%failed %invalid])
      $(queue.state state.failed, effects (weld effects.failed t.effects))
    =.  checking.state  ~
    %=  $
      effects  t.effects
      cards
        :*  :*  %pass  /import/(scot %uv token.i.effects)  %agent  [our.bowl %gw-btc]
                %poke  %contact-import-1  !>(`import-request:gw`[token.i.effects u.value ~])
            ==
            cards
        ==
    ==
  ==
::
++  check
  |=  bowl=bowl:gall
  ^-  [(list card) state:gw]
  ?:  |(=(~ checking.state) =(~ active.queue.state))
    (apply bowl ~(prune queue [now.bowl config.state queue.state]))
  =/  current  (need active.queue.state)
  =/  ready
    %+  ready:bridge  target.current
    |=(who=@p (read-point:bridge our.bowl now.bowl who))
  ?.  |(ready (lte (need checking.state) now.bowl))
    (apply bowl ~(prune queue [now.bowl config.state queue.state]))
  =.  checking.state  ~
  %+  apply  bowl
  (~(finish queue [now.bowl config.state queue.state]) token.current ?:(ready [%ready ~] [%failed %unresolved]))
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init
  ^-  (quip card _this)
  =.  connected.state  |
  =.  reconciling.state  |
  =.  next.queue.state  (mod eny.bowl (bex 64))
  :_  this
  :~  [%pass /dependency %arvo %c %tire [~ ~]]
      [%pass /keys %arvo %j %public-keys ~]
  ==
++  on-save  !>(`state-v1:gw`[%1 state])
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  loaded  !<(versioned-state:gw old)
  =.  state
    ?-  -.loaded
      %1  state.loaded
    ==
  =.  connected.state  |
  =.  reconciling.state  &
  ::  gall retains subscriptions across reloads; retire the old worker watch
  ::  before dependency notification establishes a fresh acknowledged watch.
  :_  this
  :~  [%pass /worker %agent [our.bowl %gw-btc] %leave ~]
      [%pass /dependency %arvo %c %tire [~ ~]]
      [%pass /keys %arvo %j %public-keys ~]
  ==
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?>  =(our src):bowl
  ?:  =(%groundwire-introduction-admin-1 mark)
    =/  request  !<([expected=config:iq value=config:iq] vase)
    ?>  =(expected.request config.state)
    ?>  (config-valid:queue value.request)
    `this(config.state value.request)
  ?.  =(%peer-introduction-request-1 mark)  (on-poke:def mark vase)
  =/  command  !<(command:pi vase)
  =/  request  request.command
  =/  recipient=waiter:iq
    [recipient.command ?:(?=(%cancel -.request) id.request id.request)]
  ?>  (lte (met 0 id.recipient) 64)
  =/  action=action:iq
    ?-    -.request
        %cancel
      (~(cancel queue [now.bowl config.state queue.state]) recipient)
    ::
        %introduce
      ?.  connected.state  [queue.state ~[[%notify recipient [%failed %busy]]]]
      ?.  =(%groundwire-1 protocol.evidence.request)
        [queue.state ~[[%notify recipient [%failed %invalid]]]]
      (~(submit queue [now.bowl config.state queue.state]) recipient target.request evidence.request deadline.request)
    ::
        %export
      =/  result=result:pi
        ?:  (gth (met 0 target.request) 128)  [%failed %invalid]
        ?.  (lth now.bowl deadline.request)  [%failed %timeout]
        ?.  connected.state  [%failed %busy]
        =/  value=exported:gw
          ;;  exported:gw
          .^(* %gx /(scot %p our.bowl)/gw-btc/(scot %da now.bowl)/contact-bundle/v1/(scot %p target.request)/noun)
        ?:  ?=(%failed -.value)  [%failed %unverified]
        =/  evidence=evidence:pi  [%groundwire-1 (jam value.value)]
        ?~  (decode:bridge target.request evidence)  [%failed %too-large]
        ?:  =(~ attestations.value.value)  [%ordinary ~]
        [%exported evidence]
      [queue.state ~[[%notify recipient result]]]
    ==
  =^  cards  state  (apply bowl action)
  [cards this]
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?>  =(our src):bowl
  ?>  ?=([%peer-introduction %v1 @ @ ~] path)
  `this
++  on-leave
  |=  =path
  ^-  (quip card _this)
  `this
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?.  =(our src):bowl  ~
  ?:  ?=([%x %admin %v1 *] path)
    ``json+!>((adapter:admin t.t.t.path state))
  ?.  =(/x/status path)  (on-peek:def path)
  ``noun+!>([connected.state (usage:queue queue.state) active.queue.state checking.state])
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?:  =(/worker wire)
    ?+    -.sign  `this
        %watch-ack
      ?~  p.sign  `this(connected.state &)
      :_  this(connected.state |, reconciling.state &)
      ~[[%pass /reconnect %arvo %b %wait (add now.bowl ~s30)]]
    ::
        %kick
      :_  this(connected.state |, reconciling.state &)
      ~[[%pass /reconnect %arvo %b %wait (add now.bowl ~s30)]]
    ::
        %fact
      ?>  =(%contact-import-status-1 p.cage.sign)
      =/  status  !<((unit status:gw) q.cage.sign)
      =/  reconcile  reconciling.state
      =.  reconciling.state  |
      ?:  =(~ active.queue.state)  `this
      ?:  ?|  ?=(~ status)
              !=([id.u.status target.u.status] (need active.queue.state))
          ==
        ?.  reconcile  `this
        =.  checking.state  ~
        =^  cards  state
          %+  apply  bowl
          (~(finish queue [now.bowl config.state queue.state]) token:(need active.queue.state) [%failed %unresolved])
        [cards this]
      =.  worker.state
        `[now.bowl target.u.status -.phase.u.status ?:(?=(?(%verifying %complete) -.phase.u.status) ~ `(end [3 128] reason.phase.u.status))]
      ?:  ?=(%verifying -.phase.u.status)  `this
      ?:  ?=(%complete -.phase.u.status)
        =.  checking.state  `(add now.bowl ~s10)
        =^  cards  state  (check bowl)
        [cards this]
      =.  checking.state  ~
      =^  cards  state
        %+  apply  bowl
        (~(finish queue [now.bowl config.state queue.state]) id.u.status [%failed ?:(?=(%rejected -.phase.u.status) %invalid %unresolved)])
      [cards this]
    ==
  ?:  ?=([%import @ ~] wire)
    ?.  ?=(%poke-ack -.sign)  `this
    ?~  p.sign  `this
    =^  cards  state
      %+  apply  bowl
      (~(finish queue [now.bowl config.state queue.state]) (slav %uv i.t.wire) [%failed %busy])
    [cards this]
  (on-agent:def wire sign)
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?:  |(=(/reconnect wire) =(/dependency wire))
    ?:  connected.state  `this
    ?.  .^(? %gu /(scot %p our.bowl)/gw-btc/(scot %da now.bowl)/$)  `this
    :_  this
    ~[[%pass /worker %agent [our.bowl %gw-btc] %watch /contact-import/v1]]
  ?:  =(/keys wire)
    =^  cards  state  (check bowl)
    [cards this]
  ?:  ?=([%timer @ ~] wire)
    ?.  =(wake.state `(slav %da i.t.wire))  `this
    =.  wake.state  ~
    =^  cards  state  (check bowl)
    [cards this]
  (on-arvo:def wire sign-arvo)
++  on-fail  on-fail:def
--
