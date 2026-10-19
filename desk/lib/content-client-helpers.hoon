::  request cards consumed by agent:content-client.
/-  *content-client
|%
++  request-1
  |=  [=bowl:gall =wire request=content-client-request-1]
  ^-  card:agent:gall
  [%pass wire %agent [our.bowl dap.bowl] %poke %content-client-request-1 !>(request)]
::
++  get-content
  |=  content=digest
  ^-  content-client-request-1
  [%get [%content content]]
::
++  get-name
  |=  [publisher=@p namespace=@tas name=path]
  ^-  content-client-request-1
  [%get [%name publisher namespace name]]
::
++  search
  |=  topic=topic-path:cd
  ^-  content-client-request-1
  [%search topic]
--
