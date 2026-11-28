/-  ms=scheme-metadata-service, sm=scheme-metadata, sr=scheme-record
/+  *test, admin=scheme-local-admin, a=kademlia-admin-common
|%
++  test-origin-body-variants
  =|  state=state:ms
  =.  origins.state
    %-  my
    :~  [1 [[%pointer %*(. *pointer-body:sr scheme.publisher %groundwire)] 1]]
        [2 [[%provider %*(. *provider-body:sr scheme.publisher %groundwire)] 1]]
        [3 [[%catalog %*(. *catalog-body:sr scheme.publisher %groundwire)] 1]]
        [4 [[%edge %*(. *edge-body:sr scheme.publisher %groundwire)] 1]]
        [5 [[%provider %*(. *provider-body:sr scheme.publisher %example)] 1]]
    ==
  =/  result=json  (inspect:admin /scheme/groundwire/origins/start/50 state)
  ?>  ?=(%o -.result)
  =/  items=json  (~(got by p.result) 'items')
  ?>  ?=([%a *] items)
  (expect-eq !>(4) !>((lent p.items)))
++  test-names-isolated-by-scheme
  =|  state=state:ms
  =.  names.metadata.state
    (my ~[[[%groundwire %gemtext /index] [1 ~ [%content 0v42]]] [[%example %gemtext /index] [2 ~ [%content 0v43]]]])
  =/  result=json  (inspect:admin /scheme/groundwire/names/start/50 state)
  ?>  ?=(%o -.result)
  =/  items=json  (~(got by p.result) 'items')
  ?>  ?=([%a ^] items)
  =/  row=json  i.p.items
  ?>  ?=(%o -.row)
  ;:  weld
    (expect-eq !>(1) !>((lent p.items)))
    (expect-eq !>(`json`[%s 'groundwire']) !>((~(got by p.row) 'scheme')))
    (expect-eq !>(`json`[%s '1']) !>((~(got by p.row) 'revision')))
  ==
++  test-empty-filtered-page-retains-cursor
  =|  state=state:ms
  =.  names.metadata.state
    (my ~[[[%example %gemtext /index] [1 ~ [%content 0v42]]]])
  =/  result=json  (inspect:admin /scheme/groundwire/names/start/1 state)
  ?>  ?=(%o -.result)
  ;:  weld
    (expect-eq !>(`json`[%a ~]) !>((~(got by p.result) 'items')))
    (expect !>(?=([%s *] (~(got by p.result) 'next'))))
    (expect-fail |.((inspect:admin /scheme/groundwire/names/start/0 state)))
  ==
++  test-claim-details-isolated-and-redacted
  =|  state=state:ms
  =.  providers.metadata.state
    (~(put by providers.metadata.state) [%groundwire 0v42] [1 ~2027.1.1 (my ~[[%browser [~2027.1.1 ~[[%custom %secret 'secret-payload']]]]])])
  =/  result=json  (inspect:admin /scheme/example/claims/0v42/start/50 state)
  ?>  ?=(%o -.result)
  =/  own=json  (inspect:admin /scheme/groundwire/claims/0v42/start/50 state)
  ?>  ?=(%o -.own)
  =/  items=json  (~(got by p.own) 'items')
  ?>  ?=([%a ^] items)
  =/  row=json  i.p.items
  ?>  ?=(%o -.row)
  ;:  weld
    (expect-eq !>(`json`[%a ~]) !>((~(got by p.result) 'items')))
    (expect-eq !>(1) !>((lent p.items)))
    (expect-eq !>(`json`[%s 'browser']) !>((~(got by p.row) 'app')))
    %+  expect-eq
      !>((pairs:enjs:format ~[['items' [%a ~[(pairs:enjs:format ~[['type' [%s 'custom']] ['protocol' [%s 'secret']] ['address' [%s 'omitted (application-defined noun)']]])]]] ['omitted' [%b |]]]))
    !>((~(got by p.row) 'locations'))
  ==
--
