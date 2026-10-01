/-  *content-routing, cd=content-discovery, *content-store
/+  client=content-store-client, *test
|%
++  test-command-constructors
  =/  value=(cask)  [%noun 42]
  =/  put=content-store-request  (put:client value [~ ~] `~h6)
  =/  get=content-store-request  (get-content:client 0v42)
  =/  name=content-store-request  (get-name:client ~zod %demo ~[%latest])
  =/  search=content-store-request  (search:client ~[%software %urbit])
  =/  pin=content-store-request  (pin:client 0v42 `~d7)
  =/  unpin=content-store-request  (unpin:client 0v42)
  =/  delete=content-store-request
    (delete-name:client %demo ~[%latest])
  ;:  weld
    %+  expect-eq
      !>(`content-store-request`[%put value [~ ~] `~h6])
    !>(put)
    (expect !>(?=(%get -.get)))
    (expect !>(?=(%get -.name)))
    (expect !>(?=(%search -.search)))
    %+  expect-eq
      !>(`content-store-request`[%pin 0v42 `~d7])
    !>(pin)
    %+  expect-eq
      !>(`content-store-request`[%unpin 0v42])
    !>(unpin)
    %+  expect-eq
      !>(`content-store-request`[%delete-name %demo ~[%latest]])
    !>(delete)
  ==
::
++  test-publication-option-constructors
  =/  name=named-publication  [%demo ~[%latest] [%set 7] ~]
  =/  topic=topic-publication  [~[%software %urbit] %catalog 12 3]
  ;:  weld
    %+  expect-eq  !>(`publication-options`[~ ~])
    !>(unnamed:client)
    %+  expect-eq  !>(`publication-options`[`name ~])
    !>((with-name-at:client %demo ~[%latest] 7 ~))
    %+  expect-eq
      !>(`publication-options`[`[%demo ~[%latest] [%auto ~] `~d7] ~])
    !>((with-name:client %demo ~[%latest] `~d7))
    %+  expect-eq
      !>(`publication-options`[`[%demo ~[%latest] [%cas 7 9] ~] ~])
    !>((with-name-cas:client %demo ~[%latest] 7 9 ~))
    %+  expect-eq  !>(`publication-options`[~ `topic])
    !>((with-topic:client ~[%software %urbit] %catalog 12 3))
    %+  expect-eq  !>(`publication-options`[`name `topic])
    !>((with-name-and-topic:client name topic))
  ==
--
