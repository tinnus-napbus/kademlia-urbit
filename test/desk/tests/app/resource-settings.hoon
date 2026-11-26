/-  admin=kademlia-admin
/+  *test, *test-jael, a=kademlia-admin-common
/=  kad  /app/kademlia
/=  routing  /app/content-routing
/=  discovery  /app/content-discovery
|%
++  exercise
  |=  [app=agent:gall name=@tas field=@t]
  ^-  tang
  =/  bowl=bowl:gall
    %*(. *bowl:gall our ~zod, src ~zod, dap name, now ~2026.11.26)
  =/  initial  on-init:~(. app bowl)
  =/  before=json  !<(json q:(need (need (on-peek:+.initial /x/admin/v1/settings))))
  =/  defaults=json  !<(json q:(need (need (on-peek:+.initial /x/admin/v1/defaults))))
  ?>  ?=([%o *] before)
  =/  value=json
    [%o (~(put by p.before) field [%s '1.024'])]
  =/  mark=@tas  (cat 3 name '-admin-1')
  =/  changed  (on-poke:+.initial mark !>(`command:admin`[before value]))
  =/  after=json  !<(json q:(need (need (on-peek:+.changed /x/admin/v1/settings))))
  =/  zero=json  [%o (~(put by p.before) field [%s '0'])]
  ;:  weld
    (expect-eq !>(1.024) !>((atom:a after field %ud)))
    (expect-eq !>(defaults) !>(!<(json q:(need (need (on-peek:+.changed /x/admin/v1/defaults))))))
    (expect-fail |.((on-poke:+.initial mark !>(`command:admin`[before zero]))))
    (expect-fail |.((on-poke:+.changed mark !>(`command:admin`[before value]))))
  ==
++  test-kademlia-resource-settings
  (with-jael |.((exercise kad %kademlia 'verification-bytes')))
++  test-routing-resource-settings
  (with-jael |.((exercise routing %content-routing 'lookup-bytes')))
++  test-discovery-resource-settings
  (with-jael |.((exercise discovery %content-discovery 'replica-bytes')))
++  test-outbound-resource-settings
  (with-jael |.((exercise kad %kademlia 'response-peer-bytes')))
--
