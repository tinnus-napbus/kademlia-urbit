::  ship-wide provider claims and revision allocation.
/-  *kademlia, *content-routing, *content-routing-agent
/+  cr=content-routing
|_  [now=@da state=content-state]
++  prepare
  |=  [request=client-request owner=@tas provider=node-id]
  ^-  (unit [provider-body content-state])
  ?+    -.request  ~
      %claim
    ?>  (digest-valid:cr content.request)
    ?>  (lth now expires.request)
    ?>  (locators-valid:cr locations.request)
    =.  state  (change content.request owner `[expires.request locations.request])
    `(body content.request provider)
  ::
      %release
    ?>  (digest-valid:cr content.request)
    =.  state  (change content.request owner ~)
    `(body content.request provider)
  ==
++  pointer-revision
  |=  [namespace=@tas name=path policy=revision-policy]
  ^-  (unit @ud)
  =/  current=@ud  (~(gut by pointer-revisions.state) [[namespace name] 0])
  ?-    -.policy
      %auto
    `+(current)
  ::
      %set
    ?:((gth value.policy current) `value.policy ~)
  ::
      %cas
    ?.  &(=(expected.policy current) (gth value.policy current))  ~
    `value.policy
  ==
::
++  change
  |=  [content=digest owner=@tas claim=(unit provider-claim)]
  ^-  content-state
  =/  claims=(map @tas provider-claim)
    (~(gut by claims.state) [content ~])
  =.  claims
    ?~  claim  (~(del by claims) owner)
    (~(put by claims) owner u.claim)
  state(claims (~(put by claims.state) content claims))
::
++  live
  |=  claims=(map @tas provider-claim)
  ^-  (map @tas provider-claim)
  %-  ~(rep by claims)
  |=  [[owner=@tas claim=provider-claim] out=(map @tas provider-claim)]
  ?.  (lth now expires.claim)  out
  (~(put by out) owner claim)
::
++  body
  |=  [content=digest provider=node-id]
  ^-  [provider-body content-state]
  =/  claims=(map @tas provider-claim)
    (live (~(gut by claims.state) [content ~]))
  =.  claims.state
    ?~  claims  (~(del by claims.state) content)
    (~(put by claims.state) content claims)
  =/  previous=(unit record)
    (~(get by origins.state) (provider-key:cr content))
  =/  horizon=@da
    %+  max  (~(gut by claim-horizons.state) [content +(now)])
    ?~  previous  +(now)
    ?>(?=(%provider -.u.previous) (max +(now) expires.body.value.u.previous))
  =/  revision=@ud  +((~(gut by provider-revisions.state) [content 0]))
  =.  provider-revisions.state
    (~(put by provider-revisions.state) content revision)
  =/  combined=[expires=(unit @da) locations=(set locator)]
    %-  ~(rep by claims)
    |=  [[owner=@tas claim=provider-claim] out=[expires=(unit @da) locations=(set locator)]]
    :_  (~(gas in locations.out) locations.claim)
    `?~(expires.out expires.claim (min u.expires.out expires.claim))
  =.  claim-horizons.state
    (~(put by claim-horizons.state) content ?~(expires.combined horizon (max horizon u.expires.combined)))
  ?~  claims  [[content provider revision horizon [%withdraw ~]] state]
  [[content provider revision (need expires.combined) [%serve ~(tap in locations.combined)]] state]
::
++  schedule
  ^-  [(list card:agent:gall) content-state]
  =/  deadline=(unit @da)
    %-  ~(rep by claims.state)
    |=  [[content=digest claims=(map @tas provider-claim)] out=(unit @da)]
    =/  earliest=(unit @da)
      %-  ~(rep by claims)
      |=  [[owner=@tas claim=provider-claim] next=(unit @da)]
      `?~(next expires.claim (min u.next expires.claim))
    ?~  earliest  out
    `?~(out u.earliest (min u.out u.earliest))
  ?:  =(deadline claim-wake.state)  [~ state]
  =/  cards=(list card:agent:gall)
    ?~  claim-wake.state  ~
    ~[[%pass /claims/(scot %da u.claim-wake.state) %arvo %b %rest u.claim-wake.state]]
  =?  cards  ?=(^ deadline)
    (snoc cards [%pass /claims/(scot %da u.deadline) %arvo %b %wait u.deadline])
  [cards state(claim-wake deadline)]
--
