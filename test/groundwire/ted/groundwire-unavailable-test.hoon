::  deliberately do not boot gw-btc; exercise a real gall watch nack.
/-  spider
/+  *ph-io
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m2
;<  ~  bind:m  start-azimuth
;<  ~  bind:m  (spawn ~bud)
;<  ~  bind:m  (init-ship ~bud |)
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %groundwire-introduction")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %groundwire-introduction")
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %gw-recovery-observer")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %gw-recovery-observer")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %unavailable")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: missing gw-btc unavailable")
;<  ~  bind:m  end
(pure:m !>(~))
