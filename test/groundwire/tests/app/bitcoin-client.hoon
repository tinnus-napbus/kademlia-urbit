::  the data fixture must delay only when a test explicitly requests it.
/+  *test
/=  fixture  /app/bitcoin-client
|%
++  initial
  ^-  agent:gall
  +:on-init:~(. fixture %*(. *bowl:gall our ~bud, src ~bud))
++  test-headers-immediate-by-default
  =/  result  (on-watch:initial /block-header/height/100)
  (expect-eq !>(2) !>((lent -.result)))
++  test-hold-release-and-resume
  =/  held  +:(on-poke:initial %noun !>(%hold))
  =/  waiting  (on-watch:held /block-header/height/100)
  =/  released  (on-poke:+.waiting %noun !>(%release))
  =/  fresh  (on-watch:+.released /block-header/height/101)
  ;:  weld
    (expect-eq !>(~) !>(-.waiting))
    (expect-eq !>(2) !>((lent -.released)))
    (expect-eq !>(2) !>((lent -.fresh)))
  ==
--
