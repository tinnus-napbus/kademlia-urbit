::  expectations checked inside each virtual ship.
/-  cd=content-discovery, *content-client
|%
+$  content-client-expectation
  $%  [%publication publication=@uv generation=@ud stage=?(%replicated %unpublished %deleted)]
      [%get content=digest value=(cask)]
      [%failed reason=content-client-failure]
      [%search topic=topic-path:cd catalogs=@ud children=(list @tas)]
  ==
+$  content-client-observer-command
  [%start id=content-client-id expected=content-client-expectation command=content-client-request]
--
