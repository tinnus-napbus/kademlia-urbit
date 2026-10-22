::  outages, saved delivery state, timeout callbacks, and recovery.
/-  spider, *content-client, *content-client-test, *content-routing-agent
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
;<  ~  bind:m  (configure ~bud "~wes")
;<  ~  bind:m  (configure ~wes "~bud")
;<  ~  bind:m  (send-hi ~bud ~wes)
=/  value=(cask)  [%noun 7.777]
=/  content=digest  (digest-cask:cr value)
=/  other=(cask)  [%noun 8.888]
=/  other-id=digest  (digest-cask:cr other)
=/  third=(cask)  [%noun 9.999]
=/  third-id=digest  (digest-cask:cr third)
::  establish a provider replica on bud, without caching the content there.
;<  ~  bind:m  (start ~wes 0v1 [%routing [%put content 1] 2] [%put value `~h6])
;<  ~  bind:m  (await ~wes 0v1)
::  no typed application events cross aqua: this small control pauses the pier.
::  queued inbound packets are retained, so resumption also exercises late replies.
;<  ~  bind:m  (poke-our %aqua %noun !>([%pause-events ~[~wes]]))
;<  ~  bind:m  (start ~bud 0v1 [%routing-count [%put other-id 1] 1 0] [%put other `~h6])
;<  ~  bind:m  (start ~bud 0v2 [%routing-count [%put third-id 1] 1 0] [%put third `~h6])
::  two lookups share one transport slot; the second delivery must be queued.
;<  ~  bind:m  (check-delivery 0v1 1 1)
::  kiln stops and revives just kademlia, preserving gall's delivery state and
::  the agent's saved pending lookups. the shared desk remains available.
;<  ~  bind:m  (dojo ~bud "|rein %kademlia [%.n %kademlia]")
;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer dependency live")
;<  ~  bind:m  (dojo ~bud "|rein %kademlia [%.y %kademlia]")
;<  ~  bind:m  (wait-for-output ~bud "gall: bumped %kademlia")
;<  ~  bind:m  (check-delivery 0v2 1 1)
;<  ~  bind:m  (wait-for-output ~bud "content-client-test-observer all complete")
::  logical expiry removes queued work, not the one gall poke already handed off.
;<  ~  bind:m  (check-delivery 0v3 1 0)
;<  ~  bind:m  (start ~bud 0v3 [%failed %request-timeout] [%get [%content content]])
;<  ~  bind:m  (await ~bud 0v3)
;<  ~  bind:m  (poke-our %aqua %noun !>([%unpause-events ~[~wes]]))
;<  ~  bind:m  (send-hi ~bud ~wes)
::  a fresh request on the same peer flow must work after the old timeout.
;<  ~  bind:m  (start ~bud 0v4 [%get content value] [%get [%content content]])
;<  ~  bind:m  (await ~bud 0v4)
;<  ~  bind:m  (start ~bud 0v5 [%routing [%put other-id 2] 2] [%put other `~h6])
;<  ~  bind:m  (await ~bud 0v5)
;<  ~  bind:m  (check-delivery 0v4 0 0)
;<  ~  bind:m  end
(pure:m !>(~))
::
++  configure
  |=  [who=@p peer=tape]
  =/  m  (strand ,~)
  =/  cfg=content-command
    [%set-config [2 1 2 ~s5 ~d1 ~h12 2 65.536 64 10.000]]
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command [%set-seeds ~[{peer}]]")
  ;<  ~  bind:m  (dojo who ":kademlia &kademlia-command [%set-request-timeout ~s30]")
  ;<  ~  bind:m  (dojo who ":content-routing &content-routing-command {<cfg>}")
  (dojo who ":content-client-test-observer &content-client-request-1 [%set-config [~s5 ~d1 8.388.608]]")
::
++  start
  |=  [who=@p id=@uv expected=content-client-expectation command=content-client-request-1]
  =/  input=content-client-observer-command  [%start id expected command]
  (dojo who ":content-client-test-observer &noun {<input>}")
::
++  await
  |=  [who=@p id=@uv]
  (wait-for-output who "content-client-test-observer /operation/{(scow %uv id)} complete")
::
++  check-delivery
  |=  [id=@uv active=@ud queued=@ud]
  =/  m  (strand ,~)
  =/  input=content-client-observer-command  [%delivery id %kademlia active queued]
  ;<  ~  bind:m  (dojo ~bud ":content-client-test-observer &noun {<input>}")
  (wait-for-output ~bud "content-client-test-observer /delivery/{(scow %uv id)} checked")
--
