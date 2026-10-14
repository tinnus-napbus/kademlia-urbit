::  actual gall subscriber; assertions and retained observations stay in guest.
/-  *content-client
/+  default-agent
|%
+$  observation  [generation=@ud stage=?(%empty %published %retry %deleted)]
+$  command
  $%  [%watch token=@tas]
      [%await token=@tas value=observation]
      [%leave token=@tas]
      [%check-left token=@tas]
      [%barrier token=@tas]
  ==
--
=|  count=@ud
=|  frozen=(unit @ud)
=|  snapshot=(unit @tas)
=|  expected=(unit [token=@tas value=observation])
=|  seen=(set observation)
=|  barrier=(unit @tas)
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
::
++  on-init  `this
++  on-save  !>([count frozen snapshot expected seen barrier])
++  on-load
  |=  old=vase
  =/  saved  !<([count=@ud frozen=(unit @ud) snapshot=(unit @tas) expected=(unit [token=@tas value=observation]) seen=(set observation) barrier=(unit @tas)] old)
  `this(count count.saved, frozen frozen.saved, snapshot snapshot.saved, expected expected.saved, seen seen.saved, barrier barrier.saved)
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card:agent:gall _this)
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  =/  command  ;;(command q.vase)
  ?-    -.command
      %watch
    =.  frozen  ~
    =.  snapshot  `token.command
    [~[[%pass /progress %agent [our.bowl %content-client-progress-source] %watch-as %content-client-progress-1 /~/content-client/v1/publications]] this]
  ::
      %await
    ?:  (~(has in seen) value.command)
      [~[[%pass /report %arvo %d %flog %text "{(trip dap.bowl)} {(trip token.command)}"]] this]
    `this(expected `[token.command value.command])
  ::
      %leave
    =.  frozen  `count
    =.  barrier  `token.command
    :_  this
    :~  [%pass /progress %agent [our.bowl %content-client-progress-source] %leave ~]
        [%pass /progress %agent [our.bowl %content-client-progress-source] %poke %progress-barrier !>([dap.bowl token.command 1])]
    ==
  ::
      %check-left
    ?>  ?=(^ frozen)
    ?>  =(count u.frozen)
    =.  barrier  `token.command
    [~[[%pass /progress %agent [our.bowl %content-client-progress-source] %poke %progress-barrier !>([dap.bowl token.command 1])]] this]
  ::
      %barrier
    ?>  =(`token.command barrier)
    ?>  ?=(^ frozen)
    ?>  =(count u.frozen)
    [~[[%pass /report %arvo %d %flog %text "{(trip dap.bowl)} {(trip token.command)}"]] this(barrier ~)]
  ==
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card:agent:gall _this)
  ?>  =(wire /progress)
  ?+    -.sign  (on-agent:def wire sign)
      %watch-ack
    ?>  ?=(~ p.sign)
    `this
  ::
      %poke-ack
    ?>  ?=(~ p.sign)
    `this
  ::
      %fact
    ::  retain unexpected delivery as evidence; a crashing handler would roll
    ::  back the counter and could make the later negative assertion pass.
    =.  count  +(count)
    ?^  frozen  `this
    ?>  =(%content-client-progress-1 p.cage.sign)
    =/  value=content-client-progress  !<(content-client-progress q.cage.sign)
    ?>  ?=(%publications -.value)
    =?  seen  =(~ values.value)  (~(put in seen) [0 %empty])
    =/  entry  (~(get by values.value) 0v1)
    =?  seen  ?=(^ entry)
      =/  detail=publication-detail  u.entry
      =?  seen  ?=(?(%published %deleted) phase.detail)
        (~(put in seen) [generation.detail phase.detail])
      =/  retries
        %+  skim  ~(val by tasks.detail)
        |=  task=publication-task-progress
        &(=(%retire role.task) =(%queued stage.task) ?=(^ retry-at.task))
      ?~  retries  seen
      ?>  ?=(~ retained.detail)
      ?>  =(%withdrawing phase.detail)
      (~(put in seen) [generation.detail %retry])
    =/  cards=(list card:agent:gall)  ~
    =?  cards  ?=(^ snapshot)
      ~[[%pass /report %arvo %d %flog %text "{(trip dap.bowl)} {(trip u.snapshot)}"]]
    =.  snapshot  ~
    ?~  expected  [cards this]
    ?.  (~(has in seen) value.u.expected)  [cards this]
    [[[%pass /report %arvo %d %flog %text "{(trip dap.bowl)} {(trip token.u.expected)}"] cards] this(expected ~)]
  ==
++  on-peek  on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--
