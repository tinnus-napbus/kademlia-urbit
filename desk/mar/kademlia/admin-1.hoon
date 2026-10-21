/-  admin=kademlia-admin
|_  value=command:admin
++  grow
  |%
  ++  noun  value
  --
++  grab
  |%
  ++  noun  command:admin
  ++  json
    |=  value=^json
    ?>  ?=([%o *] value)
    [(~(got by p.value) 'expected') (~(got by p.value) 'value')]
  --
++  grad  %noun
--
