::  real azimuth keys, a continuity breach, and a blocked delivery's recovery.
/-  spider, *content-client, *content-client-test, *content-routing-agent
/+  *ph-io, cr=content-routing
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  mode=?(%signatures %delivery %reload)
  ?~  q.argument  %signatures
  (need ;;((unit ?(%signatures %delivery %reload)) q.argument))
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m10
|^
;<  ~  bind:m  start-azimuth
;<  ~  bind:m  (spawn ~bud)
;<  ~  bind:m  (spawn ~wes)
;<  ~  bind:m  (boot ~bud ~wes)
;<  ~  bind:m  (boot ~wes ~bud)
;<  ~  bind:m  (send-hi ~bud ~wes)
;<  ~  bind:m  (publish ~wes 0v1 42 1 2 0)
;<  ~  bind:m  (await ~wes 0v1)
;<  ~  bind:m  (check 42 1 0)
;<  ~  bind:m
  ?:  =(%signatures mode)  (pure:(strand ,~) ~)
  block-deliveries
;<  ~  bind:m
  ?.  =(%reload mode)  (pure:(strand ,~) ~)
  suspend-survivor
::  the standard helper waits for jael's rift update.
;<  ~  bind:m  (breach-and-hear ~wes ~bud)
;<  ~  bind:m
  ?.  =(%reload mode)  (pure:(strand ,~) ~)
  resume-survivor
::  reuse the azimuth identity without spawning it again; keys are now life 2.
;<  ~  bind:m  (boot ~wes ~bud)
;<  ~  bind:m  (send-hi ~bud ~wes)
;<  ~  bind:m  (publish ~wes 0v1 43 1 2 0)
;<  ~  bind:m  (await ~wes 0v1)
;<  ~  bind:m  (check 43 2 1)
;<  ~  bind:m
  (dojo ~wes ":content-identity-observer &noun [%forge peer=~bud content={(scow %uv (digest-cask:cr [%noun 43]))}]")
;<  ~  bind:m  (wait-for-output ~wes "identity forged signature rejected")
;<  ~  bind:m
  ?:  =(%signatures mode)  (pure:(strand ,~) ~)
  recover-deliveries
;<  ~  bind:m  end
(pure:m !>(~))
::
++  block-deliveries
  =/  m  (strand ,~)
  ::  keep jael and ames alive, but stop processing content stores.
  ;<  ~  bind:m  (dojo ~wes "|rein %kademlia [%.n %content-routing]")
  ;<  ~  bind:m  (wait-for-output ~wes ">=")
  ;<  ~  bind:m  (dojo ~wes ":content-recovery-observer &noun [%stopped %content-routing]")
  ;<  ~  bind:m  (wait-for-output ~wes "recovery content-routing stopped")
  ;<  ~  bind:m  (dojo ~bud ":content-recovery-observer &noun [%watch %content-routing]")
  ;<  ~  bind:m  (wait-for-output ~bud "recovery content-routing ready")
  ;<  ~  bind:m  (publish ~bud 0v1 100 1 1 1)
  ;<  ~  bind:m  (publish ~bud 0v2 101 1 1 1)
  ;<  ~  bind:m  (wait-for-output ~bud "recovery content-routing pending")
  ;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer all complete")
  ::  logical timeout leaves one gall delivery outstanding across the breach.
  ;<  ~  bind:m  (dojo ~bud ":content-client-test-observer &noun [%delivery 0v0 %content-routing 1 0]")
  (wait-for-output ~bud "content-client-test-observer /delivery/0v0 checked")
::
++  recover-deliveries
  =/  m  (strand ,~)
  ;<  ~  bind:m  (publish ~bud 0v3 100 2 2 0)
  ;<  ~  bind:m  (await ~bud 0v3)
  ;<  ~  bind:m  (dojo ~bud ":content-client-test-observer &noun [%delivery 0v1 %content-routing 0 0]")
  (wait-for-output ~bud "content-client-test-observer /delivery/0v1 checked")
::
++  suspend-survivor
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo ~bud "|rein %kademlia [%.n %content-routing]")
  ;<  ~  bind:m  (wait-for-output ~bud ">=")
  ;<  ~  bind:m  (dojo ~bud ":content-recovery-observer &noun [%stopped %content-routing]")
  (wait-for-output ~bud "recovery content-routing stopped")
::
++  resume-survivor
  =/  m  (strand ,~)
  ::  jael has observed the breach while this agent could not receive it.
  ;<  ~  bind:m  (dojo ~bud "|rein %kademlia [%.y %content-routing]")
  ;<  ~  bind:m  (wait-for-output ~bud "gall: bumped %content-routing")
  ;<  ~  bind:m  (dojo ~bud ":content-client-test-observer &noun [%delivery 0v2 %content-routing 0 0]")
  (wait-for-output ~bud "content-client-test-observer /delivery/0v2 checked")
::
++  boot
  |=  [who=@p peer=@p]
  =/  m  (strand ,~)
  ;<  ~  bind:m  (init-ship who |)
  ::  the minimal test base omits azimuth from its bill for fake-ship tests.
  ;<  ~  bind:m  (dojo who "|start %base %eth-watcher")
  ;<  ~  bind:m  (wait-for-output who ">=")
  ;<  ~  bind:m  (dojo who "|start %base %azimuth")
  ;<  ~  bind:m  (wait-for-output who ">=")
  ;<  ~  bind:m  (dojo who ":azimuth &noun [%refresh-rate ~s5]")
  ;<  ~  bind:m  (dojo who ":azimuth &azimuth-poke [%kick ~]")
  =/  cfg=content-command
    [%set-config [2 1 2 ~s20 ~d1 ~h12 2 65.536 64 10.000]]
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command [%set-seeds ~[{(scow %p peer)}]]")
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command [%set-request-timeout ~s30]")
  (dojo who ":content-routing &content-routing-command {<cfg>}")
::
++  publish
  |=  [who=@p id=@uv number=@ud revision=@ud accepted=@ud timed-out=@ud]
  =/  value=(cask)  [%noun number]
  =/  input=content-client-observer-command
    [%start id [%routing-count [%put (digest-cask:cr value) revision] accepted timed-out] [%put value `~h6]]
  (dojo who ":content-client-test-observer &noun {<input>}")
::
++  await
  |=  [who=@p id=@uv]
  %+  (set-timeout ,~)  ~m1
  (wait-for-output who "content-client-test-observer /operation/{(scow %uv id)} complete")
::
++  check
  |=  [number=@ud life=@ud rift=@ud]
  =/  m  (strand ,~)
  ;<  ~  bind:m
    (dojo ~bud ":content-identity-observer &noun [%check peer=~wes content={(scow %uv (digest-cask:cr [%noun number]))} life={(scow %ud life)} rift={(scow %ud rift)}]")
  (wait-for-output ~bud "identity life {(scow %ud life)} rift {(scow %ud rift)} verified")
--
