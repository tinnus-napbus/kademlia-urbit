::  one non-fake receiver; real introduction, jael, and record verification.
/-  spider
/+  *ph-io
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m4
;<  ~  bind:m  start-azimuth
;<  ~  bind:m  (spawn ~bud)
;<  ~  bind:m  (init-ship ~bud |)
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %bitcoin-client")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %bitcoin-client")
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %gw-btc")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %gw-btc")
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %groundwire-introduction")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %groundwire-introduction")
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %groundwire-verifier")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %groundwire-verifier")
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %gw-verifier-observer")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %gw-verifier-observer")
;<  ~  bind:m  (dojo ~bud ":gw-verifier-observer &noun %begin")
;<  ~  bind:m  (wait-for-output ~bud "groundwire verifier: altered message rejected")
;<  ~  bind:m  end
(pure:m !>(~))
