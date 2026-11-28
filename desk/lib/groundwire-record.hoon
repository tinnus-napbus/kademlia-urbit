/-  gr=groundwire-record, cs=content-scheme, sr=scheme-record
/+  bridge=groundwire-introduction, crypto=urbit-record-crypto, records=scheme-record
|%
::  evidence is untrusted, including when the publisher is already known.
++  parse
  |=  input=verification:cs
  ^-  (unit evidence:gr)
  ?.  &(=(%groundwire scheme.publisher.input) (lte (met 0 identifier.publisher.input) 128) (lte (met 0 message.input) 256))  ~
  ?.  ?=([%groundwire-1 [@ @] ?(%~ [%~ @])] evidence.input)  ~
  =/  proof=evidence:gr  evidence.input
  ?:  |((gth (met 0 life.signature.proof) 32) (gth (met 3 value.signature.proof) 4.096))  ~
  ?^  bundle.proof
    ?~  (decode:bridge identifier.publisher.input [%groundwire-1 u.bundle.proof])  ~
    `proof
  `proof
::
::  called after publisher introduction, or for our own jael identity.
::  no fake-key fallback.
++  verify
  |=  [our=@p now=@da input=verification:cs]
  ^-  verdict:cs
  =/  proof  (parse input)
  ?~  proof  %invalid
  %:  check:crypto
    identifier.publisher.input  message.input  signature.u.proof
    %-  normalize-public:crypto
    .^(* %j /(scot %p our)/puby/(scot %da now)/(scot %p identifier.publisher.input)/(scot %ud life.signature.u.proof))
    |
  ==
::
::  replace routing evidence, not the signed record or its revision. the caller
::  supplies a newly exported bundle; replicas still authenticate it normally.
++  refresh
  |=  [record=record:sr bundle=(unit @)]
  ^-  (unit record:sr)
  =/  proof  (parse (verification:records record))
  ?~  proof  ~
  =.  evidence.record  u.proof(bundle bundle)
  ?~  (parse (verification:records record))  ~
  `record
::
::  signing is explicit and local; introduction never grants signing authority.
++  sign
  |=  [our=@p now=@da body=body:sr bundle=(unit @)]
  ^-  (unit record:sr)
  ?.  =([%groundwire our] (publisher:records body))  ~
  ?.  (body-valid:records body)  ~
  =/  record=record:sr
    [body [%groundwire-1 (sign:crypto our now (message:records body)) bundle]]
  ?~  (parse (verification:records record))  ~
  `record
--
