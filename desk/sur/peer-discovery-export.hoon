/-  pi=peer-introduction, ip=peer-introduction-policy, cs=content-scheme
|%
+$  contact  [id=@ux evidence=(list evidence:pi)]
+$  request
  [peer=@p id=@uv scheme=scheme:cs candidates=(list [id=@ux ship=@p]) deadline=@da]
+$  job
  $:  request=request
      adapters=(list [protocol=protocol:pi agent=@tas])
      todo=(list [protocol=protocol:pi agent=@tas])
      proofs=(list evidence:pi)
      contacts=(list contact)
      bytes=@ud
  ==
+$  response  [peer=@p id=@uv scheme=scheme:cs contacts=(list contact)]
+$  state
  $~  [0v1 ~]
  [next=@uv jobs=(map @uv job)]
+$  effect
  $%  [%export token=@uv agent=@tas protocol=protocol:pi ship=@p deadline=@da]
      [%release token=@uv agent=@tas protocol=protocol:pi]
      [%respond response=response]
  ==
+$  action  [state=state effects=(list effect)]
--
