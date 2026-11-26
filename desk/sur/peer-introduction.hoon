::  transport evidence is independent of record-verification schemes.
/-  k=kademlia
|%
+$  protocol  @tas
+$  evidence  [protocol=protocol payload=@]
::  references index the response's evidence table, starting at zero.
+$  peer  [id=node-id:k introductions=(list @ud)]
+$  page  [peers=(list peer) evidence=(list evidence)]
+$  wire-evidence
  [protocol=protocol payload=$%([%raw bytes=@] [%jam value=*])]
+$  wire-page  [peers=(list peer) evidence=(list wire-evidence)]
+$  contact  [id=node-id:k evidence=(list evidence)]
+$  limits
  $:  max-peers=@ud
      max-evidence-bytes=@ud
      max-response-bytes=@ud
      max-attestations=@ud
  ==
::  adapter requests are local-only. callers are authenticated by gall.
+$  request
  $%  [%export id=@uv target=@p deadline=@da]
      [%introduce id=@uv target=@p evidence=evidence deadline=@da]
      [%cancel id=@uv]
  ==
+$  command  [recipient=@tas request=request]
+$  failure
  ?(%unsupported %missing %unverified %invalid %unresolved %timeout %busy %too-large %cancelled)
+$  result
  $%  [%exported value=evidence]
      [%ordinary ~]
      [%ready ~]
      [%failed reason=failure]
  ==
+$  reply  [id=@uv result=result]
--
