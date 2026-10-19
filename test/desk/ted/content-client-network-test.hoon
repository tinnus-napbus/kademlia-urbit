::  independent content, metadata, and retrieval across two fake ships.
/-  spider, *kademlia-agent, *content-routing-agent
/-  cda=content-discovery-agent, *content-client, *content-client-test
/+  *ph-io, cr=content-routing
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m10
|^
;<  ~  bind:m  start-simple
;<  ~  bind:m  (init-ship ~bud &)
;<  ~  bind:m  (init-ship ~wes &)
;<  ~  bind:m  (configure ~bud ~wes)
;<  ~  bind:m  (configure ~wes ~bud)
;<  ~  bind:m  (send-hi ~bud ~wes)
=/  value=(cask)  [%noun 42]
=/  content=digest  (digest-cask:cr value)
=/  replacement=(cask)  [%noun 43]
=/  changed=digest  (digest-cask:cr replacement)
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v1 [%routing [%put content 1] 2] [%put value `~h6])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v2 [%routing [%committed 1] 2] [%set-name %example /latest [%cas 0] ~ [%content content]])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v3 [%discovery 1 2] [%set-topic /software/urbit [%cas 0] [%test content 1] `~h6])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v1 [%get content value] [%get [%content content]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v2 [%routing [%put content 1] 2] [%put value `~h6])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v3 [%get content value] [%get [%name ~wes %example /latest]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v4 [%catalog /software/urbit [%test content 1]] [%search /software/urbit])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v4 [%routing [%put changed 1] 2] [%put replacement `~h6])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v5 [%routing [%committed 2] 2] [%set-name %example /latest [%cas 1] ~ [%content changed]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v5 [%get changed replacement] [%get [%name ~wes %example /latest]])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v6 [%routing [%committed 3] 2] [%delete-name %example /latest [%cas 2]])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v7 [%discovery 2 2] [%delete-topic /software/urbit [%cas 1]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v6 [%failed %pointer-not-found] [%get [%name ~wes %example /latest]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v7 [%search /software/urbit 0 ~] [%search /software/urbit])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v8 [%routing [%removed content 2] 2] [%remove content])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v9 [%get content value] [%get [%content content]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v8 [%routing [%removed content 2] 2] [%remove content])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0va [%failed %provider-not-found] [%get [%content content]])
::  dependency availability is observed after the wrapper handles clay's sign.
;<  ~  bind:m  (dojo ~bud "|suspend %kademlia")
;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer dependency dead")
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v9 [%failed %dependency-unavailable] [%put value ~])
;<  ~  bind:m  (dojo ~bud "|revive %kademlia")
;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer dependency live")
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0va [%routing [%put content 3] 2] [%put value ~])
;<  ~  bind:m  end
(pure:m !>(~))
::
++  configure
  |=  [who=@p peer=@p]
  =/  m  (strand ,~)
  =/  seeds=command  [%set-seeds ~[peer]]
  =/  routing=content-command
    [%set-config [2 1 2 ~s10 ~d1 ~h12 2 65.536 64 10.000]]
  =/  discovery=discovery-command:cda
    [%set-config [2 1 2 ~s10 ~d1 ~h12 2 65.536 64 8 10.000]]
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command {<seeds>}")
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command [%set-request-timeout ~s10]")
  ;<  ~  bind:m  (dojo who ":content-routing &content-routing-command {<routing>}")
  (dojo who ":content-discovery &content-discovery-command {<discovery>}")
::
++  operation
  |=  [who=@p app=@tas id=content-client-id expected=content-client-expectation command=content-client-request-1]
  =/  m  (strand ,~)
  =/  input=content-client-observer-command  [%start id expected command]
  ;<  ~  bind:m  (dojo who ":{(trip app)} &noun {<input>}")
  (wait-for-output who "{(trip app)} /operation/{(scow %uv id)} complete")
--
