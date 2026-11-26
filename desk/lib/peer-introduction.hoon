/-  *peer-introduction, pi=peer-introduction
/+  schemes=content-scheme
=/  max-expanded-bytes=@ud  67.108.864
|%
++  default-limits
  ^-  limits
  [20 1.048.576 4.194.304 64]
::
::  opaque bytes are bounded before an adapter decodes their protocol.
++  evidence-valid
  |=  [cfg=limits value=evidence]
  ^-  ?
  &((scheme-valid:schemes protocol.value) (lte (met 3 payload.value) max-evidence-bytes.cfg))
::
::  require a canonical table: unique proofs, every proof referenced, unique ids.
::  stop at the peer limit rather than measuring an attacker-supplied list.
++  page-valid
  |=  [cfg=limits value=page:pi]
  ^-  ?
  =/  proofs  evidence.value
  =/  count=@ud  0
  =/  bytes=@ud  0
  =|  seen=(set evidence)
  |-
  ?^  proofs
    ?:  (gte count (mul 20 max-peers.cfg))  |
    ?.  (evidence-valid cfg i.proofs)  |
    =.  bytes  (add bytes (met 3 payload.i.proofs))
    ?:  (gth bytes max-expanded-bytes)  |
    ?:  (~(has in seen) i.proofs)  |
    $(proofs t.proofs, count +(count), seen (~(put in seen) i.proofs))
  =/  peers  peers.value
  =/  total=@ud  0
  =|  ids=(set @ux)
  =|  used=(set @ud)
  |-
  ?~  peers  =(count ~(wyt in used))
  ?:  (gte total max-peers.cfg)  |
  ?:  (gth (met 0 id.i.peers) 128)  |
  ?:  (~(has in ids) id.i.peers)  |
  =/  references  introductions.i.peers
  =|  protocols=(set protocol)
  =/  checked=(unit (set @ud))
    |-
    ?~  references  `used
    ?:  (gte ~(wyt in protocols) 20)  ~
    ?:  (gte i.references count)  ~
    =/  tag  protocol:(snag i.references evidence.value)
    ?:  (~(has in protocols) tag)  ~
    $(references t.references, protocols (~(put in protocols) tag), used (~(put in used) i.references))
  ?~  checked  |
  =.  used  u.checked
  $(peers t.peers, total +(total), ids (~(put in ids) id.i.peers))
::
::  expose canonical jammed nouns to the outer jam's subtree deduplication.
::  noncanonical encodings remain raw: evidence bytes must roundtrip exactly.
++  wire-proof
  |=  proof=evidence
  ^-  wire-evidence
  ?.  (encoded-valid payload.proof)  [protocol.proof %raw payload.proof]
  =/  decoded  (mule |.((cue payload.proof)))
  ?:  ?=(%| -.decoded)  [protocol.proof %raw payload.proof]
  ?.  =(payload.proof (jam p.decoded))  [protocol.proof %raw payload.proof]
  [protocol.proof %jam p.decoded]
::
::  jam complete pages, never repeated serialization of growing prefixes.
::  callers must choose a smaller response if this returns null.
++  encode
  |=  [cfg=limits contacts=(list contact)]
  ^-  (unit @)
  =|  peers=(list peer)
  =|  proofs=(list evidence)
  =|  indexes=(map evidence @ud)
  =/  count=@ud  0
  =/  total=@ud  0
  |-
  ?~  contacts
    =/  page=page:pi  [(flop peers) (flop proofs)]
    ?.  (page-valid cfg page)  ~
    =/  packed  (jam `wire-page`[peers.page (turn evidence.page wire-proof)])
    ::  sharing must not make a previously opaque page exceed structural bounds.
    =?  packed  !(encoded-valid packed)
      (jam `wire-page`[peers.page (turn evidence.page |=(proof=evidence:pi `wire-evidence`[protocol.proof %raw payload.proof]))])
    ?:  (gth (met 3 packed) max-response-bytes.cfg)  ~
    ?.  (encoded-valid packed)  ~
    `packed
  ?:  (gte total max-peers.cfg)  ~
  =/  evidence  evidence.i.contacts
  =|  refs=(list @ud)
  ?:  (gth (lent evidence) 20)  ~
  =/  indexed=[refs=(list @ud) proofs=(list evidence:pi) indexes=(map evidence:pi @ud) count=@ud]
    |-
    ?~  evidence  [(flop refs) proofs indexes count]
    =/  found  (~(get by indexes) i.evidence)
    ?^  found  $(evidence t.evidence, refs [u.found refs])
    $(evidence t.evidence, refs [count refs], proofs [i.evidence proofs], indexes (~(put by indexes) i.evidence count), count +(count))
  $(contacts t.contacts, peers [[id.i.contacts refs.indexed] peers], proofs proofs.indexed, indexes indexes.indexed, count count.indexed, total +(total))
