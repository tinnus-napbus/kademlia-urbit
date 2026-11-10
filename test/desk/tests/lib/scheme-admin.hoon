/-  ss=scheme-record-service, sr=scheme-record
/+  *test, admin=scheme-admin, a=kademlia-admin-common
|%
++  test-replica-preview-and-quarantine
  =|  state=state:ss
  =/  item=entry:ss
    [[[%provider [%example 42] 0v42 1 ~2027.1.1 [%serve ~[[%custom %secret 'do-not-expose']]]] 'secret-proof'] 0v42 ~2027.1.1 0v1]
  =.  quarantine.state
    (~(put by quarantine.state) [%example [%all ~]] 0v2)
  =/  value=json  (record-json:admin item state ~2026.11.10)
  ?>  ?=(%o -.value)
  ;:  weld
    (expect-eq !>(`json`[%b &]) !>((~(got by p.value) 'quarantined')))
    (expect-eq !>(`json`[%s 'provider']) !>((~(got by p.value) 'type')))
    (expect !>(!(~(has by p.value) 'evidence')))
    (expect !>(!(~(has by p.value) 'locations')))
  ==
++  test-empty-replicas-and-bounded-limit
  =/  value=json  (replicas:admin /scheme/example/replicas/start/50 *state:ss ~2026.11.10)
  ?>  ?=(%o -.value)
  ;:  weld
    (expect-eq !>(`json`[%a ~]) !>((~(got by p.value) 'items')))
    (expect-fail |.((replicas:admin /scheme/example/replicas/start/0 *state:ss ~2026.11.10)))
  ==
--
