::  Signed, leased topic-record transport layered over %kademlia.
::
/-  *kademlia, *kademlia-agent, *content-discovery, *content-discovery-agent
/-  rb=record-budget
/-  admin-types=kademlia-admin, ss=scheme-record-service, sc=scheme-coordinator, cs=content-scheme
/+  logic=content-discovery-agent-logic, kad=kademlia, cd=content-discovery
/+  delivery=bounded-poke
/+  metadata=content-metadata, local=scheme-metadata-service
/+  scheme-admin
/+  scheme-local-admin
/+  record-budget
/+  migrate=scheme-record-migrate
/+  metadata-migrate=scheme-metadata-migrate
/+  admin=content-discovery-admin, admin-common=kademlia-admin-common
/+  default-agent, dbug, verb, peer-agent
/+  record-crypto=urbit-record-crypto, service=scheme-record-service
=/  local  local(sign sign-live:local)
=/  logic  logic(read-rift jael-rift:delivery)
=/  service  service(read-rift jael-rift:delivery)
|%
+$  card  card:agent:gall
--
::
%+  peer-agent  %content-discovery-message
%+  verb  |
%-  agent:dbug
=|  state=discovery-state
=/  verbosity=verbosity  %off
=>  |%
::
++  log-enabled
  |=  level=log-level
  ^-  ?
  ?-  verbosity
    %off    |
    %info   =(%info level)
    %debug  &
  ==
::
++  log
  |=  [=bowl:gall level=log-level event=*]
  ^-  ~
  ?.  (log-enabled level)  ~
  ~&  [dap.bowl level event]
  ~
::
++  sign-digest
  |=  [=bowl:gall message=digest]
  ^-  record-signature
  (sign:record-crypto our.bowl now.bowl message)
::
++  verify-record
  |=  [=bowl:gall signer=node-id message=digest signature=*]
  ^-  ?
  =/  ship=@p  (~(node-to-ship kad [20 20 3 12 %kademlia-urbit-v1]) signer)
  =/  verdict
    (verify:record-crypto our.bowl now.bowl [[%urbit ship] message signature])
  ?:  =(%valid verdict)  &
  =/  ignored  (log bowl %debug [%record-verification-failed ship verdict])
  |
::
++  records-for
  |=  [=bowl:gall state=discovery-state topic=topic-path]
  ^-  records
  =/  verify=verifier
    |=  sample=[signer=node-id message=digest signature=*]
    (verify-record bowl sample)
  =/  engine  [our.bowl now.bowl state verify]
  =/  key=key  (topic-key:cd topic)
  =/  all=records  (~(values-for logic engine) key)
  (scag max-records-per-key.config.state all)
::
++  sign-record
  |=  [=bowl:gall unsigned=unsigned-record:cd]
  ^-  record
  ?-  -.unsigned
    %catalog  [%catalog body.unsigned (sign-digest bowl (catalog-message:cd body.unsigned))]
    %edge     [%edge body.unsigned (sign-digest bowl (edge-message:cd body.unsigned))]
  ==
::
++  operation-notice-card
  |=  $:  our=@p
          id=operation-id
          callback=operation-callback
          result=discovery-result
      ==
  ^-  card
  =/  revision=(unit @ud)  (~(get by local-revisions.state) id)
  ?^  revision
    :*  %pass  /callback/(scot %uv id)
        %agent  [our recipient.callback]
        %poke  %content-discovery-local-reply-1
        !>(`local-reply`[reply-path.callback [%replication u.revision result]])
    ==
  =/  notice=operation-notice  [reply-path.callback result]
  :*  %pass  /callback/(scot %uv id)
      %agent  [our recipient.callback]
      %poke  %content-discovery-result-1  !>(notice)
  ==
::
++  finish-public
  |=  [=bowl:gall id=operation-id result=discovery-result]
  ^-  [(list card) discovery-state]
  =.  completed-public.state
    (~(put by completed-public.state) id result)
  =/  callback=(unit operation-callback)  (~(get by callbacks.state) id)
  ?~  callback  [~ state]
  =/  notice=card  (operation-notice-card our.bowl id u.callback result)
  =?  state  (~(has by local-revisions.state) id)
    state(local-revisions (~(del by local-revisions.state) id), completed-public (~(del by completed-public.state) id))
  =.  callbacks.state  (~(del by callbacks.state) id)
  =?  state  (~(has in managed.state) id)
    state(managed (~(del in managed.state) id), completed-public (~(del by completed-public.state) id))
  [~[notice] state]