::
::  expand only an already validated page.
++  contacts
  |=  value=page:pi
  ^-  (list contact)
  %+  turn  peers.value
  |=  peer=peer
  [id.peer (turn introductions.peer |=(index=@ud (snag index evidence.value)))]
::
::  reject impossible atom lengths before cue can attempt a huge allocation.
::  bound structural work independently of encoded byte size.
++  encoded-valid
  |=  packed=@
  ^-  ?
  =/  bits  (met 0 packed)
  =/  offset=@ud  0
  =/  pending=@ud  1
  =/  tokens=@ud  0
  |-
  ?:  =(0 pending)  =(offset bits)
  ?:  |((gte tokens 10.000) (gte offset bits))  |
  =/  tag  (cut 0 [offset 2] packed)
  ?:  =(1 tag)
    $(offset (add offset 2), pending +(pending), tokens +(tokens))
  =/  start  (add offset ?:(=(3 tag) 2 1))
  =/  zeros=@ud  0
  =/  next=(unit @ud)
    |-
    ?:  |((gth zeros 26) (gte (add start zeros) bits))  ~
    ?:  =(0 (cut 0 [(add start zeros) 1] packed))  $(zeros +(zeros))
    ?:  =(0 zeros)  `(add start 1)
    =/  length  (add (bex (dec zeros)) (cut 0 [(add start +(zeros)) (dec zeros)] packed))
    =/  end  (add start (add (mul 2 zeros) length))
    ?:  (gth end bits)  ~
    `end
  ?~  next  |
  $(offset u.next, pending (dec pending), tokens +(tokens))
::
::  size precedes cue; shape and reference checks precede any adapter work.
++  decode
  |=  [cfg=limits packed=@]
  ^-  (unit page:pi)
  ?:  (gth (met 3 packed) max-response-bytes.cfg)  ~
  ?.  (encoded-valid packed)  ~
  =/  decoded  (mule |.(;;(wire-page (cue packed))))
  ?:  ?=(%| -.decoded)  ~
  ?:  (gth (lent peers.p.decoded) max-peers.cfg)  ~
  =/  proofs  evidence.p.decoded
  =|  evidence=(list evidence:pi)
  =/  count=@ud  0
  =/  bytes=@ud  0
  |-
  ?~  proofs
    =/  page=page:pi  [peers.p.decoded (flop evidence)]
    ?.  (page-valid cfg page)  ~
    `page
  ?:  (gte count (mul 20 max-peers.cfg))  ~
  =/  payload=@
    ?-  -.payload.i.proofs
      %raw  bytes.payload.i.proofs
      %jam  (jam value.payload.i.proofs)
    ==
  =/  proof=evidence:pi  [protocol.i.proofs payload]
  ?.  (evidence-valid cfg proof)  ~
  =.  bytes  (add bytes (met 3 payload))
  ?:  (gth bytes max-expanded-bytes)  ~
  $(proofs t.proofs, evidence [proof evidence], count +(count))
--
