::  two real gall subscribers, leave barriers, reload, and withdrawal retries.
/-  spider, *content-client-test
/+  *ph-io
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m5
|^
;<  ~  bind:m  start-simple
;<  ~  bind:m  (init-ship ~bud &)
;<  ~  bind:m  (init-ship ~wes &)
;<  ~  bind:m  (dojo ~bud ":kademlia &kademlia-command [%set-seeds ~[~wes]]")
;<  ~  bind:m  (dojo ~wes ":kademlia &kademlia-command [%set-seeds ~[~bud]]")
;<  ~  bind:m  (dojo ~bud ":kademlia &kademlia-command [%set-request-timeout ~s10]")
;<  ~  bind:m  (dojo ~wes ":kademlia &kademlia-command [%set-request-timeout ~s10]")
;<  ~  bind:m  (send-hi ~bud ~wes)
::  wait for each initial snapshot before starting publication.
;<  ~  bind:m  (dojo ~wes ":content-client-progress-a &noun [%watch %initial]")
;<  ~  bind:m  (await %a %initial)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%watch %initial]")
;<  ~  bind:m  (await %b %initial)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-a &noun [%await %empty [0 %empty]]")
;<  ~  bind:m  (await %a %empty)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%await %empty [0 %empty]]")
;<  ~  bind:m  (await %b %empty)
;<  ~  bind:m  (operation 0v1 [%publication 0v1 1 %replicated] [%create [%noun 42] [~ ~ ~]])
;<  ~  bind:m  (wait-for-output ~wes "content-client-progress-source /operation/0v1 complete")
;<  ~  bind:m  (dojo ~wes ":content-client-progress-a &noun [%await %published [1 %published]]")
;<  ~  bind:m  (await %a %published)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%await %published [1 %published]]")
;<  ~  bind:m  (await %b %published)
::  source verifies exactly one remaining subscription before acknowledging.
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%leave %left]")
;<  ~  bind:m  (await %b %left)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-source &noun [%fault %.y]")
;<  ~  bind:m  (wait-for-output ~wes "progress-source blocked")
;<  ~  bind:m  (operation 0v2 [%publication 0v1 2 %deleted] [%remove 0v1 %delete])
;<  ~  bind:m  (dojo ~wes ":content-client-progress-a &noun [%await %retry [2 %retry]]")
;<  ~  bind:m  (await %a %retry)
::  gall saves/idles and revives the source; do not simulate on-load ourselves.
;<  ~  bind:m  (dojo ~wes "|rein %kademlia-test [%.n %content-client-progress-source]")
;<  ~  bind:m  (dojo ~wes "|rein %kademlia-test [%.y %content-client-progress-source]")
;<  ~  bind:m  (wait-for-output ~wes "progress-source reloaded")
::  rejoining gets the outstanding withdrawal in its immediate snapshot.
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%check-left %quiet]")
;<  ~  bind:m  (await %b %quiet)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%watch %rejoined]")
;<  ~  bind:m  (await %b %rejoined)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%await %retry [2 %retry]]")
;<  ~  bind:m  (await %b %retry)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-source &noun [%fault %.n]")
;<  ~  bind:m  (wait-for-output ~wes "progress-source recovered")
::  only the wrapper's normal retry timer can finish the withdrawal.
;<  ~  bind:m  (wait-for-output ~wes "content-client-progress-source /operation/0v2 complete")
;<  ~  bind:m  (dojo ~wes ":content-client-progress-a &noun [%await %deleted [2 %deleted]]")
;<  ~  bind:m  (await %a %deleted)
;<  ~  bind:m  (dojo ~wes ":content-client-progress-b &noun [%await %deleted [2 %deleted]]")
;<  ~  bind:m  (await %b %deleted)
;<  ~  bind:m  end
(pure:m !>(~))
::
++  operation
  |=  [id=content-client-id expected=content-client-expectation command=content-client-request]
  (poke-app ~wes %content-client-progress-source %noun [%start id expected command])
::
++  await
  |=  [subscriber=@tas token=@tas]
  (wait-for-output ~wes "content-client-progress-{(trip subscriber)} {(trip token)}")
--
