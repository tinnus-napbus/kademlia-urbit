/-  rb=record-budget
/+  a=kademlia-admin-common
|%
++  decode
  |=  object=json
  ^-  command:rb
  ?>  ?=([%o *] object)
  =/  scheme  (atom:a object 'scheme' %tas)
  =/  value  (~(got by p.object) 'value')
  ?~  value  [scheme ~]
  :+  scheme  ~
  :*  (atom:a value 'body-bytes' %ud)
      (atom:a value 'evidence-bytes' %ud)
      (atom:a value 'record-bytes' %ud)
      (atom:a value 'response-bytes' %ud)
  ==
::
++  inspect
  |=  value=(unit budget:rb)
  ^-  json
  ?~  value  ~
  %-  pairs:enjs:format
  :~  ['body-bytes' (text:a %ud body-bytes.u.value)]
      ['evidence-bytes' (text:a %ud evidence-bytes.u.value)]
      ['record-bytes' (text:a %ud record-bytes.u.value)]
      ['response-bytes' (text:a %ud response-bytes.u.value)]
  ==
::
::  reserve 4 kib beyond the contact bundle for its signature and evidence tag.
++  groundwire
  ^-  budget:rb
  [65.536 1.052.672 1.122.304 4.194.304]
::
++  valid
  |=  value=budget:rb
  ^-  ?
  ?&  (gth body-bytes.value 0)
      (lte body-bytes.value body-bytes:groundwire)
      (gth evidence-bytes.value 0)
      (lte evidence-bytes.value evidence-bytes:groundwire)
      (gte record-bytes.value (max body-bytes.value evidence-bytes.value))
      (lte record-bytes.value record-bytes:groundwire)
      (gte response-bytes.value record-bytes.value)
      (lte response-bytes.value response-bytes:groundwire)
  ==
--
