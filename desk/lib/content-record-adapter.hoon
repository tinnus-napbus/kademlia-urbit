::  the urbit convenience API is a typed view of scheme records, not a protocol.
/-  cr=content-routing, cd=content-discovery, cra=content-routing-agent
/-  cda=content-discovery-agent, sr=scheme-record, ss=scheme-record-service
/+  kad=kademlia, routing=content-routing, discovery=content-discovery
/+  records=scheme-record
|%
++  ship
  |=  node=@ux
  ^-  @p
  (~(node-to-ship kad [20 20 3 12 %kademlia-urbit-v1]) node)
++  node
  |=  ship=@p
  ^-  @ux
  (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ship)
++  nodes
  |=  ships=(set @p)
  ^-  (set @ux)
  (silt (turn ~(tap in ships) node))
++  routing-record
  |=  rec=record:cra
  ^-  record:sr
  ?-    -.rec
      %pointer
    =/  body=pointer-body:cr  body.value.rec
    [[%pointer [%urbit (ship publisher.body)] namespace.body name.body revision.body expires.body target.body] signature.value.rec]
  ::
      %provider
    =/  body=provider-body:cr  body.value.rec
    [[%provider [%urbit (ship provider.body)] content.body revision.body expires.body status.body] signature.value.rec]
  ==
++  discovery-record
  |=  rec=record:cda
  ^-  record:sr
  ?-    -.rec
      %catalog
    =/  body=catalog-body:cd  body.value.rec
    [[%catalog [%urbit (ship publisher.body)] topic.body revision.body expires.body withdrawn.body catalog.body] signature.value.rec]
  ::
      %edge
    =/  body=edge-body:cd  body.value.rec
    [[%edge [%urbit (ship publisher.body)] parent.body child.body source.body revision.body expires.body withdrawn.body catalog.body] signature.value.rec]
  ==
++  routing-view
  |=  rec=record:sr
  ^-  (unit record:cra)
  ?.  =(%urbit scheme:(publisher:records body.rec))  ~
  =/  signature=record-signature:cr  ;;(record-signature:cr evidence.rec)
  ?+    -.body.rec  ~
      %pointer
    =/  body=pointer-body:sr  value.body.rec
    `[%pointer [namespace.body name.body (record-key:records body.rec) (node identifier.publisher.body) revision.body expires.body target.body] signature]
  ::
      %provider
    =/  body=provider-body:sr  value.body.rec
    `[%provider [content.body (node identifier.publisher.body) revision.body expires.body status.body] signature]
  ==
++  discovery-view
  |=  rec=record:sr
  ^-  (unit record:cda)
  ?.  =(%urbit scheme:(publisher:records body.rec))  ~
  =/  signature=record-signature:cr  ;;(record-signature:cr evidence.rec)
  ?+    -.body.rec  ~
      %catalog
    =/  body=catalog-body:sr  value.body.rec
    `[%catalog [topic.body (record-key:records body.rec) (node identifier.publisher.body) revision.body expires.body withdrawn.body catalog.body] signature]
  ::
      %edge
    =/  body=edge-body:sr  value.body.rec
    `[%edge [parent.body (record-key:records body.rec) child.body source.body (node identifier.publisher.body) revision.body expires.body withdrawn.body catalog.body] signature]
  ==
++  routing-request
  |=  [id=@uv op=operation:cra]
  ^-  command:ss
  :*  %content-routing  /standard/(scot %uv id)
      ?-  -.kind.op
        %publish         [%publish (routing-record value.kind.op)]
        %find-pointer    [%find [%pointer [%urbit (ship publisher.kind.op)] namespace.kind.op name.kind.op]]
        %find-providers  [%find [%providers %urbit content.kind.op]]
      ==
  ==
