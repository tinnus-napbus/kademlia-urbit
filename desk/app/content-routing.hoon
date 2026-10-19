::  Signed, leased content-record transport layered over %kademlia.
::
/-  *kademlia, *kademlia-agent, *content-routing, *content-routing-agent
/+  logic=content-routing-agent-logic, kad=kademlia, cr=content-routing
/+  delivery=bounded-poke, claims=content-claims
/+  ownership=publication-ownership
/+  retry=publication-retry
/+  metadata=content-metadata
/+  default-agent, dbug, verb
|%
+$  card  card:agent:gall
--
::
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
::  keep current receipts for idempotent retries; newer epochs fence older ones.
++  prune-receipts
  %=  state
    receipts
      %-  ~(rep by receipts.state)
      |=  $:  entry=[p=[intent=publication-intent slot=ownership-slot] q=[request=client-request value=record operation=operation-id]]
              out=(map [publication-intent ownership-slot] [request=client-request value=record operation=operation-id])
          ==
      ?:  (lth generation.intent.p.entry (~(gut by epochs.ownership.state) [owner.intent.p.entry 0]))
        out
      (~(put by out) p.entry q.entry)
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
  =/  life=@ud
    .^(@ud %j /(scot %p our.bowl)/life/(scot %da now.bowl)/(scot %p our.bowl))
  =/  secret=ring
    .^(ring %j /(scot %p our.bowl)/vein/(scot %da now.bowl)/(scot %ud life))
  =/  cub  (nol:nu:crub:crypto secret)
  [life (sigh:as:cub message)]
::
++  fake-public
  |=  ship=@p
  ^-  pass
  =/  cub  (pit:nu:crub:crypto 512 ship)
  pub:ex:cub
::
++  normalize-public
  |=  raw=*
  ^-  (unit [crypto-suite=@ud =pass])
  ?@  raw  ~
  ?.  =(~ -.raw)  ~
  =/  value=*  +.raw
  ?@  value  `[1 `pass`value]
  ?.  ?&  ?=(@ -.value)
          ?=(@ +.value)
      ==
    ~
  `[`@ud`-.value `pass`+.value]
