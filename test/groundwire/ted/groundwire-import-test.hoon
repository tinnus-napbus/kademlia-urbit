::  one non-fake receiver, real gw-btc and jael, deterministic bitcoin data.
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
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %gw-import-observer")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %gw-import-observer")
;<  ~  bind:m  (dojo ~bud ":gw-import-observer &noun %begin")
;<  ~  bind:m  (wait-for-output ~bud "groundwire import: two verified peers installed and routable")
;<  ~  bind:m  end
(pure:m !>(~))
