/-  *content-routing, cd=content-discovery, *content-client
/+  client=content-client-helpers, *test
|%
++  test-command-constructors
  =/  value=(cask)  [%noun 42]
  =/  put=content-client-request  (put:client value [~ ~] `~h6)
  =/  get=content-client-request  (get-content:client 0v42)
  =/  name=content-client-request  (get-name:client ~zod %demo ~[%latest])
  =/  search=content-client-request  (search:client ~[%software %urbit])
  =/  pin=content-client-request  (pin:client 0v42 `~d7)
  =/  unpin=content-client-request  (unpin:client 0v42)
  =/  delete=content-client-request
    (delete-name:client %demo ~[%latest])
  ;:  weld
    %+  expect-eq
      !>(`content-client-request`[%put value [~ ~] `~h6])
    !>(put)
    (expect !>(?=(%get -.get)))
    (expect !>(?=(%get -.name)))
    (expect !>(?=(%search -.search)))
    %+  expect-eq
      !>(`content-client-request`[%pin 0v42 `~d7])
    !>(pin)
    %+  expect-eq
      !>(`content-client-request`[%unpin 0v42])
    !>(unpin)
    %+  expect-eq
      !>(`content-client-request`[%delete-name %demo ~[%latest]])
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
