::  scheme-aware signed records. evidence is interpreted only by the verifier.
/-  cs=content-scheme, cr=content-routing, cd=content-discovery
|%
+$  pointer-body
  $:  publisher=identity:cs
      namespace=@tas
      name=path
      revision=@ud
      expires=(unit @da)
      target=target:cr
  ==
+$  provider-body
  $:  publisher=identity:cs
      content=digest:cr
      revision=@ud
      expires=@da
      status=provider-status:cr
  ==
+$  catalog-body
  $:  publisher=identity:cs
      topic=topic-path:cd
      revision=@ud
      expires=@da
      withdrawn=?
      catalog=catalog-reference:cd
  ==
+$  edge-body
  $:  publisher=identity:cs
      parent=topic-path:cd
      child=@tas
      source=topic-path:cd
      revision=@ud
      expires=@da
      withdrawn=?
      catalog=catalog-reference:cd
  ==
+$  body
  $%  [%pointer value=pointer-body]
      [%provider value=provider-body]
      [%catalog value=catalog-body]
      [%edge value=edge-body]
  ==
+$  record  [body=body evidence=*]
--
