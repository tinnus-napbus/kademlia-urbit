::  test-only chain-data source. never installs keys or issues verdicts.
/-  lc=light-client, bc=bitcoin-common
/+  fixture=groundwire-chain-fixture, convert=lc-attestation, default-agent
=|  [tip=@ud holding=? held=(map path bitcoin-client-update:lc)]
=|  blocks=(map @ud [txs=(list transaction:bc) filter=hexb:bc indexed=(map @ux [index=@ud tx=transaction:bc])])
|%
+$  state-v1  [%1 value=[old-tip=@ud old-holding=? old-held=(map path bitcoin-client-update:lc) old-blocks=(map @ud [txs=(list transaction:bc) filter=hexb:bc indexed=(map @ux [index=@ud tx=transaction:bc])])]]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
++  on-init  `this(tip 101, holding |)
++  on-save  !>(`state-v1`[%1 [tip holding held blocks]])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  =+  value.version
  `this(tip old-tip, holding old-holding, held old-held, blocks old-blocks)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  =/  command  !<(?([%tip @ud] %hold %release %long) vase)
  ?:  =(%long command)
    =/  history  (history:fixture long-length:fixture)
    =/  child  (make:fixture 43 `who.peer.history)
    =/  fresh  (extend:fixture 42 ~ +(long-length:fixture) 102 peer.history)
    =/  txs  (snoc txs.history custody.child)
    =.  blocks
      %-  ~(run by (my ~[[100 [~[funding.peer.history funding.child] [0 0x0]]] [101 [txs (filter-transactions:fixture 101 txs)]] [102 [~[custody.fresh] (filter-transactions:fixture 102 ~[custody.fresh])]]]))
      |=  block=[txs=(list transaction:bc) filter=hexb:bc]
      [txs.block filter.block (transaction-index:fixture txs.block)]
    :_  this(tip 101)
    ~[[%pass /long %arvo %d %flog %text "groundwire fixture: large chain ready"]]
  ?^  command
    ?>  &((gte +.command 101) (lte +.command 103))
    :_  this(tip +.command)
    ~[[%give %fact ~[/best-block] %bitcoin-client-update !>(`bitcoin-client-update:lc`[%best-block %new +.command (block-hash:fixture +.command)])]]
  ?:  =(%hold command)
    :_  this(holding &)
    ~[[%pass /held %arvo %d %flog %text "groundwire fixture: holding headers"]]
  ?>  (gth ~(wyt by held) 0)
  :_  this(holding |, held ~)
  %-  zing
  %+  turn  ~(tap by held)
  |=  [path=path value=bitcoin-client-update:lc]
  ^-  (list card:agent:gall)
  :~  [%give %fact ~[path] %bitcoin-client-update !>(value)]
      [%give %kick ~[path] ~]
  ==
++  on-watch
  |=  =path
  ^-  (quip card:agent:gall _this)
  ?>  =(src.bowl our.bowl)
  =/  value=bitcoin-client-update:lc
    ?+    path  ~|([%fixture-unexpected-watch path] !!)
        [%is-synced ~]  [%is-synced &]
        [%best-block ~]  [%best-block %new tip (block-hash:fixture tip)]
        [%block-header %height h=@ ~]
      =/  height=@ud  (need (slaw %ud i.t.t.path))
      ?>  &((gte height 100) (lte height tip))
      [%block-header-by-height [(block-hash:fixture height) height `1 ~ 0x0] *block-header:bc]
        [%transaction hash=@ id=@ ~]
      =/  hash=@ux  (need (slaw %ux i.t.path))
      =/  id=@ux  (need (slaw %ux i.t.t.path))
      =/  height  (sub hash 0xb100)
      ?>  &((gte height 100) (lte height tip))
      ?>  =((block-hash:fixture height) hash)
      =/  cached  (~(get by blocks) height)
      ?^  cached
        =/  found  (~(get by indexed.u.cached) id)
        ?~  found  [%transaction ~]
        [%transaction [[hash height `1 ~ 0x0] index.u.found id id tx.u.found]]
      =/  txs  (transactions:fixture height)
      =/  index=@ud  0
      |-  ^-  bitcoin-client-update:lc
      ?~  txs  [%transaction ~]
      ?:  =((node-txid:convert i.txs) id)
        [%transaction [[hash height `1 ~ 0x0] index id id i.txs]]
      $(txs t.txs, index +(index))
        [%block-filter %height h=@ ~]
      =/  height  (slav %ud i.t.t.path)
      ?>  &((gte height 101) (lte height tip))
      =/  cached  (~(get by blocks) height)
      [%block-filter-by-height [[(block-hash:fixture height) height `1 ~ 0x0] ?~(cached (filter-at:fixture height) filter.u.cached)]]
        [%block %height h=@ ~]
      =/  height  (slav %ud i.t.t.path)
      ?>  &((gte height 101) (lte height tip))
      =/  cached  (~(get by blocks) height)
      [%block-by-height [[(block-hash:fixture height) height `1 ~ 0x0] *block-header:bc ?~(cached (transactions:fixture height) txs.u.cached)]]
    ==
  ?:  &(holding ?=([%block-header *] path))
    `this(held (~(put by held) path value))
  :_  this
  :-  [%give %fact ~ %bitcoin-client-update !>(value)]
  ?:  |(=(/is-synced path) =(/best-block path))  ~
  ~[[%give %kick ~ ~]]
++  on-leave  |=(=path `this)
++  on-peek  on-peek:def
++  on-agent  on-agent:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--
