::  real wrapper with a guest-local, gall-nack withdrawal fault injector.
/-  cra=content-routing-agent
/=  observer  /app/content-client-test-observer
|%
++  filter
  |=  [blocked=? our=@p cards=(list card:agent:gall)]
  ^-  (list card:agent:gall)
  ?.  blocked  cards
  %+  turn  cards
  |=  card=card:agent:gall
  ?.  ?=([%pass * %agent * %poke %publication-routing-1 *] card)  card
  =/  command=content-command:cra  !<(content-command:cra +>+>+>.card)
  ?.  ?=([%owned * * %release *] command)  card
  ::  preserve the real task wire; gall returns the rejection to the wrapper.
  [%pass p.card %agent [our %content-client-progress-source] %poke %progress-reject !>(~)]
--
=/  wrapped=agent:gall  observer
=|  blocked=?
^-  agent:gall
|_  =bowl:gall
+*  this  .
    app  ~(. wrapped bowl)
++  on-init
  =^  cards  wrapped  on-init:app
  [cards this]
++  on-save  !>([blocked on-save:app])
++  on-load
  |=  old=vase
  =/  saved  !<([blocked=? inner=vase] old)
  =.  blocked  blocked.saved
  =^  cards  wrapped  (on-load:app inner.saved)
  [[[%pass /loaded %arvo %d %flog %text "progress-source reloaded"] (filter blocked our.bowl cards)] this]
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card:agent:gall _this)
  ?>  !=(%progress-reject mark)
  ?:  &(=(%noun mark) ?=([%fault ?] q.vase))
    ?>  =(src.bowl our.bowl)
    =.  blocked  +.q.vase
    [~[[%pass /fault %arvo %d %flog %text ?:(blocked "progress-source blocked" "progress-source recovered")]] this]
  ?:  =(%progress-barrier mark)
    ?>  =(src.bowl our.bowl)
    =/  command  !<([recipient=@tas token=@tas count=@ud] vase)
    =/  watchers
      %+  skim  ~(val by sup.bowl)
      |=  [who=@p pax=path]
      &(=(who our.bowl) =(pax /~/content-client/v1/publications))
    ?>  =(count.command (lent watchers))
    [~[[%pass /barrier %agent [our.bowl recipient.command] %poke %noun !>([%barrier token.command])]] this]
  =^  cards  wrapped  (on-poke:app mark vase)
  [(filter blocked our.bowl cards) this]
++  on-watch
  |=  =path
  =^  cards  wrapped  (on-watch:app path)
  [cards this]
++  on-leave
  |=  =path
  =^  cards  wrapped  (on-leave:app path)
  [cards this]
++  on-peek  on-peek:app
++  on-agent
  |=  [=wire =sign:agent:gall]
  =^  cards  wrapped  (on-agent:app wire sign)
  [(filter blocked our.bowl cards) this]
++  on-arvo
  |=  [=wire =sign-arvo]
  =^  cards  wrapped  (on-arvo:app wire sign-arvo)
  [(filter blocked our.bowl cards) this]
++  on-fail
  |=  [=term =tang]
  =^  cards  wrapped  (on-fail:app term tang)
  [cards this]
--
