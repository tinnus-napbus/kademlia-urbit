::  test-only chain-data source. never installs keys or issues verdicts.
/-  lc=light-client, bc=bitcoin-common
/+  fixture=groundwire-chain-fixture, convert=lc-attestation, default-agent
=|  [tip=@ud holding=? held=(map path bitcoin-client-update:lc)]
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def  ~(. (default-agent this %|) bowl)
++  on-init  `this(tip 101, holding |)
++  on-save  !>([tip holding held])
++  on-load
  |=  old=vase
  =+  !<([old-tip=@ud old-holding=? old-held=(map path bitcoin-client-update:lc)] old)
  `this(tip old-tip, holding old-holding, held old-held)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?>  =(%noun mark)
  =/  command  !<(?([%tip @ud] %hold %release) vase)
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
      [%block-filter-by-height [[(block-hash:fixture height) height `1 ~ 0x0] (filter-at:fixture height)]]
        [%block %height h=@ ~]
      =/  height  (slav %ud i.t.t.path)
      ?>  &((gte height 101) (lte height tip))
      [%block-by-height [[(block-hash:fixture height) height `1 ~ 0x0] *block-header:bc (transactions:fixture height)]]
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
