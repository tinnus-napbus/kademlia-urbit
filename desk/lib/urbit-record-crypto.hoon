/-  cs=content-scheme, cr=content-routing
|%
::
::  accept both historical jael puby shapes without a typed scry assertion.
++  normalize-public
  |=  raw=*
  ^-  (unit [crypto-suite=@ud =pass])
  ?@  raw  ~
  ?.  =(~ -.raw)  ~
  =/  value=*  +.raw
  ?@  value  `[1 `pass`value]
  ?.  &(?=(@ -.value) ?=(@ +.value))  ~
  `[`@ud`-.value `pass`+.value]
::
++  fake-public
  |=  ship=@p
  ^-  pass
  =/  cub  (pit:nu:cric:crypto 512 ship %b ~)
  pub:ex:cub
::
::  missing keys or an unsupported local suite are unavailable, not bad proofs.
::  only fake ships may synthesize the conventional life-one fake key.
++  check
  |=  $:  ship=@p
          message=@uvI
          evidence=*
          public=(unit [crypto-suite=@ud =pass])
          fake=?
      ==
  ^-  verdict:cs
  ?.  &((lte (met 0 ship) 128) (lte (met 0 message) 256))  %invalid
  ?.  ?=([@ @] evidence)  %invalid
  =/  sig=record-signature:cr  evidence
  =/  public=(unit [crypto-suite=@ud =pass])
    ?^  public  public
    ?.  &(fake =(1 life.sig))  ~
    `[1 (fake-public ship)]
  ?~  public  %unavailable
  ?.  |(=(1 crypto-suite.u.public) =(2 crypto-suite.u.public))  %unavailable
  =/  them  (com:nu:cric:crypto pass.u.public)
  ?:((safe:as:them value.sig message) %valid %invalid)
::
::  the built-in scheme's identifier is a ship, not a feistel routing node id.
++  verify
  |=  [our=@p now=@da input=verification:cs]
  ^-  verdict:cs
  ?.  =(%urbit scheme.publisher.input)  %invalid
  ?.  (lte (met 0 identifier.publisher.input) 128)  %invalid
  ?.  ?=([@ @] evidence.input)  %invalid
  =/  sig=record-signature:cr  evidence.input
  =/  public=(unit [crypto-suite=@ud =pass])
    %-  normalize-public
    .^(* %j /(scot %p our)/puby/(scot %da now)/(scot %p identifier.publisher.input)/(scot %ud life.sig))
  %:  check
    identifier.publisher.input
    message.input
    evidence.input
    public
    ?^(public | .^(? %j /(scot %p our)/fake/(scot %da now)))
  ==
::
++  sign
  |=  [our=@p now=@da message=@uvI]
  ^-  record-signature:cr
  =/  life=@ud  .^(@ud %j /(scot %p our)/life/(scot %da now)/(scot %p our))
  =/  secret=ring  .^(ring %j /(scot %p our)/vein/(scot %da now)/(scot %ud life))
  =/  cub  (nol:nu:cric:crypto secret)
  [life (sigh:as:cub message)]
--
