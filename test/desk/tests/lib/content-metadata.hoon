/-  *content-metadata
/+  metadata=content-metadata, *test
|%
++  test-many-updates-retain-only-current-heads
  =/  name=(unit name-head)  ~
  =/  topic=(unit topic-head)  ~
  =/  revision=@ud  0
  |-
  ?:  =(revision 4.096)
    ;:  weld
      (expect-eq !>(`name-head`[4.096 ~ [%deleted ~]]) !>((need name)))
      (expect-eq !>(`topic-head`[4.096 ~2100.1.1 ~]) !>((need topic)))
      (expect-eq !>(`(unit name-head)`~) !>((name:metadata name [%delete [%cas 0]])))
      (expect-eq !>(`(unit topic-head)`~) !>((topic:metadata topic [%delete [%cas 0]] ~2101.1.1)))
      (expect-eq !>(4.097) !>(revision:(need (name:metadata name [%set [%cas 4.096] ~ [%content 0v43]]))))
      (expect-eq !>(4.097) !>(revision:(need (topic:metadata topic [%set [%cas 4.096] ~2102.1.1 [%test 0v43 1]] ~2101.1.1))))
    ==
  =/  deleting=?  =(1 (mod revision 2))
  =.  name
    %+  name:metadata  name
    ?:  deleting  [%delete [%cas revision]]
    [%set [%cas revision] ~ [%content 0v42]]
  =.  topic
    %^  topic:metadata  topic
      ?:  deleting  [%delete [%cas revision]]
      [%set [%cas revision] ~2100.1.1 [%test 0v42 1]]
    ~2026.1.1
  ?>  ?=(^ name)
  ?>  ?=(^ topic)
  $(revision +(revision))
::
++  test-distinct-deleted-identities-retain-revision-history
  =/  names=(map path name-head)  ~
  =/  topics=(map path topic-head)  ~
  =/  n=@ud  0
  |-
  ?:  =(n 1.024)
    ;:  weld
      (expect-eq !>(1.024) !>(~(wyt by names)))
      (expect-eq !>(1.024) !>(~(wyt by topics)))
      (expect !>((levy ~(tap by names) |=([key=path head=name-head] &(=(2 revision.head) ?=(%deleted -.target.head))))))
      (expect !>((levy ~(tap by topics) |=([key=path head=topic-head] &(=(2 revision.head) ?=(~ catalog.head))))))
    ==
  =/  key=path  /(scot %ud n)
  =/  name=(unit name-head)
    (name:metadata ~ [%set [%cas 0] ~ [%content 0v42]])
  =/  topic=(unit topic-head)
    (topic:metadata ~ [%set [%cas 0] ~2100.1.1 [%test 0v42 1]] ~2026.1.1)
  $(n +(n), names (~(put by names) key (need (name:metadata name [%delete [%cas 1]]))), topics (~(put by topics) key (need (topic:metadata topic [%delete [%cas 1]] ~2026.1.1))))
::
++  test-cas-and-overwrite
  ;:  weld
    (expect-eq !>(`1) !>((allocate:metadata 0 [%cas 0])))
    (expect-eq !>(`(unit @ud)`~) !>((allocate:metadata 4 [%cas 3])))
    (expect-eq !>(`5) !>((allocate:metadata 4 [%cas 4])))
    (expect-eq !>(`5) !>((allocate:metadata 4 [%overwrite ~])))
  ==
::
++  test-name-delete-retains-revision
  =/  first=(unit name-head)
    (name:metadata ~ [%set [%cas 0] ~ [%content 0v42]])
  =/  deleted=(unit name-head)
    (name:metadata first [%delete [%cas 1]])
  =/  recreated=(unit name-head)
    (name:metadata deleted [%set [%cas 2] ~ [%content 0v43]])
  ;:  weld
    (expect-eq !>(`name-head`[2 ~ [%deleted ~]]) !>((need deleted)))
    (expect-eq !>(`name-head`[3 ~ [%content 0v43]]) !>((need recreated)))
    (expect-eq !>(`(unit name-head)`~) !>((name:metadata deleted [%delete [%cas 1]])))
  ==
::
++  test-name-expiry-does-not-reset-revision
  =/  expired=(unit name-head)
    `[9 `~2000.1.1 [%content 0v42]]
  ;:  weld
    (expect-eq !>(`(unit name-head)`~) !>((name:metadata expired [%set [%cas 0] ~ [%content 0v43]])))
    (expect-eq !>(`name-head`[10 ~ [%content 0v43]]) !>((need (name:metadata expired [%set [%cas 9] ~ [%content 0v43]]))))
  ==
::
++  test-topic-delete-horizon-and-recreate
  =/  first=(unit topic-head)
    (topic:metadata ~ [%set [%cas 0] ~2100.1.1 [%test 0v42 1]] ~2026.1.1)
  =/  deleted=(unit topic-head)
    (topic:metadata first [%delete [%cas 1]] ~2026.1.1)
  =/  recreated=(unit topic-head)
    (topic:metadata deleted [%set [%cas 2] ~2101.1.1 [%test 0v43 2]] ~2026.1.1)
  ;:  weld
    (expect-eq !>(`topic-head`[2 ~2100.1.1 ~]) !>((need deleted)))
    (expect-eq !>(`topic-head`[3 ~2101.1.1 `[%test 0v43 2]]) !>((need recreated)))
    (expect-eq !>(`(unit topic-head)`~) !>((topic:metadata deleted [%delete [%cas 1]] ~2026.1.1)))
  ==
::
++  test-delete-before-first-write
  ;:  weld
    (expect-eq !>(`name-head`[1 ~ [%deleted ~]]) !>((need (name:metadata ~ [%delete [%cas 0]]))))
    (expect-eq !>(`topic-head`[1 ~2027.1.1 ~]) !>((need (topic:metadata ~ [%delete [%cas 0]] ~2027.1.1))))
  ==
::
++  test-second-writer-must-read-or-overwrite
  =/  first=(unit name-head)
    (name:metadata ~ [%set [%cas 0] ~ [%content 0v42]])
  ;:  weld
    (expect-eq !>(`(unit name-head)`~) !>((name:metadata first [%set [%cas 0] ~ [%content 0v43]])))
    (expect-eq !>(`name-head`[2 ~ [%content 0v43]]) !>((need (name:metadata first [%set [%overwrite ~] ~ [%content 0v43]]))))
  ==
--
