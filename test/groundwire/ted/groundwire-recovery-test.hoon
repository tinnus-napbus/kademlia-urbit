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
;<  ~  bind:m  (dojo ~bud "|start %gw-kad-tests %gw-recovery-observer")
;<  ~  bind:m  (wait-for-output ~bud "gall: booted %gw-recovery-observer")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %connect")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: observer ready")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %next")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: missing sponsor rejected")
;<  ~  bind:m  (dojo ~bud ":bitcoin-client &noun %hold")
;<  ~  bind:m  (wait-for-output ~bud "groundwire fixture: holding headers")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %next")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: caller timed out")
;<  ~  bind:m  (dojo ~bud ":bitcoin-client &noun %release")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: late import completed")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %next")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: verified stage 3")
;<  ~  bind:m  (dojo ~bud ":bitcoin-client &noun [%tip 102]")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %next")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: verified stage 4")
;<  ~  bind:m  (dojo ~bud ":bitcoin-client &noun [%tip 103]")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %next")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: verified stage 5")
;<  ~  bind:m  (dojo ~bud ":gw-recovery-observer &noun %next")
;<  ~  bind:m  (wait-for-output ~bud "groundwire recovery: verified stage 6")
;<  ~  bind:m  end
(pure:m !>(~))