::
++  apply-completions
  |=  [=bowl:gall completions=(list operation-completion)]
  ^-  [(list card) discovery-state]
  =/  cards=(list card)  ~
  |-
  ?~  completions  [(flop cards) state]
  =/  completion=operation-completion  i.completions
  =/  task=operation-id  id.completion
  =/  owner=(unit operation-id)  (~(get by task-owner.state) task)
  ?~  owner
    ?>  ?=(?(%topic %failed) -.result.completion)
    =.  completed.state  (~(del by completed.state) task)
    =/  result=discovery-result  result.completion
    =/  finished=[(list card) discovery-state]
      (finish-public bowl task result)
    =.  state  +.finished
    $(completions t.completions, cards (weld (flop -.finished) cards))
  =/  batch-id=operation-id  u.owner
  =/  batch=(unit advertise-batch)  (~(get by batches.state) batch-id)
  ?~  batch
    =.  task-owner.state  (~(del by task-owner.state) task)
    =.  completed.state  (~(del by completed.state) task)
    $(completions t.completions)
  ?:  ?=(%failed -.result.completion)
    ::  finish the public batch once; already-started siblings drain normally.
    =.  task-owner.state  (~(del by task-owner.state) task)
    =.  completed.state  (~(del by completed.state) task)
    =.  batches.state  (~(del by batches.state) batch-id)
    =/  finished=[(list card) discovery-state]
      (finish-public bowl batch-id result.completion)
    =.  state  +.finished
    $(completions t.completions, cards (weld (flop -.finished) cards))
  ?>  ?=(%published -.result.completion)
  =/  next=advertise-batch  u.batch
  =.  tasks.next  (~(del in tasks.next) task)
  =.  results.next  [value.result.completion results.next]
  =.  task-owner.state  (~(del by task-owner.state) task)
  =.  completed.state  (~(del by completed.state) task)
  ?:  ?=(^ tasks.next)
    =.  batches.state  (~(put by batches.state) batch-id next)
    $(completions t.completions)
  =.  batches.state  (~(del by batches.state) batch-id)
  =/  ordered=(list publication-result)
    %+  sort  results.next
    |=  [a=publication-result b=publication-result]
    ?:  !=(key.a key.b)  (lth key.a key.b)
    (dor identity.a identity.b)
  =/  result=discovery-result  [%advertised ordered]
  =/  finished=[(list card) discovery-state]
    (finish-public bowl batch-id result)
  =.  state  +.finished
  $(completions t.completions, cards (weld (flop -.finished) cards))
::
++  apply-operation-transition
  |=  $:  =bowl:gall
          transition=[cards=(list card) update=operation-update]
      ==
  ^-  [(list card) discovery-state]
  =/  out=discovery-state  state.update.transition
  =.  state  out
  =/  completed=[(list card) discovery-state]
    (apply-completions bowl completions.update.transition)
  =.  state  +.completed
  =^  more  state
    (drain-scheme-transition bowl [scheme.state ~ ~])
  [(weld -.completed (weld cards.transition more)) state]
::
::  announcements and withdrawals use the same signed-record batch transport.
++  publish-bodies
  |=  [=bowl:gall id=operation-id bodies=unsigned-records:cd]
  ^-  [(list card) discovery-state]
  %+  publish-records  bowl
  :*  id
      %+  turn  bodies
      |=  body=unsigned-record:cd
      (sign-record bowl body)
      &
  ==
