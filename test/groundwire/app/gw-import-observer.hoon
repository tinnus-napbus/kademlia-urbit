::  guest-local assertions: no keys or verifier verdicts are injected here.
/-  pi=peer-introduction, gw=groundwire-introduction
/+  fixture=groundwire-chain-fixture, bridge=groundwire-introduction, default-agent
=|  waiting=?
|%
+$  state-v1  [%1 value=?]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
++  on-init  `this(waiting |)
++  on-save  !>(`state-v1`[%1 waiting])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  `this(waiting value.version)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  ?>  =(%begin q.vase)
  ?<  waiting
  ?<  .^(? %j /(scot %p our.bowl)/fake/(scot %da now.bowl))
  =/  entries  attestations:bundle:fixture
  |-  ^-  (quip card:agent:gall _this)
  ?~  entries
    :_  this(waiting &)
    ~[[%pass /import %agent [our.bowl %groundwire-introduction] %watch /peer-introduction/v1/gw-import-observer/0v1]]
  ?~  (read-point:bridge our.bowl now.bowl who.i.entries)
    $(entries t.entries)
  ~|(%fixture-peer-already-known !!)
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card:agent:gall _this)
  ?>  waiting
  ?>  =(wire /import)
  ?+    -.sign  (on-agent:def wire sign)
      %watch-ack
    ?>  =(~ p.sign)
    :_  this
    :~  :*  %pass  /import  %agent  [our.bowl %groundwire-introduction]
            %poke  %peer-introduction-request-1
            !>  ^-  command:pi
            [%gw-import-observer %introduce 0v1 target:bundle:fixture [%groundwire-1 (jam bundle:fixture)] (add now.bowl ~m2)]
        ==
    ==
      %poke-ack
    ~|  [%fixture-introduction-nack p.sign]
    ?>  =(~ p.sign)
    `this
      %fact
    ?>  =(%peer-introduction-reply-1 p.cage.sign)
    =/  reply  !<(reply:pi q.cage.sign)
    ~|  [%fixture-introduction-result reply]
    ?>  =(0v1 id.reply)
    ?>  ?=(%ready -.result.reply)
    =/  status=(unit status:gw)
      ;;  (unit status:gw)
      .^(* %gx /(scot %p our.bowl)/gw-btc/(scot %da now.bowl)/contact-import/v1/noun)
    ?>  ?=(^ status)
    ?>  ?=(%complete -.phase.u.status)
    ?>  =(2 installed.u.status)
    =/  root  (make:fixture 42 ~)
    =/  child  (make:fixture 43 `who.root)
    =/  root-point  (need (read-point:bridge our.bowl now.bowl who.root))
    =/  child-point  (need (read-point:bridge our.bowl now.bowl who.child))
    ?>  =(1 life.root-point)
    ?>  =(1 life.child-point)
    ?>  =([2 pass.sat.root] (~(got by keys.root-point) 1))
    ?>  =([2 pass.sat.child] (~(got by keys.child-point) 1))
    ?>  =(`who.root sponsor.child-point)
    ?>  ?=(^ fief.root-point)
    :_  this(waiting |)
    :~  [%pass /import %agent [our.bowl %groundwire-introduction] %leave ~]
        [%pass /done %arvo %d %flog %text "groundwire import: two verified peers installed and routable"]
    ==
  ==
++  on-peek  on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--
