::  pure local metadata commits; retained heads fence stale writers after expiry.
/-  *content-metadata
|%
++  allocate
  |=  [current=@ud policy=write-policy]
  ^-  (unit @ud)
  ?:  ?=(%overwrite -.policy)  `+(current)
  ?.  =(current expected.policy)  ~
  `+(current)
::
++  name
  |=  [current=(unit name-head) write=name-write]
  ^-  (unit name-head)
  =/  revision=(unit @ud)
    (allocate ?~(current 0 revision.u.current) ?:(?=(%set -.write) policy.write policy.write))
  ?~  revision  ~
  ?:  ?=(%set -.write)  `[u.revision expires.write target.write]
  `[u.revision ~ [%deleted ~]]
::
++  topic
  |=  [current=(unit topic-head) write=topic-write horizon=@da]
  ^-  (unit topic-head)
  =/  revision=(unit @ud)
    (allocate ?~(current 0 revision.u.current) ?:(?=(%set -.write) policy.write policy.write))
  ?~  revision  ~
  ?:  ?=(%set -.write)  `[u.revision expires.write `catalog.write]
  ::  a withdrawal must outlive every signed announcement it supersedes.
  `[u.revision ?~(current horizon (max horizon expires.u.current)) ~]
--
