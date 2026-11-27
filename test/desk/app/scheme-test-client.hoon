::  local integration fixture for real gall facts and callback delivery.
/-  sc=scheme-coordinator, sv=scheme-verification, ss=scheme-record-service, sr=scheme-record
/+  default-agent, record=scheme-record, fixture=scheme-test-verifier
=|  results=(map @uv result:sv)
=|  snapshot=(unit snapshot:sc)
=|  records=(map path result:ss)
|%
+$  state-v1  [%1 value=[(map @uv result:sv) (unit snapshot:sc) (map path result:ss)]]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init
  [~[[%pass /registry %agent [our.bowl %kademlia] %watch /schemes/v1]] this]
++  on-save  !>(`state-v1`[%1 [results snapshot records]])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  =+  saved=value.version
  on-init(results -.saved, snapshot +<.saved, records +>.saved)
++  on-poke
  |=  [=mark =vase]
  ?>  =(src.bowl our.bowl)
  ?:  =(%scheme-record-reply-1 mark)
    =/  reply=reply:ss  !<(reply:ss vase)
    `this(records (~(put by records) reply-path.reply result.reply))
  ?:  =(%noun mark)
    =/  command=[family=?(%routing %discovery) action=?(%publish %find)]
      ;;([family=?(%routing %discovery) action=?(%publish %find)] !<(* vase))
    =/  body=body:sr
      ?:  =(%routing family.command)
        [%pointer [%test 42] %scheme-test /item 1 ~ [%content 0v42]]
      [%catalog [%test 42] /scheme-test 1 (add now.bowl ~h1) | [%gmi 0v42 1]]
    =/  request=command:ss
      :*  dap.bowl  /[family.command]/[action.command]
          ?:  =(%publish action.command)
            [%publish body (sign:fixture [%test 42] (message:record body))]
          [%find ?:(=(%routing family.command) [%pointer [%test 42] %scheme-test /item] [%topic %test /scheme-test])]
      ==
    =/  target=@tas  ?:(=(%routing family.command) %content-routing %content-discovery)
    [~[[%pass /request %agent [our.bowl target] %poke %scheme-record-command-1 !>(request)]] this]
  ?.  =(%scheme-verification-result-1 mark)  (on-poke:def mark vase)
  =/  response=result:sc  !<(result:sc vase)
  `this(results (~(put by results) token.response result.response))
++  on-agent
  |=  [=wire =sign:agent:gall]
  ?:  =(/request wire)  `this
  ?.  =(/registry wire)  (on-agent:def wire sign)
  ?:  ?=([%fact %scheme-registry-1 *] sign)
    `this(snapshot `!<(snapshot:sc q.cage.sign))
  `this
++  on-peek
  |=  =path
  ?.  =(src.bowl our.bowl)  ~
  ?:  =(/x/results path)  ``noun+!>(results)
  ?:  =(/x/records path)  ``noun+!>(records)
  ?:  =(/x/registry path)  ``noun+!>(snapshot)
  (on-peek:def path)
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
