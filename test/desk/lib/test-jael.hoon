::  hermetic fake-ship jael and verifier-presence scries for synthetic bowls.
|%
++  with-jael
  |=  test=(trap tang)
  (with-jael-rift `0 test)
::
++  with-jael-rift
  |=  [rift=(unit @ud) test=(trap tang)]
  ^-  tang
  =/  result
    %+  mock  [test %9 2 %0 1]
    |=  [ref=* desk=*]
    ^-  (unit (unit))
    ?:  ?=([%gu @ @ @ %$ ~] desk)  ``?=([%gu @ %test-verifier @ %$ ~] desk)
    ?:  ?=([%j @ %life @ @ ~] desk)  ``1
    ?:  ?=([%j @ %vein @ @ ~] desk)
      =/  request=[vane=@ our=@ care=@ date=@ life=@ ~]  desk
      ?>  =('1' life.request)
      =/  cub  (pit:nu:cric:crypto 512 (slav %p our.request) %b ~)
      ``sec:ex:cub
    ?:  ?=([%j @ %puby @ @ @ ~] desk)  ``~
    ?:  ?=([%j @ %fake @ ~] desk)  ``&
    ?.  ?=([%j @ %ryft @ @ ~] desk)  ~
    ``rift
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-test-scry p.result] !!)
    %2  p.result
  ==
--
