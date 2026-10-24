::  published gall pages survive reload and are culled on removal.
/-  spider, *content-client, *content-client-test, cra=content-routing-agent
/+  *ph-io, cr=content-routing
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m5
|^
;<  ~  bind:m  start-simple
;<  ~  bind:m  (init-ship ~bud &)
;<  ~  bind:m  (init-ship ~wes &)
;<  ~  bind:m  (send-hi ~bud ~wes)
;<  ~  bind:m  (dojo ~bud ":kademlia &kademlia-command [%set-seeds ~[~wes]]")
;<  ~  bind:m  (dojo ~wes ":kademlia &kademlia-command [%set-seeds ~[~bud]]")
=/  value=(cask)  [%noun 4.242]
=/  content=digest  (digest-cask:cr value)
=/  old=path  /~/content-client/v1/content/(scot %uv content)/0v1
=/  fresh=path  /~/content-client/v1/content/(scot %uv content)/0v3
;<  ~  bind:m  (operation ~wes 0v1 [%routing [%put content 1] 2] [%put value ~])
;<  ~  bind:m  (page 0v1 old `value)
;<  ~  bind:m  restart
;<  ~  bind:m  (page 0v2 old `value)
;<  ~  bind:m  (operation ~bud 0v1 [%get content value] [%get [%content content]])
;<  ~  bind:m  (operation ~wes 0v2 [%routing [%removed content 2] 2] [%remove content])
;<  ~  bind:m  (page 0v3 old ~)
;<  ~  bind:m  (operation ~wes 0v3 [%routing [%put content 3] 2] [%put value ~])
;<  ~  bind:m  (page 0v4 old ~)
;<  ~  bind:m  (page 0v5 fresh `value)
;<  ~  bind:m  restart
;<  ~  bind:m  (page 0v6 old ~)
;<  ~  bind:m  (page 0v7 fresh `value)
=/  source=locator
  [%scry ~wes /g/x/1/content-client-test-observer//1/~/content-client/v1/content/(scot %uv content)/0v3]
;<  ~  bind:m  (operation ~bud 0v2 [%get-source content value source] [%get [%content content]])
;<  ~  bind:m  end
(pure:m !>(~))
::
++  operation
  |=  [who=@p id=content-client-id expected=content-client-expectation command=content-client-request-1]
  =/  m  (strand ,~)
  =/  input=content-client-observer-command  [%start id expected command]
  ;<  ~  bind:m  (dojo who ":content-client-test-observer &noun {<input>}")
  (wait-for-output who "content-client-test-observer /operation/{(scow %uv id)} complete")
::
++  page
  |=  [id=@uv spur=path expected=(unit (cask))]
  =/  m  (strand ,~)
  =/  input=content-client-observer-command  [%page id spur expected]
  ;<  ~  bind:m  (dojo ~wes ":content-client-test-observer &noun {<input>}")
  (wait-for-output ~wes "content-client-test-observer /page/{(scow %uv id)} checked")
::
++  restart
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo ~wes "|rein %kademlia-test [%.n %content-client-test-observer]")
  ;<  ~  bind:m  (dojo ~wes "|rein %kademlia-test [%.y %content-client-test-observer]")
  (wait-for-output ~wes "content-client-test-observer reloaded")
--
