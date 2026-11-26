::  deterministic chain data, not a verification oracle. transaction ids are
::  computed from their serialization; commitments use real secp256k1 keys.
::  the light-client boundary is trusted by gw-btc: these vectors do not prove
::  bitcoin consensus, proof of work, or the validity of transaction signatures.
/-  bc=bitcoin-common, sa=self-attestation, gw=groundwire-introduction
/+  lc=lc-attestation, pass=gw-btc-pass, filters=compact-block-filters
|%
++  make
  |=  [seed=@ sponsor=(unit @p)]
  =/  funding=transaction:bc
    [0x1 0 ~[[`@ux`seed 0 [0 0x0] 0xffff.ffff ~]] ~[[10.000 [0 0x0]]] 0]
  =/  funding-id  (node-txid:lc funding)
  =/  dat  (make-dat:pass [funding-id 0 0])
  =/  key  (pit:nu:cric:crypto 512 seed %c dat 0)
  =/  public  (com:nu:cric:crypto pub:ex:key)
  ?>  ?=(%c suite.+<.public)
  =/  snapshot=snapshot:sa
    [1 0 cry.pub.+<.public sponsor ?~(sponsor `[%if .127.0.0.1 31.337] ~)]
  =/  internal-key=@ux
    %-  compress-point:secp256k1:secp:crypto
    (mul-point-scalar:secp256k1:secp:crypto g:domain:curve:secp256k1:secp:crypto 17)
  =/  custody=transaction:bc
    :*  0x1  0
        ~[[funding-id 0 [0 0x0] 0xffff.ffff ~]]
        ~[[9.500 (unflip-hexb:lc [34 `@ux`(can 3 ~[[32 (state-key:pass internal-key snapshot)] [2 0x5120]])])]]
        0
    ==
  =/  chain=custody-log:sa
    ~[[(node-txid:lc custody) 101 `[internal-key snapshot `[[funding-id 0 0] 100]]]]
  =/  ring  sec:ex:(pit:nu:cric:crypto 512 seed %c dat (jam chain))
  :*  who=`@p`fig:ex:key
      ring=ring
      sat=`self-attestation:sa`[`@p`fig:ex:key pub:ex:(pit:nu:cric:crypto 512 seed %c dat (jam chain)) chain]
      funding=funding
      custody=custody
  ==
::
::  the native importer requires a canonical sponsor-first chain.
++  bundle
  =/  root  (make 42 ~)
  =/  child  (make 43 `who.root)
  ^-  bundle:gw
  [%contact-bundle-1 who.child ~[[who.root pass.sat.root] [who.child pass.sat.child]] ~]
::
::  extend genuine custody history, retaining the identity signing seed while
::  rotating the messaging seed. life three also breaches continuity.
++  version
  |=  [seed=@ sponsor=(unit @p) life=@ud]
  ^+  (make seed sponsor)
  ?>  &((gte life 1) (lte life 3))
  ?:  =(1 life)  (make seed sponsor)
  =/  old  $(life (dec life))
  (extend seed sponsor life (add 100 life) old)
++  extend
  |=  [seed=@ sponsor=(unit @p) life=@ud height=@ud old=_(make 42 ~)]
  ^+  old
  =/  fresh  (pit:nu:cric:crypto 512 (add seed life) %c 0 0)
  =/  sed  (cat 8 (end 8 (rsh 3 ring.old)) (cut 8 [1 1] (rsh 3 sec:ex:fresh)))
  =/  dat  (make-dat:pass [(node-txid:lc funding.old) 0 0])
  =/  key
    %-  nol:nu:cric:crypto
    (can 0 ~[[8 'C'] [512 sed] (mat dat)])
  ?>  ?=(^ chain.sat.old)
  ?>  ?=(^ opening.i.chain.sat.old)
  =/  internal-key  internal-key.u.opening.i.chain.sat.old
  =/  snapshot=snapshot:sa
    [life ?:((gte life 3) 1 0) cry.pub.+<.key sponsor ?~(sponsor `[%if .127.0.0.1 31.337] ~)]
  =/  custody=transaction:bc
    :*  0x1  0
        ~[[(node-txid:lc custody.old) 0 [0 0x0] 0xffff.ffff ~[[64 0x1]]]]
        ~[[(sub 9.500 life) (unflip-hexb:lc [34 `@ux`(can 3 ~[[32 (state-key:pass internal-key snapshot)] [2 0x5120]])])]]
        0
    ==
  =/  chain=custody-log:sa
    (snoc `custody-log:sa`chain.sat.old `custody-entry:sa`[(node-txid:lc custody) height `[internal-key snapshot ~]])
  =/  ring  (can 0 ~[[8 'C'] [512 sed] (mat dat) [(met 0 (jam chain)) (jam chain)]])
  =/  public  pub:ex:(nol:nu:cric:crypto ring)
  ?>  =(who.old `@p`fig:ex:key)
  [who.old ring [who.old public chain] funding.old custody]
::
::  a long, fully opened sponsor custody history, not opaque proof padding.
::  retain transactions once, rather than every growing intermediate pass.
++  history
  |=  length=@ud
  ?>  &((gte length 1) (lte length 1.024))
  =/  peer  (make 42 ~)
  =/  txs=(list transaction:bc)  ~[custody.peer]
  =/  life  1
  |-  ^-  [peer=_(make 42 ~) txs=(list transaction:bc)]
  ?:  =(length life)  [peer (flop txs)]
  =.  life  +(life)
  =.  peer  (extend 42 ~ life 101 peer)
  $(txs [custody.peer txs])
++  long-length  832
++  long-bundle
  |=  root=_(make 42 ~)
  =/  child  (make 43 `who.root)
  ^-  bundle:gw
  [%contact-bundle-1 who.child ~[[who.root pass.sat.root] [who.child pass.sat.child]] ~]
::
++  version-bundle
  |=  life=@ud
  =/  root  (version 42 ~ life)
  =/  child  (version 43 `who.root life)
  ^-  bundle:gw
  [%contact-bundle-1 who.child ~[[who.root pass.sat.root] [who.child pass.sat.child]] ~]
::
++  transactions
  |=  height=@ud
  ^-  (list transaction:bc)
  ?>  &((gte height 100) (lte height 103))
  =/  root  (version 42 ~ (max 1 (sub height 100)))
  =/  child  (version 43 `who.root (max 1 (sub height 100)))
  ?:  =(100 height)  ~[funding.root funding.child]
  ~[custody.root custody.child]
::
++  block-hash
  |=  height=@ud
  ^-  @ux
  `@ux`(add 0xb100 height)
::
::  the custody block's filter must actually match both output scripts, so
::  the real verifier fetches the block and checks for spends of each tip.
++  filter
  (filter-at 101)
++  filter-at
  |=  height=@ud
  (filter-transactions height (transactions height))
++  filter-transactions
  |=  [height=@ud txs=(list transaction:bc)]
  ^-  hexb:bc
  =/  scripts
    (turn txs |=(tx=transaction:bc script-pubkey:(snag 0 outputs.tx)))
  =/  count  (lent scripts)
  ?>  (lth count 65.536)
  =/  prefix=[wid=@ud dat=@]
    ?:  (lth count 253)  [1 count]
    [3 (cat 3 253 count)]
  =/  hashes
    (set-construct:hsh:filters scripts (to-key:filters (block-hash height)) (mul count m:params:filters))
  =/  bits  [wid=0 dat=0b0]
  =/  previous=@  0
  |-  ^-  hexb:bc
  ?~  hashes
    =/  bytes  (div (add wid.bits 7) 8)
    =/  padded  (lsh [0 (sub (mul 8 bytes) wid.bits)] dat.bits)
    [(add wid.prefix bytes) `@ux`(con dat.prefix (lsh [3 wid.prefix] (rev 3 bytes padded)))]
  $(hashes t.hashes, previous i.hashes, bits (en:gol:filters bits (sub i.hashes previous) p:params:filters))
--
