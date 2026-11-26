::  client-only custom-scheme queries must use the remote joined replica.
/-  spider
/+  *ph-io
=,  strand=strand:spider
^-  thread:spider
|=  argument=vase
=/  m  (strand ,vase)
%+  (set-timeout ,vase)  ~m5
|^
;<  ~  bind:m  start-simple
;<  ~  bind:m  (init-ship ~bud &)
;<  ~  bind:m  (init-ship ~wes &)
;<  ~  bind:m  (configure ~bud)
;<  ~  bind:m  (configure ~wes)
;<  ~  bind:m  (send-hi ~bud ~wes)
;<  ~  bind:m  (run 0v1 %content-routing & %stored)
;<  ~  bind:m  (run 0v2 %content-routing | %found)
;<  ~  bind:m  (run 0v3 %content-discovery & %stored)
;<  ~  bind:m  (run 0v4 %content-discovery | %found)
;<  ~  bind:m  (run 0v5 %content-routing | %empty)
;<  ~  bind:m  (run 0v6 %content-discovery | %empty)
::  an explicit invalid verdict rejects replication, not previously stored data.
;<  ~  bind:m  (mode %invalid)
;<  ~  bind:m  (run 0v7 %content-routing & %invalid)
;<  ~  bind:m  (run 0v8 %content-discovery & %invalid)
::  temporary verifier outages likewise preserve approved replicas.
;<  ~  bind:m  (mode %unavailable)
;<  ~  bind:m  (run 0v9 %content-routing & %unavailable)
;<  ~  bind:m  (run 0va %content-discovery & %unavailable)
;<  ~  bind:m  (run 0vb %content-routing | %found)
;<  ~  bind:m  (run 0vc %content-discovery | %found)
::  a fresh generation must continue to work through real verifier watches.
;<  ~  bind:m  (mode %check)
;<  ~  bind:m  (configure ~wes)
;<  ~  bind:m  (run 0vd %content-routing & %stored)
;<  ~  bind:m  (run 0ve %content-discovery & %stored)
;<  ~  bind:m  (run 0vf %content-routing | %found)
;<  ~  bind:m  (run 0vg %content-discovery | %found)
::  build large evidence in the guest; never transport its host-side vase.
;<  ~  bind:m  (large ~bud)
;<  ~  bind:m  (large ~wes)
;<  ~  bind:m  (run 0vh %content-routing & %stored)
;<  ~  bind:m  (run 0vi %content-routing | %found)
;<  ~  bind:m  (run 0vj %content-discovery & %stored)
;<  ~  bind:m  (run 0vk %content-discovery | %found)
;<  ~  bind:m  end
(pure:m !>(~))
++  large
  |=  who=@p
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo who ":scheme-test-observer &noun [%large ~]")
  (wait-for-output who "scheme-test large ready")
++  configure
  |=  who=@p
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo who ":scheme-test-observer &noun [%setup ~]")
  (wait-for-output who "scheme-test ready")
++  mode
  |=  value=?(%check %invalid %unavailable)
  =/  m  (strand ,~)
  ;<  ~  bind:m  (dojo ~wes ":scheme-test-observer &noun [%mode %{(trip value)}]")
  (wait-for-output ~wes "scheme-test mode {(trip value)}")
++  run
  |=  [id=@uv app=@tas publish=? expected=@tas]
  =/  m  (strand ,~)
  ;<  ~  bind:m
    (dojo ~bud ":scheme-test-observer &noun [%run {(scow %uv id)} %{(trip app)} {<publish>} %{(trip expected)}]")
  (wait-for-output ~bud "scheme-test {(scow %uv id)} complete")
--
