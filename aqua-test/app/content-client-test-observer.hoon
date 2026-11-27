::  In-pier completion observer for content-client Aqua tests.
::
/-  *content-routing, cra=content-routing-agent
/-  cd=content-discovery, cda=content-discovery-agent
/-  *content-client, *content-client-test
/-  bp=bounded-poke
/+  client=content-client-helpers, content=content-client, default-agent, dbug, verb
|%
::  observe the real wrapper's clay notification after it has been handled.
++  dependency-observer
  |=  wrapped=agent:gall
  ^-  agent:gall
  |_  =bowl:gall
  +*  this  .
      app   ~(. wrapped bowl)
  ++  on-init
    =^  cards  wrapped  on-init:app
    [cards this]
  ++  on-save  on-save:app
  ++  on-load
    |=  old=vase
    =^  cards  wrapped  (on-load:app old)
    [cards this]
  ++  on-poke
    |=  [=mark =vase]
    =^  cards  wrapped  (on-poke:app mark vase)
    [cards this]
  ++  on-watch
    |=  =path
    =^  cards  wrapped  (on-watch:app path)
    [cards this]
  ++  on-leave
    |=  =path
    =^  cards  wrapped  (on-leave:app path)
    [cards this]
  ++  on-peek  on-peek:app
  ++  on-agent
    |=  [=wire =sign:agent:gall]
    =^  cards  wrapped  (on-agent:app wire sign)
    [cards this]
  ++  on-arvo
    |=  [=wire =sign-arvo]
    =^  cards  wrapped  (on-arvo:app wire sign-arvo)
    ?.  =(wire /~/content-client/dependency)  [cards this]
    ?>  ?=([%clay %tire *] sign-arvo)
    ?.  ?=([%| %zest %kademlia *] p.sign-arvo)  [cards this]
    :_  this
    :_  cards
    :*  %pass  /dependency-observed  %arvo  %d  %flog  %text
        "{(trip dap.bowl)} dependency {(trip zest.p.p.sign-arvo)}"
    ==
  ++  on-fail
    |=  [=term =tang]
    =^  cards  wrapped  (on-fail:app term tang)
    [cards this]
  --
