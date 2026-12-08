::  Signed, leased content-record transport layered over %kademlia.
::
/-  *kademlia, *kademlia-agent, *content-routing, *content-routing-agent
/-  rb=record-budget
/-  admin-types=kademlia-admin, ss=scheme-record-service, sc=scheme-coordinator, cs=content-scheme
/+  logic=content-routing-agent-logic, kad=kademlia, cr=content-routing
/+  delivery=bounded-poke, claims=content-claims
/+  metadata=content-metadata, local=scheme-metadata-service
/+  scheme-admin
/+  scheme-local-admin
/+  record-budget
/+  migrate=scheme-record-migrate
/+  metadata-migrate=scheme-metadata-migrate
/+  admin=content-routing-admin, admin-common=kademlia-admin-common
/+  default-agent, dbug, verb, peer-agent
/+  record-crypto=urbit-record-crypto, service=scheme-record-service
=/  local  local(sign sign-live:local)
=/  logic  logic(read-rift jael-rift:delivery)
=/  service  service(read-rift jael-rift:delivery)
|%
+$  card  card:agent:gall
--
::
%+  peer-agent  %content-routing-message
%+  verb  |
%-  agent:dbug
=|  state=content-state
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
  |=  [=bowl:gall state=content-state request=query]
  ^-  records
  =/  verify=verifier
    |=  sample=[signer=node-id message=digest signature=*]
    (verify-record bowl sample)
  =/  engine  [our.bowl now.bowl state verify]
  ?-    -.request
      %pointer
    =/  all=records  (~(values-for logic engine) key.request)
    (skim all |=(rec=record ?=(%pointer -.rec)))
  ::
      %providers
    =/  key=key  (provider-key:cr content.request)
    =/  all=records  (~(values-for logic engine) key)
    (scag max-providers.config.state (skim all |=(rec=record ?=(%provider -.rec))))
  ==
::
++  operation-notice-card
  |=  $:  our=@p
          id=operation-id
          callback=operation-callback
          result=operation-result
      ==
  ^-  card
  =/  revision=(unit @ud)  (~(get by local-revisions.state) id)
  ?^  revision
    :*  %pass  /callback/(scot %uv id)
        %agent  [our recipient.callback]
        %poke  %content-routing-local-reply-1
        !>(`local-reply`[reply-path.callback [%replication u.revision result]])
    ==
  =/  managed=(unit (unit @ud))  (~(get by managed.state) id)
  ?^  managed
    :*  %pass  /callback/(scot %uv id)
        %agent  [our recipient.callback]
        %poke  %content-routing-reply-1
        !>(`client-reply`[reply-path.callback ?:(?=(%failed -.result) result [%done u.managed result])])
    ==
  =/  notice=operation-notice  [reply-path.callback result]
  :*  %pass  /callback/(scot %uv id)
      %agent  [our recipient.callback]
      %poke  %content-routing-result  !>(notice)
  ==
::
++  operation-completion-notices
  |=  $:  =bowl:gall
          completions=(list operation-completion)
          callbacks=(map operation-id operation-callback)
      ==
  ^-  [(list card) (map operation-id operation-callback)]
  =/  cards=(list card)  ~
  |-
  ?~  completions  [(flop cards) callbacks]
  =/  completion=operation-completion  i.completions
  =/  ignored
    (log bowl %info [%operation-complete id.completion -.result.completion])
  =/  id=operation-id  id.completion
  =/  callback=(unit operation-callback)  (~(get by callbacks) id)
  ?~  callback  $(completions t.completions)
  =/  card=card
    (operation-notice-card our.bowl id u.callback result.completion)
  %=  $
    completions  t.completions
    callbacks    (~(del by callbacks) id)
    cards        [card cards]
  ==