::
++  publish-records
  |=  [=bowl:gall id=operation-id recs=records fresh=?]
  ^-  [(list card) discovery-state]
  =/  verify=verifier
    |=  sample=[signer=node-id message=digest signature=*]
    (verify-record bowl sample)
  ?>  (~(valid-id logic [our.bowl now.bowl state verify]) id)
  ?>  !(~(has by batches.state) id)
  ?>  !(~(has by active.state) id)
  ?>  !(~(has by completed-public.state) id)
  ?~  recs  (finish-public bowl id [%advertised ~])
  =.  batches.state  (~(put by batches.state) id [~ ~])
  =/  cards=(list card)  ~
  =/  remaining=records  recs
  |-
  ?~  remaining  [(flop cards) state]
  =/  rec=record  i.remaining
  =^  task  state  ~(next-operation-id logic [our.bowl now.bowl state verify])
  =^  started  state
    ?:  fresh
      (~(start-publish logic [our.bowl now.bowl state verify]) task rec)
    (~(start-operation logic [our.bowl now.bowl state verify]) task [%publish rec (record-key:cd rec)])
  =/  batch=advertise-batch  (need (~(get by batches.state) id))
  =.  tasks.batch  (~(put in tasks.batch) task)
  =.  batches.state  (~(put by batches.state) id batch)
  =.  task-owner.state  (~(put by task-owner.state) task id)
  $(remaining t.remaining, cards (weld (flop started) cards))
::
::
++  apply-scheme-transition
  |=  [=bowl:gall transition=action:ss]
  ^-  [(list card) discovery-state]
  (drain-scheme-transition bowl transition)
::
++  scheme-context
  |=  =bowl:gall
  :*  bowl  %discovery
      [lease.config.state max-replica-keys.config.state (min 64 max-records-per-key.config.state) max-records-per-publisher.config.state max-record-bytes.config.state request-timeout.config.state replication.config.state concurrency.config.state global-concurrency.config.state]
      scheme.state
      |=(input=verification:cs (verify:record-crypto our.bowl now.bowl input))
  ==
