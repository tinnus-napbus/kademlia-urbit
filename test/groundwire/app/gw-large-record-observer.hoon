::  real record evidence and guest-local assertions; never a verifier oracle.
/-  cs=content-scheme, ss=scheme-record-service, sr=scheme-record, rb=record-budget
/+  fixture=groundwire-chain-fixture, records=scheme-record, proof=groundwire-record
/+  bridge=groundwire-introduction, default-agent
=|  root=(unit _(make:fixture 42 ~))
=|  bundle=(unit @)
=|  pending=(map @uv [app=@tas publish=? value=record:sr])
=>
|%
++  record
  |=  app=@tas
  ^-  record:sr
  =/  sponsor  (need root)
  =/  child  (make:fixture 43 `who.sponsor)
  =/  body=body:sr
    ?:  =(%content-routing app)
      [%pointer [%groundwire who.child] %example /large 1 ~ [%content 0v42]]
    [%catalog [%groundwire who.child] /large 1 ~2100.1.1 | [%gmi 0v42 1]]
  :+  body  %groundwire-1
  :+  [1 (sigh:as:(nol:nu:cric:crypto ring.child) (message:records body))]
    ~
  (need bundle)
--
|%
+$  state-v1  [%1 value=[r=(unit _(make:fixture 42 ~)) p=(map @uv [app=@tas publish=? value=record:sr]) b=(unit @)]]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
++  on-init  `this
++  on-save  !>(`state-v1`[%1 [root pending bundle]])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  =+  value.version
  `this(root r, pending p, bundle b)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?:  =(%scheme-record-reply-1 mark)
    =/  reply  !<(reply:ss vase)
    ?>  ?=([@ ~] reply-path.reply)
    =/  id  (slav %uv i.reply-path.reply)
    =/  expected  (~(got by pending) id)
    ~|  [%large-record-failed id result.reply]
    ?>  ?=(%done -.result.reply)
    ?>  &(!truncated.result.reply =(~ rejected.result.reply) =(~ timed-out.result.reply))
    ?>  (~(has in accepted.result.reply) ~wes)
    ?.  publish.expected
      ?>  =(~[value.expected] records.result.reply)
      :_  this(pending (~(del by pending) id))
      ~[[%pass /report %arvo %d %flog %text "groundwire large: {(scow %uv id)} complete"]]
    :_  this(pending (~(del by pending) id))
    ~[[%pass /report %arvo %d %flog %text "groundwire large: {(scow %uv id)} complete"]]
  ?>  =(%noun mark)
  =/  command
    !<  $%  [%setup ~]
            [%budgets ~]
            [%refresh ~]
            [%check life=@ud]
            [%run id=@uv app=@tas publish=?]
        ==
    vase
  ?:  ?=(%budgets -.command)
    :_  this
    ~[[%pass /budget/content-routing %agent [our.bowl %content-routing] %poke %scheme-record-budget-1 !>(`command:rb`[%groundwire `[65.536 1.052.672 1.122.304 4.194.304]])]]
  ?:  ?=(%check -.command)
    =/  sponsor  (make:fixture 42 ~)
    =/  child  (make:fixture 43 `who.sponsor)
    =/  point  (need (read-point:bridge our.bowl now.bowl who.sponsor))
    =/  target  (need (read-point:bridge our.bowl now.bowl who.child))
    ?>  =([life.command 1] [life.point rift.point])
    ?>  =([1 0 `who.sponsor] [life.target rift.target sponsor.target])
    :_  this
    ~[[%pass /report %arvo %d %flog %text "groundwire large: sponsor life {(scow %ud life.command)} installed"]]
  ?:  ?=(%setup -.command)
    ?<  .^(? %j /(scot %p our.bowl)/fake/(scot %da now.bowl))
    ?>  =(~ (read-point:bridge our.bowl now.bowl who:(make:fixture 42 ~)))
    =?  root  =(our.bowl ~bud)  `peer:(history:fixture long-length:fixture)
    =?  bundle  ?=(^ root)  `(jam (long-bundle:fixture u.root))
    :_  this
    ~[[%pass /register %agent [our.bowl %kademlia] %poke %scheme-registry-command-1 !>(`registry-command:cs`[%register %groundwire %groundwire-verifier])]]
  ?:  ?=(%refresh -.command)
    =/  old  (record %content-routing)
    =/  fresh  (extend:fixture 42 ~ +(long-length:fixture) 102 (need root))
    =.  root  `fresh
    =.  bundle  `(jam (long-bundle:fixture fresh))
    =/  updated  (need (refresh:proof old bundle))
    ?>  =(updated (record %content-routing))
    ?>  =(body.old body.updated)
    ?>  !=(evidence.old evidence.updated)
    :_  this
    ~[[%pass /report %arvo %d %flog %text "groundwire large: sponsor evidence refreshed"]]
  ?>  |(=(%content-routing app.command) =(%content-discovery app.command))
  =/  value  (record app.command)
  =/  bytes  (met 3 (jam value))
  ?>  &((gth bytes 65.536) (lth bytes 1.122.304))
  =/  request=command:ss
    :+  dap.bowl  /(scot %uv id.command)
    ?:  publish.command  [%publish value]
    :-  %find
    ?:  =(%content-routing app.command)
      [%pointer (publisher:records body.value) %example /large]
    [%topic %groundwire /large]
  :_  this(pending (~(put by pending) id.command [app.command publish.command value]))
  ~[[%pass /run %agent [our.bowl app.command] %poke %scheme-record-command-1 !>(request)]]
++  on-agent
  |=  [=wire =sign:agent:gall]
  ?>  ?=(%poke-ack -.sign)
  ~|  [%large-record-nack wire p.sign]
  ?>  =(~ p.sign)
  ?:  =(/register wire)
    :_  this
    ~[[%pass /overlay %agent [our.bowl %kademlia] %poke %scheme-registry-command-1 !>(`registry-command:cs`?:(=(our.bowl ~wes) [%join %groundwire] [%set-seeds %groundwire (silt ~[~wes])]))]]
  ?:  =(/overlay wire)
    :_  this
    ~[[%pass /budget/kademlia %agent [our.bowl %kademlia] %poke %scheme-record-budget-1 !>(`command:rb`[%groundwire `[65.536 1.052.672 1.122.304 4.194.304]])]]
  ?.  ?=([%budget @ ~] wire)  `this
  ?:  =(%kademlia i.t.wire)
    :_  this
    ~[[%pass /report %arvo %d %flog %text "groundwire large: registry ready"]]
  ?:  =(%content-discovery i.t.wire)
    :_  this
    ~[[%pass /report %arvo %d %flog %text "groundwire large: configured"]]
  :_  this
  ~[[%pass /budget/content-discovery %agent [our.bowl %content-discovery] %poke %scheme-record-budget-1 !>(`command:rb`[%groundwire `[65.536 1.052.672 1.122.304 4.194.304]])]]
++  on-peek  on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--
