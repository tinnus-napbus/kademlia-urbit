::  select authenticated scheme records without re-verifying their evidence.
/-  sr=scheme-record
|%
++  identity
  |=  body=body:sr
  ^-  *
  ?-  -.body
    %pointer   [%pointer publisher.value.body namespace.value.body name.value.body]
    %provider  [%provider publisher.value.body content.value.body]
    %catalog   [%catalog publisher.value.body topic.value.body]
    %edge      [%edge publisher.value.body parent.value.body source.value.body]
  ==
::
++  select
  |=  values=(list record:sr)
  ^-  [records=(list record:sr) conflicts=(list record:sr)]
  =/  heads=(map * [revision=@ud values=(list record:sr)])  ~
  |-
  ?~  values
    %-  ~(rep by heads)
    |=  [entry=[p=* q=[revision=@ud values=(list record:sr)]] out=[records=(list record:sr) conflicts=(list record:sr)]]
    =/  group=(list record:sr)  values.q.entry
    ?~  group  out
    ?^  t.group  out(conflicts (weld group conflicts.out))
    out(records [i.group records.out])
  =/  rec=record:sr  i.values
  =/  key  (identity body.rec)
  =/  revision=@ud
    ?-  -.body.rec
      %pointer   revision.value.body.rec
      %provider  revision.value.body.rec
      %catalog   revision.value.body.rec
      %edge      revision.value.body.rec
    ==
  =/  old  (~(get by heads) key)
  ?~  old  $(values t.values, heads (~(put by heads) key [revision ~[rec]]))
  ?:  (gth revision.u.old revision)  $(values t.values)
  ?:  (lth revision.u.old revision)
    $(values t.values, heads (~(put by heads) key [revision ~[rec]]))
  ?:  (lien values.u.old |=(other=record:sr =(body.rec body.other)))
    $(values t.values)
  $(values t.values, heads (~(put by heads) key [revision [rec values.u.old]]))
--
