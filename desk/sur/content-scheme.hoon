::  scheme identities and local registry policy, independent of routing ids.
|%
+$  scheme  @tas
+$  identity  [scheme=scheme identifier=@]
+$  registration
  $:  generation=@ud
      verifier=(unit @tas)
      joined=?
      seeds=(set @p)
  ==
+$  registry
  [generation=@ud entries=(map scheme registration)]
+$  registry-command
  $%  [%register scheme=scheme verifier=@tas]
      [%unregister scheme=scheme]
      [%join scheme=scheme]
      [%leave scheme=scheme]
      [%set-seeds scheme=scheme seeds=(set @p)]
  ==
+$  registry-error  ?(%invalid %reserved %unregistered)
+$  registry-result
  $%  [%ok value=registry]
      [%error reason=registry-error]
  ==
+$  recheck-scope  $%([%all ~] [%publisher identifier=@])
+$  recheck-mode  ?(%normal %quarantine)
+$  recheck-request  [scheme=scheme scope=recheck-scope mode=recheck-mode]
+$  quarantine  (map [scheme=scheme scope=recheck-scope] @uv)
+$  verification
  [publisher=identity message=@uvI evidence=*]
+$  verdict  ?(%valid %invalid %unavailable)
--
