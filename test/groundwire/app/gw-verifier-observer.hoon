::  exercise the verifier's real introduction path before checking signatures.
/-  sc=scheme-coordinator, sr=scheme-record
/+  fixture=groundwire-chain-fixture, bridge=groundwire-introduction, records=scheme-record, default-agent
=|  stage=@ud
=>  |%
++  watch
  |=  [who=@p id=@uv]
  ^-  card:agent:gall
  [%pass /verify/(scot %uv id) %agent [who %groundwire-verifier] %watch /scheme/verify/v1/(scot %uv id)/7]
--
|%
+$  state-v1  [%1 value=@ud]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
++  on-init  `this
++  on-save  !>(`state-v1`[%1 stage])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  `this(stage value.version)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  ?>  =(%begin q.vase)
  ?>  =(0 stage)
  ?<  .^(? %j /(scot %p our.bowl)/fake/(scot %da now.bowl))
  =/  entries  attestations:bundle:fixture
  |-  ^-  (quip card:agent:gall _this)
  ?~  entries
    [~[(watch our.bowl 0v1)] this(stage 1)]
  ?>  =(~ (read-point:bridge our.bowl now.bowl who.i.entries))
  $(entries t.entries)
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card:agent:gall _this)
  ?>  ?=([%verify @ ~] wire)
  =/  id  (slav %uv i.t.wire)
  ?+    -.sign  (on-agent:def wire sign)
      %poke-ack
    ~|  [%verifier-request-nack id p.sign]
    ?>  =(~ p.sign)
    `this
      %watch-ack
    ?>  =(~ p.sign)
    ?>  =(id stage)
    =/  root  (make:fixture 42 ~)
    =/  child  (make:fixture 43 `who.root)
    =/  body=body:sr
      [%pointer [%groundwire who.child] %example /page 1 ~ [%content 0v42]]
    =/  signature
      [life=1 value=(sigh:as:(nol:nu:cric:crypto ring.child) (message:records body))]
    ::  reuse the original signature, but change the target in the second case.
    =/  record=record:sr
      [body [%groundwire-1 signature `(jam bundle:fixture)]]
    =.  body.record
      ?:  =(1 stage)  body
      [%pointer [%groundwire who.child] %example /page 1 ~ [%content 0v43]]
    :_  this
    :~  :*  %pass  wire  %agent  [our.bowl %groundwire-verifier]
            %poke  %scheme-verifier-request-1
            !>  ^-  verifier-request:sc
            [id 7 (add now.bowl ~m2) (verification:records record)]
        ==
    ==
      %fact
    ?>  =(id stage)
    ?>  =(%scheme-verifier-result-1 p.cage.sign)
    =/  reply  !<(verifier-result:sc q.cage.sign)
    ~|  [%verifier-result stage reply]
    ?>  =([id 7] [id.reply generation.reply])
    ?>  =(verdict.reply ?:(=(1 stage) %valid %invalid))
    =/  root  (make:fixture 42 ~)
    =/  child  (make:fixture 43 `who.root)
    =/  root-point  (need (read-point:bridge our.bowl now.bowl who.root))
    =/  child-point  (need (read-point:bridge our.bowl now.bowl who.child))
    ?>  =([2 pass.sat.root] (~(got by keys.root-point) 1))
    ?>  =([2 pass.sat.child] (~(got by keys.child-point) 1))
    ?>  =(`who.root sponsor.child-point)
    ?>  ?=(^ fief.root-point)
    :_  this(stage +(stage))
    :-  [%pass wire %agent [our.bowl %groundwire-verifier] %leave ~]
    ?:  =(1 stage)
      :~  [%pass /accepted %arvo %d %flog %text "groundwire verifier: unknown publisher accepted"]
          (watch our.bowl 0v2)
      ==
    ~[[%pass /done %arvo %d %flog %text "groundwire verifier: altered message rejected"]]
  ==
++  on-peek  on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--
