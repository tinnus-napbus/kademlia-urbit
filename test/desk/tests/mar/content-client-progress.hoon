/-  *content-client
/+  *test
/=  progress-mark  /mar/content-client/progress-1
|%
++  test-empty-json
  =/  actual  json:grow:progress-mark(value [%publications ~])
  =/  expected=json
    (pairs:enjs:format ~[['type' s+'publications'] ['publications' a+~]])
  (expect-eq !>(expected) !>(actual))
::
++  test-single-and-aggregate-json
  =/  detail=publication-detail
    %*  .  *publication-detail
      generation  9
      phase  %withdrawing
      tasks
        %-  malt
        :~  :-  1
            ^-  publication-task-progress
            :*  9  %content-routing  %release
                (silt ~[`publication-resource:pub`[%name %gemtext /index]])
                %queued  `%invalid  `~2026.10.14  ~
            ==
        ==
    ==
  =/  one  json:grow:progress-mark(value [%publication 0v1 `detail])
  =/  all  json:grow:progress-mark(value [%publications (~(put by *(map publication-id:pub publication-detail)) 0v1 detail)])
  ?>  ?=([%o *] all)
  =/  entries  (~(got by p.all) 'publications')
  ?>  ?=([%a *] entries)
  ?>  ?=(^ p.entries)
  =/  entry  i.p.entries
  ?>  ?=([%o *] entry)
  =/  tasks  (~(got by p.entry) 'tasks')
  ?>  ?=([%a *] tasks)
  ?>  ?=(^ p.tasks)
  =/  task  i.p.tasks
  ?>  ?=([%o *] task)
  ;:  weld
    (expect-eq !>(`json`one) !>(`json`all))
    (expect-eq !>(`json`s+(scot %da ~2026.10.14)) !>((~(got by p.task) 'retryAt')))
    (expect-eq !>(`json`s+'release') !>((~(got by p.task) 'role')))
    (expect-eq !>(`json`s+'queued') !>((~(got by p.task) 'stage')))
  ==
--
