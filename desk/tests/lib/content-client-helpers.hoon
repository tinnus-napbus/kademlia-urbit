/-  *content-client
/+  client=content-client-helpers, *test
|%
++  test-command-constructors
  ;:  weld
    (expect-eq !>(`content-client-request`[%create [%noun 42] [~ ~ ~]]) !>((create:client [%noun 42] unnamed:client)))
    (expect-eq !>(`content-client-request`[%update 0v7 [%noun 43] [~ ~ ~]]) !>((update:client 0v7 [%noun 43] unnamed:client)))
    (expect-eq !>(`content-client-request`[%remove 0v7 %delete]) !>((remove:client 0v7 %delete)))
    (expect-eq !>(`content-client-request`[%get [%content 0v42]]) !>((get-content:client 0v42)))
    (expect-eq !>(`content-client-request`[%get [%name ~zod %demo /latest]]) !>((get-name:client ~zod %demo /latest)))
    (expect-eq !>(`content-client-request`[%search /software]) !>((search:client /software)))
  ==
::
++  test-publication-option-constructors
  ;:  weld
    (expect-eq !>(`publication-settings:pub`[~ ~ ~]) !>(unnamed:client))
    (expect-eq !>(`publication-settings:pub`[~ `[%demo /latest `~h1] ~]) !>((with-name:client %demo /latest `~h1)))
    (expect-eq !>(`publication-settings:pub`[~ ~ `[/software %catalog 12]]) !>((with-topic:client /software %catalog 12)))
  ==
--
