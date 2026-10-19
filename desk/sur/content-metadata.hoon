::  local metadata mutations allocate revisions, never accept a next revision.
/-  cr=content-routing, cd=content-discovery
|%
+$  write-policy
  $%  [%cas expected=@ud]
      [%overwrite ~]
  ==
+$  name-head
  [revision=@ud expires=(unit @da) target=target:cr]
+$  topic-head
  [revision=@ud expires=@da catalog=(unit catalog-reference:cd)]
+$  name-write
  $%  [%set policy=write-policy expires=(unit @da) target=target:cr]
      [%delete policy=write-policy]
  ==
+$  topic-write
  $%  [%set policy=write-policy expires=@da catalog=catalog-reference:cd]
      [%delete policy=write-policy]
  ==
--
