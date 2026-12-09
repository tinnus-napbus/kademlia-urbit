/-  ss=scheme-record-service, sr=scheme-record
/-  sc=scheme-coordinator, ka=kademlia-agent, cs=content-scheme
/+  *test, admin=scheme-admin, a=kademlia-admin-common
/+  bootstrap=groundwire-bootstrap
|%
++  test-client-only-summary-and-peers
  =/  coordinator=state:sc  *state:sc
  =.  entries.registry.snapshot.coordinator
    (~(put by entries.registry.snapshot.coordinator) %example `registration:cs`[1 `%example-verifier | ~])
  =/  value=json  (routing:admin /scheme/example/summary *agent-state:ka coordinator)
  ?>  ?=(%o -.value)
  ;:  weld
    (expect-eq !>(`json`[%b |]) !>((~(got by p.value) 'joined')))
    (expect-eq !>(`json`[%s '0']) !>((~(got by p.value) 'live-contacts')))
    (expect-eq !>((envelope:a ~ ~)) !>((routing:admin /scheme/example/peers/start/10 *agent-state:ka coordinator)))
  ==
++  test-groundwire-default-bootstraps
  =/  coordinator=state:sc
    *state:sc
  =.  entries.registry.snapshot.coordinator
    (~(put by entries.registry.snapshot.coordinator) %groundwire `registration:cs`[1 `%groundwire-verifier & ~])
  =/  value=json
    (routing:admin /schemes/start/50 *agent-state:ka coordinator)
  ?>  ?=(%o -.value)
  =/  items=json  (~(got by p.value) 'items')
  ?>  ?=([%a ^] items)
  =/  row=json  i.p.items
  ?>  ?=(%o -.row)
  =/  summary  (routing:admin /scheme/groundwire/summary *agent-state:ka coordinator)
  ?>  ?=(%o -.summary)
  ;:  weld
    (expect !>(!(~(has by p.row) 'default-bootstrap')))
    (expect !>(!(~(has by p.summary) 'default-bootstrap')))
    (expect-eq !>((~(got by p.row) 'default-bootstraps')) !>((~(got by p.summary) 'default-bootstraps')))
    (expect-eq !>(`json`[%a (turn seeds:bootstrap |=(who=@p (text:a %p who)))]) !>((~(got by p.row) 'default-bootstraps')))
    (expect-eq !>(`json`[%a ~]) !>((~(got by p.row) 'seeds')))
  ==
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