::
++  verify-record
  |=  [=bowl:gall signer=node-id message=digest signature=*]
  ^-  ?
  =/  sig=record-signature  ;;(record-signature signature)
  =/  ship=@p  (~(node-to-ship kad [20 20 3 12 %kademlia-urbit-v1]) signer)
  =/  raw=*
    .^  *
      %j
      /(scot %p our.bowl)/puby/(scot %da now.bowl)/(scot %p ship)/(scot %ud life.sig)
    ==
  =/  public=(unit [crypto-suite=@ud =pass])  (normalize-public raw)
  =/  public=(unit [crypto-suite=@ud =pass])
    ?^  public  public
    =/  fake=?
      .^(? %j /(scot %p our.bowl)/fake/(scot %da now.bowl))
    ?.  ?&  fake
            =(1 life.sig)
        ==
      ~
    `[1 (fake-public ship)]
  ?~  public
    =/  ignored  (log bowl %debug [%record-verification-failed ship life.sig %no-public-key])
    |
  ?.  =(1 crypto-suite.u.public)
    =/  ignored
      (log bowl %debug [%record-verification-failed ship life.sig %unsupported-suite])
    |
  =/  them  (com:nu:crub:crypto pass.u.public)
  =/  valid  (safe:as:them value.sig message)
  ?.  valid
    =/  ignored  (log bowl %debug [%record-verification-failed ship life.sig %bad-signature])
    |
  &
::
++  records-for
  |=  [=bowl:gall state=content-state request=query]
  ^-  records
  =/  verify=verifier
    |=  sample=[signer=node-id message=digest signature=*]
    (verify-record bowl sample)
  =/  engine  [our.bowl now.bowl src.bowl state verify]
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
::  owned writes allocate once per intent/slot; retries reuse signed records.
++  owned-request
  |=  [=bowl:gall intent=publication-intent reply-path=path request=client-request]
  ^-  [(list card) content-state]
  ?>  ?=(?(%pointer %claim %release) -.request)
  =/  content=digest
    ?-  -.request
      %pointer  0v0
      %claim    content.request
      %release  content.request
    ==
  =/  verify=verifier
    |=  sample=[signer=node-id message=digest signature=*]
    (verify-record bowl sample)
  =^  id  state
    ~(next-operation-id logic [our.bowl now.bowl src.bowl state verify])
  =/  callback=operation-callback  [app.owner.intent reply-path]
  =/  error=(unit ownership-error)
    ?:  (~(current ownership ownership.state) intent)  ~
    `%superseded
  =/  slot=ownership-slot
    ?-    -.request
        %pointer
      [%name namespace.request name.request]
    ::
        %claim
      [%provider content.request]
    ::
        %release
      [%provider content.request]
    ==
  =/  receipt=(unit [request=client-request value=record operation=operation-id])
    (~(get by receipts.state) [intent slot])
  =?  error  ?&  ?=(~ error)
                 ?=(%pointer -.request)
                 !(~(owns ownership ownership.state) intent slot)
                 ?!(?&(?=(^ receipt) ?=(%deleted -.target.request) !(~(has by slots.ownership.state) slot)))
             ==
    `%conflict
  =?  error  ?&  ?=(^ receipt)
                 !=(request request.u.receipt)
             ==
    `%superseded
  ?^  error
    :_  state
    ~[[%pass /callback/(scot %uv id) %agent [our.bowl recipient.callback] %poke %content-routing-reply-1 !>(`client-reply`[reply-path [%failed u.error]])]]
  ?:  ?&  ?=(^ receipt)
          (~(has by active.state) operation.u.receipt)
      ==
    =?  jobs.retries.state  (~(has by jobs.retries.state) operation.u.receipt)
      =/  job=publication-retry  (~(got by jobs.retries.state) operation.u.receipt)
      (~(put by jobs.retries.state) operation.u.receipt job(reply-path reply-path))
    :_  state(callbacks (~(put by callbacks.state) operation.u.receipt callback))
    :~  :*  %pass  /callback/(scot %uv id)
            %agent  [our.bowl app.owner.intent]
            %poke  %content-routing-reply-1
            !>(`client-reply`[reply-path [%accepted (need (~(get by managed.state) operation.u.receipt))]])
        ==
    ==
  =/  prepared=(unit [body=provider-body next=content-state])
    ?^  receipt  ~
    (~(prepare-owner claims [now.bowl state]) request owner.intent ~(self-id logic [our.bowl now.bowl src.bowl state verify]))
  =.  state  ?~(prepared state next.u.prepared)
  =/  rec=record
    ?^  receipt
      ?:  ?=(%pointer -.request)  value.u.receipt
      (~(gut by origins.state) [(provider-key:cr content) value.u.receipt])
    ?^  prepared
      [%provider body.u.prepared (sign-digest bowl (provider-message:cr body.u.prepared))]
    ?>  ?=(%pointer -.request)
    ?>  =(revision.request [%auto ~])
    ?>  !=(%$ namespace.request)
    ?>  (name-valid:cr name.request)
    ?>  (target-valid:cr target.request)
    ?>  |(!?=(%deleted -.target.request) ?=(~ expires.request))
    =/  revision=@ud
      +((~(gut by pointer-revisions.state) [[namespace.request name.request] 0]))
    =/  publisher=node-id
      ~(self-id logic [our.bowl now.bowl src.bowl state verify])
    =/  body=pointer-body
      [namespace.request (pointer-key:cr namespace.request publisher name.request) publisher revision expires.request target.request]
    [%pointer body (sign-digest bowl (pointer-message:cr body))]
  =?  pointer-revisions.state  ?&(?=(%pointer -.request) ?=(~ receipt))
    ?>  ?=(%pointer -.rec)
    (~(put by pointer-revisions.state) [namespace.request name.request] revision.body.value.rec)
  =.  callbacks.state  (~(put by callbacks.state) id callback)
  =.  managed.state
    (~(put by managed.state) id `(~(record-revision logic [our.bowl now.bowl src.bowl state verify]) rec))
  =.  retries.state
    %-  ~(begin retry [now.bowl ownership.state retries.state])
    :*  id  ?~(receipt ~ `operation.u.receipt)
        intent  slot  reply-path
        (~(record-expiry logic [our.bowl now.bowl src.bowl state verify]) rec)
    ==
  =^  cards  state
    ?^  receipt
      (~(start-operation logic [our.bowl now.bowl src.bowl state verify]) id [%publish rec (~(record-key logic [our.bowl now.bowl src.bowl state verify]) rec) (jam rec)])
    (~(start-publish logic [our.bowl now.bowl src.bowl state verify]) id rec)
  =.  receipts.state  (~(put by receipts.state) [intent slot] [request rec id])
  =?  ownership.state  ?&  ?=(%pointer -.request)
                          ?=(%deleted -.target.request)
                      ==
    (~(release ownership ownership.state) intent slot)
  =^  timers  state  ~(schedule claims [now.bowl state])
  =^  retry-cards  retries.state
    ~(schedule retry [now.bowl ownership.state retries.state])
  :_  state
  :_  (weld cards (weld timers retry-cards))
  :*  %pass  /callback/(scot %uv id)
      %agent  [our.bowl app.owner.intent]
      %poke  %content-routing-reply-1
      !>(`client-reply`[reply-path [%accepted (need (~(get by managed.state) id))]])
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
    =/  result=operation-result  result.i.pending
    =/  replicated=?
      ?.  ?=(%published -.result)  |
      =/  self=node-id
        (~(ship-to-node kad [20 20 3 12 %kademlia-urbit-v1]) our.bowl)
      (gth ~(wyt in accepted.value.result) ?:((~(has in accepted.value.result) self) 1 0))
    =.  retries.out
      (~(settle retry [now.bowl ownership.out retries.out]) id replicated)
    =?  out  (~(has by local-revisions.out) id)
      out(local-revisions (~(del by local-revisions.out) id), completed (~(del by completed.out) id))
    =?  out  (~(has by managed.out) id)
      out(managed (~(del by managed.out) id), completed (~(del by completed.out) id))
    $(pending t.pending)
  =^  timers  retries.out
    ~(schedule retry [now.bowl ownership.out retries.out])
  [(weld -.noticed (weld cards.transition timers)) out]
