/-  ss=scheme-record-service, sr=scheme-record, sc=scheme-coordinator
/-  cs=content-scheme, cr=content-routing-agent, cd=content-discovery-agent, ka=kademlia-agent
/+  records=scheme-record, schemes=content-scheme, kad=kademlia, oracle=resource-accounting-oracle, *test, *test-jael
/=  routing  /app/content-routing
/=  discovery  /app/content-discovery
|%
++  bowl
  |=  [name=@tas source=@p]
  ^-  bowl:gall
  %*(. *bowl:gall our ~zod, src source, dap name, now ~2026.11.9)
::
++  test-standard-routing-query-uses-scheme-service
  %-  with-jael
  |.
  (standard-query routing %content-routing)
++  test-standard-discovery-query-uses-scheme-service
  %-  with-jael
  |.
  (standard-query discovery %content-discovery)
++  standard-query
  |=  [app=agent:gall name=?(%content-routing %content-discovery)]
  ^-  tang
  =/  initialized  on-init:~(. app (bowl name ~zod))
  =/  registry=registry:cs
    [1 (~(put by entries:default-registry:schemes) %urbit [1 ~ | ~])]
  =/  subscribed
    (on-agent:+.initialized /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[1 registry])])
  =/  started
    ?:  =(%content-routing name)
      (on-poke:+.subscribed %content-routing-command !>(`content-command:cr`[%request %sink /query [%find-providers 0v42]]))
    (on-poke:+.subscribed %content-discovery-command !>(`discovery-command:cd`[%request %sink /query [%browse /foo]]))
  =/  commands=(list command:ss)
    %+  murn  -.started
    |=  card=card:agent:gall
    ^-  (unit command:ss)
    ?.  ?=([%pass * %agent * %poke %scheme-record-command-1 *] card)  ~
    `!<(command:ss +>+>+>.card)
  =/  command=command:ss  (snag 0 commands)
  ?>  ?=(%find -.request.command)
  =/  requested
    (on-poke:+.started %scheme-record-command-1 !>(command))
  =/  finished
    (on-poke:+.requested %kademlia-result !>(`lookup-notice:ka`[/scheme-lookup/0v1 [?:(=(%content-routing name) (provider-key:records %urbit 0v42) (topic-key:records %urbit /foo)) ~]]))
  =/  reply=reply:ss  (snag 0 (replies -.finished))
  =/  delivered
    (on-poke:+.finished %scheme-record-reply-1 !>(reply))
  =/  repeated
    (on-poke:+.delivered %scheme-record-reply-1 !>(reply))
  =/  after=state:ss  (saved name on-save:+.delivered)
  ;:  weld
    (expect-eq !>(1) !>((lent commands)))
    (expect-eq !>(/standard/0v1) !>(reply-path.command))
    (expect !>(?=(%done -.result.reply)))
    (expect !>((lien -.delivered |=(card=card:agent:gall ?=([%pass * %agent [* %sink] %poke * *] card)))))
    (expect-eq !>(on-save:+.delivered) !>(on-save:+.repeated))
    (expect !>(?=(~ operations.after)))
  ==
++  test-routing-wire-admission
  %-  with-jael
  |.
  (exercise routing %content-routing)
++  test-discovery-wire-admission
  %-  with-jael
  |.
  (exercise discovery %content-discovery)
::
++  test-routing-outbound-publication-and-query
  %-  with-jael
  |.
  (outbound routing %content-routing)
++  test-discovery-outbound-publication-and-query
  %-  with-jael
  |.
  (outbound discovery %content-discovery)
++  replies
  |=  cards=(list card:agent:gall)
  ^-  (list reply:ss)
  %+  murn  cards
  |=  card=card:agent:gall
  ^-  (unit reply:ss)
  ?.  ?=([%pass * %agent * %poke %scheme-record-reply-1 *] card)  ~
  `!<(reply:ss +>+>+>.card)
