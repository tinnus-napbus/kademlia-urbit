::  scheme-qualified local metadata; signing and transport are separate effects.
/-  cs=content-scheme, sr=scheme-record, cr=content-routing
/-  cd=content-discovery, md=content-metadata
|%
+$  request
  $:  scheme=scheme:cs
      $=  action
      $%  [%read-name namespace=@tas name=path]
          [%write-name namespace=@tas name=path write=name-write:md]
          [%claim content=digest:cr expires=@da locations=locators:cr]
          [%release content=digest:cr]
          [%read-topic topic=topic-path:cd]
          [%write-topic topic=topic-path:cd write=topic-write:md]
      ==
  ==
+$  claim  [expires=@da locations=locators:cr]
+$  provider
  [revision=@ud horizon=@da claims=(map @tas claim)]
+$  topic
  [head=topic-head:md catalog=(unit catalog-reference:cd) horizon=@da]
+$  provider-key  [scheme=scheme:cs content=digest:cr]
+$  expiry  [deadline=@da key=provider-key]
+$  state-v1
  $:  names=(map [scheme=scheme:cs namespace=@tas name=path] name-head:md)
      topics=(map [scheme=scheme:cs topic=topic-path:cd] topic)
      providers=(map [scheme=scheme:cs content=digest:cr] provider)
  ==
+$  state
  $:  names=(map [scheme=scheme:cs namespace=@tas name=path] name-head:md)
      topics=(map [scheme=scheme:cs topic=topic-path:cd] topic)
      providers=(map provider-key provider)
      ::  one entry per provider with claims, at its earliest claim expiry.
      ::  both indexes change atomically with providers, never on replies.
      deadlines=(map provider-key @da)
      expiries=(tree expiry)
  ==
+$  result
  $%  [%name value=(unit name-head:md)]
      [%topic value=(unit topic-head:md)]
      [%committed revision=@ud bodies=(list body:sr)]
      [%revision-conflict current=@ud]
      [%failed reason=%invalid]
  ==
+$  transition  [result=result state=state]
--
