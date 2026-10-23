::  keep this outside debug wrappers: only the peer protocol is public.
|=  [peer-mark=mark =agent:gall]
^-  agent:gall
|_  =bowl:gall
+*  this  .
    app   ~(. agent bowl)
++  on-init
  =^  cards  agent  on-init:app
  [cards this]
++  on-save  on-save:app
++  on-load
  |=  old=vase
  =^  cards  agent  (on-load:app old)
  ::  revoke remote watches accepted by earlier versions of debug wrappers.
  :_  this
  %+  weld
    %+  murn  ~(tap by sup.bowl)
    |=  [=duct =ship =path]
    ^-  (unit card:agent:gall)
    ?:  =(ship our.bowl)  ~
    `[%give %kick ~[path] `ship]
  cards
++  on-poke
  |=  [=mark =vase]
  ?>  |(=(src.bowl our.bowl) =(mark peer-mark))
  =^  cards  agent  (on-poke:app mark vase)
  [cards this]
++  on-watch
  |=  =path
  ?>  =(src.bowl our.bowl)
  =^  cards  agent  (on-watch:app path)
  [cards this]
++  on-leave
  |=  =path
  ?.  =(src.bowl our.bowl)  `this
  =^  cards  agent  (on-leave:app path)
  [cards this]
++  on-peek
  |=  =path
  ?.  =(src.bowl our.bowl)  ~
  (on-peek:app path)
++  on-agent
  |=  [=wire =sign:agent:gall]
  =^  cards  agent  (on-agent:app wire sign)
  [cards this]
++  on-arvo
  |=  [=wire =sign-arvo]
  =^  cards  agent  (on-arvo:app wire sign-arvo)
  [cards this]
++  on-fail
  |=  [=term =tang]
  =^  cards  agent  (on-fail:app term tang)
  [cards this]
--
