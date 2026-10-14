/-  *content-client
|_  value=content-client-progress
++  grad  %noun
++  grow
  |%
  ++  noun  value
  ++  json
    ^-  ^json
    =/  values=(map publication-id:pub publication-detail)
      ?-    -.value
          %publications  values.value
          %publication
        ?~  value.value  ~
        (~(put by *(map publication-id:pub publication-detail)) id.value u.value.value)
      ==
    %-  pairs:enjs:format
    :~  ['type' s+'publications']
        :-  'publications'
        :-  %a
        %+  turn  ~(tap by values)
        |=  [id=publication-id:pub detail=publication-detail]
        %-  pairs:enjs:format
        :~  ['id' s+(scot %uv id)]
            ['generation' s+(scot %ud generation.detail)]
            ['phase' s+(scot %tas phase.detail)]
            ['workflow' ?~(workflow.detail ~ s+(scot %tas phase.u.workflow.detail))]
            ['error' ?~(workflow.detail ~ ?~(failure.u.workflow.detail ~ s+(crip <u.failure.u.workflow.detail>)))]
            :-  'tasks'
            :-  %a
            %+  turn  ~(tap by tasks.detail)
            |=  [task-id=@ud task=publication-task-progress]
            %-  pairs:enjs:format
            :~  ['id' s+(scot %ud task-id)]
                ['generation' s+(scot %ud generation.task)]
                ['app' s+(scot %tas app.task)]
                ['role' s+(scot %tas role.task)]
                ['stage' s+(scot %tas stage.task)]
                :-  'resources'
                :-  %a
                %+  turn  ~(tap in resources.task)
                |=  resource=publication-resource:pub
                %-  pairs:enjs:format
                :~  ['kind' s+(scot %tas -.resource)]
                    ['label' s+(crip <resource>)]
                ==
                ['error' ?~(error.task ~ s+(crip <u.error.task>))]
                ['retryAt' ?~(retry-at.task ~ s+(scot %da u.retry-at.task))]
                ['expires' ?~(expires.task ~ s+(scot %da u.expires.task))]
            ==
        ==
    ==
  --
++  grab
  |%
  ++  noun  content-client-progress
  --
--
