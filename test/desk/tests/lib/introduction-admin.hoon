/-  gw=groundwire-introduction, iq=introduction-queue, ip=peer-introduction-policy, ka=kademlia-agent
/+  admin=introduction-admin, a=kademlia-admin-common, queue=introduction-queue, *test
|%
++  test-config-roundtrip-and-bounds
  =/  cfg  default-config:queue
  ;:  weld
    (expect-eq !>(cfg) !>((config-read:admin (config-json:admin cfg))))
    (expect !>((config-valid:queue cfg)))
    (expect !>(!(config-valid:queue cfg(max-targets 0))))
    (expect !>(!(config-valid:queue cfg(timeout ~d2))))
    (expect !>(!(config-valid:queue cfg(max-bytes 1.073.741.825))))
  ==
++  test-bootstrap-json-and-payload-omission
  =/  value
    %-  decode:admin
    %-  pairs:enjs:format
    :~  ['expected' [%s '1']]  ['action' [%s 'seed']]
        ['scheme' [%s 'groundwire']]  ['ship' [%s '~wet']]
        ['evidence' (pairs:enjs:format ~[['groundwire-1' [%s '0wG']]])]
    ==
  =|  state=agent-state:ka
  =.  seeds.policy.introductions.state
    (my ~[[%groundwire (my ~[[~wet (my ~[[%groundwire-1 42]])]])]])
  =/  page  (inspect:admin /seeds/groundwire/start/1 state)
  ;:  weld
    (expect-eq !>(`[expected=@ud change=command:ip]`[1 [%seed %groundwire ~wet `(my ~[[%groundwire-1 42]])]]) !>(value))
    (expect-eq !>((en:json:html page)) !>((en:json:html (envelope:a ~[(pairs:enjs:format ~[['ship' [%s '~wet']] ['evidence' [%a ~[(pairs:enjs:format ~[['protocol' [%s 'groundwire-1']] ['bytes' [%s '1']]])]]]])] `~wet))))
    (expect-fail |.((inspect:admin /adapters/start/0 state)))
  ==
++  test-adapter-defaults-and-empty-queue
  =|  state=state:gw
  ;:  weld
    (expect-eq !>((config-json:admin default-config:queue)) !>((adapter:admin /settings state)))
    (expect-eq !>((envelope:a ~ ~)) !>((adapter:admin /pending/start/50 state)))
  ==
--
