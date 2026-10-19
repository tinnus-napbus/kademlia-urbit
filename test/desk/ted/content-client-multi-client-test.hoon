::  two wrapped apps share metadata authority, but retain independent claims.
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
  (operation ~wes %content-client-test-peer 0v1 [%routing [%put content 2] 2] [%put value `~h6])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v2 [%routing [%committed 1] 2] [%set-name %multi /name [%cas 0] ~ [%content content]])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v3 [%discovery 1 2] [%set-topic /multi/topic [%cas 0] [%test content 1] `~h6])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v2 [%result [%revision-conflict 1]] [%set-name %multi /name [%cas 0] ~ [%content changed]])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v3 [%result [%revision-conflict 1]] [%set-topic /multi/topic [%cas 0] [%test changed 1] `~h6])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v4 [%result [%name `[1 ~ [%content content]]]] [%read-name %multi /name])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v5 [%routing [%put changed 1] 2] [%put replacement `~h6])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v6 [%routing [%committed 2] 2] [%set-name %multi /name [%cas 1] ~ [%content changed]])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v7 [%discovery 2 2] [%set-topic /multi/topic [%overwrite ~] [%test changed 1] `~h6])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v1 [%get changed replacement] [%get [%name ~wes %multi /name]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v2 [%catalog /multi/topic [%test changed 1]] [%search /multi/topic])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v4 [%result [%revision-conflict 2]] [%delete-name %multi /name [%cas 1]])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v5 [%result [%revision-conflict 2]] [%delete-topic /multi/topic [%cas 1]])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v6 [%routing [%committed 3] 2] [%set-name %multi /name [%overwrite ~] ~ [%content content]])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v7 [%discovery 3 2] [%set-topic /multi/topic [%overwrite ~] [%test content 1] `~h6])
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v8 [%routing [%removed content 3] 2] [%remove content])
=/  source=locator
  [%scry ~wes /g/x/1/content-client-test-peer//1/~/content-client/v1/content/(scot %uv content)/0v1]
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v3 [%get-source content value source] [%get [%content content]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v4 [%get-source content value source] [%get [%name ~wes %multi /name]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v5 [%catalog /multi/topic [%test content 1]] [%search /multi/topic])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v8 [%routing [%committed 4] 2] [%delete-name %multi /name [%cas 3]])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v9 [%discovery 4 2] [%delete-topic /multi/topic [%cas 3]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v6 [%failed %pointer-not-found] [%get [%name ~wes %multi /name]])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v7 [%search /multi/topic 0 ~] [%search /multi/topic])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v8 [%get-source content value source] [%get [%content content]])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0va [%routing [%removed content 4] 2] [%remove content])
;<  ~  bind:m
  (operation ~bud %content-client-test-observer 0v9 [%failed %provider-not-found] [%get [%content content]])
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
::
++  read
  |=  [id=content-client-id expected=content-client-expectation command=content-client-request-1]
  (operation ~bud %content-client-test-observer id expected command)
--
