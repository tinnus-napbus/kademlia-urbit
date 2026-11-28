/-  admin-types=kademlia-admin
/+  *test, *test-jael
/=  app  /app/content-discovery
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %content-discovery, now ~2026.10.1)
++  read
  |=  agent=agent:gall
  ^-  json
  !<(json q:(need (need (on-peek:agent /x/admin/v1/settings))))
++  test-settings-and-stale-update
  %-  with-jael
  |.
  =/  initial  on-init:~(. app bowl)
  =/  before=json  (read +.initial)
  ?>  ?=([%o *] before)
  =/  after=json
    [%o (~(put by (~(put by p.before) 'verbosity' [%s 'debug'])) 'request-timeout' [%s '~m9'])]
  =/  changed  (on-poke:+.initial %content-discovery-admin-1 !>(`command:admin-types`[before after]))
  ;:  weld
    (expect-eq !>(before) q:(need (need (on-peek:+.changed /x/admin/v1/defaults))))
    (expect-eq !>(after) !>((read +.changed)))
    %-  expect-fail
    |.  (on-poke:+.changed %content-discovery-admin-1 !>(`command:admin-types`[before after]))
  ==
++  test-invalid-config-rejected
  %-  with-jael
  |.
  =/  initial  on-init:~(. app bowl)
  =/  before=json  (read +.initial)
  ?>  ?=([%o *] before)
  =/  after=json  [%o (~(put by p.before) 'request-timeout' [%s '~s0'])]
  %-  expect-fail
  |.  (on-poke:+.initial %content-discovery-admin-1 !>(`command:admin-types`[before after]))
++  test-remote-admin-is-inaccessible
  %-  with-jael
  |.
  =/  remote  on-init:~(. app %*(. bowl src ~nec))
  ;:  weld
    (expect-eq !>(~) !>((on-peek:+.remote /x/admin/v1/summary)))
    (expect-eq !>(~) !>((on-peek:+.remote /x/admin/v1/defaults)))
    (expect-eq !>(~) !>((on-peek:+.remote /x/admin/v1/scheme/groundwire/topics/start/50)))
    %-  expect-fail
    |.  (on-poke:+.remote %content-discovery-admin-1 !>(`command:admin-types`[~ ~]))
  ==
++  test-inspection-is-read-only
  %-  with-jael
  |.
  =/  initial  on-init:~(. app bowl)
  =/  before=vase  on-save:+.initial
  =/  result  (on-peek:+.initial /x/admin/v1/summary)
  ;:  weld
    (expect !>(?=(^ result)))
    (expect !>(?=(^ (on-peek:+.initial /x/admin/v1/scheme/groundwire/topics/start/50))))
    (expect !>(?=(^ (on-peek:+.initial /x/admin/v1/scheme/groundwire/origins/start/50))))
    (expect !>(?=(^ (on-peek:+.initial /x/admin/v1/scheme/urbit/origins/start/50))))
    (expect-eq before on-save:+.initial)
    (expect !>(?=(^ (on-peek:+.initial /x/admin/v1/active/start/50))))
    (expect !>(?=(^ (on-peek:+.initial /x/admin/v1/pending/start/50))))
    (expect !>(?=(^ (on-peek:+.initial /x/admin/v1/delivery/start/50))))
  ==
--
