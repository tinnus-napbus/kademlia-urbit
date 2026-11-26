/-  cs=content-scheme, sr=scheme-record, cr=content-routing, cd=content-discovery
/-  rb=record-budget
|%
+$  expectation
  $%  [%pointer publisher=identity:cs namespace=@tas name=path]
      [%providers scheme=scheme:cs content=digest:cr]
      [%topic scheme=scheme:cs topic=topic-path:cd]
      [%key scheme=scheme:cs key=@ux family=?(%routing %discovery)]
  ==
+$  purpose  ?(%replica %lookup %origin)
+$  measured
  [value=record:sr bytes=@ud fingerprint=digest:cr]
+$  rejection
  ?(%invalid %wrong-context %expired %too-large %unsupported %not-joined %unavailable %busy %timeout)
+$  outcome
  $%  [%approved value=record:sr fingerprint=digest:cr]
      [%rejected reason=rejection]
  ==
+$  job
  $:  token=@uv
      expected=expectation
      purpose=purpose
      deadline=@da
      record=measured
  ==
+$  state
  $~  [0v1 ~ ~ ~ 0]
  $:  next=@uv
      pending=(map @uv job)
      owners=(map @uv @uv)
      per-scheme=(map scheme:cs @ud)
      count=@ud
  ==
+$  config
  [max-pending=@ud max-per-scheme=@ud max-record-bytes=@ud timeout=@dr budgets=(map scheme:cs budget:rb)]
+$  effect
  $%  [%verify id=@uv deadline=@da input=verification:cs]
      [%complete token=@uv result=outcome]
  ==
+$  action  [state=state effects=(list effect)]
--
