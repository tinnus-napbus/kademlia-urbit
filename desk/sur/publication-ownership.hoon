::  cooperative ship-local ownership, independent of network record revisions.
|%
+$  publication-owner  [app=@tas publication=@uv]
+$  publication-intent  [owner=publication-owner generation=@ud]
+$  ownership-slot  *
+$  ownership-error  ?(%conflict %superseded)
+$  ownership-state
  $:  epochs=(map publication-owner @ud)
      slots=(map ownership-slot publication-intent)
      released=(map [ownership-slot publication-owner] @ud)
  ==
+$  ownership-result
  [error=(unit ownership-error) state=ownership-state]
+$  ownership-action
  $%  [%reserve slots=(set ownership-slot)]
      [%release slot=ownership-slot]
  ==
+$  ownership-command
  [intent=publication-intent reply-path=path action=ownership-action]
+$  ownership-notice
  [reply-path=path intent=publication-intent error=(unit ownership-error)]
--
