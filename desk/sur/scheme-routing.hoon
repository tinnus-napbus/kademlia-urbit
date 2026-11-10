/-  kad=kademlia, cs=content-scheme
|%
+$  overlay
  [epoch=@ud routing=table:kad]
+$  state
  $~  [1 ~]
  [next-epoch=@ud overlays=(map scheme:cs overlay)]
+$  query
  [scheme=scheme:cs epoch=(unit @ud) lookup=lookup:kad]
+$  refresh-candidate
  [scheme=scheme:cs bucket=bucket-ref:kad]
+$  refresh-plan
  [due=(unit refresh-candidate) future=(unit @da)]
--
