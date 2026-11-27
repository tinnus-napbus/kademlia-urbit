::  local integration fixture only; the proof scheme is deliberately forgeable.
/-  sc=scheme-coordinator
/+  fixture=scheme-test-verifier, default-agent
=/  hold=?  |
|%
+$  state-v1  [%1 value=?]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init  `this
++  on-save  !>(`state-v1`[%1 hold])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  `this(hold value.version)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?:  =(%noun mark)
    `this(hold !<(? vase))
  ?.  =(%scheme-verifier-request-1 mark)  (on-poke:def mark vase)
  =/  request=verifier-request:sc  !<(verifier-request:sc vase)
  ?:  hold  `this
  =/  response=verifier-result:sc
    [id.request generation.request (verify:fixture input.request)]
  =/  path=path  /scheme/verify/v1/(scot %uv id.request)/(scot %ud generation.request)
  [~[[%give %fact ~[path] %scheme-verifier-result-1 !>(response)]] this]
++  on-watch
  |=  =path
  ?>  =(src.bowl our.bowl)
  ?>  ?=([%scheme %verify %v1 @ @ ~] path)
  `this
++  on-leave  on-leave:def
++  on-peek   on-peek:def
++  on-agent  on-agent:def
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
