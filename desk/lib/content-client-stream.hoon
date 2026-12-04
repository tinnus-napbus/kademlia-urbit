::  verified provider discovery overlaps one bounded remote fetch at a time.
/-  *content-client
|_  [state=content-client-state bowl=bowl:gall]
::
++  cancel
  |=  [id=@uv stream=provider-stream]
  ^-  card:agent:gall
  =/  command=command:ss:ms
    [dap.bowl /~/content-client/scheme/(scot %uv id)/(scot %uv lower.stream) [%cancel-stream ~]]
  [%pass /cancel/stream/(scot %uv id)/(scot %uv lower.stream) %agent [our.bowl %content-routing] %poke %scheme-record-command-1 !>(command)]
::
++  flight-cleanup
  |=  [id=@uv stream=provider-stream]
  ^-  (list content-client-effect)
  ?~  flight.stream  ~
  :~  [%pass /stream-scry/(scot %uv id)/(scot %uv lower.stream)/(scot %ud attempt.u.flight.stream) %arvo %a %yawn source.u.flight.stream]
      [%pass /stream-flight/(scot %uv id)/(scot %uv lower.stream)/(scot %ud attempt.u.flight.stream)/(scot %da deadline.u.flight.stream) %arvo %b %rest deadline.u.flight.stream]
  ==
::
++  close
  |=  [id=@uv stream=provider-stream result=content-client-result-1]
  ^-  content-client-action
  =.  active.state  (~(del by active.state) id)
  :_  state
  %+  weld  (flight-cleanup id stream)
  ^-  (list content-client-effect)
  :-  [%complete-1 id result]
  ?:  done.stream  ~
  :~  (cancel id stream)
      [%pass /stream-discovery/(scot %uv id)/(scot %uv lower.stream)/(scot %da deadline.stream) %arvo %b %rest deadline.stream]
  ==
