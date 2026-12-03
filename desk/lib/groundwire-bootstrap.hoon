::  defaults for a newly discovered groundwire installation, in ack order.
/-  cs=content-scheme, ip=peer-introduction-policy, rb=record-budget
/+  budget=record-budget
|%
+$  state
  [done=$~(| ?) probing=$~(| ?) connected=$~(| ?) pending=(list [agent=@tas =cage]) token=@ud wake=(unit @da)]
+$  action  [(list card:agent:gall) state]
+$  state-v1  [%1 state=state]
+$  versioned-state
  $%  state-v1
  ==
::
++  seed
  ^-  @p
  ~bolhul-wacbel-winmyr-rabtul--tochus-lorfeb-finsut-daplyd
::
++  public-seed
  ^-  @p
  ~martem-bitbur-ralrem-falsyl--finreb-mishes-havsec-daplyd
::
++  seeds
  ^-  (list @p)
  ~[seed public-seed]
::
::  public life-1 attestation, exported 2026-11-27; direct ip fief, no sponsors.
::  this is bootstrap evidence, not a trust exemption or a private boot feed.
++  seed-bundle
  ^-  @
  0w2H.KJXi1.oN2oD.7QyvV.EWnc1.2pTIV.PKd02.i4f0P.PIbIy.AHyC5.npGG0.g0mor.I216t.Skv0w.7cQ-1.CuZm3.30V9X.Ztl4~.TFjy7.PMxRO.FGGnP.OZj6e.WJ7Rq.esIXZ.03ebk.g-36Q.O9AnV.mH~R3.eqfTK.sD3EI.i9DoZ.ijBS~.e8F6r.co1g0.pXHv4.wcswt.rJCUX.KamHc.rb0DD.7~Czz.EJHlX.gG1Fm.QcBTs.1n-6~.M0Jz4.9ysvi.9~CzF.sM49D.uPDeU.Q098g.Y3feM.KOaiK.aoltC.GE101.7o0Az.6Wchq.XIXU3.F01TG.Moo79.fvHGE.D-Zas.g-u4e.Kldli.-unGo.NTlE-.HhPBD.16xVB.1Da3B.yA3dF.MrGoQ.GFA8j.Y69t0.s9HAU.LilLL.Zg2Ny.Hw094.gRrtQ.cqPpK.wOGZQ.hALmw.p2PvE.0UBHa.SczsW.IhqWc.r2WdP.uN~g1
::
++  commands
  |=  our=@p
  ^-  (list [agent=@tas =cage])
  ;:  weld
  ^-  (list [agent=@tas =cage])
  :~  [%kademlia %scheme-registry-command-1 !>(`registry-command:cs`[%register %groundwire %groundwire-verifier])]
      [%kademlia %peer-introduction-policy-1 !>(`command:ip`[%adapter %groundwire-1 `%groundwire-introduction])]
      [%kademlia %peer-introduction-policy-1 !>(`command:ip`[%require %groundwire (silt ~[%groundwire-1])])]
      [%kademlia %scheme-record-budget-1 !>(`command:rb`[%groundwire `groundwire:budget])]
      [%content-routing %scheme-record-budget-1 !>(`command:rb`[%groundwire `groundwire:budget])]
      [%content-discovery %scheme-record-budget-1 !>(`command:rb`[%groundwire `groundwire:budget])]
  ==
  ^-  (list [agent=@tas =cage])
  ?:  =(our seed)  ~
  ~[[%kademlia %peer-introduction-policy-1 !>(`command:ip`[%seed %groundwire seed `(my ~[[%groundwire-1 seed-bundle]])])]]
  ^-  (list [agent=@tas =cage])
  ~[[%kademlia %scheme-registry-command-1 !>(`registry-command:cs`[%set-seeds %groundwire (~(del in (silt seeds)) our)])]]
  ^-  (list [agent=@tas =cage])
  ~[[%kademlia %scheme-registry-command-1 !>(`registry-command:cs`[%join %groundwire])]]
  ==
::
++  live
  |=  [bowl=bowl:gall who=@tas]
  .^(? %gu /(scot %p our.bowl)/[who]/(scot %da now.bowl)/$)
::
++  retry
  |=  [bowl=bowl:gall old=state]
  ^-  action
  ?^  wake.old  [~ old]
  =/  deadline  (add now.bowl ~s30)
  [~[[%pass /retry/(scot %da deadline) %arvo %b %wait deadline]] old(wake `deadline)]
::
++  step
  |=  [bowl=bowl:gall old=state]
  ^-  action
  ?:  done.old  [~ old]
  ?.  (live bowl %gw-btc)  [~ old(connected |, probing |)]
  ?.  (levy `(list @tas)`~[%kademlia %content-routing %content-discovery %groundwire-introduction %groundwire-verifier] |=(who=@tas (live bowl who)))
    (retry bowl old)
  ?.  connected.old
    ?:  probing.old  [~ old]
    :_  old(probing &)
    ~[[%pass /worker %agent [our.bowl %gw-btc] %watch /contact-import/v1]]
  ?~  pending.old  [~ old]
  =.  token.old  +(token.old)
  :_  old
  ~[[%pass /configure/(scot %ud token.old) %agent [our.bowl agent.i.pending.old] %poke cage.i.pending.old]]
--
