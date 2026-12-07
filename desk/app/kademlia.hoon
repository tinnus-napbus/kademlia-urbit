::  Minimal ordinary-Ames Kademlia peer-discovery agent.
::
/-  *kademlia-agent
/-  admin-types=kademlia-admin
/-  cs=content-scheme, sc=scheme-coordinator
/-  ip=peer-introduction-policy, rb=record-budget
/+  logic=kademlia-agent-logic, delivery=bounded-poke
/+  admin=kademlia-admin, admin-common=kademlia-admin-common
/+  default-agent, dbug, verb, peer-agent
/+  coordinator=scheme-coordinator
/+  registry-logic=content-scheme
/+  scheme-admin
/+  record-budget
/+  introduction-admin
/+  intro=kademlia-introduction, intro-coord=peer-introduction-coordinator
=/  logic  logic(read-rift jael-rift:delivery, introduction-available agent-live:intro-coord)
=/  intro  intro(available agent-live:intro-coord)
=/  coordinator  coordinator(available agent-live:coordinator)
|%
+$  card  card:agent:gall
--
::
%+  peer-agent  %kademlia-message-3
%+  verb  |
%-  agent:dbug
=|  state=agent-state
=/  verbosity=verbosity  %off
=|  schemes=state:sc
=>  |%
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
++  log-completion
  |=  [=bowl:gall id=lookup-id result=lookup-result maintenance=?]
  ^-  ~
  ?:  maintenance
    (log bowl %debug [%refresh-complete id (lent contacts.result)])
  (log bowl %info [%lookup-complete id (lent contacts.result)])
