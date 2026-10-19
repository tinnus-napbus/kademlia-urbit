::  request cards consumed by agent:content-client.
/-  *content-client
|%
++  request-1
  |=  [=bowl:gall =wire request=content-client-request-1]
  ^-  card:agent:gall
  [%pass wire %agent [our.bowl dap.bowl] %poke %content-client-request-1 !>(request)]
::
++  request
  |=  [=bowl:gall =wire request=content-client-request]
  ^-  card:agent:gall
  [%pass wire %agent [our.bowl dap.bowl] %poke %content-client-request !>(request)]
::
++  create
  |=  [value=(cask) options=publication-settings:pub]
  ^-  content-client-request
  [%create value options]
::
++  update
  |=  [publication=publication-id:pub value=(cask) options=publication-settings:pub]
  ^-  content-client-request
  [%update publication value options]
::
++  remove
  |=  [publication=publication-id:pub mode=publication-removal:pub]
  ^-  content-client-request
  [%remove publication mode]
::
++  unnamed
  ^-  publication-settings:pub
  [~ ~ ~]
::
++  with-name
  |=  [namespace=@tas name=path lifetime=(unit @dr)]
  ^-  publication-settings:pub
  [~ `[namespace name lifetime] ~]
::
++  with-topic
  |=  [topic=topic-path:cd format=@tas entries=@ud]
  ^-  publication-settings:pub
  [~ ~ `[topic format entries]]
::
++  get-content
  |=  content=digest
  ^-  content-client-request
  [%get [%content content]]
::
++  get-name
  |=  [publisher=@p namespace=@tas name=path]
  ^-  content-client-request
  [%get [%name publisher namespace name]]
::
++  search
  |=  topic=topic-path:cd
  ^-  content-client-request
  [%search topic]
--
