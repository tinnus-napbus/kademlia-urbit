::  two wrapped apps share one ship's routing agents; a remote reader has no
::  publications and cannot accidentally satisfy retrieval from local storage.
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
=/  alpha=publication-settings:pub
  [`~h6 `[%multi /alpha `~h6] `[/multi/alpha %content-client-test-v1 1]]
=/  beta=publication-settings:pub
  [`~h6 `[%multi /beta `~h6] `[/multi/beta %content-client-test-v1 1]]
::
::  both apps have publication 1 and operation 1, but independent ownership.
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v1 [%publication 0v1 1 %replicated] [%create value alpha])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v1 [%publication 0v1 1 %replicated] [%create value beta])
::
::  conflict on the name alone, then on the topic alone.  use different data
::  to ensure an accidental overwrite cannot pass the later retrieval checks.
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v2 [%conflict 0v2 1] [%create [%noun 43] [~ `[%multi /alpha ~] ~]])
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v3 [%conflict 0v3 1] [%create [%noun 43] [~ ~ `[/multi/alpha %content-client-test-v1 1]]])
;<  ~  bind:m
  (read 0v1 [%get content value] [%get [%name ~wes %multi /alpha]])
;<  ~  bind:m
  (read 0v2 [%get content value] [%get [%name ~wes %multi /beta]])
;<  ~  bind:m
  (read 0v3 [%catalog /multi/alpha [%content-client-test-v1 content 1]] [%search /multi/alpha])
;<  ~  bind:m
  (read 0v4 [%catalog /multi/beta [%content-client-test-v1 content 1]] [%search /multi/beta])
;<  ~  bind:m
  (read 0v5 [%search /multi 0 ~[%alpha %beta]] [%search /multi])
::
::  withdrawing alpha must leave beta's name, topic, and provider claim intact.
;<  ~  bind:m
  (operation ~wes %content-client-test-observer 0v2 [%publication 0v1 2 %deleted] [%remove 0v1 %delete])
;<  ~  bind:m
  (read 0v6 [%failed %pointer-not-found] [%get [%name ~wes %multi /alpha]])
;<  ~  bind:m
  (read 0v7 [%search /multi/alpha 0 ~] [%search /multi/alpha])
;<  ~  bind:m
  (read 0v8 [%catalog /multi/beta [%content-client-test-v1 content 1]] [%search /multi/beta])
;<  ~  bind:m
  (read 0v9 [%search /multi 0 ~[%beta]] [%search /multi])
=/  source=locator
  [%scry ~wes /g/x/1/content-client-test-peer//1/~/content-client/content/(scot %uv content)/0v1/1]
;<  ~  bind:m
  (read 0va [%get-source content value source] [%get [%content content]])
;<  ~  bind:m
  (read 0vb [%get-source content value source] [%get [%name ~wes %multi /beta]])
::
::  released exclusive slots can be claimed by the other application.
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v4 [%publication 0v1 2 %replicated] [%update 0v1 value alpha])
;<  ~  bind:m
  (read 0vc [%get-source content value source] [%get [%name ~wes %multi /alpha]])
;<  ~  bind:m
  (read 0vd [%failed %pointer-not-found] [%get [%name ~wes %multi /beta]])
;<  ~  bind:m
  (read 0ve [%catalog /multi/alpha [%content-client-test-v1 content 1]] [%search /multi/alpha])
;<  ~  bind:m
  (read 0vf [%search /multi 0 ~[%alpha]] [%search /multi])
::
::  removing the last publication withdraws the provider, name, and topic.
;<  ~  bind:m
  (operation ~wes %content-client-test-peer 0v5 [%publication 0v1 3 %deleted] [%remove 0v1 %delete])
;<  ~  bind:m
  (read 0vg [%failed %provider-not-found] [%get [%content content]])
;<  ~  bind:m
  (read 0vh [%failed %pointer-not-found] [%get [%name ~wes %multi /alpha]])
;<  ~  bind:m
  (read 0vi [%search /multi/alpha 0 ~] [%search /multi/alpha])
;<  ~  bind:m
  (read 0vj [%search /multi 0 ~] [%search /multi])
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
  |=  [who=@p app=@tas id=content-client-id expected=content-client-expectation command=content-client-request]
  =/  m  (strand ,~)
  ;<  ~  bind:m  (poke-app who app %noun [%start id expected command])
  (wait-for-output who "{(trip app)} /operation/{(scow %uv id)} complete")
::
++  read
  |=  [id=content-client-id expected=content-client-expectation command=content-client-request]
  (operation ~bud %content-client-test-observer id expected command)
--
