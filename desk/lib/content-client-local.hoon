::  independent local writes; gall persists sent pokes, not mutation retries.
/-  *content-client
/+  cr=content-routing, cd=content-discovery
|_  [state=content-client-state bowl=bowl:gall]
++  send
  |=  id=@uv
  ^-  content-client-action
  =/  op=local-operation  (~(got by local-operations.state) id)
  =.  local-operations.state
    (~(put by local-operations.state) id op(stage %sent))
  =/  reply-path=path  /~/content-client/local/(scot %uv id)
  =/  payload=[app=@tas cage=cage]
    ?-    -.call.op
        %routing
      [%content-routing %content-routing-local-1 !>(`local-command:cra`[reply-path request.call.op])]
    ::
        %discovery
      [%content-discovery %content-discovery-local-1 !>(`local-command:cda`[reply-path request.call.op])]
    ==
  [~[[%pass /local/(scot %uv id) %agent [our.bowl app.payload] %poke cage.payload]] state]
::
++  enqueue
  |=  [id=@uv call=local-call content=(unit digest)]
  ^-  content-client-action
  =.  local-operations.state
    (~(put by local-operations.state) id [call content %queued ~])
  ?~  content  (send id)
  ?:  (~(has by local-busy.state) u.content)
    =/  queue=(qeu @uv)  (~(gut by local-queues.state) [u.content *(qeu @uv)])
    [~ state(local-queues (~(put by local-queues.state) u.content (~(put to queue) id)))]
  =.  local-busy.state  (~(put by local-busy.state) u.content id)
  (send id)
::
::  release the digest gate at local commit/failure, not at replication completion.
++  release
  |=  [id=@uv content=(unit digest)]
  ^-  content-client-action
  ?~  content  [~ state]
  ?.  =(`id (~(get by local-busy.state) u.content))  [~ state]
  =.  local-busy.state  (~(del by local-busy.state) u.content)
  =/  queue=(qeu @uv)  (~(gut by local-queues.state) [u.content *(qeu @uv)])
  ?~  queue  [~ state]
  =/  item=[next=@uv remaining=(qeu @uv)]  ~(get to queue)
  =.  local-queues.state
    ?~  remaining.item  (~(del by local-queues.state) u.content)
    (~(put by local-queues.state) u.content remaining.item)
  =.  local-busy.state  (~(put by local-busy.state) u.content next.item)
  (send next.item)
::
++  terminal
  |=  [id=@uv result=content-client-result-1]
  ^-  content-client-action
  =/  op=(unit local-operation)  (~(get by local-operations.state) id)
  ?~  op  [~ state]
  =.  local-operations.state  (~(del by local-operations.state) id)
  =^  cards  state  (release id content.u.op)
  [[[%complete-1 id result] cards] state]
::
++  nack
  |=  id=@uv
  ^-  content-client-action
  =/  op=(unit local-operation)  (~(get by local-operations.state) id)
  ?~  op  [~ state]
  ?.  =(%sent stage.u.op)  [~ state]
  (terminal id [%failed %dependency-failed])
::
++  committed
  |=  [id=@uv revision=@ud]
  ^-  content-client-action
  =/  op=(unit local-operation)  (~(get by local-operations.state) id)
  ?~  op  [~ state]
  ?.  =(%sent stage.u.op)  [~ state]
  =/  result=content-client-result-1
    ?~  content.u.op  [%committed revision]
    ?>  ?=(%routing -.call.u.op)
    ?:  ?=(%claim -.request.call.u.op)  [%put u.content.u.op revision]
    [%removed u.content.u.op revision]
  =.  local-operations.state
    (~(put by local-operations.state) id u.op(stage %committed))
  =/  released=content-client-action  (release id content.u.op)
  =.  state  next.released
  ?~  early.u.op  [[[%notify-1 id result] cards.released] state]
  =/  done=content-client-action  (terminal id u.early.u.op)
  [[[%notify-1 id result] (weld cards.done cards.released)] next.done]
::
++  replicated
  |=  [id=@uv result=content-client-result-1]
  ^-  content-client-action
  =/  op=(unit local-operation)  (~(get by local-operations.state) id)
  ?~  op  [~ state]
  ?:  =(%committed stage.u.op)  (terminal id result)
  ?.  =(%sent stage.u.op)  [~ state]
  [~ state(local-operations (~(put by local-operations.state) id u.op(early `result)))]
