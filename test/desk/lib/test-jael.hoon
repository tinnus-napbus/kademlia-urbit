::  hermetic jael rift scries for agent unit tests with synthetic bowls.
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
    ?.  ?=([%j @ %ryft @ @ ~] desk)  ~
    ``rift
  ?-  -.result
    %0  ;;(tang p.result)
    %1  ~|([%unexpected-test-scry p.result] !!)
    %2  p.result
  ==
--
