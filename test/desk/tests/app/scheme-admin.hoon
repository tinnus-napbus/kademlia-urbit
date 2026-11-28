/-  cs=content-scheme
/+  *test, *test-jael, a=kademlia-admin-common, admin=scheme-admin
/=  app  /app/kademlia
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %kademlia, now ~2026.11.10)
++  test-registration-cas-and-routing
  %-  with-jael
  |.
  =/  initial  on-init:~(. app bowl)
  =/  before=json
    !<(json q:(need (need (on-peek:+.initial /x/admin/v1/schemes/start/50))))
  =/  revision=@ud  (atom:a before 'revision' %ud)
  =/  command=[expected=@ud change=registry-command:cs]
    [revision [%register %example %example-verifier]]
  =/  registered  (on-poke:+.initial %scheme-admin-1 !>(command))
  =/  joined
    (on-poke:+.registered %scheme-admin-1 !>(`[expected=@ud change=registry-command:cs]`[+(revision) [%join %example]]))
  ;:  weld
    (expect-fail |.((on-poke:+.registered %scheme-admin-1 !>(command))))
    (expect !>(?=(^ (on-peek:+.joined /x/admin/v1/scheme/example/peers/start/10))))
    (expect !>(?=(^ (on-peek:+.joined /x/admin/v1/verification/start/50))))
    (expect !>(?=(^ (on-peek:+.joined /x/admin/v1/scheme/example/summary))))
    (expect-fail |.((on-peek:+.joined /x/admin/v1/scheme/example/peers/start/0)))
  ==
++  test-remote-scheme-admin-rejected
  %-  with-jael
  |.
  =/  remote  on-init:~(. app %*(. bowl src ~nec))
  ;:  weld
    (expect-eq !>(~) !>((on-peek:+.remote /x/admin/v1/schemes/start/50)))
    (expect-eq !>(~) !>((on-peek:+.remote /x/admin/v1/verification/start/50)))
    (expect-eq !>(~) !>((on-peek:+.remote /x/admin/v1/scheme/urbit/summary)))
    (expect-fail |.((on-poke:+.remote %scheme-admin-1 !>(`[expected=@ud change=registry-command:cs]`[1 [%leave %urbit]]))))
  ==
++  test-json-controls
  =/  decoded
    %-  decode:admin
    %-  pairs:enjs:format
    ~[['expected' [%s '2']] ['scheme' [%s 'example']] ['action' [%s 'set-seeds']] ['seeds' [%a ~[[%s '~wes'] [%s '~wes']]]]]
  ;:  weld
    (expect-eq !>(`[expected=@ud change=registry-command:cs]`[2 [%set-seeds %example (~(put in *(set @p)) ~wes)]]) !>(decoded))
    (expect-fail |.((decode:admin (pairs:enjs:format ~[['expected' [%s '2']] ['scheme' [%s 'example']] ['action' [%s 'destroy']]]))))
  ==
--