::
++  apply-lookup-transition
  |=  $:  =bowl:gall
          transition=[cards=(list card) update=lookup-update]
      ==
  ^-  [(list card) agent-state]
  =/  out=agent-state  state.update.transition
  ?~  completion.update.transition  [cards.transition out]
  =/  id=lookup-id  u.completion.update.transition
  =/  result=(unit lookup-result)  (~(get by completed.out) id)
  ?~  result  [cards.transition out]
  =/  maintenance=?  =(maintenance.out `id)
  =/  ignored  (log-completion bowl id u.result maintenance)
  =/  notified=[(list card) agent-state]
    (~(notify logic [our.bowl now.bowl src.bowl out]) id)
  =/  continued=[(list card) agent-state]
    (~(continue-refresh logic [our.bowl now.bowl src.bowl +.notified]) id eny.bowl)
  :_  +.continued
  (weld cards.transition (weld -.notified -.continued))
::
++  reconcile-peers
  |=  =bowl:gall
  ^-  [(list card) agent-state]
  =/  peers=(list @p)  ~(tap in ~(changed-peers logic [our.bowl now.bowl src.bowl state]))
  =/  cards=(list card)  ~
  =/  requests=(list @uv)  ~
  ::  clear all old gates before failures can dispatch any new work.
  =/  cleared=[cards=(list card) requests=(list @uv) state=agent-state]
    |-
    ?~  peers  [cards requests state]
    =/  breached  (~(peer-breach logic [our.bowl now.bowl src.bowl state]) i.peers)
    $(peers t.peers, state state.breached, cards (weld cards cards.breached), requests (weld requests requests.breached))
  =.  cards  cards.cleared
  =.  requests  requests.cleared
  =.  state  state.cleared
  |-
  ?~  requests  [cards state]
  =^  more  state
    %+  apply-lookup-transition  bowl
    (~(fail-request logic [our.bowl now.bowl src.bowl state]) i.requests &)
  $(requests t.requests, cards (weld cards more))
::
::  one coordinator event can expire several lookups; notify each completion
::  through the same targeted callback path as ordinary peer responses.
++  apply-introduction-transition
  |=  [bowl=bowl:gall transition=[cards=(list card) changed=(set lookup-id) state=agent-state]]
  ^-  [(list card) agent-state]
  =.  state  state.transition
  =/  cards  cards.transition
  =/  ids  ~(tap in changed.transition)
  |-
  ?~  ids  [cards state]
  =/  active  (~(get by active.state) i.ids)
  ?~  active  $(ids t.ids)
  =^  more  state
    %+  apply-lookup-transition  bowl
    (~(advance logic [our.bowl now.bowl src.bowl state]) i.ids u.active)
  $(ids t.ids, cards (weld cards more))
::
++  clear-peer
  |=  [=bowl:gall peer=@p]
  ^-  [(list card) agent-state]
  =/  breached  (~(peer-breach logic [our.bowl now.bowl src.bowl state]) peer)
  =.  state  state.breached
  =/  cards=(list card)  cards.breached
  =/  requests=(list @uv)  requests.breached
  |-
  ?~  requests  [cards state]
  =^  more  state
    %+  apply-lookup-transition  bowl
    (~(fail-request logic [our.bowl now.bowl src.bowl state]) i.requests &)
  $(requests t.requests, cards (weld cards more))
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
::
++  on-init
  ^-  (quip card _this)
  =.  state  ~(init logic [our.bowl now.bowl src.bowl state])
  ::  distinguish fresh installations from orphaned adapter replies.
  =.  next-introduction.state  (max 1 (mod eny.bowl (bex 64)))
  =.  next.introductions.state  next-introduction.state
  =.  next.exports.exports.state  next-introduction.state
  =.  schemes  ~(initial coordinator [bowl schemes])
  [[[%pass /peer-keys %arvo %j %public-keys ~] ~(refresh-card logic [our.bowl now.bowl src.bowl state])] this]
::
++  on-save  !>(`kademlia-state-v1`[%1 state verbosity schemes])
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  loaded  !<(kademlia-versioned-state old)
  =/  saved=kademlia-state-v1
    ?-  -.loaded
      %1  loaded
    ==
  =.  state  state.saved
  =.  verbosity  verbosity.saved
  =.  schemes  schemes.saved
  =^  scheme-cards  schemes  ~(restore coordinator [bowl schemes])
  =^  cards  state  (reconcile-peers bowl)
  =^  intro-cards  state
    (apply-introduction-transition bowl ~(restore intro [our.bowl now.bowl cfg:logic state]))
  =^  export-cards  state  ~(export-restore logic [our.bowl now.bowl src.bowl state])
  :_  this
  %+  weld  (weld export-cards (weld intro-cards (weld scheme-cards cards)))
  ^-  (list card)
  [[%pass /peer-keys %arvo %j %public-keys ~] ~(refresh-card logic [our.bowl now.bowl src.bowl state])]
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?:  =(%scheme-record-budget-1 mark)
    ?>  =(src.bowl our.bowl)
    =.  schemes  (~(configure-budget coordinator [bowl schemes]) !<(command:rb vase))
    `this
  ?+    mark  (on-poke:def mark vase)
      %peer-introduction-admin-1
    ?>  =(src.bowl our.bowl)
    =/  request  !<([expected=@ud change=command:ip] vase)
    ?>  =(expected.request revision.policy.introductions.state)
    (on-poke %peer-introduction-policy-1 !>(change.request))
  ::
      %peer-introduction-policy-1
    ?>  =(src.bowl our.bowl)
    =/  previous  policy.introductions.state
    =^  cards  state
      %+  apply-introduction-transition  bowl
      (~(configure intro [our.bowl now.bowl cfg:logic state]) !<(command:ip vase))
    ?:  =(previous policy.introductions.state)  [cards this]
    =^  cancelled  state  ~(export-cancel logic [our.bowl now.bowl src.bowl state])
    [(weld cancelled cards) this]
  ::
      %scheme-admin-1
    ?>  =(src.bowl our.bowl)
    =/  request  !<([expected=@ud change=registry-command:cs] vase)
    ?>  =(expected.request revision.snapshot.schemes)
    (on-poke %scheme-registry-command-1 !>(change.request))
  ::
      %scheme-registry-command-1
    ?>  =(src.bowl our.bowl)
    =/  change=registry-command:cs  !<(registry-command:cs vase)
    =?  change  ?=(%set-seeds -.change)
      change(seeds (~(del in seeds.change) our.bowl))
    ?:  ?&  ?=(%set-seeds -.change)
            =(%urbit scheme.change)
        ==
      (on-poke %kademlia-command !>(`command`[%set-seeds ~(tap in seeds.change)]))
    =^  cards  schemes  (~(configure coordinator [bowl schemes]) change)
    =.  state
      (~(sync-registry logic [our.bowl now.bowl src.bowl state]) registry.snapshot.schemes)
    =^  refresh-cards  state  ~(bootstrap logic [our.bowl now.bowl src.bowl state])
    [(weld cards refresh-cards) this]
  ::
      %scheme-verification-request-1
    ?>  =(src.bowl our.bowl)
    =^  cards  schemes
      (~(submit coordinator [bowl schemes]) !<(request:sc vase))
    [cards this]
  ::
      %kademlia-admin-1
    ?>  =(src.bowl our.bowl)
    =/  change=command:admin-types  !<(command:admin-types vase)
    ~|  %admin-settings-changed
    ?>  =(expected.change (resource-settings:admin state verbosity max-evidence-bytes.schemes))
    =.  limits.outbound.state  (response-limits:admin-common value.change)
    =.  max-evidence-bytes.schemes  (atom:admin-common value.change 'verification-bytes' %ud)
    ?>  (gth max-evidence-bytes.schemes 0)
    =/  first  (on-poke %kademlia-command !>(`command`[%set-seeds (seeds:admin value.change)]))
    =/  second  (on-poke:+.first %kademlia-command !>(`command`[%set-request-timeout (atom:admin-common value.change 'request-timeout' %dr)]))
    =/  third  (on-poke:+.second %kademlia-command !>(`command`[%set-refresh-interval (atom:admin-common value.change 'refresh-interval' %dr)]))
    =/  last  (on-poke:+.third %kademlia-command !>(`command`[%set-verbosity (verbosity:admin-common value.change)]))
    [(weld -.first (weld -.second (weld -.third -.last))) +.last]
  ::
      %kademlia-command
    ?>  =(src.bowl our.bowl)
    =/  command=command  !<(command vase)
    ?-    -.command
        %reset
      =/  cancel=(list card)
        ?~  refresh-at.state  ~
        ~[[%pass /refresh/(scot %da u.refresh-at.state) %arvo %b %rest u.refresh-at.state]]
      =^  delivery-cards  state
        ~(reset-state logic [our.bowl now.bowl src.bowl state])
      =^  scheme-cards  schemes  ~(reset coordinator [bowl schemes])
      =.  verbosity  %off
      :_  this
      (weld scheme-cards (weld cancel (weld delivery-cards ~(refresh-card logic [our.bowl now.bowl src.bowl state]))))
    ::
        %set-seeds
      =.  ships.command  (skip ships.command |=(ship=@p =(ship our.bowl)))
      =/  ignored  (log bowl %info [%seeds-set (lent ships.command)])
      =.  state  (~(set-seeds logic [our.bowl now.bowl src.bowl state]) ships.command)
      =^  cards  state  ~(bootstrap logic [our.bowl now.bowl src.bowl state])
      =^  scheme-cards  schemes
        (~(configure coordinator [bowl schemes]) [%set-seeds %urbit (silt ships.command)])
      [(weld cards scheme-cards) this]
    ::
        %set-request-timeout
      =/  ignored  (log bowl %info [%request-timeout-set duration.command])
      =.  state
        (~(set-request-timeout logic [our.bowl now.bowl src.bowl state]) duration.command)
      `this
    ::
        %set-refresh-interval
      =/  ignored  (log bowl %info [%refresh-interval-set duration.command])
      =^  cards  state
        (~(set-refresh-interval logic [our.bowl now.bowl src.bowl state]) duration.command)
      [cards this]
    ::
        %set-verbosity
      =.  verbosity  level.command
      =/  ignored  (log bowl %info [%verbosity-set level.command])
      `this
    ::
        %find
      ?>  (~(valid-id logic [our.bowl now.bowl src.bowl state]) id.command)
      ?>  (~(valid-node-id logic [our.bowl now.bowl src.bowl state]) target.command)
      =/  ignored  (log bowl %info [%lookup-start id.command target.command])
      =/  transition=[cards=(list card) update=lookup-update]
        (~(start logic [our.bowl now.bowl src.bowl state]) id.command target.command)
      =^  cards  state  (apply-lookup-transition bowl transition)
      [cards this]
    ::
        %find-for
      ?>  (~(valid-node-id logic [our.bowl now.bowl src.bowl state]) target.command)
      =/  ignored
        (log bowl %info [%lookup-start-for target.command recipient.command reply-path.command])
      =/  transition=[cards=(list card) update=lookup-update]
        %+  ~(start-for logic [our.bowl now.bowl src.bowl state])
          target.command
        [recipient.command reply-path.command]
      =^  cards  state  (apply-lookup-transition bowl transition)
      [cards this]
    ::
        %find-scheme
      =^  cards  state
        %+  apply-lookup-transition  bowl
        (~(start-scheme logic [our.bowl now.bowl src.bowl state]) scheme.command id.command target.command)
      [cards this]
    ::
        ?(%find-scheme-for %find-scheme-progress-for)
      =^  cards  state
        %+  apply-lookup-transition  bowl
        ?:  ?=(%find-scheme-progress-for -.command)
          (~(start-scheme-progress-for logic [our.bowl now.bowl src.bowl state]) scheme.command target.command [recipient.command reply-path.command])
        (~(start-scheme-for logic [our.bowl now.bowl src.bowl state]) scheme.command target.command [recipient.command reply-path.command])
      [cards this]
    ::
        %forget
      ?>  (~(valid-id logic [our.bowl now.bowl src.bowl state]) id.command)
      =/  ignored  (log bowl %debug [%lookup-forget id.command])
      =.  state  (~(forget logic [our.bowl now.bowl src.bowl state]) id.command)
      `this
    ==
  ::
      %kademlia-message-3
    =/  message=peer-message  !<(peer-message vase)
    ?.  =(%kademlia-v3 version.message)
      =/  ignored  (log bowl %debug [%peer-version-ignored src.bowl version.message])
      `this
    ?-    -.message
        %find-node
      ?.  (~(valid-id logic [our.bowl now.bowl src.bowl state]) id.message)  `this
      ?.  (~(valid-node-id logic [our.bowl now.bowl src.bowl state]) target.message)  `this
      =/  ignored
        (log bowl %debug [%peer-find-node src.bowl id.message target.message])
      =^  cards  state
        (~(receive-scheme-find logic [our.bowl now.bowl src.bowl state]) scheme.message joined.message id.message target.message)
      [cards this]
    ::
        %nodes
      ?.  (~(valid-id logic [our.bowl now.bowl src.bowl state]) id.message)  `this
      =/  ignored  (log bowl %debug [%peer-nodes src.bowl id.message count.message])
      =/  transition=[cards=(list card) update=lookup-update]
        (~(receive-scheme-nodes logic [our.bowl now.bowl src.bowl state]) scheme.message id.message count.message packed.message)
      =^  cards  state  (apply-lookup-transition bowl transition)
      [cards this]
    ==
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?:  =(/x/introductions/v1 path)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>(policy.introductions.state)
  ?:  ?=([%x %lookup @ %introductions ~] path)
    ?.  =(src.bowl our.bowl)  ~
    =/  id  (slaw %uv i.t.t.path)
    ?~  id  ~
    ``noun+!>((~(get by gates.state) u.id))
  ?:  =(/x/schemes/v1 path)
    ?.  =(src.bowl our.bowl)  ~
    ``scheme-registry-1+!>(snapshot.schemes)
  ?:  =(/x/schemes/v1/verification path)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>([count.verification.schemes waiter-count.verification.schemes per-scheme.verification.schemes wake.schemes])
  ?:  =(/x/schemes/v1/budgets path)
    ?.  =(src.bowl our.bowl)  ~
    ``noun+!>(budgets.schemes)
  ?:  ?=([%x %schemes %v1 @ %table ~] path)
    ?.  =(src.bowl our.bowl)  ~
    =/  local  (~(get by overlays.routing.state) i.t.t.t.path)
    ?~  local  ~
    ``noun+!>(routing.u.local)
  ?:  ?=([%x %admin %v1 *] path)
    ?.  =(src.bowl our.bowl)  ~
    ?:  ?=([%x %admin %v1 %scheme @ %budget ~] path)
      ``json+!>((inspect:record-budget (~(get by budgets.schemes) i.t.t.t.t.path)))
    ?:  =(/x/admin/v1/verification-usage path)
      ``json+!>((pairs:enjs:format ~[['bytes' (text:admin-common %ud bytes.retained.schemes)] ['limit' (text:admin-common %ud max-evidence-bytes.schemes)] ['jobs' (text:admin-common %ud count.verification.schemes)]]))
    ?:  ?=([%introductions *] t.t.t.path)
      ``json+!>((inspect:introduction-admin t.t.t.t.path state))
    ?:  =(/x/admin/v1/defaults path)
      ``json+!>((resource-settings:admin state(settings [default-request-timeout:logic default-refresh-interval:logic], registry default-registry:registry-logic, limits.outbound [16.777.216 134.217.728]) %off 33.554.432))
    ?:  =(/x/admin/v1/settings path)
      ``json+!>((resource-settings:admin state verbosity max-evidence-bytes.schemes))
    ?:  |(?=([%schemes *] t.t.t.path) ?=([%scheme *] t.t.t.path) ?=([%verification *] t.t.t.path))
      ``json+!>((routing:scheme-admin t.t.t.path state schemes))
    ``json+!>((inspect:admin t.t.t.path state verbosity now.bowl))
  =/  engine  [our.bowl now.bowl src.bowl state]
  ?+    path  (on-peek:def path)
      [%x ~]
    [~ ~]
  ::
      [%x %summary ~]
    ``noun+!>(~(get-summary logic engine))
  ::
      [%x %table ~]
    ``noun+!>(~(urbit-table logic engine))
  ::
      [%x %seeds ~]
    ``noun+!>(~(seed-list logic engine))
  ::
      [%x %settings ~]
    ``noun+!>(settings.state)
  ::
      [%x %delivery ~]
    ``noun+!>(~(summary delivery [now.bowl outbound.state]))
  ::
      [%x %verbosity ~]
    ``noun+!>(verbosity)
  ::
      [%x %lookup ~]
    [~ ~]
  ::
      [%x %lookup @ ~]
    =/  parsed=(unit @uv)  (slaw %uv i.t.t.path)
    ?~  parsed  ~
    ?.  (~(valid-id logic engine) u.parsed)  ~
    =/  view=(unit lookup-view)  (~(get-lookup logic engine) u.parsed)
    ?~  view  ~
    ``noun+!>(u.view)
  ==
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?:  ?=([%peer-export @ @ @ ~] wire)
    =^  cards  state  (~(export-sign logic [our.bowl now.bowl src.bowl state]) wire sign)
    [cards this]
  ?:  ?=([%peer-introduction @ @ @ @ ~] wire)
    =^  cards  state
      %+  apply-introduction-transition  bowl
      (~(sign intro [our.bowl now.bowl cfg:logic state]) wire sign)
    [cards this]
  ?:  ?=([%scheme-result @ ~] wire)  `this
  ?:  ?=([%scheme-verify @ @ @ ~] wire)
    =^  cards  schemes  (~(sign coordinator [bowl schemes]) wire sign)
    [cards this]
  ?.  ?=([%delivery @ @ ~] wire)  (on-agent:def wire sign)
  ?.  ?=(%poke-ack -.sign)  (on-agent:def wire sign)
  =/  peer=(unit @p)  (slaw %p i.t.wire)
  =/  id=(unit @ud)  (slaw %ud i.t.t.wire)
  ?~  peer  `this
  ?~  id  `this
  =/  ignored
    ?~  p.sign  ~
    (log bowl %debug [%delivery-poke-failed u.peer u.id])
  =/  transition=[cards=(list card) update=lookup-update]
    (~(delivery-ack logic [our.bowl now.bowl src.bowl state]) u.peer u.id p.sign)
  =^  cards  state  (apply-lookup-transition bowl transition)
  [cards this]
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?:  ?=([%peer-export-timeout @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
    =/  deadline  (slaw %da i.t.wire)
    ?~  deadline  `this
    =^  cards  state  (~(export-timeout logic [our.bowl now.bowl src.bowl state]) u.deadline)
    [cards this]
  ?:  ?=([%introduction-timeout @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
    =/  deadline  (slaw %da i.t.wire)
    ?.  &(=(deadline wake.introductions.state) ?=(^ deadline))  `this
    =^  cards  state
      (apply-introduction-transition bowl ~(expire intro [our.bowl now.bowl cfg:logic state]))
    [cards this]
  ?:  ?=([%scheme-timeout @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
    =/  deadline=(unit @da)  (slaw %da i.t.wire)
    ?~  deadline  `this
    =^  cards  schemes  (~(timeout coordinator [bowl schemes]) u.deadline)
    [cards this]
  ?:  =(/peer-keys wire)
    ?>  ?=([%jael %public-keys *] sign-arvo)
    ?.  ?=(%breach -.public-keys-result.sign-arvo)  `this
    =^  cards  state  (clear-peer bowl who.public-keys-result.sign-arvo)
    [cards this]
  ?:  ?=([%refresh @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
    =/  deadline=(unit @da)  (slaw %da i.t.wire)
    ?~  deadline  `this
    =/  ignored  (log bowl %debug [%refresh-wake u.deadline])
    =^  cards  state
      (~(run-refresh logic [our.bowl now.bowl src.bowl state]) u.deadline eny.bowl)
    [cards this]
  ?:  ?=([%delivery-expire @ @ ~] wire)
    ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
    =/  peer=(unit @p)  (slaw %p i.t.wire)
    =/  deadline=(unit @da)  (slaw %da i.t.t.wire)
    ?~  peer  `this
    ?~  deadline  `this
    =^  cards  state
      (~(delivery-expire logic [our.bowl now.bowl src.bowl state]) u.peer u.deadline)
    [cards this]
  ?.  ?=([%timeout @ ~] wire)  (on-arvo:def wire sign-arvo)
  ?.  ?=(%wake +<.sign-arvo)  (on-arvo:def wire sign-arvo)
  =/  request=(unit @uv)  (slaw %uv i.t.wire)
  ?~  request  `this
  ?.  (~(has by pending.state) u.request)  `this
  =/  ignored  (log bowl %debug [%request-timeout u.request])
  =/  transition=[cards=(list card) update=lookup-update]
    (~(fail-request logic [our.bowl now.bowl src.bowl state]) u.request |)
  =^  cards  state  (apply-lookup-transition bowl transition)
  [cards this]
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?.  =(/schemes/v1 path)  (on-watch:def path)
  ?>  =(src.bowl our.bowl)
  [~[[%give %fact ~[path] %scheme-registry-1 !>(snapshot.schemes)]] this]
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
