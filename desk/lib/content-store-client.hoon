::  request cards consumed by agent:content-store.
::
/-  *content-store
|%
::  the wrapper consumes this card before it reaches gall.
++  request
  |=  [=bowl:gall =wire request=content-store-request]
  ^-  card:agent:gall
  :*  %pass  wire
      %agent  [our.bowl dap.bowl]
      %poke  %content-store-request  !>(request)
  ==
::
++  put
  |=  $:  value=(cask)
          options=publication-options
          lifetime=(unit @dr)
      ==
  ^-  content-store-request
  [%put value options lifetime]
::  Retrieve immutable content if necessary and advertise a local provider.
++  pin
  |=  [content=digest lifetime=(unit @dr)]
  ^-  content-store-request
  [%pin content lifetime]
::  stop retaining pin intent, without withdrawing another app's claim.
++  unpin
  |=  content=digest
  ^-  content-store-request
  [%unpin content]
::  Delete a mutable name with a permanent, higher-revision tombstone.
++  delete-name
  |=  [namespace=@tas name=path]
  ^-  content-store-request
  [%delete-name namespace name]
::  Publish only by immutable digest.
++  unnamed
  ^-  publication-options
  [~ ~]
::  Also publish a mutable, publisher-scoped name.
++  with-name
  |=  [namespace=@tas name=path lifetime=(unit @dr)]
  ^-  publication-options
  [`[namespace name [%auto ~] lifetime] ~]
::  Publish a mutable name at an explicit revision for import or recovery.
++  with-name-at
  |=  [namespace=@tas name=path revision=@ud lifetime=(unit @dr)]
  ^-  publication-options
  [`[namespace name [%set revision] lifetime] ~]
::  publish only if the ship-wide name counter has the expected revision.
++  with-name-cas
  |=  $:  namespace=@tas
          name=path
          expected=@ud
          revision=@ud
          lifetime=(unit @dr)
      ==
  ^-  publication-options
  [`[namespace name [%cas expected revision] lifetime] ~]
::  Also advertise the value as a catalog at a topic.
++  with-topic
  |=  [topic=topic-path:cd format=@tas entries=@ud revision=@ud]
  ^-  publication-options
  [~ `[topic format entries revision]]
::  Publish both a mutable name and a topic advertisement.
++  with-name-and-topic
  |=  [name=named-publication topic=topic-publication]
  ^-  publication-options
  [`name `topic]
::
++  get-content
  |=  content=digest
  ^-  content-store-request
  [%get [%content content]]
::
++  get-name
  |=  [publisher=@p namespace=@tas name=path]
  ^-  content-store-request
  [%get [%name publisher namespace name]]
::
++  search
  |=  topic=topic-path:cd
  ^-  content-store-request
  [%search topic]
--
