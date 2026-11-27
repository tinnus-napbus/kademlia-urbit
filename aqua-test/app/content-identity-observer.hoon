::  guest-local pki and signature assertions; no host-side typed state scries.
/-  *content-routing-agent
/-  vb=verb
/+  default-agent, cr=content-routing, kad=kademlia, adapter=content-record-adapter
=|  awaiting=(unit @p)
|%
+$  state-v1  [%1 value=(unit @p)]
+$  versioned-state
  $%  state-v1
  ==
--
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init  `this
++  on-save  !>(`state-v1`[%1 awaiting])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  `this(awaiting value.version)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  =/  command
    ;;(?([%check peer=@p content=digest life=@ud rift=@ud] [%forge peer=@p content=digest]) q.vase)
  ?<  .^(? %j /(scot %p our.bowl)/fake/(scot %da now.bowl))
  =/  state=content-state
    state:!<(content-saved-state .^(^vase %gx /(scot %p our.bowl)/content-routing/(scot %da now.bowl)/dbug/state/noun))
  ?:  ?=(%forge -.command)
    =/  record=record  (~(got by origins.state) (provider-key:cr content.command))
    ?>  ?=(%provider -.record)
    ?>  =(2 life.signature.value.record)
    ::  relabel a life-2 signature as life 1. the receiver must verify against
    ::  the requested key, not its newest key or the sender's current identity.
    =/  payload=@  (jam (routing-record:adapter record(life.signature.value 1)))
    :_  this(awaiting `peer.command)
    :-  [%pass /reply %agent [our.bowl %content-routing] %watch /verb/events-plus]
    :_  ~
    :*  %pass  /forged  %agent  [peer.command %content-routing]
        %poke  %content-routing-message
        !>(`content-message`[%scheme-v1 %content-routing-v2 [%store 0v1 %urbit (provider-key:cr content.command) payload]])
    ==
  ?>  =(life.command .^(@ud %j /(scot %p our.bowl)/life/(scot %da now.bowl)/(scot %p peer.command)))
  ?>  =(rift.command .^(@ud %j /(scot %p our.bowl)/rift/(scot %da now.bowl)/(scot %p peer.command)))
  =/  entries=leased-records
    (routing-leases:adapter now.bowl (~(got by replicas.scheme.state) [%urbit (provider-key:cr content.command)]))
  ?>  ?=([* ~] entries)
  =/  record=record  value.i.entries
  ?>  ?=(%provider -.record)
  ?>  =(life.command life.signature.value.record)
  ?>  =(provider.body.value.record (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) peer.command))
  =/  public=(unit [crypto-suite=@ud =pass])
    .^  (unit [crypto-suite=@ud =pass])  %j
      /(scot %p our.bowl)/puby/(scot %da now.bowl)/(scot %p peer.command)/(scot %ud life.command)
    ==
  ?>  ?=(^ public)
  ?>  =(1 crypto-suite.u.public)
  ?>  ?:  =(1 life.command)  &
      ~|  %aqua-key-life-did-not-change-public-key
      !=(public .^((unit [crypto-suite=@ud =pass]) %j /(scot %p our.bowl)/puby/(scot %da now.bowl)/(scot %p peer.command)/1))
  =/  cub  (com:nu:cric:crypto pass.u.public)
  ?>  (safe:as:cub value.signature.value.record (provider-message:cr body.value.record))
  [~[[%pass /checked %arvo %d %flog %text "identity life {(scow %ud life.command)} rift {(scow %ud rift.command)} verified"]] this]
++  on-agent
  |=  [=wire =sign:agent:gall]
  ?:  ?=([%fact %verb-event-plus *] sign)
    ?>  ?=(^ awaiting)
    =/  event=event-plus:vb  !<(event-plus:vb q.cage.sign)
    ?.  =(src.event u.awaiting)  `this
    ?.  ?=([%on-poke %content-routing-message *] cause.event)  `this
    ~|  [%identity-unexpected-response event expected=(mug `content-message`[%scheme-v1 %content-routing-v2 [%stored 0v1 [%rejected %invalid]]])]
    ?>  =(mug.cause.event (mug `content-message`[%scheme-v1 %content-routing-v2 [%stored 0v1 [%rejected %invalid]]]))
    :_  this(awaiting ~)
    :~  [%pass /reply %agent [our.bowl %content-routing] %leave ~]
        [%pass /checked %arvo %d %flog %text "identity forged signature rejected"]
    ==
  ?:  ?=([%watch-ack ~] sign)  `this
  ?>  ?=([%poke-ack ~] sign)
  `this
++  on-peek   on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
