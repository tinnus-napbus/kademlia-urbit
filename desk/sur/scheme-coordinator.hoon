/-  cs=content-scheme, sv=scheme-verification, rb=record-budget, pool=shared-atoms
|%
+$  snapshot
  [revision=@ud registry=registry:cs]
+$  state
  $:  snapshot=snapshot
      verification=state:sv
      wake=(unit @da)
      budgets=(map scheme:cs budget:rb)
      max-evidence-bytes=$~(33.554.432 @ud)
      retained=state:pool
      charges=(map @uv charge:pool)
  ==
+$  request
  [recipient=@tas token=@uv deadline=@da input=verification:cs]
+$  result
  [token=@uv result=result:sv]
+$  verifier-request
  [id=request-id:sv generation=@ud deadline=@da input=verification:cs]
+$  verifier-result
  [id=request-id:sv generation=@ud verdict=verdict:cs]
--
