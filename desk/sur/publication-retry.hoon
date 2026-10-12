/-  *publication-ownership
|%
+$  publication-retry
  $:  intent=publication-intent
      slot=ownership-slot
      reply-path=path
      expires=(unit @da)
      delay=@dr
      due=(unit @da)
  ==
+$  publication-retries
  [jobs=(map @uv publication-retry) wake=(unit @da)]
--
