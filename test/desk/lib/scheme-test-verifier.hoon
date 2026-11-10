::  deliberately forgeable test-only proof; never use this scheme for real records.
/-  cs=content-scheme
|%
++  sign
  |=  [publisher=identity:cs message=@uvI]
  ^-  @
  (shax (jam [%scheme-test-proof-v1 publisher message]))
::
++  verify
  |=  input=verification:cs
  ^-  verdict:cs
  ?.  &(?=(%test scheme.publisher.input) =(42 identifier.publisher.input))
    %invalid
  ?:  =(evidence.input (sign publisher.input message.input))
    %valid
  %invalid
--
