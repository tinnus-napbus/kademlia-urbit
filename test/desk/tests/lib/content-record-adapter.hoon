/-  cr=content-routing, cd=content-discovery, cra=content-routing-agent, cda=content-discovery-agent
/-  sr=scheme-record, ss=scheme-record-service
/+  adapter=content-record-adapter, routing=content-routing, discovery=content-discovery
/+  records=scheme-record, logic=content-routing-agent-logic, *test
|%
++  owner  (node:adapter ~nec)
++  pointer
  ^-  record:cra
  [%pointer [%app /foo/bar (pointer-key:routing %app owner /foo/bar) owner 7 ~ [%content 0v42]] [1 0x123]]
++  provider
  ^-  record:cra
  [%provider [0v42 owner 8 ~2027.1.1 [%withdraw ~]] [1 0x124]]
++  catalog
  ^-  record:cda
  [%catalog [/foo/bar (topic-key:discovery /foo/bar) owner 9 ~2027.1.1 | [%gmi 0v42 1]] [1 0x125]]
++  edge
  ^-  record:cda
  [%edge [/foo (topic-key:discovery /foo) %bar /foo/bar owner 9 ~2027.1.1 & [%gmi 0v42 1]] [1 0x126]]
++  allow
  |=  sample=[signer=@ux message=@uvI signature=*]
  &
::
++  test-pointer-key-signature-and-roundtrip
  =/  original=record:cra  pointer
  ?>  ?=(%pointer -.original)
  =/  wire=record:sr  (routing-record:adapter original)
  ;:  weld
    (expect-eq !>(key.body.value.original) !>((record-key:records body.wire)))
    (expect-eq !>((pointer-message:routing body.value.original)) !>((message:records body.wire)))
    (expect-eq !>(original) !>((need (routing-view:adapter wire))))
    (expect-eq !>([%urbit ~nec]) !>((publisher:records body.wire)))
  ==
++  test-provider-key-signature-and-roundtrip
  =/  original=record:cra  provider
  ?>  ?=(%provider -.original)
  =/  wire=record:sr  (routing-record:adapter original)
  ;:  weld
    (expect-eq !>((provider-key:routing 0v42)) !>((record-key:records body.wire)))
    (expect-eq !>((provider-message:routing body.value.original)) !>((message:records body.wire)))
    (expect-eq !>(original) !>((need (routing-view:adapter wire))))
  ==
++  test-catalog-key-signature-and-roundtrip
  =/  original=record:cda  catalog
  ?>  ?=(%catalog -.original)
  =/  wire=record:sr  (discovery-record:adapter original)
  ;:  weld
    (expect-eq !>((topic-key:discovery /foo/bar)) !>((record-key:records body.wire)))
    (expect-eq !>((catalog-message:discovery body.value.original)) !>((message:records body.wire)))
    (expect-eq !>(original) !>((need (discovery-view:adapter wire))))
  ==
++  test-edge-key-signature-and-roundtrip
  =/  original=record:cda  edge
  ?>  ?=(%edge -.original)
  =/  wire=record:sr  (discovery-record:adapter original)
  ;:  weld
    (expect-eq !>((topic-key:discovery /foo)) !>((record-key:records body.wire)))
    (expect-eq !>((edge-message:discovery body.value.original)) !>((message:records body.wire)))
    (expect-eq !>(original) !>((need (discovery-view:adapter wire))))
  ==
++  test-refresh-reuses-canonical-record-and-proof
  =/  state=content-state:cra
    ~(init logic [~nec ~2026.11.9 *content-state:cra allow])
  =/  started
    (~(start-publish logic [~nec ~2026.11.9 state allow]) 0v1 pointer)
  =.  state  +.started
  =.  active.state  ~
  =/  refreshed
    ~(refresh-origins logic [~nec ~2026.11.9 state allow])
  =/  commands=(list command:ss)
    %+  murn  -.refreshed
    |=  card=card:agent:gall
    ^-  (unit command:ss)
    ?.  ?=([%pass * %agent * %poke %scheme-record-command-1 *] card)  ~
    `!<(command:ss +>+>+>.card)
  =/  command=command:ss  (snag 0 commands)
  ?>  ?=(%publish -.request.command)
  ;:  weld
    (expect-eq !>(1) !>((lent commands)))
    (expect-eq !>((routing-record:adapter pointer)) !>(value.request.command))
  ==
++  test-truncation-is-not-silently-successful
  =/  op=operation:cra
    [%find-providers 0v42 (provider-key:routing 0v42)]
  =/  result=result:ss  [%done ~ ~ ~ ~ &]
  (expect-eq !>(`operation-result:cra`[%failed %dependency-failed]) !>((routing-result:adapter ~2026.11.9 op result)))
--
