::  deadline-ordered treap, with hash priorities for balance.
::  unlike +in, ordering is numeric/lexicographic, not hash order.
/-  *scheme-metadata
|_  a=(tree expiry)
++  put
  |=  b=expiry
  |-  ^-  (tree expiry)
  ?~  a  [b ~ ~]
  ?:  =(b n.a)  a
  ?:  (dor b n.a)
    =/  c  $(a l.a)
    ?>  ?=(^ c)
    ?:  (mor n.a n.c)  a(l c)
    c(r a(l r.c))
  =/  c  $(a r.a)
  ?>  ?=(^ c)
  ?:  (mor n.a n.c)  a(r c)
  c(l a(r l.c))
++  del
  |=  b=expiry
  |-  ^-  (tree expiry)
  ?~  a  ~
  ?.  =(b n.a)
    ?:  (dor b n.a)  a(l $(a l.a))
    a(r $(a r.a))
  |-  ^-  (tree expiry)
  ?~  l.a  r.a
  ?~  r.a  l.a
  ?:  (mor n.l.a n.r.a)
    l.a(r $(l.a r.l.a))
  r.a(l $(r.a l.r.a))
++  next
  |-  ^-  (unit @da)
  ?~  a  ~
  ?~  l.a  `deadline.n.a
  $(a l.a)
++  due
  |=  now=@da
  =|  out=(list provider-key)
  |-  ^-  (list provider-key)
  ?~  a  out
  ?:  (gth deadline.n.a now)  $(a l.a)
  $(a l.a, out [key.n.a $(a r.a)])
--
