/-  cs=content-scheme, sv=scheme-verification
|%
+$  snapshot
  [revision=@ud registry=registry:cs]
+$  state
  [snapshot=snapshot verification=state:sv wake=(unit @da)]
+$  request
  [recipient=@tas token=@uv deadline=@da input=verification:cs]
+$  result
  [token=@uv result=result:sv]
+$  verifier-request
  [id=request-id:sv generation=@ud deadline=@da input=verification:cs]
+$  verifier-result
  [id=request-id:sv generation=@ud verdict=verdict:cs]
--
