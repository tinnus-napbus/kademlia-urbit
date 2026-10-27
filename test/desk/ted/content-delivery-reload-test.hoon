::  reload content agents with one handed-off store and one queued store.
/-  spider, *content-client, *content-client-test
/-  cra=content-routing-agent, cda=content-discovery-agent
/+  *ph-io, cr=content-routing
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m5
|^
;<  ~  bind:m  start-simple
;<  ~  bind:m  (init-ship ~bud &)
;<  ~  bind:m  (init-ship ~wes &)
;<  ~  bind:m  (configure ~bud ~wes)
;<  ~  bind:m  (configure ~wes ~bud)
;<  ~  bind:m  (send-hi ~bud ~wes)
::  establish a real lookup/store round trip before disabling the receiver.
::  a successful hi alone does not populate the routing table.
=/  value=(cask)  [%noun 0]
=/  warm=content-client-observer-command
  [%start 0v0 [%routing-count [%put (digest-cask:cr value) 1] 2 0] [%put value `~h6]]
;<  ~  bind:m  (dojo ~bud ":content-client-test-observer &noun {<warm>}")
;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer /operation/0v0 complete")
;<  ~  bind:m  (scenario %content-routing 0v1)
;<  ~  bind:m  (scenario %content-discovery 0v4)
;<  ~  bind:m  end
(pure:m !>(~))
::
++  configure
  |=  [who=@p peer=@p]
  =/  m  (strand ,~)
  =/  routing=content-command:cra
    [%set-config [2 1 2 ~s20 ~d1 ~h12 2 65.536 64 10.000]]
  =/  discovery=discovery-command:cda
    [%set-config [2 1 2 ~s20 ~d1 ~h12 2 65.536 64 8 10.000]]
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command [%set-seeds ~[{(scow %p peer)}]]")
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command [%set-request-timeout ~s30]")
  ;<  ~  bind:m  (dojo who ":content-routing &content-routing-command {<routing>}")
  (dojo who ":content-discovery &content-discovery-command {<discovery>}")
::
++  scenario
  |=  [agent=?(%content-routing %content-discovery) id=@uv]
  =/  m  (strand ,~)
  ::  only the receiver's content agent is offline. kademlia remains available,
  ::  so publication reaches real remote store delivery instead of lookup failure.
  ;<  ~  bind:m  (suspend ~wes agent)
  ;<  ~  bind:m  (dojo ~bud ":content-recovery-observer &noun [%watch agent=%{(trip agent)}]")
  ;<  ~  bind:m  (wait-for-output ~bud "recovery {(trip agent)} ready")
  ;<  ~  bind:m  (publish agent id | 1)
  ;<  ~  bind:m  (publish agent +(id) | 2)
  ;<  ~  bind:m  (wait-for-output ~bud "recovery {(trip agent)} pending")
  ::  the observer compares the entire saved state across the actual gall reload.
  ;<  ~  bind:m  (suspend ~bud agent)
  ;<  ~  bind:m  (dojo ~bud "|rein %kademlia [%.y %{(trip agent)}]")
  ;<  ~  bind:m  (wait-for-output ~bud "recovery {(trip agent)} reloaded")
  ;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer all complete")
  ;<  ~  bind:m  (check agent 1)
  ::  revival delivers the old store. its late response must not resurrect an
  ::  operation or duplicate its callback. a new write must use the same gate.
  ;<  ~  bind:m  (dojo ~bud ":content-recovery-observer &noun [%drain ~]")
  ;<  ~  bind:m  (wait-for-output ~bud "recovery {(trip agent)} drain armed")
  ;<  ~  bind:m  (dojo ~wes "|rein %kademlia [%.y %{(trip agent)}]")
  ;<  ~  bind:m  (wait-for-output ~wes "gall: bumped %{(trip agent)}")
  ::  ames may be backing off the old delivery. fence its acknowledgement
  ::  before starting the new operation's short logical deadline.
  ;<  ~  bind:m  (dojo ~bud ":content-recovery-observer &noun [%await-drain ~]")
  ;<  ~  bind:m  (wait-for-output ~bud "recovery {(trip agent)} drained")
  ;<  ~  bind:m  (publish agent (add id 2) & 1)
  ;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer /operation/{(scow %uv (add id 2))} complete")
  (check agent 0)
::
++  suspend
  |=  [who=@p agent=@tas]
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo who "|rein %kademlia [%.n %{(trip agent)}]")
  ;<  ~  bind:m  (wait-for-output who ">=")
  ;<  ~  bind:m  (dojo who ":content-recovery-observer &noun [%stopped agent=%{(trip agent)}]")
  (wait-for-output who "recovery {(trip agent)} stopped")
::
++  publish
  |=  [agent=?(%content-routing %content-discovery) id=@uv recovered=? number=@ud]
  =/  value=(cask)  [%noun number]
  =/  content=digest  (digest-cask:cr value)
  =/  revision=@ud  ?:(recovered 2 1)
  =/  expected=content-client-expectation
    ?:  =(%content-routing agent)
      [%routing-count [%put content revision] ?:(recovered 2 1) ?:(recovered 0 1)]
    [%discovery-count revision ?:(recovered 2 1) ?:(recovered 0 1)]
  =/  command=content-client-request-1
    ?:  =(%content-routing agent)  [%put value `~h6]
    [%set-topic /(cat 3 'recovery-' (scot %ud number)) [%cas (dec revision)] [%test content 1] `~h6]
  =/  input=content-client-observer-command  [%start id expected command]
  (dojo ~bud ":content-client-test-observer &noun {<input>}")
::
++  check
  |=  [agent=@tas active=@ud]
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo ~bud ":content-recovery-observer &noun [%check active={(scow %ud active)}]")
  (wait-for-output ~bud "recovery {(trip agent)} checked {(scow %ud active)}")
--