::
++  routing
  |=  [id=@uv result=local-result:cra]
  ^-  content-client-action
  =/  op=(unit local-operation)  (~(get by local-operations.state) id)
  ?~  op  [~ state]
  ?.  ?=(%routing -.call.u.op)  [~ state]
  ?-    -.result
      %name
    (terminal id [%name value.result])
  ::
      %revision-conflict
    (terminal id [%revision-conflict current.result])
  ::
      %committed
    (committed id revision.result)
  ::
      %replication
    (replicated id [%replication-routing revision.result value.result])
  ==
::
++  discovery
  |=  [id=@uv result=local-result:cda]
  ^-  content-client-action
  =/  op=(unit local-operation)  (~(get by local-operations.state) id)
  ?~  op  [~ state]
  ?.  ?=(%discovery -.call.u.op)  [~ state]
  ?-    -.result
      %topic
    (terminal id [%topic value.result])
  ::
      %revision-conflict
    (terminal id [%revision-conflict current.result])
  ::
      %committed
    (committed id revision.result)
  ::
      %replication
    (replicated id [%replication-discovery revision.result value.result])
  ==
::
++  begin
  |=  [id=@uv request=content-client-request-1]
  ^-  content-client-action
  ?>  !(~(has by local-operations.state) id)
  ?+    -.request  [~[[%complete-1 id [%failed %invalid]]] state]
      %put
    =/  encoded=@  (jam value.request)
    ?.  (lte (met 3 encoded) max-content-bytes.config.state)
      [~[[%complete-1 id [%failed %too-large]]] state]
    =/  lifetime=@dr  ?~(lifetime.request publication-lifetime.config.state u.lifetime.request)
    ?.  (gth lifetime 0)  [~[[%complete-1 id [%failed %invalid]]] state]
    =/  expires=@da  (add now.bowl lifetime)
    =/  content=digest  (shax encoded)
    =/  existing=(unit local-content)  (~(get by local-content.state) content)
    =/  page=published-page
      ?^  existing  page.u.existing
      :_  [%scry our.bowl /g/x/1/[dap.bowl]//1/~/content-client/v1/content/(scot %uv content)/(scot %uv id)]
      /~/content-client/v1/content/(scot %uv content)/(scot %uv id)
    =.  local-content.state
      (~(put by local-content.state) content [value.request expires page])
    =^  cards  state
      (enqueue id [%routing [%claim content expires ~[locator.page]]] `content)
    ?^  existing  [cards state]
    [[[%pass /publish %grow spur.page value.request] cards] state]
  ::
      %remove
    ?.  (digest-valid:cr content.request)
      [~[[%complete-1 id [%failed %invalid]]] state]
    =/  existing=(unit local-content)  (~(get by local-content.state) content.request)
    =.  local-content.state  (~(del by local-content.state) content.request)
    =^  cards  state
      (enqueue id [%routing [%release content.request]] `content.request)
    ?~  existing  [cards state]
    :_  state
    :*  [%pass /delete %tomb [%ud 1] spur.page.u.existing]
        [%pass /delete %cull [%ud 1] spur.page.u.existing]
        cards
    ==
  ::
      %set-name
    (enqueue id [%routing [%write-name namespace.request name.request [%set policy.request expires.request target.request]]] ~)
  ::
      %delete-name
    (enqueue id [%routing [%write-name namespace.request name.request [%delete policy.request]]] ~)
  ::
      %read-name
    (enqueue id [%routing [%read-name namespace.request name.request]] ~)
  ::
      %set-topic
    =/  lifetime=@dr  ?~(lifetime.request publication-lifetime.config.state u.lifetime.request)
    ?.  (gth lifetime 0)  [~[[%complete-1 id [%failed %invalid]]] state]
    (enqueue id [%discovery [%write-topic topic.request [%set policy.request (add now.bowl lifetime) catalog.request]]] ~)
  ::
      %delete-topic
    (enqueue id [%discovery [%write-topic topic.request [%delete policy.request]]] ~)
  ::
      %read-topic
    (enqueue id [%discovery [%read-topic topic.request]] ~)
  ==
--
