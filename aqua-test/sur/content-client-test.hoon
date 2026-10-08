::  Typed expectations checked by the content-client Aqua observer.
::
/-  cd=content-discovery, *content-client
|%
+$  content-client-expectation
  $%  $:  %put
          content=digest
          min-accepted=@ud
          pointer=?
          pointer-revision=(unit @ud)
          topic=?
      ==
      $:  %pin
          content=digest
          min-accepted=@ud
          fetched=?
      ==
      [%unpin content=digest]
      [%get content=digest value=(cask)]
      $:  %search
          topic=topic-path:cd
          catalogs=@ud
          children=(list @tas)
      ==
  ==
+$  content-client-observer-command
  $:  %start
      id=content-client-id
      expected=content-client-expectation
      command=content-client-request
  ==
--
