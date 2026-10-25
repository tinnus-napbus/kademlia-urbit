::  expectations checked inside each virtual ship.
/-  cd=content-discovery, *content-client
|%
+$  content-client-expectation
  $%  [%routing commit=content-client-result-1 min-accepted=@ud]
      [%routing-count commit=content-client-result-1 accepted=@ud timed-out=@ud]
      [%discovery revision=@ud min-accepted=@ud]
      [%discovery-count revision=@ud accepted=@ud timed-out=@ud]
      [%result value=content-client-result-1]
      [%get content=digest value=(cask)]
      [%get-source content=digest value=(cask) source=locator]
      [%failed reason=content-client-failure]
      [%search topic=topic-path:cd catalogs=@ud children=(list @tas)]
      [%catalog topic=topic-path:cd catalog=catalog-reference:cd]
  ==
+$  content-client-observer-command
  $%  [%start id=content-client-id expected=content-client-expectation command=content-client-request-1]
      [%delivery id=@uv agent=@tas active=@ud queued=@ud]
      [%page id=@uv spur=path expected=(unit (cask))]
  ==
--
