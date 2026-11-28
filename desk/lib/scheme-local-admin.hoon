::  bounded projections of scheme-qualified local metadata, never proof bytes.
/-  ms=scheme-metadata-service, sm=scheme-metadata, sr=scheme-record
/+  a=kademlia-admin-common, cr=content-routing-admin, records=scheme-record
|%
++  inspect
  |=  [path=path state=state:ms]
  ^-  json
  ?>  ?=([%scheme @ *] path)
  =/  tag=@tas  i.t.path
  =/  path  t.t.path
  ?+    path  !!
      [%origins @ @ ~]
    =/  rows  (page:a origins.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  murn  rows
      |=  entry=[p=* q=origin:ms]
      ^-  (unit json)
      ?.  =(tag scheme:(publisher:records body.q.entry))  ~
      =/  body=body:sr  body.q.entry
      :-  ~
      %-  pairs:enjs:format
      :~  ['scheme' [%s tag]]
          ['key' (text:a %ux (record-key:records body))]
          ['type' [%s -.body]]
          ['bytes' (text:a %ud bytes.q.entry)]
          :-  'revision'
          %+  text:a  %ud
          ?-  -.body
            %pointer   revision.value.body
            %provider  revision.value.body
            %catalog   revision.value.body
            %edge      revision.value.body
          ==
          :-  'expires'
          ?-  -.body
            %pointer   (date:a expires.value.body)
            %provider  (text:a %da expires.value.body)
            %catalog   (text:a %da expires.value.body)
            %edge      (text:a %da expires.value.body)
          ==
          :-  'context'
          ?-  -.body
            %pointer   (path-text:a name.value.body)
            %provider  (text:a %uv content.value.body)
            %catalog   (path-text:a topic.value.body)
            %edge      (path-text:a source.value.body)
          ==
      ==
    ?~(rows ~ `p:(rear rows))
  ::
      [%names @ @ ~]
    =/  rows  (page:a names.metadata.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  murn  rows
      |=  entry=[p=[scheme=@tas namespace=@tas name=(list @tas)] q=name-head:md:sm]
      ^-  (unit json)
      ?.  =(tag scheme.p.entry)  ~
      `(pairs:enjs:format ~[['scheme' [%s tag]] ['namespace' [%s namespace.p.entry]] ['name' (path-text:a name.p.entry)] ['revision' (text:a %ud revision.q.entry)] ['expires' (date:a expires.q.entry)] ['target' (target-json:cr target.q.entry)]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%topics @ @ ~]
    =/  rows  (page:a topics.metadata.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  murn  rows
      |=  entry=[p=[scheme=@tas topic=(list @tas)] q=topic:sm]
      ^-  (unit json)
      ?.  =(tag scheme.p.entry)  ~
      `(pairs:enjs:format ~[['scheme' [%s tag]] ['topic' (path-text:a topic.p.entry)] ['revision' (text:a %ud revision.head.q.entry)] ['expires' (text:a %da expires.head.q.entry)] ['withdrawn' [%b ?=(~ catalog.head.q.entry)]] ['catalog' ?~(catalog.head.q.entry ~ (text:a %uv digest.u.catalog.head.q.entry))]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%claims @ @ ~]
    =/  rows  (page:a providers.metadata.state (cursor:a i.t.path) (need (slaw %ud i.t.t.path)))
    %+  envelope:a
      %+  murn  rows
      |=  entry=[p=[scheme=@tas content=@uvI] q=provider:sm]
      ^-  (unit json)
      ?.  =(tag scheme.p.entry)  ~
      `(pairs:enjs:format ~[['scheme' [%s tag]] ['content' (text:a %uv content.p.entry)] ['revision' (text:a %ud revision.q.entry)] ['apps' (text:a %ud ~(wyt by claims.q.entry))]])
    ?~(rows ~ `p:(rear rows))
  ::
      [%claims @ @ @ ~]
    =/  provider  (~(get by providers.metadata.state) [tag (need (slaw %uv i.t.path))])
    =/  rows
      (page:a ?~(provider *(map @tas claim:sm) claims.u.provider) (cursor:a i.t.t.path) (need (slaw %ud i.t.t.t.path)))
    %+  envelope:a
      %+  turn  rows
      |=  entry=[p=@tas q=claim:sm]
      (pairs:enjs:format ~[['app' [%s p.entry]] ['expires' (text:a %da expires.q.entry)] ['locations' (locations-json:cr locations.q.entry)]])
    ?~(rows ~ `p:(rear rows))
  ==
--
