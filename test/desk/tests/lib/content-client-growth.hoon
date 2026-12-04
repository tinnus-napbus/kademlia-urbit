/-  *content-client
/+  wrapper=content-client, helpers=content-client-helpers, default-agent, cr=content-routing, kad=kademlia, *test
|%
+$  observed  [count=@ud last=(unit content-client-result-1)]
++  bowl
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src ~zod, dap %example, now ~2026.10.23)
::
::  do not hide wrapper growth behind an ever-growing test callback log.
++  inner
  ^-  agent:gall
  =|  seen=observed
  |_  =bowl:gall
  +*  this  .
      def  ~(. (default-agent this %|) bowl)
  ++  on-init  `this
  ++  on-save  !>(seen)
  ++  on-load
    |=  old=vase
    `this(seen !<(observed old))
  ++  on-poke
    |=  [=mark =vase]
    [~[(request-1:helpers bowl /test !<(content-client-request-1 vase))] this]
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    ?>  =(wire /test)
    ?>  ?=([%fact %content-client-result-1 *] sign)
    `this(seen [+(count.seen) `!<(content-client-result-1 q.cage.sign)])
  ++  on-peek  on-peek:def
  ++  on-arvo  on-arvo:def
  ++  on-watch  on-watch:def
  ++  on-leave  on-leave:def
  ++  on-fail  on-fail:def
  --
::
++  live
  |=  app=agent:gall
  ^-  agent:gall
  +:(on-arvo:app /~/content-client/dependency [%clay %tire %& (~(put by *rock:tire:clay) %kademlia [%live ~])])
++  ready
  ^-  agent:gall
  (live +:on-init:~(. (agent:wrapper inner) bowl))
++  saved
  |=  app=agent:gall
  ^-  saved:wrapper
  !<(saved:wrapper on-save:app)
++  seen
  |=  app=agent:gall
  ^-  observed
  !<(observed inner:(saved app))
++  reload
  |=  app=agent:gall
  ^-  agent:gall
  =/  loaded  (on-load:app on-save:app)
  ?>  =(on-save:app on-save:+.loaded)
  ::  reload restores outstanding work, but must not resend it.
  ?>  =(-.loaded ~[[%pass /~/content-client/dependency %arvo %c %tire [~ ~]]])
  (live +.loaded)
++  clean
  |=  [app=agent:gall retained=@ud]
  ^-  ?
  =/  snapshot=saved:wrapper  (saved app)
  ?&  ?=(~ wires.snapshot)
      ?=(~ active.state.snapshot)
      ?=(~ local-operations.state.snapshot)
      ?=(~ local-busy.state.snapshot)
      ?=(~ local-queues.state.snapshot)
      =(retained ~(wyt by local-content.state.snapshot))
  ==