++  outbound
  |=  [app=agent:gall name=?(%content-routing %content-discovery)]
  ^-  tang
  =/  rec=record:sr
    ?:  =(%content-routing name)
      [[%pointer [%test 42] %example /page 1 ~ [%content 0v42]] ~]
    [[%catalog [%test 42] /foo/bar 1 ~2027.1.1 | [%gmi 0v42 1]] ~]
  =/  registry=registry:cs
    [2 (~(put by entries:default-registry:schemes) %test [2 `%verifier | ~])]
  =/  initialized  on-init:~(. app (bowl name ~zod))
  =/  subscribed
    (on-agent:+.initialized /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[2 registry])])
  =/  started
    (on-poke:+.subscribed %scheme-record-command-1 !>(`command:ss`[%sink /pub [%publish rec]]))
  =/  verified
    (on-poke:+.started %scheme-verification-result-1 !>(`result:sc`[0v1 %valid]))
  =/  notice=lookup-notice:ka
    [/scheme-lookup/0v1 [(record-key:records body.rec) ~[(~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) ~nec)]]]
  =/  ignored
    (on-poke:+.verified %kademlia-progress-1 !>(notice))
  =/  dispatched
    (on-poke:+.verified %kademlia-result !>(notice))
  =/  pub-state=state:ss  (saved name on-save:+.dispatched)
  =/  publication-request=pending-request:ss  (~(got by pending.pub-state) 0v2)
  =/  nacked  (on-agent:+.dispatched /delivery/~nec/0 [%poke-ack `~])
  =/  nack-reply=reply:ss  (snag 0 (replies -.nacked))
  ?>  ?=(%done -.result.nack-reply)
  =/  remote=agent:gall  ~(. +.dispatched (bowl name ~nec))
  =/  stored
    ?:  =(%content-routing name)
      (on-poke:remote %content-routing-message !>(`content-message:cr`[%scheme-v1 %content-routing-v2 [%stored 0v2 [%accepted ~]]]))
    (on-poke:remote %content-discovery-message !>(`discovery-message:cd`[%scheme-v1 %content-discovery-v2 [%stored 0v2 [%accepted ~]]]))
  =/  acknowledged
    (on-agent:+.stored /delivery/~nec/0 [%poke-ack ~])
  =/  command=command:ss
    [%sink /find [%find ?:(=(%content-routing name) [%pointer [%test 42] %example /page] [%topic %test /foo/bar])]]
  =/  query
    (on-poke:~(. +.acknowledged (bowl name ~zod)) %scheme-record-command-1 !>(command))
  =.  reply-path.notice  /scheme-lookup/0v3
  =/  early
    (on-poke:+.query %kademlia-progress-1 !>(notice))
  =/  early-state=state:ss  (saved name on-save:+.early)
  =/  requested
    (on-poke:+.early %kademlia-result !>(notice))
  =/  reloaded  (on-load:+.requested on-save:+.requested)
  =/  restored
    (on-agent:+.reloaded /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[2 registry])])
  =/  remote=agent:gall  ~(. +.restored (bowl name ~nec))
  =/  message=message:ss  [%records 0v4 1 (jam `(list record:sr)`~[rec])]
  =/  received
    ?:  =(%content-routing name)
      (on-poke:remote %content-routing-message !>(`content-message:cr`[%scheme-v1 %content-routing-v2 message]))
    (on-poke:remote %content-discovery-message !>(`discovery-message:cd`[%scheme-v1 %content-discovery-v2 message]))
  =/  pending=state:ss  (saved name on-save:+.received)
  ::  reproduce a v1 save with the first record already submitted for proof.
  =/  old-pending=(map @uv pending-request-v1:ss)
    %-  ~(run by pending.pending)
    |=  pen=pending-request:ss
    [operation.pen ship.pen deadline.pen delivery.pen rift.pen `[(jam `(list record:sr)`~[rec]) 1 ~]]
  =/  old=state-v1:ss  pending(pending old-pending)
  =/  legacy=vase
    ?:  =(%content-routing name)
      =/  data  !<(content-saved-state:cr on-save:+.received)
      =/  local  scheme-local.state.data
      !>(`content-state-v1:cr`[%1 state.data(scheme old, scheme-local local(metadata [names.metadata.local topics.metadata.local providers.metadata.local])) verbosity.data])
    =/  data  !<(discovery-saved-state:cd on-save:+.received)
    =/  local  scheme-local.state.data
    !>(`discovery-state-v1:cd`[%1 state.data(scheme old, scheme-local local(metadata [names.metadata.local topics.metadata.local providers.metadata.local])) verbosity.data])
  =/  upgraded  (on-load:+.received legacy)
  =/  resumed
    (on-agent:+.upgraded /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[2 registry])])
  =/  done
    (on-poke:~(. +.resumed (bowl name ~zod)) %scheme-verification-result-1 !>(`result:sc`[0v2 %valid]))
  =/  after=state:ss  (saved name on-save:+.done)
  =/  reply=reply:ss  (snag 0 (replies -.done))
  ?>  ?=(%done -.result.reply)
  ;:  weld
    (expect-eq !>(on-save:+.verified) !>(on-save:+.ignored))
    (expect-eq !>(1) !>(pending-count.early-state))
    (expect-eq !>(~) !>((replies -.early)))
    (expect-eq !>(1) !>(pending-count.pub-state))
    (expect !>(?=(^ delivery.publication-request)))
    (expect-eq !>(`failure:ss`%dependency-failed) !>((~(got by rejected.result.nack-reply) ~nec)))
    (expect-eq !>(1) !>((lent (replies -.stored))))
    (expect-eq !>(1) !>(pending-count.pending))
    (expect-eq !>(1) !>(count.admissions.pending))
    (expect !>(?=(~ operations.after)))
    (expect !>(?=(~ jobs.after)))
    (expect-eq !>(0) !>(pending-count.after))
    (expect-eq !>(0) !>(count.admissions.after))
    (expect-eq !>(`(list record:sr)`~[rec]) !>(records.result.reply))
    (expect-eq !>(/find) !>(reply-path.reply))
  ==
++  exercise
  |=  [app=agent:gall name=?(%content-routing %content-discovery)]
  ^-  tang
  =/  rec=record:sr
    ?:  =(%content-routing name)
      [[%pointer [%test 42] %example /page 1 ~ [%content 0v42]] ~]
    [[%catalog [%test 42] /foo/bar 1 ~2027.1.1 | [%gmi 0v42 1]] ~]
  =/  registry=registry:cs
    [2 (~(put by entries:default-registry:schemes) %test [2 `%verifier & ~])]
  =.  evidence.rec  (bex 40.000)
  =/  initialized  on-init:~(. app (bowl name ~nec))
  =/  subscribed
    (on-agent:+.initialized /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[2 registry])])
  =/  message=message:ss
    [%store 0v7 %test (record-key:records body.rec) (jam rec)]
  =/  sent
    ?:  =(%content-routing name)
      (on-poke:+.subscribed %content-routing-message !>(`content-message:cr`[%scheme-v1 %content-routing-v2 message]))
    (on-poke:+.subscribed %content-discovery-message !>(`discovery-message:cd`[%scheme-v1 %content-discovery-v2 message]))
  =/  waiting=state:ss  (saved name on-save:+.sent)
  =/  approved
    (on-poke:~(. +.sent (bowl name ~zod)) %scheme-verification-result-1 !>(`result:sc`[0v1 %valid]))
  =/  done=state:ss  (saved name on-save:+.approved)
  =/  query=message:ss
    [%query 0v8 ?:(=(%content-routing name) [%pointer [%test 42] %example /page] [%topic %test /foo/bar])]
  =/  remote=agent:gall  ~(. +.approved (bowl name ~nec))
  =/  found
    ?:  =(%content-routing name)
      (on-poke:remote %content-routing-message !>(`content-message:cr`[%scheme-v1 %content-routing-v2 query]))
    (on-poke:remote %content-discovery-message !>(`discovery-message:cd`[%scheme-v1 %content-discovery-v2 query]))
  =/  checking
    (on-poke:+.approved %scheme-recheck-1 !>(`recheck-request:cs`[%test [%publisher 42] %quarantine]))
  =/  reloaded  (on-load:+.checking on-save:+.checking)
  =/  restored
    (on-agent:+.reloaded /scheme-registry [%fact %scheme-registry-1 !>(`snapshot:sc`[2 registry])])
  =/  rejected
    (on-poke:+.restored %scheme-verification-result-1 !>(`result:sc`[0v2 %invalid]))
  =/  checked=state:ss  (saved name on-save:+.rejected)
  =/  resumed=state:ss  (saved name on-save:+.restored)
  =/  late
    (on-poke:+.rejected %scheme-verification-result-1 !>(`result:sc`[0v2 %valid]))
  ?>  ?=(^ last-recheck.checked)
  ;:  weld
    (expect-eq !>((rebuild:oracle ~[rec])) !>(replica-pool.done))
    (expect-eq !>(replica-pool.done) !>(replica-pool.resumed))
    (expect-eq !>(replica-charges.done) !>(replica-charges.resumed))
    (expect-eq !>(0) !>(bytes.replica-pool.checked))
    (expect !>(?=(~ replica-charges.checked)))
    (expect-eq !>(checked) !>((saved name on-save:+.late)))
    (expect !>(?=(^ (on-peek:+.checking /x/schemes/v1/recheck))))
    (expect-eq !>(0) !>(count.checked))
    (expect-eq !>(1) !>(invalid.progress.u.last-recheck.checked))
    (expect-eq !>(1) !>(count.admissions.waiting))
    (expect-eq !>(0) !>(count.waiting))
    (expect-eq !>(1) !>(count.done))
    (expect-eq !>(0) !>(count.admissions.done))
    (expect !>(?=(^ -.approved)))
    (expect-eq !>(done) !>((saved name on-save:+.found)))
    (expect-fail |.((on-poke:remote %scheme-verification-result-1 !>(`result:sc`[0v1 %valid]))))
  ==
++  saved
  |=  [name=@tas saved=vase]
  ^-  state:ss
  ?:  =(%content-routing name)
    =/  data=content-saved-state:cr  !<(content-saved-state:cr saved)
    scheme.state.data
  =/  data=discovery-saved-state:cd  !<(discovery-saved-state:cd saved)
  scheme.state.data
--
