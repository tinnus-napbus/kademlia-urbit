::  recovery assertions stay inside the guest; no verdict or jael injection.
/-  pi=peer-introduction, gw=groundwire-introduction, sc=scheme-coordinator, sr=scheme-record
/+  fixture=groundwire-chain-fixture, bridge=groundwire-introduction, records=scheme-record, default-agent
=|  [stage=@ud late=? seen=(set @uv)]
|%
+$  state-v1  [%1 value=[s=@ud l=? ids=(set @uv)]]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
++  on-init  `this(late |)
++  on-save  !>(`state-v1`[%1 [stage late seen]])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  =+  value.version
  `this(stage s, late l, seen ids)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  ?:  =(%connect q.vase)
    :_  this
    ~[[%pass /worker %agent [our.bowl %gw-btc] %watch /contact-import/v1]]
  ?:  =(%unavailable q.vase)
    ?>  =(0 stage)
    :_  this
    ~[[%pass /import/0v0 %agent [our.bowl %groundwire-introduction] %watch /peer-introduction/v1/gw-recovery-observer/0v0]]
  ?>  =(%next q.vase)
  ?>  (lth stage 6)
  =.  stage  +(stage)
  ?<  .^(? %j /(scot %p our.bowl)/fake/(scot %da now.bowl))
  =/  id  (scot %uv stage)
  ?:  (lte stage 2)
    ?>  =(~ (read-point:bridge our.bowl now.bowl target:bundle:fixture))
    :_  this
    ~[[%pass /import/[id] %agent [our.bowl %groundwire-introduction] %watch /peer-introduction/v1/gw-recovery-observer/[id]]]
  ?>  late
  :_  this
  ~[[%pass /verify/[id] %agent [our.bowl %groundwire-verifier] %watch /scheme/verify/v1/[id]/9]]
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card:agent:gall _this)
  ?:  =(/worker wire)
    ?+    -.sign  (on-agent:def wire sign)
        %watch-ack
      ?>  =(~ p.sign)
      :_  this
      ~[[%pass /ready %arvo %d %flog %text "groundwire recovery: observer ready"]]
        %fact
      ?>  =(%contact-import-status-1 p.cage.sign)
      =/  status  !<((unit status:gw) q.cage.sign)
      ?.  &(=(2 stage) ?=([~ * * * * [%complete ~] *] status))  `this
      ?>  =(2 installed.u.status)
      :_  this(late &)
      ~[[%pass /late %arvo %d %flog %text "groundwire recovery: late import completed"]]
    ==
  ?>  ?=([?(%import %verify) @ ~] wire)
  =/  id  (slav %uv i.t.wire)
  ?+    -.sign  (on-agent:def wire sign)
      %poke-ack
    ~|  [%recovery-nack wire p.sign]
    ?>  =(~ p.sign)
    `this
      %watch-ack
    ?>  =(~ p.sign)
    ?>  =(stage id)
    ?:  (lte stage 2)
      =/  bundle  bundle:fixture
      =?  bundle  =(1 stage)
        bundle(attestations (slag 1 attestations.bundle))
      :_  this
      :~  :*  %pass  wire  %agent  [our.bowl %groundwire-introduction]
              %poke  %peer-introduction-request-1
              !>  ^-  command:pi
              [%gw-recovery-observer %introduce id target.bundle [%groundwire-1 (jam bundle)] (add now.bowl ?:(=(2 stage) ~s3 ~m1))]
          ==
      ==
    =/  life  (min 3 (sub stage 2))
    =/  root  (version:fixture 42 ~ life)
    =/  child  (version:fixture 43 `who.root life)
    =/  body=body:sr
      [%pointer [%groundwire who.child] %example /page 1 ~ [%content 0v42]]
    =/  record=record:sr
      :+  body  %groundwire-1
      :+  [life (sigh:as:(nol:nu:cric:crypto ring.child) (message:records body))]
        ~
      (jam (version-bundle:fixture ?:(=(6 stage) 1 life)))
    :_  this
    :~  :*  %pass  wire  %agent  [our.bowl %groundwire-verifier]
            %poke  %scheme-verifier-request-1
            !>(`verifier-request:sc`[id 9 (add now.bowl ~m1) (verification:records record)])
        ==
    ==
      %fact
    ~|  [%unexpected-recovery-result stage wire]
    ?>  =(stage id)
    ?<  (~(has in seen) id)
    =.  seen  (~(put in seen) id)
    ?:  =(%import i.wire)
      ?>  =(%peer-introduction-reply-1 p.cage.sign)
      =/  reply  !<(reply:pi q.cage.sign)
      ?>  =(id id.reply)
      ?>  =(result.reply [%failed ?:(=(0 stage) %busy ?:(=(1 stage) %invalid %timeout))])
      ::  keep the timed-out subscription: a duplicate late terminal reply
      ::  will fail the stage/id assertion after the fresh request begins.
      :_  this
      ~[[%pass /result %arvo %d %flog %text ?:(=(0 stage) "groundwire recovery: missing gw-btc unavailable" ?:(=(1 stage) "groundwire recovery: missing sponsor rejected" "groundwire recovery: caller timed out"))]]
    ?>  =(%scheme-verifier-result-1 p.cage.sign)
    =/  reply  !<(verifier-result:sc q.cage.sign)
    ?>  =([id 9 %valid] reply)
    =/  life  (min 3 (sub stage 2))
    =/  root  (version:fixture 42 ~ life)
    =/  child  (version:fixture 43 `who.root life)
    =/  point  (need (read-point:bridge our.bowl now.bowl who.child))
    =/  sponsor  (need (read-point:bridge our.bowl now.bowl who.root))
    ?>  =([life ?:(=(3 life) 1 0)] [life.point rift.point])
    ?>  =([life ?:(=(3 life) 1 0)] [life.sponsor rift.sponsor])
    ?>  =([2 pass.sat.child] (~(got by keys.point) life))
    ?>  =([2 pass.sat.root] (~(got by keys.sponsor) life))
    ?>  =(`who.root sponsor.point)
    :_  this
    :~  [%pass wire %agent [our.bowl %groundwire-verifier] %leave ~]
        [%pass /result %arvo %d %flog %text "groundwire recovery: verified stage {(scow %ud stage)}"]
    ==
  ==
++  on-peek  on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--
