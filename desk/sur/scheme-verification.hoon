/-  *content-scheme
|%
+$  request-id  @uv
+$  waiter  [agent=@tas token=@uv]
+$  result  ?(%valid %invalid %unavailable %busy)
+$  config
  [max-pending=@ud max-per-scheme=@ud max-waiters=@ud timeout=@dr]
+$  job
  $:  input=verification
      agent=@tas
      generation=@ud
      deadline=@da
      waiters=(set waiter)
  ==
+$  state
  $:  pending=(map request-id job)
      proofs=(map verification request-id)
      per-scheme=(map scheme @ud)
      count=@ud
      waiter-count=@ud
      next=request-id
  ==
+$  effect
  $%  [%dispatch id=request-id value=job]
      [%complete recipient=waiter result=result]
  ==
+$  action  [state=state effects=(list effect)]
--