::
::  execute an actual wrapper write, including a reload while it is outstanding.
++  write
  |=  [app=agent:gall request=content-client-request-1 discovery=? nack=?]
  ^-  agent:gall
  =/  id=@uv  next:(saved app)
  =/  before=@ud  count:(seen app)
  =/  started  (on-poke:app %noun !>(request))
  =.  app  (reload +.started)
  =/  path=path  /~/content-client/local/(scot %uv id)
  =/  commit=cage
    ?:  discovery
      [%content-discovery-local-reply-1 !>(`local-reply:cda`[path [%committed 1]])]
    [%content-routing-local-reply-1 !>(`local-reply:cra`[path [%committed 1]])]
  =/  replication=cage
    ?:  discovery
      [%content-discovery-local-reply-1 !>(`local-reply:cda`[path [%replication 1 [%failed %dependency-failed]]])]
    [%content-routing-local-reply-1 !>(`local-reply:cra`[path [%replication 1 [%published [0x1 ~ ~ ~]]]])]
  ?:  nack
    =.  app  +:(on-agent:app path [%poke-ack `~])
    ?>  =(last:(seen app) `[%failed %dependency-failed])
    ?>  =(count:(seen app) +(before))
    =/  late  (on-poke:app commit)
    ?>  =(on-save:app on-save:+.late)
    app
  =.  app  +:(on-poke:app commit)
  ?>  =(count:(seen app) +(before))
  =/  expected=content-client-result-1
    ?:  ?=(%put -.request)  [%put (digest-cask:cr value.request) 1]
    ?:  ?=(%remove -.request)  [%removed content.request 1]
    [%committed 1]
  ?>  =(last:(seen app) `expected)
  ?>  =(1 ~(wyt by wires:(saved app)))
  =.  app  (reload app)
  =.  app  +:(on-poke:app replication)
  ?>  =(count:(seen app) (add before 2))
  =/  terminal=content-client-result-1
    ?:  discovery  [%replication-discovery 1 [%failed %dependency-failed]]
    [%replication-routing 1 [%published [0x1 ~ ~ ~]]]
  ?>  =(last:(seen app) `terminal)
  =/  late  (on-poke:app replication)
  ?>  =(on-save:app on-save:+.late)
  app
::
++  test-remote-get-success-timeout-and-nack-do-not-cache
  =/  app=agent:gall  ready
  =/  n=@ud  0
  =/  content=digest  (digest-cask:cr [%noun 42])
  |-
  ?:  =(n 512)
    (expect-eq !>(512) !>(count:(seen app)))
  =/  id=@uv  next:(saved app)
  =/  lower=@uv  next-content.state:(saved app)
  =/  started  (on-poke:app %noun !>(`content-client-request-1`[%get [%content content]]))
  =.  app  (reload +.started)
  =/  mode=@ud  (mod n 4)
  ?:  =(mode 2)
    =/  failed  (on-agent:app /~/content-client/lower/scheme/(scot %uv id)/(scot %uv lower) [%poke-ack `~])
    =.  app  +.failed
    ?>  =(last:(seen app) `[%failed %dependency-failed])
    ?>  (clean app 0)
    $(n +(n))
  ::  the routing agent authenticates providers; this fixture supplies its reply.
  =/  reply=provider-update:ss:ms
    [/~/content-client/scheme/(scot %uv id)/(scot %uv lower) [[%urbit ~nec] content 1 ~2100.1.1 [%serve ~[[%scry ~nec /example]]]]]
  =/  found  (on-poke:app %scheme-provider-update-1 !>(reply))
  =.  app  (reload +.found)
  ?>  ?=([%stream *] (~(got by active.state:(saved app)) id))
  =/  terminal=reply:ss:ms
    [/~/content-client/scheme/(scot %uv id)/(scot %uv lower) [%done ~ ~ ~ ~ |]]
  =.  app  +:(on-poke:app %scheme-record-reply-1 !>(terminal))
  =/  finished
    ?:  =(mode 1)
      (on-arvo:app /~/content-client/stream-flight/(scot %uv id)/(scot %uv lower)/1/(scot %da (add now:bowl ~s30)) [%behn %wake ~])
    (on-arvo:app /~/content-client/stream-scry/(scot %uv id)/(scot %uv lower)/1 [%ames %sage [~nec /example] [%noun ?:(=(mode 0) 42 43)]])
  =.  app  +.finished
  =/  expected=content-client-result-1
    ?:  =(mode 0)  [%get content [%noun 42] `[%scry ~nec /example]]
    [%failed ?:(=(mode 1) %request-timeout %digest-mismatch)]
  ?>  =(last:(seen app) `expected)
  ?>  (clean app 0)
  =/  late  (on-arvo:app /~/content-client/stream-scry/(scot %uv id)/(scot %uv lower)/1 [%ames %sage [~nec /example] [%noun 42]])
  ?>  =(on-save:app on-save:+.late)
  $(n +(n))
::
++  test-queued-digest-writes-drain-after-reload
  =/  app=agent:gall  ready
  =/  n=@ud  0
  =.  app
    |-
    ?:  =(n 128)  app
    =/  put  (on-poke:app %noun !>(`content-client-request-1`[%put [%noun 42] ~]))
    =/  remove  (on-poke:+.put %noun !>(`content-client-request-1`[%remove (digest-cask:cr [%noun 42])]))
    $(n +(n), app +.remove)
  =/  snapshot=saved:wrapper  (saved app)
  ?>  =(256 ~(wyt by wires.snapshot))
  ?>  =(256 ~(wyt by local-operations.state.snapshot))
  ?>  =(1 ~(wyt by local-busy.state.snapshot))
  ?>  =(1 ~(wyt by local-queues.state.snapshot))
  ?>  ?=(~ local-content.state.snapshot)
  =.  app  (reload app)
  =/  id=@uv  0v1
  |-
  ?:  =(id 257)
    ;:  weld
      (expect !>((clean app 0)))
      (expect-eq !>(256) !>(count:(seen app)))
    ==
  =/  failed  (on-agent:app /~/content-client/local/(scot %uv id) [%poke-ack `~])
  =.  app  +.failed
  ?>  =(last:(seen app) `[%failed %dependency-failed])
  ?>  =((sub 256 id) ~(wyt by wires:(saved app)))
  $(id +(id))
::
++  test-put-get-remove-cycles-release-all-bookkeeping
  =/  app=agent:gall  ready
  =/  n=@ud  0
  |-
  ?:  =(n 256)
    (expect-eq !>(1.792) !>(count:(seen app)))
  =/  value=(cask)  [%noun n]
  =/  content=digest  (digest-cask:cr value)
  =.  app  (write app [%put value ~] | |)
  ?>  (clean app 1)
  =/  page=published-page  page:(~(got by local-content.state:(saved app)) content)
  =.  app  (write app [%put value ~] | |)
  ?>  =(page page:(~(got by local-content.state:(saved app)) content))
  ?>  (clean app 1)
  =/  got  (on-poke:app %noun !>(`content-client-request-1`[%get [%content content]]))
  =.  app  +.got
  ?>  =(last:(seen app) `[%get content value `locator.page])
  ?>  (clean app 1)
  =.  app  (write app [%remove content] | |)
  ?>  (clean app 0)
  $(n +(n))
::
++  test-failed-put-retains-content-and-failed-remove-deletes-it
  =/  app=agent:gall  ready
  =/  n=@ud  0
  |-
  ?:  =(n 256)
    (expect-eq !>(768) !>(count:(seen app)))
  =/  value=(cask)  [%noun n]
  =.  app  (write app [%put value ~] | &)
  ?>  (clean app 1)
  =.  app  (write app [%remove (digest-cask:cr value)] | &)
  ?>  (clean app 0)
  ::  removing again retries withdrawal without recreating local content.
  =.  app  (write app [%remove (digest-cask:cr value)] | &)
  ?>  (clean app 0)
  $(n +(n))
::
++  test-metadata-cycles-do-not-retain-heads-in-wrapper
  =/  app=agent:gall  ready
  =/  n=@ud  0
  |-
  ?:  =(n 256)
    (expect-eq !>(2.048) !>(count:(seen app)))
  =/  path=path  /(scot %ud n)
  =.  app  (write app [%set-name %test path [%overwrite ~] ~ [%content 0v42]] | |)
  ?>  (clean app 0)
  =.  app  (write app [%delete-name %test path [%overwrite ~]] | |)
  ?>  (clean app 0)
  =.  app  (write app [%set-topic path [%overwrite ~] [%test 0v42 1] ~] & |)
  ?>  (clean app 0)
  =.  app  (write app [%delete-topic path [%overwrite ~]] & |)
  ?>  (clean app 0)
  $(n +(n))
::
++  test-metadata-reads-and-conflicts-clean-up
  =/  app=agent:gall  ready
  =/  n=@ud  0
  |-
  ?:  =(n 512)
    (expect-eq !>(512) !>(count:(seen app)))
  =/  id=@uv  next:(saved app)
  =/  mode=@ud  (mod n 4)
  =/  request=content-client-request-1
    ?:  =(mode 0)  [%read-name %test /(scot %ud n)]
    ?:  =(mode 1)  [%read-topic /(scot %ud n)]
    ?:  =(mode 2)  [%set-name %test /name [%cas 0] ~ [%content 0v42]]
    [%set-topic /topic [%cas 0] [%test 0v42 1] ~]
  =/  started  (on-poke:app %noun !>(request))
  =.  app  (reload +.started)
  =/  path=path  /~/content-client/local/(scot %uv id)
  =/  reply=cage
    ?:  =(1 (mod mode 2))
      [%content-discovery-local-reply-1 !>(`local-reply:cda`[path ?:(=(mode 1) [%topic ~] [%revision-conflict 3])])]
    [%content-routing-local-reply-1 !>(`local-reply:cra`[path ?:(=(mode 0) [%name ~] [%revision-conflict 3])])]
  =/  finished  (on-poke:app reply)
  =.  app  +.finished
  =/  expected=content-client-result-1
    ?:  =(mode 0)  [%name ~]
    ?:  =(mode 1)  [%topic ~]
    [%revision-conflict 3]
  ?>  =(last:(seen app) `expected)
  ?>  (clean app 0)
  =/  late  (on-poke:app reply)
  ?>  =(on-save:app on-save:+.late)
  $(n +(n))
--
