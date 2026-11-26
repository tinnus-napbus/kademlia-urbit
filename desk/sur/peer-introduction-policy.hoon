/-  pi=peer-introduction, cs=content-scheme
|%
+$  proofs  (map protocol:pi @)
+$  policy
  $~  [1 ~ ~ ~]
  $:  revision=@ud
      adapters=(map protocol:pi @tas)
      required=(map scheme:cs (set protocol:pi))
      seeds=(map scheme:cs (map @p proofs))
  ==
+$  command
  $%  [%adapter protocol=protocol:pi agent=(unit @tas)]
      [%require scheme=scheme:cs protocols=(set protocol:pi)]
      [%seed scheme=scheme:cs ship=@p evidence=(unit proofs)]
  ==
+$  error  ?(%invalid %unregistered %too-large)
+$  changed  $%([%ok value=policy] [%error reason=error])
+$  step  [protocol=protocol:pi agent=@tas evidence=(unit evidence:pi)]
+$  plan  $%([%ok steps=(list step)] [%failed reason=failure:pi])
--
