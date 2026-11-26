::  local administration: paginated metadata, never full proof payloads.
/-  ip=peer-introduction-policy, iq=introduction-queue, gw=groundwire-introduction, ka=kademlia-agent
/-  ic=peer-introduction-coordinator
/+  a=kademlia-admin-common, queue=introduction-queue, policy=peer-introduction-policy
|%
++  config-json
  |=  value=config:iq
  %-  pairs:enjs:format
  :~  ['max-targets' (text:a %ud max-targets.value)]
      ['max-waiters' (text:a %ud max-waiters.value)]
      ['max-bytes' (text:a %ud max-bytes.value)]
      ['timeout' (text:a %dr timeout.value)]
  ==
++  config-read
  |=  value=json
  ^-  config:iq
  [(atom:a value 'max-targets' %ud) (atom:a value 'max-waiters' %ud) (atom:a value 'max-bytes' %ud) (atom:a value 'timeout' %dr)]
++  config-decode
  |=  value=json
  ^-  [expected=config:iq value=config:iq]
  ?>  ?=(%o -.value)
  [(config-read (~(got by p.value) 'expected')) (config-read (~(got by p.value) 'value'))]
++  decode
  |=  value=json
  ^-  [expected=@ud change=command:ip]
  :-  (atom:a value 'expected' %ud)
  =/  action=@tas  (atom:a value 'action' %tas)
  ?>  ?=(%o -.value)
  ?+    action  !!
      %adapter
    =/  agent  (~(got by p.value) 'agent')
    [%adapter (atom:a value 'protocol' %tas) ?~(agent ~ `(atom:a value 'agent' %tas))]
      %require
    =/  protocols  (~(got by p.value) 'protocols')
    ?>  ?=(%a -.protocols)
    :+  %require  (atom:a value 'scheme' %tas)
    %-  silt
    %+  turn  p.protocols
    |=  item=json
    ?>  ?=(%s -.item)
    (need (slaw %tas p.item))
      %seed
    =/  proofs  (~(got by p.value) 'evidence')
    :+  %seed  (atom:a value 'scheme' %tas)
    :-  (atom:a value 'ship' %p)
    ?~  proofs  ~
    ?>  ?=(%o -.proofs)
    :-  ~
    %-  my
    %+  turn  ~(tap by p.proofs)
    |=  entry=[p=@t q=json]
    ^-  [p=@tas q=@]
    ?>  ?=(%s -.q.entry)
    ?>  (lte (met 3 p.q.entry) 24.000.000)
    [(need (slaw %tas p.entry)) (need (slaw %uw p.q.entry))]
  ==
++  adapter
  |=  [path=path state=state:gw]
  ^-  json
  ?+    path  !!
      [%settings ~]  (config-json config.state)
      [%defaults ~]  (config-json default-config:queue)
      [%summary ~]
    =/  used  (usage:queue queue.state)
    %-  pairs:enjs:format
    :~  ['connected' [%b connected.state]]
        ['targets' (text:a %ud targets.used)]
        ['waiters' (text:a %ud waiters.used)]
        ['bytes' (text:a %ud bytes.used)]
        ['active-target' ?~(active.queue.state ~ (text:a %p target.u.active.queue.state))]
        ['failure-counts' (pairs:enjs:format (turn ~(tap by failures.state) |=([p=@tas q=@ud] [p (text:a %ud q)])))]
        ['last-failure' ?~(last-failure.state ~ (pairs:enjs:format ~[['at' (text:a %da at.u.last-failure.state)] ['reason' [%s reason.u.last-failure.state]]]))]
        ['worker' ?~(worker.state ~ (pairs:enjs:format ~[['at' (text:a %da at.u.worker.state)] ['target' (text:a %p target.u.worker.state)] ['phase' [%s phase.u.worker.state]] ['reason' ?~(reason.u.worker.state ~ [%s u.reason.u.worker.state])]]))]
    ==
      [%pending @ @ ~]
    =/  rows  (page:a jobs.queue.state (cursor:a i.t.path) (slav %ud i.t.t.path))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@p q=job:iq]
      %-  pairs:enjs:format
      :~  ['target' (text:a %p p.entry)]
          ['waiters' (text:a %ud ~(wyt by waiters.q.entry))]
          ['bytes' (text:a %ud (met 3 payload.evidence.q.entry))]
          ['replacement-bytes' (text:a %ud ?~(replacement.q.entry 0 (met 3 payload.u.replacement.q.entry)))]
          ['active' [%b ?~(active.queue.state | =(p.entry target.u.active.queue.state))]]
      ==
    ?~(rows ~ `p:(rear rows))
  ==
++  inspect
  |=  [path=path state=agent-state:ka]
  ^-  json
  =/  value  policy.introductions.state
  ?+    path  !!
      [%summary ~]
    %-  pairs:enjs:format
    :~  ['revision' (text:a %ud revision.value)]
        ['adapters' (text:a %ud ~(wyt by adapters.value))]
        ['schemes' (text:a %ud ~(wyt by required.value))]
        ['bootstrap-bytes' (text:a %ud (bytes:policy value))]
        ['pending' (text:a %ud ~(wyt by pending.introductions.state))]
    ==
      [%adapters @ @ ~]
    =/  rows  (page:a adapters.value (cursor:a i.t.path) (slav %ud i.t.t.path))
    (envelope:a (turn rows |=([p=@tas q=@tas] (pairs:enjs:format ~[['protocol' [%s p]] ['agent' [%s q]]]))) ?~(rows ~ `p:(rear rows)))
      [%requirements @ @ ~]
    =/  rows  (page:a required.value (cursor:a i.t.path) (slav %ud i.t.t.path))
    (envelope:a (turn rows |=([p=@tas q=(set @tas)] (pairs:enjs:format ~[['scheme' [%s p]] ['protocols' [%a (turn ~(tap in q) |=(@tas [%s +<]))]]]))) ?~(rows ~ `p:(rear rows)))
      [%seeds @ @ @ ~]
    =/  rows  (page:a (~(gut by seeds.value) i.t.path *(map @p proofs:ip)) (cursor:a i.t.t.path) (slav %ud i.t.t.t.path))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@p q=proofs:ip]
      %-  pairs:enjs:format
      :~  ['ship' (text:a %p p.entry)]
          ['evidence' [%a (turn ~(tap by q.entry) |=([p=@tas q=@] (pairs:enjs:format ~[['protocol' [%s p]] ['bytes' (text:a %ud (met 3 q))]])))]]
      ==
    ?~(rows ~ `p:(rear rows))
      [%pending @ @ ~]
    =/  rows  (page:a pending.introductions.state (cursor:a i.t.path) (slav %ud i.t.t.path))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@uv q=job:ic]
      %-  pairs:enjs:format
      :~  ['id' (text:a %uv p.entry)]
          ['target' (text:a %p target.q.entry)]
          ['deadline' (text:a %da deadline.q.entry)]
          ['phase' [%s phase.q.entry]]
          ['steps' [%a (turn steps.q.entry |=(step=step:ip (pairs:enjs:format ~[['protocol' [%s protocol.step]] ['agent' [%s agent.step]]])))]]
      ==
    ?~(rows ~ `p:(rear rows))
      [%failures @ @ ~]
    =/  rows  (page:a gates.state (cursor:a i.t.path) (slav %ud i.t.t.path))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@uv q=introduction-gate:ka]
      %-  pairs:enjs:format
      :~  ['lookup' (text:a %uv p.entry)]
          ['failed' (text:a %ud ~(wyt by failed.q.entry))]
          ['preview' [%a (turn (page:a failed.q.entry ~ 20) |=([p=@ux q=@tas] (pairs:enjs:format ~[['peer' (text:a %ux p)] ['reason' [%s q]]])))]]
      ==
    ?~(rows ~ `p:(rear rows))
  ==
--