::
++  drain-scheme-transition
  |=  [=bowl:gall transition=action:ss]
  ^-  [(list card) discovery-state]
  =.  scheme.state  state.transition
  =/  pumped=action:ss  ~(pump service (scheme-context bowl))
  =.  scheme.state  state.pumped
  =/  cards=(list card)  (weld cards.transition cards.pumped)
  =/  cancelled  cancelled.scheme.state
  =.  cancelled.scheme.state  ~
  =/  cleanup=[cards=(list card) outbound=delivery-state]
    |-
    ?~  cancelled  [cards outbound.state]
    =/  dropped=delivery-update
      (~(cancel delivery [now.bowl outbound.state]) ship.i.cancelled id.i.cancelled)
    $(cancelled t.cancelled, outbound.state state.dropped, cards (weld cards cards.dropped))
  =.  cards  cards.cleanup
  =.  outbound.state  outbound.cleanup
  =/  responses  (weld responses.transition responses.pumped)
  |-
  ?~  responses  [cards state]
  =/  message=discovery-message
    [%scheme-v1 %content-discovery-v2 message.i.responses]
  ?:  |(?=(%store -.message.i.responses) ?=(%query -.message.i.responses))
    =/  id=@uv  id.message.i.responses
    =/  pen  (~(get by pending.scheme.state) id)
    ?~  pen  $(responses t.responses)
    =/  sent=[delivery-id delivery-update]
      %:  ~(enqueue-at delivery [now.bowl outbound.state])
        rift.u.pen  ship.i.responses  deadline.u.pen  [%scheme-request id]
        [%agent [ship.i.responses %content-discovery] %poke %content-discovery-message !>(message)]
      ==
    =.  outbound.state  state.+.sent
    =.  pending.scheme.state
      (~(put by pending.scheme.state) id u.pen(delivery `-.sent))
    $(responses t.responses, cards (weld cards cards.+.sent))
  =^  sent  state
    %:  ~(send-response logic [our.bowl now.bowl state |=(sample=[signer=node-id message=digest signature=*] (verify-record bowl sample))])
      ship.i.responses
      id.message.i.responses
      message
    ==
  $(responses t.responses, cards (weld cards sent))
::
++  reconcile-peers
  |=  =bowl:gall
  ^-  [(list card) discovery-state]
  =/  verify=verifier
    |=(sample=[signer=node-id message=digest signature=*] (verify-record bowl sample))
  =/  peers=(list @p)
    ~(tap in ~(changed-peers logic [our.bowl now.bowl state verify]))
  =/  remaining=(list @p)  peers
  =/  cards=(list card)  ~
  ::
  ::  clear all obsolete gates before failing requests can dispatch new work.
  =^  cards  outbound.state
    |-
    ?~  remaining  [cards outbound.state]
    =^  more  outbound.state
      (~(breach delivery [now.bowl outbound.state]) i.remaining)
    $(remaining t.remaining, cards (weld cards more))
  |-
  ?~  peers  [cards state]
  =^  more  state
    (apply-scheme-transition bowl (~(peer-breach service (scheme-context bowl)) i.peers))
  $(peers t.peers, cards (weld cards more))
::
++  clear-peer
  |=  [=bowl:gall peer=@p]
  ^-  [(list card) discovery-state]
  =^  cards  outbound.state
    (~(breach delivery [now.bowl outbound.state]) peer)
  =^  more  state
    (apply-scheme-transition bowl (~(peer-breach service (scheme-context bowl)) peer))
  [(weld cards more) state]
--
::
^-  agent:gall
|_  =bowl:gall
+*  this    .
    def     ~(. (default-agent this %|) bowl)
    verify
      |=(sample=[signer=node-id message=digest signature=*] (verify-record bowl sample))
    engine  [our.bowl now.bowl state verify]
    scheme-engine
      (scheme-context bowl)
    local-engine
      :*  scheme-local.state  bowl  %discovery
          registry.snapshot.scheme.state  ready.scheme.state
          [request-timeout.config.state refresh.config.state refresh-batch.config.state max-record-bytes.config.state budgets.scheme.state pending-bytes.resources.scheme.state]
      ==
::
++  on-init
  ^-  (quip card _this)
  =.  state  ~(init logic engine)
  [~[(registry-watch:service our.bowl) [%pass /peer-keys %arvo %j %public-keys ~] ~(refresh-card logic engine)] this]
::
++  on-save  !>(`discovery-state-v3`[%3 state verbosity])
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  loaded  !<(discovery-versioned-state old)
  =/  saved=discovery-state-v3
    ?-    -.loaded
        %1
      [%3 state.loaded(scheme (upgrade:migrate scheme.state.loaded), scheme-local (upgrade:metadata-migrate scheme-local.state.loaded)) verbosity.loaded]
    ::
        %2
      [%3 state.loaded(scheme-local (upgrade:metadata-migrate scheme-local.state.loaded)) verbosity.loaded]
    ::
        %3  loaded
    ==
  =.  state  state.saved
  =.  verbosity  verbosity.saved
  =.  ready.scheme.state  |
  =^  cards  state  (reconcile-peers bowl)
  =?  cards  ?=(^ wake.scheme-local.state)
    [[%pass /scheme-metadata/(scot %da u.wake.scheme-local.state) %arvo %b %wait u.wake.scheme-local.state] cards]
  :_  this
  %+  weld  cards
  ^-  (list card)
  %+  weld
    ?~  wake.scheme.state  ~
    ~[[%pass /scheme-admission/(scot %da u.wake.scheme.state) %arvo %b %wait u.wake.scheme.state]]
  ::  replace a persisted watch so gall delivers a fresh registry snapshot.
  ^-  (list card)
  :~  [%pass /scheme-registry %agent [our.bowl %kademlia] %leave ~]
      (registry-watch:service our.bowl)
      [%pass /peer-keys %arvo %j %public-keys ~]
      ~(refresh-card logic engine)
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?:  =(%scheme-record-budget-1 mark)
    ?>  =(src.bowl our.bowl)
    =.  scheme.state
      (need (~(configure-budget service scheme-engine) !<(command:rb vase)))
    `this
  ?:  =(%scheme-recheck-1 mark)
    ?>  =(src.bowl our.bowl)
    =^  cards  state
      (apply-scheme-transition bowl (~(begin-recheck service scheme-engine) !<(recheck-request:cs vase)))
    [cards this]
  ?:  =(%scheme-metadata-command-1 mark)
    ?>  =(src.bowl our.bowl)
    ?>  ?=([%gall @ ~] sap.bowl)
    =^  cards  scheme-local.state
      (~(start local local-engine) i.t.sap.bowl !<(command:ms vase))
    [cards this]
  ?:  =(%scheme-record-reply-1 mark)
    ?>  =(src.bowl our.bowl)
    =/  reply=reply:ss  !<(reply:ss vase)
    ?:  ?=([%metadata @ ~] reply-path.reply)
      =/  id=(unit @uv)  (slaw %uv i.t.reply-path.reply)
      ?~  id  `this
      =^  cards  scheme-local.state  (~(receive local local-engine) u.id result.reply)
      [cards this]
    ?.  ?=([%standard @ ~] reply-path.reply)  `this
    =/  id=(unit @uv)  (slaw %uv i.t.reply-path.reply)
    ?~  id  `this
    =^  cards  state
      (apply-operation-transition bowl (~(receive-scheme logic engine) u.id result.reply))
    [cards this]
  ?:  =(%scheme-record-command-1 mark)
    ?>  =(src.bowl our.bowl)
    =^  cards  state
      (apply-scheme-transition bowl (~(start service scheme-engine) !<(command:ss vase)))
    [cards this]
  ?:  =(%scheme-verification-result-1 mark)
    ?>  =(src.bowl our.bowl)
    =^  cards  state
      (apply-scheme-transition bowl (~(receive-result service scheme-engine) !<(result:sc vase)))
    [cards this]
  ?+    mark  (on-poke:def mark vase)
      %content-discovery-admin-1
    ?>  =(src.bowl our.bowl)
    =/  command=command:admin-types  !<(command:admin-types vase)
    ~|  %admin-settings-changed
    ?>  =(expected.command (settings:admin state verbosity))
    =.  limits.outbound.state  (response-limits:admin-common value.command)
    =.  resources.scheme.state  (resources:admin-common value.command)
    =/  first  (on-poke %content-discovery-command !>(`discovery-command`[%set-config (decode:admin value.command)]))
    =/  last  (on-poke:+.first %content-discovery-command !>(`discovery-command`[%set-verbosity (verbosity:admin-common value.command)]))
    [(weld -.first -.last) +.last]
  ::
      %content-discovery-local-1
    ?>  =(src.bowl our.bowl)
    ?>  ?=([%gall @ ~] sap.bowl)
    =/  caller=@tas  i.t.sap.bowl
    =/  command=local-command  !<(local-command vase)
    =/  request=local-request  request.command
    =/  topic=topic-path
      ?:(?=(%read-topic -.request) topic.request topic.request)
    ?>  (topic-valid:cd topic)
    =^  id  state  ~(next-operation-id logic engine)
    =/  current=(unit topic-head:metadata)
      (~(get by topic-heads.state) topic)
    ?:  ?=(%read-topic -.request)
      :_  this
      ~[[%pass /callback/(scot %uv id) %agent [our.bowl caller] %poke %content-discovery-local-reply-1 !>(`local-reply`[reply-path.command [%topic current]])]]
    =/  next=(unit topic-head:metadata)
      %+  topic:metadata  current
      :-  write.request
      (max (add now.bowl lease.config.state) (~(gut by horizons.state) [topic.request now.bowl]))
    ?~  next
      :_  this
      ~[[%pass /callback/(scot %uv id) %agent [our.bowl caller] %poke %content-discovery-local-reply-1 !>(`local-reply`[reply-path.command [%revision-conflict ?~(current 0 revision.u.current)]])]]
    ?>  (lth now.bowl expires.u.next)
    =/  catalog=catalog-reference
      ?~  catalog.u.next  [%deleted 0v0 0]
      u.catalog.u.next
    ?>  (catalog-reference-valid:cd catalog)
    =.  topic-heads.state  (~(put by topic-heads.state) topic.request u.next)
    =.  revisions.state  (~(put by revisions.state) topic.request revision.u.next)
    =.  callbacks.state  (~(put by callbacks.state) id [caller reply-path.command])
    =.  local-revisions.state  (~(put by local-revisions.state) id revision.u.next)
    =^  cards  state
      %+  publish-bodies  bowl
      :-  id
      %+  revision-bodies:cd  topic.request
      [~(self-id logic engine) revision.u.next expires.u.next ?=(~ catalog.u.next) catalog]
    :_  this
    :_  cards
    [%pass /callback/(scot %uv id) %agent [our.bowl caller] %poke %content-discovery-local-reply-1 !>(`local-reply`[reply-path.command [%committed revision.u.next]])]
  ::
      %content-discovery-command
    ?>  =(src.bowl our.bowl)
    =/  command=discovery-command  !<(discovery-command vase)
    ?-    -.command
        %request
      =^  id  state  ~(next-operation-id logic engine)
      =.  callbacks.state
        (~(put by callbacks.state) id [recipient.command reply-path.command])
      =.  managed.state  (~(put in managed.state) id)
      =/  request=client-request  request.command
      =/  command-body=discovery-command
        ?-    -.request
            %browse
          [%browse id topic.request]
        ::
            %withdraw
          [%withdraw id topic.request]
        ::
            %advertise
          =/  revision=@ud
            ?~  revision.request
              +((~(gut by revisions.state) [topic.request 0]))
            u.revision.request
          [%advertise id topic.request format.request catalog.request entries.request revision expires.request]
        ==
      $(vase !>(command-body))
    ::
        %reset
      =/  old-refresh=@da  refresh-at.state
      =^  delivery-cards  state  ~(reset-state logic engine)
      =.  verbosity  %off
      :_  this
      %+  weld  ~[[%pass /refresh %arvo %b %rest old-refresh]]
      %+  weld  delivery-cards
      :-  ~(refresh-card logic engine)
      ~
    ::
        %advertise
      ?>  (~(valid-id logic engine) id.command)
      ?>  (topic-valid:cd topic.command)
      =/  catalog=catalog-reference
        [format.command catalog.command entries.command]
      ?>  (catalog-reference-valid:cd catalog)
      ?>  (lth now.bowl expires.command)
      ?>  !(~(has by batches.state) id.command)
      ?>  !(~(has by active.state) id.command)
      ?>  !(~(has by completed-public.state) id.command)
      =.  revisions.state
        (~(put by revisions.state) topic.command (max revision.command (~(gut by revisions.state) [topic.command 0])))
      =/  publisher=node-id  ~(self-id logic engine)
      =/  bodies=unsigned-records:cd
        %-  advertisement-bodies:cd
        [topic.command publisher revision.command expires.command catalog]
      =^  cards  state  (publish-bodies bowl id.command bodies)
      [cards this]
    ::
        %withdraw
      ?>  (topic-valid:cd topic.command)
      =/  bodies=unsigned-records:cd
        (~(withdrawal-bodies logic engine) topic.command)
      =?  revisions.state  ?=(^ bodies)
        (~(put by revisions.state) topic.command +((~(gut by revisions.state) [topic.command 0])))
      =^  cards  state  (publish-bodies bowl id.command bodies)
      [cards this]
    ::
        %browse
      ?>  (~(valid-id logic engine) id.command)
      ?>  (topic-valid:cd topic.command)
      ?>  !(~(has by completed-public.state) id.command)
      =/  ignored  (log bowl %info [%operation-start id.command %browse topic.command])
      =^  cards  state  (~(start-browse logic engine) id.command topic.command)
      [cards this]
    ::
        %observe
      ?>  (~(valid-id logic engine) id.command)
      =/  callback=operation-callback
        [recipient.command reply-path.command]
      =/  result=(unit discovery-result)
        (~(get by completed-public.state) id.command)
      ?^  result
        [[(operation-notice-card our.bowl id.command callback u.result) ~] this]
      ?>  !(~(has by callbacks.state) id.command)
      =.  callbacks.state
        (~(put by callbacks.state) id.command callback)
      `this
    ::
        %forget
      ?>  (~(valid-id logic engine) id.command)
      ?>  !(~(has by batches.state) id.command)
      ?>  !(~(has by active.state) id.command)
      =.  completed-public.state
        (~(del by completed-public.state) id.command)
      =.  callbacks.state  (~(del by callbacks.state) id.command)
      `this
    ::
        %set-config
      =/  ignored  (log bowl %info [%config-set])
      =.  state  (~(set-config logic engine) value.command)
      =^  cards  state
        (apply-scheme-transition bowl ~(pump service scheme-engine))
      [cards this]
    ::
        %set-verbosity
      =.  verbosity  level.command
      =/  ignored  (log bowl %info [%verbosity-set level.command])
      `this
    ==
  ::
      ?(%kademlia-result %kademlia-progress-1)
    ?>  =(src.bowl our.bowl)
    =/  notice=lookup-notice  !<(lookup-notice vase)
    ?:  ?=([%scheme-lookup @ ~] reply-path.notice)
      =/  id=(unit @uv)  (slaw %uv i.t.reply-path.notice)
      ?~  id  `this
      =^  cards  state
        %+  apply-scheme-transition  bowl
        ?:  =(%kademlia-progress-1 mark)
          (~(receive-progress service scheme-engine) u.id target.result.notice contacts.result.notice)
        (~(receive-lookup service scheme-engine) u.id target.result.notice contacts.result.notice)
      [cards this]
    `this
  ::
      %content-discovery-message
    =/  message=discovery-message  !<(discovery-message vase)
    ?.  =(version.message %content-discovery-v2)  `this
    ::  old ship-specific peer envelopes are no longer served.
    =/  request=message:ss  message.message
    =/  transition=action:ss
      ?-  -.request
        %store    (~(receive-store service scheme-engine) id.request scheme.request key.request payload.request)
        %query    (~(receive-query service scheme-engine) id.request expected.request)
        %stored   (~(receive-stored service scheme-engine) id.request status.request)
        %records  (~(receive-records service scheme-engine) id.request count.request payload.request)
      ==
    =^  cards  state  (apply-scheme-transition bowl transition)
    [cards this]
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?:  =(/x/metadata/v1 path)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>(scheme-local.state)
  ?:  =(/x/schemes/v1/budgets path)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>(budgets.scheme.state)
  ?:  =(/x/schemes/v1/recheck path)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>([recheck.scheme.state last-recheck.scheme.state quarantine.scheme.state])
  ?:  =(/x/schemes/v1/summary path)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>([ready.scheme.state count.scheme.state count.admissions.scheme.state wake.scheme.state])
  ?:  ?=([%x %schemes %v1 @ @ ~] path)
    ?.  =(src.bowl our.bowl)  ~
    =/  key=(unit @ux)  (slaw %ux i.t.t.t.t.path)
    ?~  key  ~
    ``noun+!>((~(live service scheme-engine) (~(gut by replicas.scheme.state) [i.t.t.t.path u.key] ~)))
  ?:  ?=([%x %admin %v1 *] path)
    ?.  =(src.bowl our.bowl)  ~
    ?:  ?=([%x %admin %v1 %scheme @ %budget ~] path)
      ``json+!>((inspect:record-budget (~(get by budgets.scheme.state) i.t.t.t.t.path)))
    ?:  =(/x/admin/v1/defaults path)
      ``json+!>((settings:admin state(config defaults:logic, resources.scheme *resources:rb, limits.outbound [16.777.216 134.217.728]) %off))
    ?:  ?=([%scheme @ %replicas *] t.t.t.path)
      ``json+!>((replicas:scheme-admin t.t.t.path scheme.state now.bowl))
    ?:  ?=([%scheme @ ?(%origins %topics) *] t.t.t.path)
      ?:  =(%urbit i.t.t.t.t.path)
        ``json+!>((inspect:admin t.t.t.t.t.path state verbosity now.bowl))
      ``json+!>((inspect:scheme-local-admin t.t.t.path scheme-local.state))
    ``json+!>((inspect:admin t.t.t.path state verbosity now.bowl))
  ?+    path  (on-peek:def path)
      [%x ~]
    [~ ~]
  ::
      [%x %settings ~]
    ``noun+!>(config.state)
  ::
      [%x %delivery ~]
    ``noun+!>(~(summary delivery [now.bowl outbound.state]))
  ::
      [%x %verbosity ~]
    ``noun+!>(verbosity)
  ::
      [%x %operation ~]
    [~ ~]
  ::
      [%x %operation @ ~]
    =/  id=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  id  ~
    ?.  (~(valid-id logic engine) u.id)  ~
    =/  done=(unit discovery-result)
      (~(get by completed-public.state) u.id)
    ?^  done  ``noun+!>(`discovery-view`[%complete u.done])
    ?:  ?|  (~(has by batches.state) u.id)
            (~(has by active.state) u.id)
        ==
      ``noun+!>(`discovery-view`[%running ~])
    ~
  ::
      [%x %records @ ~]
    =/  key=(unit @ux)  (slaw %ux i.t.t.path)
    ?~  key  ~
    =/  values=records  (~(values-for logic engine) u.key)
    ``noun+!>(values)
  ::
  ==
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?:  ?=([%metadata @ ~] wire)
    ?.  ?=([%poke-ack ^] sign)  `this
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  `this
    =^  cards  scheme-local.state  (~(receive local local-engine) u.id [%failed %dependency-failed])
    [cards this]
  ?:  ?=([%scheme-reply @ ~] wire)  `this
  ?:  ?=([%scheme-lookup @ ~] wire)
    ?.  ?=([%poke-ack ^] sign)  `this
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  `this
    =^  cards  state
      (apply-scheme-transition bowl (~(fail-lookup service scheme-engine) u.id))
    [cards this]
  ?:  =(/scheme-registry wire)
    ?:  ?=([%fact %scheme-registry-1 *] sign)
      =^  cards  state
        (apply-scheme-transition bowl (~(registry-update service scheme-engine) !<(snapshot:sc q.cage.sign)))
      [cards this]
    ?:  ?=(%kick -.sign)
      [~[(registry-watch:service our.bowl)] this(ready.scheme.state |)]
    ?:  ?=([%watch-ack ^] sign)
      [~ this(ready.scheme.state |)]
    `this
  ?:  ?=([%scheme-admit @ ~] wire)
    ?.  ?=([%poke-ack ^] sign)  `this
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  `this
    =^  cards  state
      (apply-scheme-transition bowl (~(receive-result service scheme-engine) [u.id %unavailable]))
    [cards this]
  ?:  ?=([%scheme-start @ ~] wire)
    ?.  ?=(%poke-ack -.sign)  (on-agent:def wire sign)
    ?~  p.sign  `this
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  `this
    =^  cards  state
      (apply-operation-transition bowl (~(fail-operation logic engine) u.id))
    [cards this]
  ?.  ?=([%delivery @ @ ~] wire)  (on-agent:def wire sign)
  ?.  ?=(%poke-ack -.sign)  (on-agent:def wire sign)
  =/  peer=(unit @p)  (slaw %p i.t.wire)
  =/  id=(unit @ud)  (slaw %ud i.t.t.wire)
  ?~  peer  `this
  ?~  id  `this
  =/  gate  (~(get by peers.outbound.state) u.peer)
  ?:  ?&  ?=(^ gate)
          ?=(^ active.u.gate)
          =(u.id id.u.active.u.gate)
          ?=(%scheme-request -.context.u.active.u.gate)
      ==
    =/  request=@uv  id.context.u.active.u.gate
    =/  ack=delivery-update
      (~(acknowledge delivery [now.bowl outbound.state]) u.peer u.id p.sign)
    =.  outbound.state  state.ack
    =/  result=action:ss
      ?~  p.sign  [scheme.state ~ ~]
      (~(fail-request service scheme-engine) request %dependency-failed)
    =^  cards  state  (apply-scheme-transition bowl result)
    [(weld cards.ack cards) this]
  =/  updated=delivery-update
    (~(acknowledge delivery [now.bowl outbound.state]) u.peer u.id p.sign)
  [cards.updated this(outbound.state state.updated)]
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?:  ?=([%scheme-metadata @ ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)  `this
    =/  wake=(unit @da)  wake.scheme-local.state
    ?~  wake  `this
    ?.  =(i.t.wire (scot %da u.wake))  `this
    =^  cards  scheme-local.state  ~(tick local local-engine)
    [cards this]
  ?:  ?=([%scheme-admission @ ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)  `this
    =/  wake=(unit @da)  wake.scheme.state
    ?~  wake  `this
    ?.  =(i.t.wire (scot %da u.wake))  `this
    =^  cards  state  (apply-scheme-transition bowl ~(reconcile service scheme-engine))
    [cards this]
  ?:  =(/peer-keys wire)
    ?>  ?=([%jael %public-keys *] sign-arvo)
    ?.  ?=(%breach -.public-keys-result.sign-arvo)  `this
    =^  cards  state  (clear-peer bowl who.public-keys-result.sign-arvo)
    [cards this]
  ?:  =(/refresh wire)
    ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
    =^  cards  state  ~(refresh-origins logic engine)
    [cards this]
  ?:  ?=([%delivery-expire @ @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
    =/  peer=(unit @p)  (slaw %p i.t.wire)
    =/  deadline=(unit @da)  (slaw %da i.t.t.wire)
    ?~  peer  `this
    ?~  deadline  `this
    =/  updated=delivery-update
      (~(expire delivery [now.bowl outbound.state]) u.peer u.deadline)
    =.  outbound.state  state.updated
    =^  cards  state
      (apply-scheme-transition bowl ~(reconcile service scheme-engine))
    [(weld cards.updated cards) this]
  (on-arvo:def wire sign-arvo)
::
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