::
++  pump
  |=  [id=@uv stream=provider-stream]
  ^-  content-client-action
  |-
  ?:  !=(~ flight.stream)  [~ state(active (~(put by active.state) id [%stream stream]))]
  ?:  (gte attempts.stream 16)
    (close id stream [%failed failure.stream])
  ?:  =(~ candidates.stream)
    ?:  done.stream  (close id stream [%failed failure.stream])
    [~ state(active (~(put by active.state) id [%stream stream]))]
  =/  candidate  (snag 0 candidates.stream)
  =.  stream  stream(candidates (slag 1 candidates.stream), queued-bytes (sub queued-bytes.stream bytes.candidate))
  =/  head  (~(get by heads.stream) publisher.candidate)
  ?:  ?|  ?=(~ head)
          conflict.u.head
          !=(revision.candidate revision.u.head)
          !=(fingerprint.candidate fingerprint.u.head)
          (gte now.bowl expires.candidate)
          (~(has in tried.stream) source.candidate)
      ==
    $(stream stream)
  =/  deadline=@da  (add now.bowl request-timeout.config.state)
  =.  stream
    stream(attempts +(attempts.stream), tried (~(put in tried.stream) source.candidate))
  =.  flight.stream  `[attempts.stream source.candidate deadline]
  =.  active.state  (~(put by active.state) id [%stream stream])
  :_  state
  :~  [%pass /stream-scry/(scot %uv id)/(scot %uv lower.stream)/(scot %ud attempts.stream) %keen %.n source.candidate]
      [%pass /stream-flight/(scot %uv id)/(scot %uv lower.stream)/(scot %ud attempts.stream)/(scot %da deadline) %arvo %b %wait deadline]
  ==
::
++  start
  |=  [id=@uv scheme=@tas content=digest avoided=(unit locator)]
  ^-  content-client-action
  =/  lower=@uv  (end 6 next-content.state)
  =.  next-content.state  (end 6 +(lower))
  =/  deadline=@da  (add now.bowl request-timeout.config.state)
  =/  tried=(set spar:ames)
    ?.  &(?=(^ avoided) ?=(%scry -.u.avoided))  ~
    (silt ~[spar.u.avoided])
  =.  active.state
    (~(put by active.state) id [%stream scheme content lower deadline | %provider-not-found ~ ~ 0 tried 0 ~])
  =/  command=command:ss:ms
    [dap.bowl /~/content-client/scheme/(scot %uv id)/(scot %uv lower) [%stream-providers scheme content]]
  :_  state
  :~  [%pass /lower/scheme/(scot %uv id)/(scot %uv lower) %agent [our.bowl %content-routing] %poke %scheme-record-command-1 !>(command)]
      [%pass /stream-discovery/(scot %uv id)/(scot %uv lower)/(scot %da deadline) %arvo %b %wait deadline]
  ==
::
++  update
  |=  notice=provider-update:ss:ms
  ^-  content-client-action
  ?.  ?=([%scheme @ @ ~] reply-path.notice)  [~ state]
  =/  id  (slaw %uv i.t.reply-path.notice)
  =/  lower  (slaw %uv i.t.t.reply-path.notice)
  ?~  id  [~ state]
  ?~  lower  [~ state]
  =/  op  (~(get by active.state) u.id)
  ?.  &(?=(^ op) ?=(%stream -.u.op))  [~ state]
  =/  stream  value.u.op
  ?:  |(done.stream !=(lower.stream u.lower))  [~ state]
  =/  body  provider.notice
  ?.  &(=(scheme.stream scheme.publisher.body) =(content.stream content.body))  [~ state]
  =/  old  (~(get by heads.stream) identifier.publisher.body)
  ?:  &(?=(~ old) (gte ~(wyt by heads.stream) 64))  [~ state]
  =/  fingerprint=@uvI  (shax (jam body))
  ?:  &(?=(^ old) (gth revision.u.old revision.body))  [~ state]
  ?:  &(?=(^ old) =(revision.u.old revision.body) =(fingerprint.u.old fingerprint))  [~ state]
  =.  heads.stream
    %+  ~(put by heads.stream)  identifier.publisher.body
    [revision.body fingerprint &(?=(^ old) =(revision.u.old revision.body))]
  ::  discard superseded/conflicted queued locations before admitting new ones.
  =.  candidates.stream
    %+  skim  candidates.stream
    |=  candidate=provider-candidate
    !=(publisher.candidate identifier.publisher.body)
  =.  queued-bytes.stream
    (roll candidates.stream |=([candidate=provider-candidate sum=@ud] (add bytes.candidate sum)))
  ?:  |(&(?=(^ old) =(revision.u.old revision.body)) (gte now.bowl expires.body) !?=(%serve -.status.body))
    (pump u.id stream)
  =.  failure.stream  ?:(=(%provider-not-found failure.stream) %unsupported-locator failure.stream)
  =/  locations  locations.status.body
  |-
  ?:  |(?=(~ locations) (gte (lent candidates.stream) 16))  (pump u.id stream)
  =/  loc  i.locations
  ?.  &(?=(%scry -.loc) =(ship.spar.loc identifier.publisher.body))  $(locations t.locations)
  ?:  |((~(has in tried.stream) spar.loc) (lien candidates.stream |=(candidate=provider-candidate =(source.candidate spar.loc))))
    $(locations t.locations)
  =/  bytes=@ud  (add 128 (met 3 (jam spar.loc)))
  ?:  (gth (add queued-bytes.stream bytes) 65.536)  $(locations t.locations)
  =.  stream
    stream(candidates (weld candidates.stream ~[[identifier.publisher.body revision.body fingerprint expires.body spar.loc bytes]]), queued-bytes (add queued-bytes.stream bytes))
  $(locations t.locations)
::
++  done
  |=  [id=@uv lower=@uv result=result:ss:ms]
  ^-  content-client-action
  =/  op  (~(get by active.state) id)
  ?.  &(?=(^ op) ?=(%stream -.u.op))  [~ state]
  =/  stream  value.u.op
  ?:  |(done.stream !=(lower lower.stream))  [~ state]
  =.  done.stream  &
  =?  failure.stream  &(?=(%done -.result) truncated.result)
    %dependency-failed
  =?  failure.stream  ?=(%failed -.result)
    ?+  reason.result  %dependency-failed
      %unsupported  %unsupported-scheme
      %unavailable  %dependency-unavailable
      %timeout      %request-timeout
      %busy         %busy
      %too-large    %too-large
    ==
  =/  next  (pump id stream)
  [[[%pass /stream-discovery/(scot %uv id)/(scot %uv lower)/(scot %da deadline.stream) %arvo %b %rest deadline.stream] cards.next] next.next]
::
++  retry
  |=  [id=@uv stream=provider-stream failure=content-client-failure]
  ^-  content-client-action
  =/  cleanup  (flight-cleanup id stream)
  =/  next  (pump id stream(flight ~, failure failure))
  [(weld cleanup cards.next) next.next]
::
++  arvo
  |=  [=wire =sign-arvo]
  ^-  content-client-action
  ?.  ?=([?(%stream-scry %stream-flight %stream-discovery) @ @ *] wire)  [~ state]
  =/  id  (slaw %uv i.t.wire)
  =/  lower  (slaw %uv i.t.t.wire)
  ?~  id  [~ state]
  ?~  lower  [~ state]
  =/  op  (~(get by active.state) u.id)
  ?.  &(?=(^ op) ?=(%stream -.u.op))  [~ state]
  =/  stream  value.u.op
  ?.  =(u.lower lower.stream)  [~ state]
  ?:  =(%stream-discovery i.wire)
    ?.  &(?=([%behn %wake *] sign-arvo) !done.stream =(t.t.t.wire /(scot %da deadline.stream)))  [~ state]
    =/  next  (pump u.id stream(done &, failure %request-timeout))
    [[(cancel u.id stream) cards.next] next.next]
  ?~  flight.stream  [~ state]
  =/  flight  u.flight.stream
  ?:  =(%stream-flight i.wire)
    ?.  &(?=([%behn %wake *] sign-arvo) =(t.t.t.wire /(scot %ud attempt.flight)/(scot %da deadline.flight)))  [~ state]
    (retry u.id stream %request-timeout)
  ?.  &(?=([%ames %sage *] sign-arvo) =(t.t.t.wire /(scot %ud attempt.flight)))  [~ state]
  =/  sage=sage:mess:ames  sage.sign-arvo
  ?.  =(p.sage source.flight)  [~ state]
  ?~  q.sage  (retry u.id stream %remote-scry-empty)
  =/  value=(cask)  q.sage
  =/  encoded=@  (jam value)
  ?:  (gth (met 3 encoded) max-content-bytes.config.state)  (retry u.id stream %remote-scry-too-large)
  ?.  =(content.stream (shax encoded))  (retry u.id stream %digest-mismatch)
  (close u.id stream [%get content.stream value `[%scry source.flight]])
--