::
++  result-matches
  |=  [expected=content-client-expectation actual=content-client-result-1]
  ^-  ?
  ?-    -.expected
      %routing-count
    ?.  ?=(%replication-routing -.actual)  |
    ?.  ?=(%published -.value.actual)  |
    ?&  =(accepted.expected ~(wyt in accepted.value.value.actual))
        =(timed-out.expected ~(wyt in timed-out.value.value.actual))
        ?=(~ rejected.value.value.actual)
    ==
  ::
      %routing
    ?.  ?=(%replication-routing -.actual)  |
    ?.  ?=(%published -.value.actual)  |
    (gte ~(wyt in accepted.value.value.actual) min-accepted.expected)
  ::
      %discovery
    ?.  ?=(%replication-discovery -.actual)  |
    ?.  ?=(%advertised -.value.actual)  |
    ?&  =(revision.expected revision.actual)
        ?=(^ records.value.value.actual)
        %+  levy  ^-((list publication-result:cda) records.value.value.actual)
        |=  record=publication-result:cda
        (gte ~(wyt in accepted.record) min-accepted.expected)
    ==
  ::
      %discovery-count
    ?.  ?=(%replication-discovery -.actual)  |
    ?.  ?=(%advertised -.value.actual)  |
    ?&  =(revision.expected revision.actual)
        ?=([* ~] records.value.value.actual)
        %+  levy  ^-((list publication-result:cda) records.value.value.actual)
        |=  record=publication-result:cda
        ?&  =(accepted.expected ~(wyt in accepted.record))
            =(timed-out.expected ~(wyt in timed-out.record))
            ?=(~ rejected.record)
        ==
    ==
  ::
      %result
    =(value.expected actual)
  ::
      %failed
    ?.  ?=(%failed -.actual)  |
    =(reason.expected reason.actual)
  ::
      %get
    ?.  ?=(%get -.actual)  |
    =/  result=get-result  value.actual
    ?&  =(content.expected content.result)
        =(value.expected value.result)
    ==
  ::
      %get-source
    ?.  ?=(%get -.actual)  |
    ?&  =(content.expected content.value.actual)
        =(value.expected value.value.actual)
        =(`source.expected source.value.actual)
    ==
  ::
      %search
    ?.  ?=(%search -.actual)  |
    =/  result=browse-result:cda  value.value.actual
    =/  selected=topic-selection:cd  selection.result
    =/  children=(list @tas)
      (turn children.selected |=(child=child-selection:cd name.child))
    ?&  =(topic.expected topic.result)
        =(catalogs.expected (lent catalogs.selected))
        =(children.expected children)
        ?=(~ conflicts.selected)
    ==
  ::
      %catalog
    ?.  ?=(%search -.actual)  |
    =/  result=browse-result:cda  value.value.actual
    =/  selected=topic-selection:cd  selection.result
    ?.  ?=([* ~] catalogs.selected)  |
    ?&  =(topic.expected topic.result)
        =(catalog.expected catalog.body.i.catalogs.selected)
        ?=(~ conflicts.selected)
    ==
  ==
--
::
=|  expectations=(map content-client-id [expected=content-client-expectation committed=(unit @ud)])
%+  verb  |
%-  agent:dbug
%-  dependency-observer
%-  agent:content
|%
+$  state-v1  [%1 value=(map content-client-id [expected=content-client-expectation committed=(unit @ud)])]
+$  versioned-state
  $%  state-v1
  ==
--
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init  `this
++  on-save  !>(`state-v1`[%1 expectations])
++  on-load
  |=  old=vase
  =/  loaded  !<(versioned-state old)
  =/  version=state-v1
    ?-  -.loaded
      %1  loaded
    ==
  [~[[%pass /reloaded %arvo %d %flog %text "{(trip dap.bowl)} reloaded"]] this(expectations value.version)]
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card:agent:gall _this)
  ?>  =(src.bowl our.bowl)
  ?+    mark  (on-poke:def mark vase)
      %content-client-request-1
    [~[(request-1:client bowl /settings !<(content-client-request-1 vase))] this]
  ::
      %noun
    =/  command=content-client-observer-command
      ;;(content-client-observer-command q.vase)
    ?:  ?=(%page -.command)
      ::  inspect gall's published namespace once, after operation completion.
      ::  this is not the wrapper's retained-content map or an aqua host scry.
      =/  egg=egg-any:gall
        .^(egg-any:gall %gv /(scot %p our.bowl)/[dap.bowl]/(scot %da now.bowl)/$)
      ?>  ?=([%20 %live *] egg)
      =/  plot=plot:gall  (need (~(get of-farm:gall sky.+.egg) spur.command))
      ?>  ?~  expected.command
            &(=(fan.plot ~) =(bob.plot `1))
          =/  bound  (get:on-path:gall fan.plot 1)
          ?>  ?=([~ @ %& *] bound)
          =(u.expected.command p.q.u.bound)
      [~[[%pass /page-checked %arvo %d %flog %text "{(trip dap.bowl)} /page/{(scow %uv id.command)} checked"]] this]
    ?:  ?=(%delivery -.command)
      =/  summary=delivery-summary:bp
        .^  delivery-summary:bp  %gx
          /(scot %p our.bowl)/[agent.command]/(scot %da now.bowl)/delivery/noun
        ==
      ?>  =(active.command active.summary)
      ?>  =(queued.command queued-requests.summary)
      ?>  (lte active.summary peers.summary)
      ?>  (lte queued-responses.summary (mul 32 peers.summary))
      [~[[%pass /checked %arvo %d %flog %text "{(trip dap.bowl)} /delivery/{(scow %uv id.command)} checked"]] this]
    ?>  !(~(has by expectations) id.command)
    =.  expectations
      (~(put by expectations) id.command [expected.command ~])
    [~[(request-1:client bowl /operation/(scot %uv id.command) command.command)] this]
  ==
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ?.  ?=([%fact %content-client-result-1 *] sign)  (on-agent:def wire sign)
  ?>  ?=([%operation @ ~] wire)
  =/  id=@uv  (need (slaw %uv i.t.wire))
  =/  pending  (~(got by expectations) id)
  =/  expected=content-client-expectation  expected.pending
  =/  result=content-client-result-1  !<(content-client-result-1 q.cage.sign)
  ?:  ?=([?(%put %removed %committed) *] result)
    =/  revision=@ud
      ?:  ?=(%committed -.result)  revision.result
      ?:  ?=(%put -.result)  revision.result
      revision.result
    ?>  ?=(~ committed.pending)
    ?>  ?:  ?=(?(%routing %routing-count) -.expected)
          =(commit.expected result)
        ?>  ?=(?(%discovery %discovery-count) -.expected)
        &(?=(%committed -.result) =(revision.expected revision))
    `this(expectations (~(put by expectations) id [expected `revision]))
  ?>  ?:  ?=(?(%routing %routing-count %discovery %discovery-count) -.expected)
        ?&  ?=(^ committed.pending)
            ?=([?(%replication-routing %replication-discovery) *] result)
            =(u.committed.pending revision.result)
        ==
      ?=(~ committed.pending)
  ~|  [%content-client-test-result-mismatch expected result]
  ?>  (result-matches expected result)
  =.  expectations  (~(del by expectations) id)
  :_  this
  :-  [%pass /done %arvo %d %flog %text "{(trip dap.bowl)} {(spud wire)} complete"]
  ?^  expectations  ~
  ~[[%pass /idle %arvo %d %flog %text "{(trip dap.bowl)} all complete"]]
++  on-peek   on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