::
++  apply-operation-transition
  |=  $:  =bowl:gall
          transition=[cards=(list card) update=operation-update]
      ==
  ^-  [(list card) content-state]
  =/  noticed=[(list card) (map operation-id operation-callback)]
    %+  operation-completion-notices  bowl
    [completions.update.transition callbacks.state.update.transition]
  =/  out=content-state  state.update.transition
  =.  callbacks.out  +.noticed
  =.  out
    =/  pending=(list operation-completion)  completions.update.transition
    |-
    ?~  pending  out
    =/  id=operation-id  id.i.pending
    =?  out  (~(has by local-revisions.out) id)
      out(local-revisions (~(del by local-revisions.out) id), completed (~(del by completed.out) id))
    =?  out  (~(has by managed.out) id)
      out(managed (~(del by managed.out) id), completed (~(del by completed.out) id))
    $(pending t.pending)
  =.  state  out
  =^  more  state
    (drain-scheme-transition bowl [scheme.state ~ ~])
  [(weld -.noticed (weld cards.transition more)) state]
::
++  apply-scheme-transition
  |=  [=bowl:gall transition=action:ss]
  ^-  [(list card) content-state]
  (drain-scheme-transition bowl transition)
::
++  scheme-context
  |=  =bowl:gall
  :*  bowl  %routing
      [lease.config.state max-replica-keys.config.state (min 64 max-providers.config.state) 2 max-record-bytes.config.state request-timeout.config.state replication.config.state concurrency.config.state global-concurrency.config.state]
      scheme.state
      |=(input=verification:cs (verify:record-crypto our.bowl now.bowl input))
  ==
::
++  drain-scheme-transition
  |=  [=bowl:gall transition=action:ss]
  ^-  [(list card) content-state]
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
  =/  message=content-message
    [%scheme-v1 %content-routing-v2 message.i.responses]
  ?:  |(?=(%store -.message.i.responses) ?=(%query -.message.i.responses))
    =/  id=@uv  id.message.i.responses
    =/  pen  (~(get by pending.scheme.state) id)
    ?~  pen  $(responses t.responses)
    =/  sent=[delivery-id delivery-update]
      %:  ~(enqueue-at delivery [now.bowl outbound.state])
        rift.u.pen  ship.i.responses  deadline.u.pen  [%scheme-request id]
        [%agent [ship.i.responses %content-routing] %poke %content-routing-message !>(message)]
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
  ^-  [(list card) content-state]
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
  ^-  [(list card) content-state]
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
      :*  scheme-local.state  bowl  %routing
          registry.snapshot.scheme.state  ready.scheme.state
          [request-timeout.config.state refresh.config.state refresh-batch.config.state max-record-bytes.config.state budgets.scheme.state pending-bytes.resources.scheme.state]
      ==
::
++  on-init
  ^-  (quip card _this)
  =.  state  ~(init logic engine)
  [~[(registry-watch:service our.bowl) [%pass /peer-keys %arvo %j %public-keys ~] ~(refresh-card logic engine)] this]
