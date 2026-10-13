::  expectations checked inside each virtual ship.
/-  cd=content-discovery, *content-client
|%
+$  content-client-expectation
  $%  [%publication publication=@uv generation=@ud stage=?(%replicated %unpublished %deleted)]
      [%conflict publication=@uv generation=@ud]
      [%get content=digest value=(cask)]
      [%get-source content=digest value=(cask) source=locator]
      [%failed reason=content-client-failure]
      [%search topic=topic-path:cd catalogs=@ud children=(list @tas)]
      [%catalog topic=topic-path:cd catalog=catalog-reference:cd]
  ==
+$  content-client-observer-command
  [%start id=content-client-id expected=content-client-expectation command=content-client-request]
--
