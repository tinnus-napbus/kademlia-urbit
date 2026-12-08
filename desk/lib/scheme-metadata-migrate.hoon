::  rebuild derived deadlines without expiring claims or changing revisions.
/-  sm=scheme-metadata, ms=scheme-metadata-service
/+  index=scheme-expiries
|%
++  upgrade
  |=  old=state-v1:ms
  ^-  state:ms
  =/  indexes=[deadlines=(map provider-key:sm @da) expiries=(tree expiry:sm)]
    %-  ~(rep by providers.metadata.old)
    |=  [[key=provider-key:sm value=provider:sm] out=[deadlines=(map provider-key:sm @da) expiries=(tree expiry:sm)]]
    =/  deadline=(unit @da)
      %-  ~(rep by claims.value)
      |=  [[owner=@tas claim=claim:sm] earliest=(unit @da)]
      `?~(earliest expires.claim (min u.earliest expires.claim))
    ?~  deadline  out
    [(~(put by deadlines.out) key u.deadline) (~(put index expiries.out) [u.deadline key])]
  old(metadata [names.metadata.old topics.metadata.old providers.metadata.old deadlines.indexes expiries.indexes])
--
