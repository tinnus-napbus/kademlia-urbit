/-  gw=groundwire-introduction, pi=peer-introduction
/+  intro=peer-introduction
|%
::  shape/size checks are not authentication; gw-btc verifies the chain.
++  decode
  |=  [target=@p proof=evidence:pi]
  ^-  (unit bundle:gw)
  ?.  =(%groundwire-1 protocol.proof)  ~
  ?.  (evidence-valid:intro default-limits:intro proof)  ~
  ?.  (encoded-valid:intro payload.proof)  ~
  =/  decoded  (mule |.(;;(bundle:gw (cue payload.proof))))
  ?:  ?=(%| -.decoded)  ~
  ?.  =(target target.p.decoded)  ~
  ?:  (gth (met 0 target) 128)  ~
  =/  entries  attestations.p.decoded
  =/  count=@ud  0
  =|  seen=(set @p)
  |-
  ?~  entries
    ?^  public.p.decoded
      ?:  (gth (met 0 u.public.p.decoded) 128)  ~
      ?:  (~(has in seen) u.public.p.decoded)  ~
      ?:  =(0 count)
        ?.  =(target u.public.p.decoded)  ~
        `p.decoded
      ?.  (~(has in seen) target)  ~
      `p.decoded
    ?.  (~(has in seen) target)  ~
    `p.decoded
  ?:  (gte count 64)  ~
  ?:  (gth (met 0 who.i.entries) 128)  ~
  ?:  (~(has in seen) who.i.entries)  ~
  $(entries t.entries, count +(count), seen (~(put in seen) who.i.entries))
::
::  use current jael dependencies, not the supplied (possibly older) chain.
::  a public galaxy is a routing root; other roots need an explicit fief.
++  ready
  |=  [target=@p resolve=$-(@p (unit point:gw))]
  ^-  ?
  =/  who  target
  =|  seen=(set @p)
  =/  count=@ud  0
  |-
  ?:  |((gte count 64) (~(has in seen) who))  |
  =/  got  (resolve who)
  ?~  got  |
  ?.  (~(has by keys.u.got) life.u.got)  |
  ?:  |((lth who 256) ?=(^ fief.u.got))  &
  ?~  sponsor.u.got  |
  $(who u.sponsor.u.got, seen (~(put in seen) who), count +(count))
::
::  raw noun scry avoids copying a large expected type through the scry boundary.
++  read-point
  |=  [our=@p now=@da who=@p]
  ^-  (unit point:gw)
  ;;  (unit point:gw)
  .^(* %j /(scot %p our)/pynt/(scot %da now)/(scot %p who))
--