::
++  routing-leases
  |=  [now=@da entries=(list entry:ss)]
  ^-  leased-records:cra
  %+  murn  entries
  |=  item=entry:ss
  ^-  (unit leased-record:cra)
  ?.  &((lth now until.item) (fresh:records now body.value.item))  ~
  =/  view  (routing-view value.item)
  ?~  view  ~
  `[u.view until.item]
++  discovery-leases
  |=  [now=@da entries=(list entry:ss)]
  ^-  leased-records:cda
  %+  murn  entries
  |=  item=entry:ss
  ^-  (unit leased-record:cda)
  ?.  &((lth now until.item) (fresh:records now body.value.item))  ~
  =/  view  (discovery-view value.item)
  ?~  view  ~
  `[u.view until.item]
++  routing-replicas
  |=  [now=@da entries=(map [@tas @ux] (list entry:ss))]
  ^-  (map @ux leased-records:cra)
  =/  out=(map @ux leased-records:cra)  ~
  |-
  ?~  entries  out
  =.  out  $(entries l.entries)
  =/  values=leased-records:cra  (routing-leases now q.n.entries)
  =?  out  &(=(%urbit -.p.n.entries) ?=(^ values))
    (~(put by out) +.p.n.entries values)
  $(entries r.entries)
++  discovery-replicas
  |=  [now=@da entries=(map [@tas @ux] (list entry:ss))]
  ^-  (map @ux leased-records:cda)
  =/  out=(map @ux leased-records:cda)  ~
  |-
  ?~  entries  out
  =.  out  $(entries l.entries)
  =/  values=leased-records:cda  (discovery-leases now q.n.entries)
  =?  out  &(=(%urbit -.p.n.entries) ?=(^ values))
    (~(put by out) +.p.n.entries values)
  $(entries r.entries)
++  discovery-request
  |=  [id=@uv op=operation:cda]
  ^-  command:ss
  :*  %content-discovery  /standard/(scot %uv id)
      ?-  -.kind.op
        %publish  [%publish (discovery-record value.kind.op)]
        %browse   [%find [%topic %urbit topic.kind.op]]
      ==
  ==
++  routing-result
  |=  [now=@da op=operation:cra reply=result:ss]
  ^-  operation-result:cra
  ?:  ?=(%failed -.reply)  [%failed %dependency-failed]
  ?:  truncated.reply  [%failed %dependency-failed]
  ?-    -.kind.op
      %publish
    :*  %published  key.kind.op
        (nodes accepted.reply)
        %-  ~(gas by *(map @ux reject-reason:cra))
        (turn ~(tap by rejected.reply) |=([p=@p q=failure:ss] [(node p) q]))
        (nodes timed-out.reply)
    ==
  ::
      %find-pointer
    =/  pointers=pointers:cr
      %+  murn  (murn records.reply routing-view)
      |=  rec=record:cra
      ^-  (unit pointer:cr)
      ?:(?=(%pointer -.rec) `value.rec ~)
    [%pointer (select-admitted-pointer:routing now pointers) (nodes accepted.reply) (nodes timed-out.reply)]
  ::
      %find-providers
    =/  providers=providers:cr
      %+  murn  (murn records.reply routing-view)
      |=  rec=record:cra
      ^-  (unit provider:cr)
      ?:(?=(%provider -.rec) `value.rec ~)
    [%providers (select-admitted-providers:routing now providers) (nodes accepted.reply) (nodes timed-out.reply)]
  ==
++  discovery-result
  |=  [now=@da op=operation:cda reply=result:ss]
  ^-  operation-result:cda
  ?:  ?=(%failed -.reply)  [%failed %dependency-failed]
  ?:  truncated.reply  [%failed %dependency-failed]
  ?-    -.kind.op
      %publish
    :*  %published  (identity-of:discovery value.kind.op)  key.kind.op
        (nodes accepted.reply)
        %-  ~(gas by *(map @ux reject-reason:cda))
        (turn ~(tap by rejected.reply) |=([p=@p q=failure:ss] [(node p) q]))
        (nodes timed-out.reply)
    ==
  ::
      %browse
    [%topic topic.kind.op (select-admitted:discovery now topic.kind.op (murn records.reply discovery-view)) (nodes accepted.reply) (nodes timed-out.reply)]
  ==
--
