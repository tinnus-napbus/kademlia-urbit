/-  *content-client
/+  client=content-client-helpers, *test
|%
++  test-command-constructors
  ;:  weld
    (expect-eq !>(`content-client-request-1`[%get [%content 0v42]]) !>((get-content:client 0v42)))
    (expect-eq !>(`content-client-request-1`[%get [%name ~zod %demo /latest]]) !>((get-name:client ~zod %demo /latest)))
    (expect-eq !>(`content-client-request-1`[%search /software]) !>((search:client /software)))
  ==
::
--
