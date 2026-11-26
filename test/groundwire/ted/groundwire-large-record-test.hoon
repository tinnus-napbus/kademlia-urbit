::  actual confidential-comet evidence across ames, not padded dummy proofs.
/-  spider
/+  *ph-io, fixture=groundwire-chain-fixture
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m15
|^
;<  ~  bind:m  start-azimuth
;<  ~  bind:m  (spawn ~bud)
;<  ~  bind:m  (spawn ~wes)
;<  ~  bind:m  (boot ~bud)
;<  ~  bind:m  (boot ~wes)
;<  ~  bind:m  (send-hi ~bud ~wes)
;<  ~  bind:m  (run 0v1 %content-routing &)
;<  ~  bind:m  (check long-length:fixture)
;<  ~  bind:m  (run 0v2 %content-routing |)
;<  ~  bind:m  (run 0v3 %content-discovery &)
;<  ~  bind:m  (run 0v4 %content-discovery |)
;<  ~  bind:m  (dojo ~bud ":bitcoin-client &noun [%tip 102]")
;<  ~  bind:m  (dojo ~wes ":bitcoin-client &noun [%tip 102]")
;<  ~  bind:m  (dojo ~bud ":gw-large-record-observer &noun [%refresh ~]")
;<  ~  bind:m  (wait-for-output ~bud "groundwire large: sponsor evidence refreshed")
;<  ~  bind:m  (run 0v5 %content-routing &)
;<  ~  bind:m  (check +(long-length:fixture))
;<  ~  bind:m  (run 0v6 %content-routing |)
;<  ~  bind:m  (run 0v7 %content-discovery &)
;<  ~  bind:m  (run 0v8 %content-discovery |)
;<  ~  bind:m  end
(pure:m !>(~))
++  boot
  |=  who=@p
  =/  m  (strand ,~)
  ;<  ~  bind:m  (init-ship who |)
  ;<  ~  bind:m  (start who %bitcoin-client)
  ;<  ~  bind:m  (dojo who ":bitcoin-client &noun %long")
  ;<  ~  bind:m  (wait-for-output who "groundwire fixture: large chain ready")
  ;<  ~  bind:m  (start who %gw-btc)
  ;<  ~  bind:m  (start who %groundwire-introduction)
  ;<  ~  bind:m  (start who %groundwire-verifier)
  ;<  ~  bind:m  (start who %kademlia)
  ;<  ~  bind:m  (start who %gw-large-record-observer)
  ;<  ~  bind:m  (dojo who ":gw-large-record-observer &noun [%setup ~]")
  ;<  ~  bind:m  (wait-for-output who "groundwire large: registry ready")
  ;<  ~  bind:m  (start who %content-routing)
  ;<  ~  bind:m  (start who %content-discovery)
  ;<  ~  bind:m  (dojo who ":gw-large-record-observer &noun [%budgets ~]")
  (wait-for-output who "groundwire large: configured")
++  start
  |=  [who=@p app=@tas]
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo who "|start %gw-kad-tests %{(trip app)}")
  (wait-for-output who "gall: booted %{(trip app)}")
++  run
  |=  [id=@uv app=@tas publish=?]
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo ~bud ":gw-large-record-observer &noun [%run {(scow %uv id)} %{(trip app)} {<publish>}]")
  (wait-for-output ~bud "groundwire large: {(scow %uv id)} complete")
++  check
  |=  life=@ud
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo ~wes ":gw-large-record-observer &noun [%check {(scow %ud life)}]")
  (wait-for-output ~wes "groundwire large: sponsor life {(scow %ud life)} installed")
--
