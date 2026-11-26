::  explicit local opt-in; ordinary schemes retain their original wire limits.
|%
+$  budget
  $:  body-bytes=@ud
      evidence-bytes=@ud
      record-bytes=@ud
      response-bytes=@ud
  ==
+$  command  [scheme=@tas value=(unit budget)]
+$  resources
  $~  [67.108.864 16.777.216 134.217.728 268.435.456]
  $:  pending-bytes=@ud
      lookup-bytes=@ud
      results-bytes=@ud
      replica-bytes=@ud
  ==
--
