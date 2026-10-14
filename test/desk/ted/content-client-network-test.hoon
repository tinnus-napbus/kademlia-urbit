::  End-to-end unified content publication and retrieval across Aqua ships.
::
/-  spider, *kademlia-agent, *content-routing-agent
/-  cda=content-discovery-agent, *content-client, *content-client-test
/+  *ph-io, cr=content-routing
=,  strand=strand:spider
=/  content-cfg=content-config
  [2 1 2 ~s10 ~d1 ~h12 2 65.536 64 10.000]
=/  discovery-cfg=discovery-config:cda
  [2 1 2 ~s10 ~d1 ~h12 2 65.536 64 8 10.000]
=/  store-cfg=content-client-config  [~s10 ~d1 1.048.576]
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m10
|^
;<  ~  bind:m  start-simple
;<  ~  bind:m  (init-ship ~bud &)
;<  ~  bind:m  (init-ship ~wes &)
;<  ~  bind:m  configure-network
;<  ~  bind:m  (send-hi ~bud ~wes)
=/  value=(cask)  [%noun 42]
=/  content=digest  (digest-cask:cr value)
=/  name=path  ~[%packages %kademlia %latest]
=/  options=publication-settings:pub
  [`~h6 `[%example name `~h6] `[/software/urbit %content-client-test-v1 1]]
::
::  generated publication id 1 is checked on every progress notification.
;<  ~  bind:m
  (start-operation ~wes 0v1 [%publication 0v1 1 %replicated] [%create value options])
;<  ~  bind:m  (await-operation ~wes 0v1)
::
::  get has no cache.  explicitly creating the retrieved cask preserves it.
;<  ~  bind:m
  (start-operation ~bud 0v1 [%get content value] [%get [%content content]])
;<  ~  bind:m  (await-operation ~bud 0v1)
;<  ~  bind:m
  (start-operation ~bud 0v2 [%publication 0v1 1 %replicated] [%create value [`~h2 ~ ~]])
;<  ~  bind:m  (await-operation ~bud 0v2)
;<  ~  bind:m
  (start-operation ~bud 0v3 [%get content value] [%get [%name ~wes %example name]])
;<  ~  bind:m  (await-operation ~bud 0v3)
;<  ~  bind:m
  (start-operation ~bud 0v4 [%search /software/urbit 1 ~] [%search /software/urbit])
;<  ~  bind:m  (await-operation ~bud 0v4)
::
::  updating replaces the name's content but another publication retains 42.
=/  replacement=(cask)  [%noun 43]
=/  changed=digest  (digest-cask:cr replacement)
;<  ~  bind:m
  (start-operation ~wes 0v2 [%publication 0v1 2 %replicated] [%update 0v1 replacement options])
;<  ~  bind:m  (await-operation ~wes 0v2)
;<  ~  bind:m
  (start-operation ~bud 0v5 [%get changed replacement] [%get [%name ~wes %example name]])
;<  ~  bind:m  (await-operation ~bud 0v5)
;<  ~  bind:m
  (start-operation ~wes 0v3 [%publication 0v1 3 %deleted] [%remove 0v1 %delete])
;<  ~  bind:m  (await-operation ~wes 0v3)
;<  ~  bind:m
  (start-operation ~bud 0v6 [%failed %pointer-not-found] [%get [%name ~wes %example name]])
;<  ~  bind:m  (await-operation ~bud 0v6)
;<  ~  bind:m
  (start-operation ~bud 0v7 [%search /software/urbit 0 ~] [%search /software/urbit])
;<  ~  bind:m  (await-operation ~bud 0v7)
;<  ~  bind:m
  (start-operation ~bud 0v8 [%get content value] [%get [%content content]])
;<  ~  bind:m  (await-operation ~bud 0v8)
;<  ~  bind:m
  (start-operation ~bud 0v9 [%publication 0v1 2 %unpublished] [%remove 0v1 %unpublish])
;<  ~  bind:m  (await-operation ~bud 0v9)
;<  ~  bind:m
  (start-operation ~bud 0va [%get content value] [%get [%content content]])
;<  ~  bind:m  (await-operation ~bud 0va)
;<  ~  bind:m
  (start-operation ~bud 0vb [%publication 0v1 3 %deleted] [%remove 0v1 %delete])
;<  ~  bind:m  (await-operation ~bud 0vb)
::
::  the observer lives on a separate desk and survives dependency suspension.
::  its signal follows the wrapper's actual clay notification, not a timer.
;<  ~  bind:m  (dojo ~bud "|suspend %kademlia")
;<  ~  bind:m
  (wait-for-output ~bud "content-client-test-observer dependency dead")
;<  ~  bind:m
  (start-operation ~bud 0vc [%failed %dependency-unavailable] [%create value [~ ~ ~]])
;<  ~  bind:m  (await-operation ~bud 0vc)
;<  ~  bind:m  (dojo ~bud "|revive %kademlia")
;<  ~  bind:m
  (wait-for-output ~bud "content-client-test-observer dependency live")
::  the rejected create did not consume a publication id.
;<  ~  bind:m
  (start-operation ~bud 0vd [%publication 0v2 1 %replicated] [%create value [~ ~ ~]])
;<  ~  bind:m  (await-operation ~bud 0vd)
;<  ~  bind:m  end
(pure:m !>(~))
::
++  configure-network
  =/  m  (strand ,~)
  ;<  ~  bind:m  (poke-kademlia ~bud [%set-seeds ~[~wes]])
  ;<  ~  bind:m  (poke-kademlia ~bud [%set-request-timeout ~s10])
  ;<  ~  bind:m  (poke-kademlia ~wes [%set-seeds ~[~bud]])
  ;<  ~  bind:m  (poke-kademlia ~wes [%set-request-timeout ~s10])
  ;<  ~  bind:m  (poke-content ~bud [%set-config content-cfg])
  ;<  ~  bind:m  (poke-content ~wes [%set-config content-cfg])
  ;<  ~  bind:m  (poke-discovery ~bud [%set-config discovery-cfg])
  ;<  ~  bind:m  (poke-discovery ~wes [%set-config discovery-cfg])
  ;<  ~  bind:m  (poke-store ~bud [%set-config store-cfg])
  (poke-store ~wes [%set-config store-cfg])
::
++  poke-kademlia
  |=  [who=@p command=command]
  =/  m  (strand ,~)
  (dojo who ":kademlia &kademlia-command {<command>}")
::
++  poke-content
  |=  [who=@p command=content-command]
  =/  m  (strand ,~)
  (dojo who ":content-routing &content-routing-command {<command>}")
::
++  poke-discovery
  |=  [who=@p command=discovery-command:cda]
  =/  m  (strand ,~)
  (dojo who ":content-discovery &content-discovery-command {<command>}")
::
++  poke-store
  |=  [who=@p command=content-client-request]
  =/  m  (strand ,~)
  (dojo who ":content-client-test-observer &content-client-request {<command>}")
::
++  poke-observer
  |=  [who=@p command=content-client-observer-command]
  =/  m  (strand ,~)
  (poke-app who %content-client-test-observer %noun command)
::
++  start-operation
  |=  $:  who=@p
          id=content-client-id
          expected=content-client-expectation
          command=content-client-request
      ==
  =/  m  (strand ,~)
  (poke-observer who [%start id expected command])
::
++  await-operation
  |=  [who=@p id=content-client-id]
  =/  m  (strand ,~)
  =/  pax=path  /operation/(scot %uv id)
  (wait-for-output who "content-client-test-observer {(spud pax)} complete")
--
