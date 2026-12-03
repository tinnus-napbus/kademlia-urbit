/-  sc=scheme-coordinator, cs=content-scheme
/+  *test, commands=groundwire-bootstrap, registry=content-scheme, bridge=groundwire-introduction
/=  bootstrap  /app/groundwire-bootstrap
|%
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %groundwire-bootstrap, now ~2026.11.27)
++  initial
  ^-  agent:gall
  +:on-init:~(. bootstrap bowl)
++  with-world
  |=  [available=? existing=? test=(trap tang)]
  ^-  tang
  =/  result
    %+  mock  [test %9 2 %0 1]
    |=  [ref=* path=*]
    ^-  (unit (unit))
    ?:  ?=([%gu *] path)  ``available
    ?:  ?=([%gx *] path)
      =/  snapshot=snapshot:sc  [1 default-registry:registry]
      =?  snapshot  existing
        snapshot(registry registry.snapshot(entries (~(put by entries.registry.snapshot) %groundwire [1 `%other-verifier & ~])))
      ``snapshot
    ~
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-scry p.result] !!)
    %2  p.result
  ==
++  dependency
  |=  app=agent:gall
  (on-arvo:app /dependency [%clay %tire %& ~])
++  ready
  ^-  agent:gall
  +:(dependency initial)
++  test-absent-worker-is-idle
  %^  with-world  |  |
  |.
  (expect-eq !>(~) !>(-:(dependency initial)))
++  test-probe-before-registration
  %^  with-world  &  |
  |.
  ;:  weld
    (expect-eq !>(~[[%pass /worker %agent [~zod %gw-btc] %watch /contact-import/v1]]) !>(-:(dependency initial)))
    (expect-eq !>(~) !>(-:(dependency ready)))
    (expect-eq !>(~) !>(-:(on-agent:ready /worker [%fact %contact-import-status-1 !>(~)])))
  ==
++  test-existing-registration-is-preserved
  %^  with-world  &  &
  |.
  =/  out  (on-agent:ready /worker [%watch-ack ~])
  ;:  weld
    (expect-eq !>(~[[%pass /worker %agent [~zod %gw-btc] %leave ~]]) !>(-.out))
    (expect-eq !>(~) !>(-:(dependency +.out)))
  ==
++  test-defaults-are-acknowledged-in-order
  %^  with-world  &  |
  |.
  =/  out  (on-agent:ready /worker [%watch-ack ~])
  =/  todo  (commands:commands ~zod)
  =/  token=@ud  1
  =|  errors=tang
  |-
  ?~  todo
    ;:  weld
      errors
      (expect-eq !>(~[[%pass /worker %agent [~zod %gw-btc] %leave ~]]) !>(-.out))
      (expect-eq !>(~) !>(-:(dependency +.out)))
    ==
  =.  errors
    %+  weld  errors
    %+  expect-eq
      !>(~[[%pass /configure/(scot %ud token) %agent [~zod agent.i.todo] %poke cage.i.todo]])
    !>(-.out)
  $(out (on-agent:+.out /configure/(scot %ud token) [%poke-ack ~]), todo t.todo, token +(token))
++  test-nack-retries-with-new-token
  %^  with-world  &  |
  |.
  =/  begun  +:(on-agent:ready /worker [%watch-ack ~])
  =/  denied  (on-agent:begun /configure/1 [%poke-ack `~])
  =/  host  bowl
  =/  later  ~(. +.denied host(now ~2026.11.27..00.00.30))
  =/  retried  (on-arvo:later /retry/(scot %da ~2026.11.27..00.00.30) [%behn %wake ~])
  ;:  weld
    (expect-eq !>(1) !>((lent -.denied)))
    (expect-eq !>(/configure/2) !>(+<:(snag 0 -.retried)))
    (expect-eq !>(~) !>(-:(on-agent:+.retried /configure/1 [%poke-ack ~])))
  ==
++  test-reload-rechecks-worker
  %^  with-world  &  |
  |.
  =/  begun  +:(on-agent:ready /worker [%watch-ack ~])
  =/  restored  +:(on-load:initial on-save:begun)
  (expect-eq !>(~[[%pass /worker %agent [~zod %gw-btc] %watch /contact-import/v1]]) !>(-:(dependency restored)))
++  test-status-is-local
  =/  host  bowl
  =/  remote  ~(. initial host(src ~nec))
  (expect-eq !>(~) !>((on-peek:remote /x/status)))
::
++  test-unavailable-worker-does-not-register
  %^  with-world  &  |
  |.
  =/  denied  (on-agent:ready /worker [%watch-ack `~])
  ;:  weld
    (expect-eq !>(1) !>((lent -.denied)))
    (expect-eq !>(/retry/(scot %da ~2026.11.27..00.00.30)) !>(+<:(snag 0 -.denied)))
  ==
::
++  test-worker-loss-requires-another-handshake
  %^  with-world  |  |
  |.
  =/  old=state:commands
    %*(. *state:commands connected &, probing &, pending (commands:commands ~zod))
  =/  out  (step:commands bowl old)
  ;:  weld
    (expect-eq !>(~) !>(-.out))
    (expect-eq !>(|) !>(connected.+.out))
    (expect-eq !>(|) !>(probing.+.out))
    (expect-eq !>(pending.old) !>(pending.+.out))
  ==
::
++  test-default-seed-and-public-evidence
  =/  bundle  (need (decode:bridge seed:commands [%groundwire-1 seed-bundle:commands]))
  ;:  weld
    (expect-eq !>(~bolhul-wacbel-winmyr-rabtul--tochus-lorfeb-finsut-daplyd) !>(seed:commands))
    (expect-eq !>(1) !>((lent attestations.bundle)))
    (expect-eq !>(seed:commands) !>(who:(snag 0 attestations.bundle)))
    (expect-eq !>(seed:commands) !>(`@p`fig:ex:(com:nu:cric:crypto pass:(snag 0 attestations.bundle))))
    (expect-eq !>(~) !>(public.bundle))
    (expect-eq !>(9) !>((lent (commands:commands ~zod))))
  ==
::
++  test-default-seed-does-not-bootstrap-itself
  (expect-eq !>(8) !>((lent (commands:commands seed:commands))))
::
++  test-default-seeds-exclude-only-self
  =/  hosts=(list @p)  ~[~zod seed:commands public-seed:commands]
  =|  errors=tang
  |-
  ?~  hosts  errors
  =/  todo  (commands:commands i.hosts)
  =/  command  (snag (sub (lent todo) 2) todo)
  =.  errors
    %+  weld  errors
    %+  expect-eq
      !>(`registry-command:cs`[%set-seeds %groundwire (~(del in (silt seeds:commands)) i.hosts)])
    !>(!<(registry-command:cs q.cage.command))
  $(hosts t.hosts)
--
