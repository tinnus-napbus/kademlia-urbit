::  one-time defaults, gated by the groundwire worker's versioned interface.
/-  sc=scheme-coordinator
/+  boot=groundwire-bootstrap, default-agent
=|  state=state:boot
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
++  on-init
  [~[[%pass /dependency %arvo %c %tire [~ ~]]] this]
++  on-save  !>(`state-v1:boot`[%1 state])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state:boot old)
  =.  state
    ?-  -.loaded
      %1  state.loaded
    ==
  =.  state  state(probing |, connected |, wake ~)
  [~[[%pass /dependency %arvo %c %tire [~ ~]]] this]
++  on-poke  on-poke:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?.  =(our src):bowl  ~
  ?.  =(/x/status path)  ~
  ``noun+!>([done.state probing.state remaining=(lent pending.state) wake.state])
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card:agent:gall _this)
  ?:  =(/worker wire)
    ?:  done.state  `this
    ?+    -.sign  `this
        %watch-ack
      ?^  p.sign
        =/  out  (retry:boot bowl state(probing |, connected |))
        [-.out this(state +.out)]
      =.  connected.state  &
      ?^  pending.state
        =/  out  (step:boot bowl state)
        [-.out this(state +.out)]
      ::  existing registrations are operator-owned, including custom verifiers.
      =/  snapshot
        .^(snapshot:sc %gx /(scot %p our.bowl)/kademlia/(scot %da now.bowl)/schemes/v1/scheme-registry-1)
      ?:  (~(has by entries.registry.snapshot) %groundwire)
        [~[[%pass /worker %agent [our.bowl %gw-btc] %leave ~]] this(state state(done &, probing |))]
      =/  out  (step:boot bowl state(pending (commands:boot our.bowl)))
      [-.out this(state +.out)]
    ::
        %kick
      =/  out  (retry:boot bowl state(probing |, connected |))
      [-.out this(state +.out)]
    ==
  ?:  ?=([%configure @ ~] wire)
    ?.  &(?=(%poke-ack -.sign) =(i.t.wire (scot %ud token.state)) ?=(^ pending.state))  `this
    ?^  p.sign
      =/  out  (retry:boot bowl state)
      [-.out this(state +.out)]
    =/  next=state:boot  state(pending t.pending.state)
    ?^  pending.next
      =/  out  (step:boot bowl next)
      [-.out this(state +.out)]
    [~[[%pass /worker %agent [our.bowl %gw-btc] %leave ~]] this(state next(done &, probing |))]
  (on-agent:def wire sign)
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card:agent:gall _this)
  ?:  =(/dependency wire)
    ?>  ?=([%clay %tire *] sign-arvo)
    ?:  ?&(?=(^ pending.state) connected.state (live:boot bowl %gw-btc))  `this
    =/  out  (step:boot bowl state)
    [-.out this(state +.out)]
  ?:  ?=([%retry @ ~] wire)
    ?.  =(wake.state `(slav %da i.t.wire))  `this
    =/  out  (step:boot bowl state(wake ~))
    [-.out this(state +.out)]
  (on-arvo:def wire sign-arvo)
++  on-fail  on-fail:def
--
