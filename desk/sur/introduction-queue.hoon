/-  pi=peer-introduction
|%
+$  waiter  [agent=@tas id=@uv]
+$  job
  $:  evidence=evidence:pi
      replacement=(unit evidence:pi)
      waiters=(map waiter @da)
  ==
+$  state
  $~  [0v1 ~ ~ ~]
  $:  next=@uv
      active=(unit [token=@uv target=@p])
      jobs=(map @p job)
      queued=(list @p)
  ==
+$  config
  [max-targets=@ud max-waiters=@ud max-bytes=@ud timeout=@dr]
+$  effect
  $%  [%start token=@uv target=@p evidence=evidence:pi deadline=@da]
      [%notify recipient=waiter result=result:pi]
  ==
+$  action  [state=state effects=(list effect)]
--
