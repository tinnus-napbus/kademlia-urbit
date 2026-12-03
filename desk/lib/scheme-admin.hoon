::  bounded local-only dashboard projections; never expose proof payloads.
/-  cs=content-scheme, sc=scheme-coordinator, sv=scheme-verification
/-  ss=scheme-record-service, sr=scheme-record, ka=kademlia-agent
/+  a=kademlia-admin-common, k=kademlia-admin, records=scheme-record
/+  bootstrap=groundwire-bootstrap
|%
++  decode
  |=  value=json
  ^-  [expected=@ud change=registry-command:cs]
  :-  (atom:a value 'expected' %ud)
  =/  action=@tas  (atom:a value 'action' %tas)
  =/  tag=@tas  (atom:a value 'scheme' %tas)
  ?+    action  !!
      %register  [%register tag (atom:a value 'verifier' %tas)]
      %unregister  [%unregister tag]
      %join  [%join tag]
      %leave  [%leave tag]
      %set-seeds  [%set-seeds tag (~(gas in *(set @p)) (seeds:k value))]
  ==
++  routing
  |=  [path=path state=agent-state:ka coordinator=state:sc]
  ^-  json
  ?+    path  !!
      [%scheme @ %summary ~]
    =/  tag=@tas  i.t.path
    =/  entry  (~(get by entries.registry.snapshot.coordinator) tag)
    ?>  ?=(^ entry)
    =/  overlay  (~(get by overlays.routing.state) tag)
    =/  size  ?~(overlay [0 0 0] (counts:k routing.u.overlay))
    %-  pairs:enjs:format
    :~  ['scheme' [%s tag]]
        ['joined' [%b joined.u.entry]]
        ['live-contacts' (text:a %ud -.size)]
        ['replacement-contacts' (text:a %ud +<.size)]
        ['buckets' (text:a %ud +>.size)]
        ['seeds' [%a (turn ~(tap in seeds.u.entry) |=(who=@p (text:a %p who)))]]
        ['default-bootstrap' ?:(=(%groundwire tag) (text:a %p seed:bootstrap) ~)]
        ['default-bootstraps' [%a ?:(=(%groundwire tag) (turn seeds:bootstrap |=(who=@p (text:a %p who))) ~)]]
    ==
  ::
      [%schemes @ @ ~]
    =/  rows  (page:a entries.registry.snapshot.coordinator (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %-  pairs:enjs:format
    :~  ['revision' (text:a %ud revision.snapshot.coordinator)]
        ['items' [%a (turn rows |=(entry=[p=@tas q=registration:cs] (pairs:enjs:format ~[['scheme' [%s p.entry]] ['generation' (text:a %ud generation.q.entry)] ['verifier' ?~(verifier.q.entry ~ [%s u.verifier.q.entry])] ['joined' [%b joined.q.entry]] ['default-bootstrap' ?:(=(%groundwire p.entry) (text:a %p seed:bootstrap) ~)] ['default-bootstraps' [%a ?:(=(%groundwire p.entry) (turn seeds:bootstrap |=(who=@p (text:a %p who))) ~)]] ['seeds' [%a (turn ~(tap in seeds.q.entry) |=(who=@p (text:a %p who)))]] ['verification-pending' (text:a %ud (~(gut by per-scheme.verification.coordinator) p.entry 0))]])))]]
        ['next' ?~(rows ~ (text:a %uv (jam p:(rear rows))))]
    ==
  ::
      [%scheme @ %peers @ @ ~]
    =/  overlay  (~(get by overlays.routing.state) i.t.path)
    =/  limit=@ud  (need (slaw %ud i.t.t.t.t.path))
    ?>  (gth limit 0)
    ?~  overlay  (envelope:a ~ ~)
    (buckets:k routing.u.overlay ?:(=(%start i.t.t.t.path) 0 (need (slaw %ud i.t.t.t.path))) limit)
  ::
      [%verification @ @ ~]
    =/  rows  (page:a pending.verification.coordinator (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@uv q=job:sv]
      %-  pairs:enjs:format
      :~  ['id' (text:a %uv p.entry)]
          ['scheme' [%s scheme.publisher.input.q.entry]]
          ['verifier' [%s agent.q.entry]]
          ['generation' (text:a %ud generation.q.entry)]
          ['deadline' (text:a %da deadline.q.entry)]
          ['waiters' (text:a %ud ~(wyt in waiters.q.entry))]
      ==
    ?~(rows ~ `p:(rear rows))
  ==
++  replicas
  |=  [path=path state=state:ss now=@da]
  ^-  json
  ?>  ?=([%scheme @ %replicas @ @ ~] path)
  =/  tag=@tas  i.t.path
  =/  rows  (page:a replicas.state (cursor:a i.t.t.t.path) (need (slaw %ud i.t.t.t.t.path)))
  %+  envelope:a
    %+  murn  rows
    |=  entry=[p=[scheme=@tas key=@ux] q=(list entry:ss)]
    ^-  (unit json)
    ?.  =(tag scheme.p.entry)  ~
    :-  ~
    %-  pairs:enjs:format
    :~  ['key' (text:a %ux key.p.entry)]
        ['records' [%a (turn q.entry |=(item=entry:ss (record-json item state now)))]]
    ==
  ?~(rows ~ `p:(rear rows))
++  record-json
  |=  [item=entry:ss state=state:ss now=@da]
  ^-  json
  =/  body=body:sr  body.value.item
  =/  publisher=identity:cs  (publisher:records body)
  %-  pairs:enjs:format
  :~  ['type' [%s -.body]]
      ['publisher-preview' (text:a %ux (end [3 64] identifier.publisher))]
      ['publisher-bytes' (text:a %ud (met 3 identifier.publisher))]
      :-  'revision'
      %+  text:a  %ud
      ?-  -.body
        %pointer   revision.value.body
        %provider  revision.value.body
        %catalog   revision.value.body
        %edge      revision.value.body
      ==
      ['fingerprint' (text:a %uv fingerprint.item)]
      ['lease-until' (text:a %da until.item)]
      ['expired' [%b |((gte now until.item) !(fresh:records now body))]]
      ['quarantined' [%b (lth checked.item (quarantine-floor:records body quarantine.state))]]
      :-  'context'
      ?-  -.body
          %pointer  (path-text:a name.value.body)
          %provider  (text:a %uv content.value.body)
          %catalog  (path-text:a topic.value.body)
          %edge  (path-text:a source.value.body)
        ==
  ==
--
