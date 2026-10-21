/-  cr=content-routing, cd=content-discovery
/+  a=kademlia-admin-common, r=content-routing-admin, d=content-discovery-admin, *test
|%
++  test-record-previews
  ;:  weld
    (expect !>(?=([%o *] (record-json:r [%pointer *pointer:cr]))))
    (expect !>(?=([%o *] (record-json:r [%provider *provider:cr]))))
    (expect !>(?=([%o *] (record-json:d [%catalog *catalog-record:cd]))))
    (expect !>(?=([%o *] (record-json:d [%edge *edge-record:cd]))))
  ==
++  test-custom-locator-payload-is-omitted
  (expect-eq !>((location-json:r [%custom %example 0])) !>((location-json:r [%custom %example [1 2 3]])))
++  test-keyset-pages
  =/  entries=(map @ud @ud)
    (malt (turn (gulf 0 199) |=(n=@ud [n n])))
  =/  first  (page:a entries ~ 50)
  =/  second  (page:a entries `p:(rear first) 50)
  =/  third  (page:a entries `p:(rear second) 50)
  =/  fourth  (page:a entries `p:(rear third) 50)
  ;:  weld
    (expect-eq !>(50) !>((lent first)))
    (expect-eq !>(50) !>((lent fourth)))
    (expect-eq !>(entries) !>((malt (weld first (weld second (weld third fourth))))))
    (expect !>(?=(~ (page:a entries `p:(rear fourth) 50))))
    (expect-eq !>(100) !>((lent (page:a entries ~ 1.000))))
  ==
++  test-empty-page
  (expect-eq !>(~) !>((page:a *(map @ud @ud) ~ 50)))
++  test-zero-limit-rejected
  %-  expect-fail
  |.  (page:a *(map @ud @ud) ~ 0)
++  test-cursor-roundtrip
  (expect-eq !>(`*`[%example /a/b]) !>((need (cursor:a (scot %uv (jam [%example /a/b]))))))
++  test-large-integer-is-string
  (expect-eq !>(`json`[%s '0xffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff']) !>((text:a %ux 0xffff.ffff.ffff.ffff.ffff.ffff.ffff.ffff)))
--
