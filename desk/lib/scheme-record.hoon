/-  *scheme-record, cs=content-scheme, cr=content-routing, cd=content-discovery
/+  schemes=content-scheme, routing=content-routing, discovery=content-discovery
|%
::
::  quarantine is a bounded set of scope barriers, not a copy of the store.
++  quarantine-floor
  |=  [body=body barriers=quarantine:cs]
  ^-  @uv
  =/  who=identity:cs  (publisher body)
  %+  max
    (~(gut by barriers) [scheme.who [%all ~]] 0v0)
  (~(gut by barriers) [scheme.who [%publisher identifier.who]] 0v0)
::
++  recheck-matches
  |=  [request=recheck-request:cs body=body]
  ^-  ?
  =/  who=identity:cs  (publisher body)
  ?&  =(scheme.request scheme.who)
      ?-  -.scope.request
        %all        &
        %publisher  =(identifier.scope.request identifier.who)
      ==
  ==
::
::  all addressing is local and deterministic; verifier agents never choose keys.
++  pointer-key
  |=  [publisher=identity:cs namespace=@tas name=path]
  ^-  @ux
  (end 7 (shax (jam [%kad-scheme-pointer-key-v1 publisher namespace name])))
::
++  provider-key
  |=  [scheme=scheme:cs content=digest:cr]
  ^-  @ux
  (end 7 (shax (jam [%kad-scheme-provider-key-v1 scheme content])))
::
++  topic-key
  |=  [scheme=scheme:cs topic=topic-path:cd]
  ^-  @ux
  (end 7 (shax (jam [%kad-scheme-topic-key-v1 scheme topic])))
::
++  publisher
  |=  value=body
  ^-  identity:cs
  ?-  -.value
    %pointer   publisher.value.value
    %provider  publisher.value.value
    %catalog   publisher.value.value
    %edge      publisher.value.value
  ==
::
++  record-key
  |=  value=body
  ^-  @ux
  ?-    -.value
      %pointer
    (pointer-key publisher.value.value namespace.value.value name.value.value)
  ::
      %provider
    (provider-key scheme.publisher.value.value content.value.value)
  ::
      %catalog
    (topic-key scheme.publisher.value.value topic.value.value)
  ::
      %edge
    (topic-key scheme.publisher.value.value parent.value.value)
  ==
::
::  the record tag and every field, including scheme and expiry, are signed.
++  message
  |=  value=body
  ^-  digest:cr
  (shax (jam [%kad-scheme-record-sign-v1 value]))
::
++  verification
  |=  rec=record
  ^-  verification:cs
  [(publisher body.rec) (message body.rec) evidence.rec]
::
::  fingerprints distinguish proofs as well as bodies for exact stale-reply checks.
++  fingerprint
  |=  rec=record
  ^-  digest:cr
  (shax (jam rec))
::
++  fresh
  |=  [now=@da value=body]
  ^-  ?
  ?-  -.value
    %pointer   (pointer-fresh:routing now expires.value.value)
    %provider  (lth now expires.value.value)
    %catalog   (lth now expires.value.value)
    %edge      (lth now expires.value.value)
  ==
::
::  shape/context checks precede asynchronous authentication; freshness is rechecked
::  after it. callers measure the encoded envelope once at the wire boundary.
++  body-valid
  |=  value=body
  ^-  ?
  ?.  (identity-valid:schemes (publisher value))  |
  ?-    -.value
      %pointer
    ?&  (scheme-valid:schemes namespace.value.value)
        (name-valid:routing name.value.value)
        (target-valid:routing target.value.value)
    ==
  ::
      %provider
    ?&  (digest-valid:routing content.value.value)
        ?-  -.status.value.value
          %serve     (locators-valid:routing locations.status.value.value)
          %withdraw  &
        ==
    ==
  ::
      %catalog
    ?&  (topic-valid:discovery topic.value.value)
        (catalog-reference-valid:discovery catalog.value.value)
    ==
  ::
      %edge
    ?&  (topic-valid:discovery parent.value.value)
        (topic-valid:discovery source.value.value)
        (scheme-valid:schemes child.value.value)
        (strict-prefix:discovery parent.value.value source.value.value child.value.value)
        (catalog-reference-valid:discovery catalog.value.value)
    ==
  ==
::
::  applications sign each returned body; no private key or signing agent is needed
::  by routing/discovery to construct the leaf and all ancestor announcements.
++  topic-bodies
  |=  $:  publisher=identity:cs
          topic=topic-path:cd
          revision=@ud
          expires=@da
          withdrawn=?
          catalog=catalog-reference:cd
      ==
  ^-  (list body)
  ?~  topic  ~
  =/  remaining=topic-path:cd  t.topic
  =/  parent=topic-path:cd  [i.topic ~]
  =/  reversed=(list body)
    ~[[%catalog publisher topic revision expires withdrawn catalog]]
  |-
  ?~  remaining  (flop reversed)
  %=  $
    remaining  t.remaining
    parent     (weld parent ~[i.remaining])
    reversed   [[%edge publisher parent i.remaining topic revision expires withdrawn catalog] reversed]
  ==
--
