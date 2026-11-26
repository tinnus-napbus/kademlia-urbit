/-  rb=record-budget
|%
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