::
++  on-save  !>(`content-state-v3`[%3 state verbosity])
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  loaded  !<(content-versioned-state old)
  =/  saved=content-state-v3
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
      %content-routing-admin-1
    ?>  =(src.bowl our.bowl)
    =/  command=command:admin-types  !<(command:admin-types vase)
    ~|  %admin-settings-changed
    ?>  =(expected.command (settings:admin state verbosity))
    =.  limits.outbound.state  (response-limits:admin-common value.command)
    =.  resources.scheme.state  (resources:admin-common value.command)
    =/  first  (on-poke %content-routing-command !>(`content-command`[%set-config (decode:admin value.command)]))
    =/  last  (on-poke:+.first %content-routing-command !>(`content-command`[%set-verbosity (verbosity:admin-common value.command)]))
    [(weld -.first -.last) +.last]
  ::
      %content-routing-local-1
    ?>  =(src.bowl our.bowl)
    ?>  ?=([%gall @ ~] sap.bowl)
    =/  caller=@tas  i.t.sap.bowl
    =/  command=local-command  !<(local-command vase)
    =/  request=local-request  request.command
    =^  id  state  ~(next-operation-id logic engine)
    =/  current=(unit name-head:metadata)
      ?.  ?=(?(%read-name %write-name) -.request)  ~
      =/  key=[namespace=@tas name=path]
        ?:  ?=(%read-name -.request)  [namespace.request name.request]
        [namespace.request name.request]
      ?>  !=(%$ namespace.key)
      ?>  (name-valid:cr name.key)
      (~(get by name-heads.state) key)
    ?:  ?=(%read-name -.request)
      :_  this
      ~[[%pass /callback/(scot %uv id) %agent [our.bowl caller] %poke %content-routing-local-reply-1 !>(`local-reply`[reply-path.command [%name current]])]]
    =/  next=(unit name-head:metadata)
      ?.  ?=(%write-name -.request)  ~
      (name:metadata current write.request)
    ?:  &(?=(%write-name -.request) ?=(~ next))
      :_  this
      ~[[%pass /callback/(scot %uv id) %agent [our.bowl caller] %poke %content-routing-local-reply-1 !>(`local-reply`[reply-path.command [%revision-conflict ?~(current 0 revision.u.current)]])]]
    =^  rec  state
      ^-  [record content-state]
      ?:  ?=(%write-name -.request)
        ?>  ?=(^ next)
        ?>  (target-valid:cr target.u.next)
        =/  body=pointer-body
          :*  namespace.request
              name.request
              (pointer-key:cr namespace.request ~(self-id logic engine) name.request)
              ~(self-id logic engine)
              revision.u.next  expires.u.next  target.u.next
          ==
        [[%pointer body (sign-digest bowl (pointer-message:cr body))] state]
      =/  command-body=client-request
        ?-  -.request
          %claim    [%claim content.request expires.request locations.request]
          %release  [%release content.request]
        ==
      =^  prepared  state
        (need (~(prepare claims [now.bowl state]) command-body caller ~(self-id logic engine)))
      [[%provider prepared (sign-digest bowl (provider-message:cr prepared))] state]
    =/  revision=@ud  (~(record-revision logic engine) rec)
    =?  state  ?=(%write-name -.request)
      ?>  ?=(^ next)
      %=  state
        name-heads  (~(put by name-heads.state) [namespace.request name.request] u.next)
        pointer-revisions  (~(put by pointer-revisions.state) [namespace.request name.request] revision)
      ==
    =.  callbacks.state  (~(put by callbacks.state) id [caller reply-path.command])
    =.  local-revisions.state  (~(put by local-revisions.state) id revision)
    =^  cards  state  (~(start-publish logic engine) id rec)
    =^  timers  state  ~(schedule claims [now.bowl state])
    :_  this
    :_  (weld cards timers)
    [%pass /callback/(scot %uv id) %agent [our.bowl caller] %poke %content-routing-local-reply-1 !>(`local-reply`[reply-path.command [%committed revision]])]
  ::
      %content-routing-command
    ?>  =(src.bowl our.bowl)
    =/  command=content-command  !<(content-command vase)
    ?-    -.command
        %request
      =/  request=client-request  request.command
      =^  id  state  ~(next-operation-id logic engine)
      =/  revision=(unit @ud)  ~
      =/  timers=(list card)  ~
      =/  command-body=content-command
        ?-    -.request
            %find-pointer
          [%find-pointer id namespace.request publisher.request name.request]
        ::
            %find-providers
          [%find-providers id content.request]
        ::
            %pointer
          =/  allocated=(unit @ud)
            (~(pointer-revision claims [now.bowl state]) namespace.request name.request revision.request)
          ?~  allocated  [%forget id]
          [%publish-pointer id namespace.request name.request u.allocated expires.request target.request]
        ::
            %claim
          [%forget id]
        ::
            %release
          [%forget id]
        ==
      ?:  &(?=(%pointer -.request) ?=(%forget -.command-body))
        :_  this
        ~[[%pass /callback/(scot %uv id) %agent [our.bowl recipient.command] %poke %content-routing-reply-1 !>(`client-reply`[reply-path.command [%failed %revision-conflict]])]]
      =?  revision  ?=(%publish-pointer -.command-body)
        `revision.command-body
      =/  prepared=(unit [body=provider-body next=content-state])
        (~(prepare claims [now.bowl state]) request recipient.command ~(self-id logic engine))
      =.  state  ?~(prepared state next.u.prepared)
      =.  revision  ?~(prepared revision `revision.body.u.prepared)
      =.  command-body
        ?~  prepared  command-body
        =/  body=provider-body  body.u.prepared
        ?-  -.status.body
          %serve     [%publish-provider id content.body revision.body expires.body locations.status.body]
          %withdraw  [%withdraw-provider id content.body revision.body expires.body]
        ==
      =^  timers  state  ~(schedule claims [now.bowl state])
      =.  callbacks.state
        (~(put by callbacks.state) id [recipient.command reply-path.command])
      =.  managed.state  (~(put by managed.state) id revision)
      =/  started  (on-poke %content-routing-command !>(command-body))
      [(weld timers -.started) +.started]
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
        %publish-pointer
      ?>  (~(valid-id logic engine) id.command)
      ?>  !=(%$ namespace.command)
      ?>  (name-valid:cr name.command)
      ?>  (target-valid:cr target.command)
      =/  publisher=node-id  ~(self-id logic engine)
      =.  pointer-revisions.state
        (~(put by pointer-revisions.state) [namespace.command name.command] (max revision.command (~(gut by pointer-revisions.state) [[namespace.command name.command] 0])))
      =/  key=key  (pointer-key:cr namespace.command publisher name.command)
      =/  body=pointer-body
        [namespace.command name.command key publisher revision.command expires.command target.command]
      =/  rec=record  [%pointer body (sign-digest bowl (pointer-message:cr body))]
      =/  ignored  (log bowl %info [%operation-start id.command %publish-pointer key])
      =^  cards  state  (~(start-publish logic engine) id.command rec)
      [cards this]
    ::
        %publish-provider
      ?>  |((~(has by managed.state) id.command) !(~(has by claims.state) content.command))
      ?>  (~(valid-id logic engine) id.command)
      ?>  (digest-valid:cr content.command)
      ?>  (locators-valid:cr locations.command)
      =.  provider-revisions.state
        (~(put by provider-revisions.state) content.command (max revision.command (~(gut by provider-revisions.state) [content.command 0])))
      =/  body=provider-body
        [content.command ~(self-id logic engine) revision.command expires.command [%serve locations.command]]
      =/  rec=record  [%provider body (sign-digest bowl (provider-message:cr body))]
      =/  ignored  (log bowl %info [%operation-start id.command %publish-provider content.command])
      =^  cards  state  (~(start-publish logic engine) id.command rec)
      [cards this]
    ::
        %withdraw-provider
      ?>  |((~(has by managed.state) id.command) !(~(has by claims.state) content.command))
      ?>  (~(valid-id logic engine) id.command)
      ?>  (digest-valid:cr content.command)
      ?>  (lth now.bowl expires.command)
      =.  provider-revisions.state
        (~(put by provider-revisions.state) content.command (max revision.command (~(gut by provider-revisions.state) [content.command 0])))
      =/  body=provider-body
        [content.command ~(self-id logic engine) revision.command expires.command [%withdraw ~]]
      =/  rec=record  [%provider body (sign-digest bowl (provider-message:cr body))]
      =/  ignored  (log bowl %info [%operation-start id.command %withdraw-provider content.command])
      =^  cards  state  (~(start-publish logic engine) id.command rec)
      [cards this]
    ::
        %find-pointer
      ?>  (~(valid-id logic engine) id.command)
      ?>  !=(%$ namespace.command)
      ?>  (name-valid:cr name.command)
      ?>  (identity-valid:cr publisher.command)
      =/  key=key  (pointer-key:cr namespace.command publisher.command name.command)
      =/  local=records  (records-for bowl state [%pointer key])
      =/  pointers=pointers
        %+  turn  local
        |=  rec=record
        ?>  ?=(%pointer -.rec)
        value.rec
      =/  selection=pointer-selection
        %-  select-pointer:cr
        :*  now.bowl
            namespace.command
            key
            publisher.command
            verify
            pointers
        ==
      ?.  ?=(%none -.selection)
        =/  responders=(set node-id)
          (~(put in *(set node-id)) ~(self-id logic engine))
        =/  result=operation-result
          [%pointer selection responders ~]
        =.  completed.state
          (~(put by completed.state) id.command result)
        =/  callback=(unit operation-callback)
          (~(get by callbacks.state) id.command)
        ?~  callback  `this
        =.  callbacks.state
          (~(del by callbacks.state) id.command)
        =/  card=card  (operation-notice-card our.bowl id.command u.callback result)
        =?  state  (~(has by managed.state) id.command)
          state(managed (~(del by managed.state) id.command), completed (~(del by completed.state) id.command))
        [[card ~] this]
      =/  ignored  (log bowl %info [%operation-start id.command %find-pointer key])
      =^  cards  state
        %+  ~(start-find-pointer logic engine)
          id.command
        [namespace.command publisher.command name.command]
      [cards this]
    ::
        %find-providers
      ?>  (~(valid-id logic engine) id.command)
      ?>  (digest-valid:cr content.command)
      =/  local=records  (records-for bowl state [%providers content.command])
      =/  providers=providers
        %+  turn  local
        |=  rec=record
        ?>  ?=(%provider -.rec)
        value.rec
      =/  selection=provider-selection
        (select-providers:cr now.bowl content.command verify providers)
      ?.  ?=(~ records.selection)
        =/  responders=(set node-id)
          (~(put in *(set node-id)) ~(self-id logic engine))
        =/  result=operation-result
          [%providers selection responders ~]
        =.  completed.state
          (~(put by completed.state) id.command result)
        =/  callback=(unit operation-callback)
          (~(get by callbacks.state) id.command)
        ?~  callback  `this
        =.  callbacks.state
          (~(del by callbacks.state) id.command)
        =/  card=card  (operation-notice-card our.bowl id.command u.callback result)
        =?  state  (~(has by managed.state) id.command)
          state(managed (~(del by managed.state) id.command), completed (~(del by completed.state) id.command))
        [[card ~] this]
      =/  ignored  (log bowl %info [%operation-start id.command %find-providers content.command])
      =^  cards  state  (~(start-find-providers logic engine) id.command content.command)
      [cards this]
    ::
        %observe
      ?>  (~(valid-id logic engine) id.command)
      =/  callback=operation-callback
        [recipient.command reply-path.command]
      =/  result=(unit operation-result)
        (~(get by completed.state) id.command)
      ?^  result
        [[(operation-notice-card our.bowl id.command callback u.result) ~] this]
      ?>  !(~(has by callbacks.state) id.command)
      =.  callbacks.state
        (~(put by callbacks.state) id.command callback)
      `this
    ::
        %forget
      ?>  (~(valid-id logic engine) id.command)
      =.  state  (~(forget logic engine) id.command)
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
      %content-routing-message
    =/  message=content-message  !<(content-message vase)
    ?.  =(version.message %content-routing-v2)  `this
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
    ?:  ?=([%scheme @ ?(%origins %names %claims) *] t.t.t.path)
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
    =/  view=(unit operation-view)  (~(get-operation logic engine) u.id)
    ?~  view  ~
    ``noun+!>(u.view)
  ::
      [%x %records @ ~]
    =/  key=(unit @ux)  (slaw %ux i.t.t.path)
    ?~  key  ~
    =/  values=records  (~(values-for logic engine) u.key)
    ``noun+!>(values)
  ::
      [%x %pointer @ ~]
    =/  key=(unit @ux)  (slaw %ux i.t.t.path)
    ?~  key  ~
    =/  values=records  (~(values-for logic engine) u.key)
    ``noun+!>((skim values |=(rec=record ?=(%pointer -.rec))))
  ::
      [%x %providers @ ~]
    =/  parsed=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  parsed  ~
    =/  content=digest  u.parsed
    ``noun+!>((records-for bowl state [%providers content]))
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
  ?:  ?=([%claims @ ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)  `this
    =/  wake=(unit @da)  claim-wake.state
    ?~  wake  `this
    ?.  =((scot %da u.wake) i.t.wire)  `this
    =.  claim-wake.state  ~
    =/  remaining=(list [p=digest q=(map @tas provider-claim)])  ~(tap by claims.state)
    =/  cards=(list card)  ~
    |-
    ?~  remaining
      =^  scheduled  state  ~(schedule claims [now.bowl state])
      [(weld cards scheduled) this]
    =/  content=digest  p.i.remaining
    ?:  =(q.i.remaining (~(live claims [now.bowl state]) q.i.remaining))
      $(remaining t.remaining)
    =^  body  state  (~(body claims [now.bowl state]) content ~(self-id logic engine))
    =^  id  state  ~(next-operation-id logic engine)
    =^  started  state
      (~(start-publish logic engine) id [%provider body (sign-digest bowl (provider-message:cr body))])
    =.  background.state  (~(put in background.state) id)
    $(remaining t.remaining, cards (weld cards started))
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
