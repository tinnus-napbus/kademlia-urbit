/-  sa=self-attestation, sr=scheme-record, bc=bitcoin-common
/+  f=groundwire-chain-fixture, lc=lc-attestation, verify=self-attestation, intro=groundwire-introduction, bundle-check=contact-bundle, records=scheme-record, rc=urbit-record-crypto, filters=compact-block-filters, *test
|%
++  test-history-matches-incremental-extension
  %-  zing
  %+  turn  ~[1 2 3 16 32]
  |=  length=@ud
  =/  actual  (history:f length)
  =/  peer  (make:f 42 ~)
  =/  txs=(list transaction:bc)  ~[custody.peer]
  =/  life  1
  |-  ^-  tang
  ?:  =(length life)
    (expect-eq !>([peer (flop txs)]) !>(actual))
  =.  life  +(life)
  =.  peer  (extend:f 42 ~ life 101 peer)
  $(txs [custody.peer txs])
++  test-transaction-index-preserves-block-order
  =/  txs  txs:(history:f 32)
  =/  indexed  (transaction-index:f txs)
  =/  position  0
  |-  ^-  tang
  ?~  txs
    (expect-eq !>(`(unit [index=@ud tx=transaction:bc])`~) !>((~(get by indexed) 0x0)))
  ?>  =([position i.txs] (~(got by indexed) (node-txid:lc i.txs)))
  $(txs t.txs, position +(position))
++  test-large-sponsor-history-and-refresh
  =/  history  (history:f long-length:f)
  =/  root  peer.history
  =/  fresh  (extend:f 42 ~ +(long-length:f) 102 root)
  =/  bundle  (long-bundle:f root)
  =/  refreshed  (long-bundle:f fresh)
  =/  child  (make:f 43 `who.root)
  =/  filter  (filter-transactions:f 101 (snoc txs.history custody.child))
  ~&  [%groundwire-bundle-bytes (met 3 (jam bundle)) (met 3 (jam refreshed))]
  =/  result
    %:  run-checks:verify
      sat.fresh
      (common-tx-to-bc:lc (node-txid:lc funding.fresh) funding.fresh)
      (turn (snoc txs.history custody.fresh) |=(tx=transaction:bc (common-tx-to-bc:lc (node-txid:lc tx) tx)))
      `%.y  ~  *(set @p)  `(block-hash:f 102)
    ==
  ;:  weld
    (expect !>((gth (met 3 (jam bundle)) 65.536)))
    (expect !>((lth (met 3 (jam refreshed)) 1.052.672)))
    (expect !>(ok.verdict.result))
    (expect !>((match:filters (block-hash:f 101) filter ~[script-pubkey:(snag 0 outputs.custody.root)])))
    (expect !>((match:filters (block-hash:f 101) filter ~[script-pubkey:(snag 0 outputs.custody.child)])))
    (expect-eq !>(~) !>((check:bundle-check bundle)))
    (expect-eq !>(~) !>((check:bundle-check refreshed)))
    (expect-eq !>(target.bundle) !>(target.refreshed))
    (expect !>(!=(attestations.bundle attestations.refreshed)))
  ==
++  test-rotation-and-breach-proofs
  %-  zing
  %+  turn  ~[2 3]
  |=  life=@ud
  =/  old  (make:f 42 ~)
  =/  value  (version:f 42 ~ life)
  =/  txs
    %+  turn  (gulf 1 life)
    |=  n=@ud
    =/  item  (version:f 42 ~ n)
    (common-tx-to-bc:lc (node-txid:lc custody.item) custody.item)
  =/  result
    %:  run-checks:verify
      sat.value
      (common-tx-to-bc:lc (node-txid:lc funding.value) funding.value)
      txs  `%.y  ~  *(set @p)  `(block-hash:f (add 100 life))
    ==
  ;:  weld
    (expect-eq !>(who.old) !>(who.value))
    (expect !>(!=(pass.sat.old pass.sat.value)))
    (expect !>(ok.verdict.result))
    (expect-eq !>(~) !>((check:bundle-check (version-bundle:f life))))
  ==
++  test-filter-matches-both-custody-outputs
  %-  zing
  %+  turn  (transactions:f 101)
  |=  tx=transaction:bc
  (expect !>((match:filters (block-hash:f 101) filter:f ~[script-pubkey:(snag 0 outputs.tx)])))
++  check
  |=  [seed=@ sponsor=(unit @p) known=(set @p)]
  =/  value  (make:f seed sponsor)
  %:  run-checks:verify
    sat.value
    (common-tx-to-bc:lc (node-txid:lc funding.value) funding.value)
    ~[(common-tx-to-bc:lc (node-txid:lc custody.value) custody.value)]
    `%.y  ~  known  `0xb10c
  ==
++  test-real-commitments-and-sponsor-order
  =/  root  (make:f 42 ~)
  =/  root-result  (check 42 ~ *(set @p))
  =/  missing  (check 43 `who.root *(set @p))
  =/  child-result  (check 43 `who.root (silt ~[who.root]))
  ;:  weld
    (expect !>(ok.verdict.root-result))
    (expect !>(!ok.verdict.missing))
    (expect-eq !>(%unknown) !>((classify:verify verdict.missing)))
    (expect !>(ok.verdict.child-result))
  ==
++  test-bundle-adapter-format
  =/  bundle  bundle:f
  ;:  weld
    (expect-eq !>(`bundle) !>((decode:intro target.bundle [%groundwire-1 (jam bundle)])))
    (expect-eq !>(~) !>((check:bundle-check bundle)))
    (expect !>(?=(^ (check:bundle-check bundle(attestations (flop attestations.bundle))))))
  ==
++  test-tampered-commitment-fails
  =/  value  (make:f 42 ~)
  =/  bad  custody.value(outputs ~[[9.500 [34 0x5120]]])
  =/  result
    %:  run-checks:verify
      sat.value
      (common-tx-to-bc:lc (node-txid:lc funding.value) funding.value)
      ~[(common-tx-to-bc:lc (node-txid:lc custody.value) bad)]
      `%.y  ~  *(set @p)  `0xb10c
    ==
  ;:  weld
    (expect !>(!ok.verdict.result))
    (expect-eq !>(%fraud) !>((classify:verify verdict.result)))
  ==
++  test-record-signature-uses-attested-key
  =/  value  (make:f 42 ~)
  =/  body=body:sr  [%pointer [%groundwire who.value] %example /page 1 ~ [%content 0v42]]
  =/  message  (message:records body)
  =/  signature  [life=1 value=(sigh:as:(nol:nu:cric:crypto ring.value) message)]
  ;:  weld
    (expect-eq !>(%valid) !>((check:rc who.value message signature `[2 pass.sat.value] |)))
    (expect-eq !>(%invalid) !>((check:rc who.value +(message) signature `[2 pass.sat.value] |)))
  ==
--
