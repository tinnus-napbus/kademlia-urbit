::  test-only verifier and callback assertions; proofs are deliberately forgeable.
/-  cs=content-scheme, sc=scheme-coordinator, ss=scheme-record-service, sr=scheme-record, ka=kademlia-agent
/+  default-agent, records=scheme-record, verifier=scheme-test-verifier
=>
|%
++  record
  |=  app=@tas
  ^-  record:sr
  =/  body=body:sr
    ?:  =(%content-routing app)
      [%pointer [%test 42] %example /page 1 ~ [%content 0v42]]
    [%catalog [%test 42] /example 1 ~2100.1.1 | [%gmi 0v42 1]]
  [body (sign:verifier [%test 42] (message:records body))]
--
=|  mode=?(%check %invalid %unavailable)
=|  pending=(map @uv [app=@tas expected=?(%stored %invalid %unavailable %found %empty)])
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init  `this(mode %check)
++  on-save  !>([mode pending])
++  on-load
  |=  old=vase
  =+  !<([mode=?(%check %invalid %unavailable) pending=_pending] old)
  `this(mode mode, pending pending)
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card:agent:gall _this)
  ?>  =(src.bowl our.bowl)
  ?+    mark  (on-poke:def mark vase)
      %scheme-verifier-request-1
    =/  request=verifier-request:sc  !<(verifier-request:sc vase)
    =/  result=verifier-result:sc
      [id.request generation.request ?:(?=(%check mode) (verify:verifier input.request) mode)]
    :_  this
    ~[[%give %fact ~[/scheme/verify/v1/(scot %uv id.request)/(scot %ud generation.request)] %scheme-verifier-result-1 !>(result)]]
  ::
      %scheme-record-reply-1
    =/  reply=reply:ss  !<(reply:ss vase)
    ?>  ?=([@ ~] reply-path.reply)
    =/  id=@uv  (slav %uv i.reply-path.reply)
    =/  expectation  (~(got by pending) id)
    ?>  ?=(%done -.result.reply)
    ?>  =(~ timed-out.result.reply)
    ?>  !truncated.result.reply
    ?>  ?-    expected.expectation
            %stored
          &((~(has in accepted.result.reply) ~wes) =(~ rejected.result.reply))
        ::
            %invalid
          =(`(unit failure:ss)`[%~ %invalid] (~(get by rejected.result.reply) ~wes))
        ::
            %unavailable
          =(`(unit failure:ss)`[%~ %unavailable] (~(get by rejected.result.reply) ~wes))
        ::
            %found
          &((~(has in accepted.result.reply) ~wes) =(~[(record app.expectation)] records.result.reply))
        ::
            %empty
          &((~(has in accepted.result.reply) ~wes) =(~ records.result.reply))
        ==
    =.  pending  (~(del by pending) id)
    [~[[%pass /report %arvo %d %flog %text "scheme-test {(scow %uv id)} complete"]] this]
  ::
      %noun
    =/  command
      ;;  $%  [%setup ~]
              [%mode value=?(%check %invalid %unavailable)]
              [%run id=@uv app=@tas publish=? expected=?(%stored %invalid %unavailable %found %empty)]
          ==
      q.vase
    ?:  ?=(%setup -.command)
      [~[[%pass /setup/register %agent [our.bowl %kademlia] %poke %scheme-registry-command-1 !>(`registry-command:cs`[%register %test dap.bowl])]] this]
    ?:  ?=(%mode -.command)
      [~[[%pass /report %arvo %d %flog %text "scheme-test mode {(trip value.command)}"]] this(mode value.command)]
    ?>  |(=(%content-routing app.command) =(%content-discovery app.command))
    ?>  !(~(has by pending) id.command)
    =.  pending  (~(put by pending) id.command [app.command expected.command])
    =/  request=command:ss
      :+  dap.bowl  /(scot %uv id.command)
      ?:  publish.command  [%publish (record app.command)]
      :-  %find
      ?:  =(%content-routing app.command)
        [%pointer [%test 42] %example ?:(=(%empty expected.command) /absent /page)]
      [%topic %test ?:(=(%empty expected.command) /absent /example)]
    [~[[%pass /request/(scot %uv id.command) %agent [our.bowl app.command] %poke %scheme-record-command-1 !>(request)]] this]
  ==
++  on-watch
  |=  =path
  ?>  =(src.bowl our.bowl)
  ?>  ?=([%scheme %verify %v1 @ @ ~] path)
  `this
++  on-leave
  |=  =path
  `this
++  on-agent
  |=  [=wire =sign:agent:gall]
  ?>  ?=(%poke-ack -.sign)
  ?>  ?=(~ p.sign)
  ?:  =(/setup/register wire)
    =/  command=registry-command:cs
      ?:  =(our.bowl ~wes)  [%join %test]
      [%set-seeds %test (~(put in *(set @p)) ~wes)]
    [~[[%pass /setup/overlay %agent [our.bowl %kademlia] %poke %scheme-registry-command-1 !>(command)]] this]
  ?:  =(/setup/overlay wire)
    [~[[%pass /setup/timeout %agent [our.bowl %kademlia] %poke %kademlia-command !>(`command:ka`[%set-request-timeout ~s20])]] this]
  ?:  =(/setup/timeout wire)
    [~[[%pass /report %arvo %d %flog %text "scheme-test ready"]] this]
  `this
++  on-peek  on-peek:def
++  on-arvo  on-arvo:def
++  on-fail  on-fail:def
--
