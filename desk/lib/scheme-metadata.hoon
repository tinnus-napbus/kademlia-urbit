::  allocate revisions once, ship-wide, separately for each scheme.
::  callers authenticate the owner and sign every returned body before publishing.
/-  *scheme-metadata
/+  metadata=content-metadata, schemes=content-scheme, records=scheme-record
/+  routing=content-routing, discovery=content-discovery
/+  index=scheme-expiries
|_  [state=state our=@p now=@da]
++  apply
  |=  [owner=@tas request=request]
  ^-  transition
  ?.  (scheme-valid:schemes scheme.request)  [[%failed %invalid] state]
  ?.  (scheme-valid:schemes owner)  [[%failed %invalid] state]
  =/  scheme=scheme:cs  scheme.request
  =/  action  action.request
  ?-    -.action
      %read-name
    ?.  &((scheme-valid:schemes namespace.action) (name-valid:routing name.action))
      [[%failed %invalid] state]
    [[%name (~(get by names.state) [scheme namespace.action name.action])] state]
  ::
      %write-name
    ?.  &((scheme-valid:schemes namespace.action) (name-valid:routing name.action))
      [[%failed %invalid] state]
    =/  key  [scheme namespace.action name.action]
    =/  old  (~(get by names.state) key)
    =/  next  (name:metadata old write.action)
    ?~  next  [[%revision-conflict ?~(old 0 revision.u.old)] state]
    =/  body=body:sr
      [%pointer [scheme our] namespace.action name.action revision.u.next expires.u.next target.u.next]
    ?.  (body-valid:records body)  [[%failed %invalid] state]
    :_  state(names (~(put by names.state) key u.next))
    [%committed revision.u.next ~[body]]
  ::
      %read-topic
    ?.  (topic-valid:discovery topic.action)  [[%failed %invalid] state]
    =/  old  (~(get by topics.state) [scheme topic.action])
    [[%topic ?~(old ~ `head.u.old)] state]
  ::
      %write-topic
    ?.  (topic-valid:discovery topic.action)  [[%failed %invalid] state]
    =/  key  [scheme topic.action]
    =/  old  (~(get by topics.state) key)
    =/  horizon=@da  (max +(now) ?~(old 0 horizon.u.old))
    =/  next  (topic:metadata ?~(old ~ `head.u.old) write.action horizon)
    ?~  next  [[%revision-conflict ?~(old 0 revision.head.u.old)] state]
    =/  catalog=(unit catalog-reference:cd)
      ?:  ?=(%set -.write.action)  `catalog.write.action
      ?~(old ~ catalog.u.old)
    ?:  &(?=(%set -.write.action) !(lth now expires.u.next))
      [[%failed %invalid] state]
    =/  bodies=(list body:sr)
      ?~  catalog  ~
      (topic-bodies:records [scheme our] topic.action revision.u.next expires.u.next ?=(%delete -.write.action) u.catalog)
    ?.  (levy bodies body-valid:records)  [[%failed %invalid] state]
    :_  state(topics (~(put by topics.state) key [u.next catalog (max horizon expires.u.next)]))
    [%committed revision.u.next bodies]
  ::
      %claim
    ?.  ?&  (digest-valid:routing content.action)
            (lth now expires.action)
            (locators-valid:routing locations.action)
        ==
      [[%failed %invalid] state]
    (change-provider scheme content.action owner `[expires.action locations.action])
  ::
      %release
    ?.  (digest-valid:routing content.action)  [[%failed %invalid] state]
    (change-provider scheme content.action owner ~)
  ==
::
::  an owner's withdrawal cannot remove another owner's locator or revision.
++  change-provider
  |=  [scheme=scheme:cs content=digest:cr owner=@tas proposed=(unit claim)]
  ^-  transition
  =/  key  [scheme content]
  =/  old=provider  (~(gut by providers.state) key [0 +(now) ~])
  =/  claims=(map @tas claim)
    ?~  proposed  (~(del by claims.old) owner)
    (~(put by claims.old) owner u.proposed)
  =/  live=[claims=(map @tas claim) expires=(unit @da) locations=(set locator:cr)]
    %-  ~(rep by claims)
    |=  [[owner=@tas claim=claim] out=[claims=(map @tas claim) expires=(unit @da) locations=(set locator:cr)]]
    ?.  (lth now expires.claim)  out
    :*  (~(put by claims.out) owner claim)
        `?~(expires.out expires.claim (min u.expires.out expires.claim))
        (~(gas in locations.out) locations.claim)
    ==
  =/  revision=@ud  +(revision.old)
  =/  horizon=@da
    (max +(now) (max horizon.old ?~(expires.live 0 u.expires.live)))
  =/  body=body:sr
    :*  %provider  [scheme our]  content  revision
        ?~(expires.live horizon u.expires.live)
        ?~(expires.live [%withdraw ~] [%serve ~(tap in locations.live)])
    ==
  =/  previous  (~(get by deadlines.state) key)
  =/  expiries  ?~(previous expiries.state (~(del index expiries.state) [u.previous key]))
  =/  expiries  ?~(expires.live expiries (~(put index expiries) [u.expires.live key]))
  =/  deadlines
    ?~  expires.live  (~(del by deadlines.state) key)
    (~(put by deadlines.state) key u.expires.live)
  :_  state(providers (~(put by providers.state) key [revision horizon claims.live]), deadlines deadlines, expiries expiries)
  [%committed revision ~[body]]
::
::  return only affected keys; expiry processing must republish the new aggregates.
++  due
  ^-  (list [scheme=scheme:cs content=digest:cr])
  (~(due index expiries.state) now)
::
++  expire
  |=  key=[scheme=scheme:cs content=digest:cr]
  ^-  transition
  =/  old  (~(get by providers.state) key)
  ?~  old  [[%committed 0 ~] state]
  =/  deadline  (~(get by deadlines.state) key)
  ?:  ?~(deadline & (gth u.deadline now))
    [[%committed revision.u.old ~] state]
  ::  the empty agent name is never an authenticated gall caller.
  (change-provider scheme.key content.key %$ ~)
::
++  next-expiry
  ^-  (unit @da)
  ~(next index expiries.state)
--
