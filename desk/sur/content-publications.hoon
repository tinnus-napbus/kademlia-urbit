::  local publication intent and ownership, independent of gall transport.
/-  *content-routing, cd=content-discovery
|%
+$  publication-id  @uv
+$  publication-settings
  $:  lifetime=(unit @dr)
      name=(unit [namespace=@tas name=path lifetime=(unit @dr)])
      topic=(unit [topic=topic-path:cd format=@tas entries=@ud])
  ==
+$  publication-spec
  $:  content=digest
      settings=publication-settings
      expires=@da
      name-expires=(unit @da)
  ==
+$  publication-resource
  $%  [%provider content=digest]
      [%name namespace=@tas name=path]
      [%topic topic=topic-path:cd]
  ==
+$  publication-phase
  ?(%reserving %publishing %published %withdrawing %unpublished %deleted %conflict %expired)
+$  publication-removal  ?(%unpublish %delete)
+$  pending-publication
  [spec=publication-spec value=(cask) previous=publication-phase]
+$  publication
  $:  generation=@ud
      committed=(unit publication-spec)
      pending=(unit pending-publication)
      retained=(unit digest)
      phase=publication-phase
      removal=(unit publication-removal)
      inventory=(set publication-resource)
      horizons=(map publication-resource (unit @da))
  ==
+$  publication-value
  [value=(cask) references=(set publication-id)]
+$  publication-ledger
  $:  next=publication-id
      entries=(map publication-id publication)
      values=(map digest publication-value)
      abandoned=(map [publication-id @ud] (set publication-resource))
  ==
+$  publication-change-result
  $%  [%accepted id=publication-id generation=@ud]
      [%rejected reason=?(%invalid %too-large %unknown %stale %conflict)]
  ==
+$  publication-change
  $:  result=publication-change-result
      removed=(set digest)
      ledger=publication-ledger
  ==
--
