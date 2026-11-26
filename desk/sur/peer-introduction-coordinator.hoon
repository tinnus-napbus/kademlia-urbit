/-  ip=peer-introduction-policy, pi=peer-introduction, cs=content-scheme
|%
+$  recipient  [agent=@tas token=@uv]
+$  request
  [recipient=recipient scheme=scheme:cs target=@p evidence=(list evidence:pi) deadline=@da]
+$  job
  $:  recipient=recipient
      target=@p
      deadline=@da
      steps=(list step:ip)
      phase=?(%export %introduce)
  ==
+$  state
  $~  [*policy:ip ~ 0v1 ~]
  [policy=policy:ip pending=(map @uv job) next=@uv wake=(unit @da)]
+$  reply  [token=@uv result=result:pi]
--
