/-  *content-scheme
|%
::
::  scheme tags identify rules, not local verifier agent names.
++  scheme-valid
  |=  value=scheme
  ^-  ?
  &(!=(%$ value) (lte (met 3 value) 64))
::
::  custom schemes impose their own canonical identity rules at verification.
::  the encoded record limit remains the ultimate bound on custom identifiers.
++  identity-valid
  |=  who=identity
  ^-  ?
  ?&  (scheme-valid scheme.who)
      ?:  =(%urbit scheme.who)
        (lte (met 0 identifier.who) 128)
      (lte (met 3 identifier.who) 65.536)
  ==
::
::  the built-in verifier has no external agent and starts joined.
++  default-registry
  ^-  registry
  [1 (~(put by *(map scheme registration)) %urbit [1 ~ & ~])]
::
::  generations change only with verifier registration, not routing settings.
::  removing an agent does not remove its overlay, seeds, or record approval.
++  change
  |=  [state=registry command=registry-command]
  ^-  registry-result
  =/  tag=scheme
    ?-  -.command
      %register    scheme.command
      %unregister  scheme.command
      %join        scheme.command
      %leave       scheme.command
      %set-seeds   scheme.command
    ==
  ?.  (scheme-valid tag)  [%error %invalid]
  =/  old=(unit registration)  (~(get by entries.state) tag)
  ?-    -.command
      %register
    ?:  =(%urbit tag)  [%error %reserved]
    ?.  (scheme-valid verifier.command)  [%error %invalid]
    =/  entry=registration  ?~(old [0 ~ | ~] u.old)
    =/  next=@ud  +(generation.state)
    :+  %ok  next
    (~(put by entries.state) tag entry(generation next, verifier `verifier.command))
  ::
      %unregister
    ?:  =(%urbit tag)  [%error %reserved]
    ?~  old  [%error %unregistered]
    =/  next=@ud  +(generation.state)
    :+  %ok  next
    (~(put by entries.state) tag u.old(generation next, verifier ~))
  ::
      %join
    ?~  old  [%error %unregistered]
    ?.  |(=(%urbit tag) ?=(^ verifier.u.old))
      [%error %unregistered]
    [%ok state(entries (~(put by entries.state) tag u.old(joined &)))]
  ::
      %leave
    ?~  old  [%error %unregistered]
    [%ok state(entries (~(put by entries.state) tag u.old(joined |)))]
  ::
      %set-seeds
    ?~  old  [%error %unregistered]
    ?.  (levy ~(tap in seeds.command) |=(ship=@p (lte (met 0 ship) 128)))
      [%error %invalid]
    [%ok state(entries (~(put by entries.state) tag u.old(seeds seeds.command)))]
  ==
::
::  caller identity is supplied by gall, never by the request body.
++  authorized-verifier
  |=  [state=registry tag=scheme generation=@ud agent=@tas]
  ^-  ?
  =/  found=(unit registration)  (~(get by entries.state) tag)
  ?~  found  |
  ?&  !=(%urbit tag)
      =(generation generation.u.found)
      =(verifier.u.found `agent)
  ==
--
