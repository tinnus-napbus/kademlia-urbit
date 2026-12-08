::  v1 admitted batches were encoded; decode their unconsumed tails once.
/-  *scheme-record-service, sa=scheme-admission, sr=scheme-record, pool=shared-atoms
/+  shared=shared-atoms
|%
++  upgrade
  |=  old=state-v1
  ^-  state
  =/  pending=(map @uv pending-request)
    %-  ~(run by pending.old)
    |=  pen=pending-request-v1
    ^-  pending-request
    =/  values
      ^-  (unit [retained=state:pool remaining=(list [record=measured:sa charge=charge:pool])])
      ?~  values.pen  ~
      =/  batch  u.values.pen
      =/  records  (slag cursor.batch ;;((list record:sr) (cue payload.batch)))
      =/  todo  remaining.batch
      =|  retained=state:pool
      =|  out=(list [record=measured:sa charge=charge:pool])
      |-
      ?~  todo
        ?>  ?=(~ records)
        `[retained (flop out)]
      ?>  ?=(^ records)
      ::  grandfather already admitted data; new admissions use normal budgets.
      =/  held  (need (retain:shared retained [i.records i.todo] (bex 128)))
      $(records t.records, todo t.todo, retained +.held, out [[;;(measured:sa value.-.held) charge.-.held] out])
    [operation.pen ship.pen deadline.pen delivery.pen rift.pen values]
  old(pending pending)
--