--
::
^-  agent:gall
|_  =bowl:gall
+*  this    .
    def     ~(. (default-agent this %|) bowl)
    verify
      |=(sample=[signer=node-id message=digest signature=*] (verify-record bowl sample))
    engine  [our.bowl now.bowl src.bowl state verify]
::
++  on-init
  ^-  (quip card _this)
  =.  state  ~(init logic engine)
  [[~(refresh-card logic engine) ~] this]
::
++  on-save  !>(`content-saved-state`[state verbosity])
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  saved=content-saved-state  !<(content-saved-state old)
  =.  state  state.saved
  =.  ownership.state  ~(prune ownership ownership.state)
  =.  state  prune-receipts
  =.  verbosity  verbosity.saved
  =.  wake.retries.state  ~
  =^  timers  retries.state
    ~(schedule retry [now.bowl ownership.state retries.state])
  [[~(refresh-card logic engine) timers] this]
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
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
              (pointer-key:cr namespace.request ~(self-id logic engine) name.request)
              ~(self-id logic engine)
              revision.u.next  expires.u.next  target.u.next
          ==
        [[%pointer body (sign-digest bowl (pointer-message:cr body))] state]
      =/  legacy=client-request
        ?-  -.request
          %claim    [%claim content.request expires.request locations.request]
          %release  [%release content.request]
        ==
      =^  prepared  state
        (need (~(prepare claims [now.bowl state]) legacy caller ~(self-id logic engine)))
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
      %publication-routing-1
    =/  command=content-command  !<(content-command vase)
    ?>  ?=(%owned -.command)
    (on-poke %content-routing-command !>(command))
  ::
      %publication-control-1
    ?>  =(src.bowl our.bowl)
    =/  command=ownership-command  !<(ownership-command vase)
    =/  previous-epoch=@ud
      (~(gut by epochs.ownership.state) [owner.intent.command 0])
    =^  error  ownership.state
      (~(control ownership ownership.state) command)
    =?  state  (gth generation.intent.command previous-epoch)  prune-receipts
    =^  timers  retries.state
      ~(schedule retry [now.bowl ownership.state retries.state])
    [[(~(notice ownership ownership.state) our.bowl command error) timers] this]
  ::
      %content-routing-command
    ?>  =(src.bowl our.bowl)
    =/  command=content-command  !<(content-command vase)
    ?-    -.command
        %owned
      =^  cards  state
        (owned-request bowl intent.command reply-path.command request.command)
      [cards this]
    ::
        %request
      =/  request=client-request  request.command
      =^  id  state  ~(next-operation-id logic engine)
      =/  revision=(unit @ud)  ~
      =/  timers=(list card)  ~
      =/  legacy=content-command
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
      ?:  &(?=(%pointer -.request) ?=(%forget -.legacy))
        :_  this
        ~[[%pass /callback/(scot %uv id) %agent [our.bowl recipient.command] %poke %content-routing-reply-1 !>(`client-reply`[reply-path.command [%failed %revision-conflict]])]]
      =?  revision  ?=(%publish-pointer -.legacy)
        `revision.legacy
      =/  prepared=(unit [body=provider-body next=content-state])
        (~(prepare claims [now.bowl state]) request recipient.command ~(self-id logic engine))
      =.  state  ?~(prepared state next.u.prepared)
      =.  revision  ?~(prepared revision `revision.body.u.prepared)
      =.  legacy
        ?~  prepared  legacy
        =/  body=provider-body  body.u.prepared
        ?-  -.status.body
          %serve     [%publish-provider id content.body revision.body expires.body locations.status.body]
          %withdraw  [%withdraw-provider id content.body revision.body expires.body]
        ==
      =^  timers  state  ~(schedule claims [now.bowl state])
      =.  callbacks.state
        (~(put by callbacks.state) id [recipient.command reply-path.command])
      =.  managed.state  (~(put by managed.state) id revision)
      =/  started  (on-poke %content-routing-command !>(legacy))
      [(weld timers -.started) +.started]
    ::
        %reset
      =/  old-refresh=@da  refresh-at.state
      =/  old-wake=(unit @da)  wake.retries.state
      =^  delivery-cards  state  ~(reset-state logic engine)
      =.  verbosity  %off
      :_  this
      %+  weld  ~[[%pass /refresh %arvo %b %rest old-refresh]]
      %+  weld  delivery-cards
      :-  ~(refresh-card logic engine)
      ?~  old-wake  ~
      ~[[%pass /publication-retry/(scot %da u.old-wake) %arvo %b %rest u.old-wake]]
    ::
        %publish-pointer
      ?>  !(~(has by slots.ownership.state) `*`[%name namespace.command name.command])
      ?>  (~(valid-id logic engine) id.command)
      ?>  !=(%$ namespace.command)
      ?>  (name-valid:cr name.command)
      ?>  (target-valid:cr target.command)
      =/  publisher=node-id  ~(self-id logic engine)
      =.  pointer-revisions.state
        (~(put by pointer-revisions.state) [namespace.command name.command] (max revision.command (~(gut by pointer-revisions.state) [[namespace.command name.command] 0])))
      =/  key=key  (pointer-key:cr namespace.command publisher name.command)
      =/  body=pointer-body
        [namespace.command key publisher revision.command expires.command target.command]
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
      =/  transition=[cards=(list card) update=operation-update]
        ~(pump logic engine)
      =^  cards  state
        (apply-operation-transition bowl transition)
      [cards this]
    ::
        %set-verbosity
      =.  verbosity  level.command
      =/  ignored  (log bowl %info [%verbosity-set level.command])
      `this
    ==
  ::
      %kademlia-result
    ?>  =(src.bowl our.bowl)
    =/  notice=lookup-notice  !<(lookup-notice vase)
    ?.  ?=([%operation @ ~] reply-path.notice)  `this
    =/  id=(unit @uv)  (slaw %uv i.t.reply-path.notice)
    ?~  id  `this
    ?.  (~(valid-id logic engine) u.id)  `this
    =/  transition=[cards=(list card) update=operation-update]
      (~(receive-lookup logic engine) u.id contacts.result.notice)
    =^  cards  state
      (apply-operation-transition bowl transition)
    [cards this]
  ::
      %content-routing-message
    =/  message=content-message  !<(content-message vase)
    ?.  =(version.message %content-routing-v2)  `this
    ?-    -.message
        %store
      ?.  (~(valid-id logic engine) id.message)  `this
      =/  decoded=(unit sized-record)  (~(unpack-record logic engine) payload.message)
      ?~  decoded  `this
      =/  stored=[store-status content-state]
        (~(put-replica-sized logic engine) u.decoded)
      =.  state  +.stored
      =/  ignored  (log bowl %debug [%peer-store src.bowl id.message -.stored])
      =/  response=content-message  [%stored %content-routing-v2 id.message -.stored]
      =^  cards  state
        (~(send-response logic engine) src.bowl id.message response)
      [cards this]
    ::
        %find-records
      ?.  (~(valid-id logic engine) id.message)  `this
      ?.  (~(valid-query logic engine) request.message)  `this
      =/  values=records  (records-for bowl state request.message)
      =/  packed=[count=@ud payload=@]  (~(pack-records logic engine) values)
      =/  ignored
        (log bowl %debug [%peer-find-records src.bowl id.message -.request.message count.packed])
      =/  response=content-message
        [%records %content-routing-v2 id.message count.packed payload.packed]
      =^  cards  state
        (~(send-response logic engine) src.bowl id.message response)
      [cards this]
    ::
        %stored
      ?.  (~(response-expected logic engine) id.message %.n)  `this
      =/  ignored  (log bowl %debug [%peer-stored src.bowl id.message status.message])
      =/  transition=[cards=(list card) update=operation-update]
        (~(receive-stored logic engine) id.message status.message)
      =^  cards  state
        (apply-operation-transition bowl transition)
      [cards this]
    ::
        %records
      ?.  (~(response-expected logic engine) id.message %.y)  `this
      =/  decoded=(unit sized-records)
        (~(unpack-records logic engine) count.message payload.message)
      ?~  decoded
        =/  transition=[cards=(list card) update=operation-update]
          (~(fail-request logic engine) id.message &)
        =^  cards  state
          (apply-operation-transition bowl transition)
        [cards this]
      =/  ignored  (log bowl %debug [%peer-records src.bowl id.message count.message])
      =/  transition=[cards=(list card) update=operation-update]
        (~(receive-records logic engine) id.message u.decoded)
      =^  cards  state
        (apply-operation-transition bowl transition)
      [cards this]
    ==
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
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
  ?:  ?=([%lookup @ ~] wire)
    ?.  ?=(%poke-ack -.sign)  (on-agent:def wire sign)
    ?~  p.sign  `this
    =/  id=(unit @uv)  (slaw %uv i.t.wire)
    ?~  id  `this
    =^  cards  state
      (apply-operation-transition bowl (~(fail-lookup logic engine) u.id))
    [cards this]
  ?.  ?=([%delivery @ @ ~] wire)  (on-agent:def wire sign)
  ?.  ?=(%poke-ack -.sign)  (on-agent:def wire sign)
  =/  peer=(unit @p)  (slaw %p i.t.wire)
  =/  id=(unit @ud)  (slaw %ud i.t.t.wire)
  ?~  peer  `this
  ?~  id  `this
  =/  transition=[cards=(list card) update=operation-update]
    (~(delivery-ack logic engine) u.peer u.id p.sign)
  =/  ignored
    ?~  p.sign  ~
    (log bowl %debug [%delivery-poke-failed u.peer u.id])
  =^  cards  state
    (apply-operation-transition bowl transition)
  [cards this]
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?:  ?=([%publication-retry @ ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)  `this
    =/  wake=(unit @da)  wake.retries.state
    ?~  wake  `this
    ?.  =((scot %da u.wake) i.t.wire)  `this
    =.  wake.retries.state  ~
    =/  due=(list @uv)  ~(ready retry [now.bowl ownership.state retries.state])
    =/  cards=(list card)  ~
    |-
    ?~  due
      =^  timers  retries.state
        ~(schedule retry [now.bowl ownership.state retries.state])
      [(weld cards timers) this]
    =/  job=(unit publication-retry)  (~(get by jobs.retries.state) i.due)
    ?~  job  $(due t.due)
    ?.  (~(live retry [now.bowl ownership.state retries.state]) u.job)
      $(due t.due, jobs.retries.state (~(del by jobs.retries.state) i.due))
    =/  receipt=(unit [request=client-request value=record operation=operation-id])
      (~(get by receipts.state) [intent.u.job slot.u.job])
    ?~  receipt
      $(due t.due, jobs.retries.state (~(del by jobs.retries.state) i.due))
    =^  started  state
      (owned-request bowl intent.u.job reply-path.u.job request.u.receipt)
    ::  rejected stale work must not leave an already-due timer spinning.
    =.  jobs.retries.state  (~(del by jobs.retries.state) i.due)
    $(due t.due, cards (weld cards started))
  ?:  ?=([%claims @ ~] wire)
    ?.  ?=([%behn %wake *] sign-arvo)  `this
    =/  wake=(unit @da)  claim-wake.state
    ?~  wake  `this
    ?.  =((scot %da u.wake) i.t.wire)  `this
    =.  claim-wake.state  ~
    =/  remaining=(list [p=digest q=(map publication-owner provider-claim)])  ~(tap by claims.state)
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
    =/  transition=[cards=(list card) update=operation-update]
      (~(delivery-expire logic engine) u.peer u.deadline)
    =^  cards  state
      (apply-operation-transition bowl transition)
    [cards this]
  ?.  ?=([%timeout @ ~] wire)  (on-arvo:def wire sign-arvo)
  ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
  =/  request=(unit @uv)  (slaw %uv i.t.wire)
  ?~  request  `this
  ?.  (~(has by pending.state) u.request)  `this
  =/  ignored  (log bowl %debug [%request-timeout u.request])
  =/  transition=[cards=(list card) update=operation-update]
    (~(fail-request logic engine) u.request |)
  =^  cards  state
    (apply-operation-transition bowl transition)
  [cards this]
::
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
