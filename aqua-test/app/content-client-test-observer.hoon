::  In-pier completion observer for content-client Aqua tests.
::
/-  *content-routing, cra=content-routing-agent
/-  cd=content-discovery, cda=content-discovery-agent
/-  *content-client, *content-client-test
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
  |=  [expected=content-client-expectation actual=content-client-result]
  ^-  ?
  ?-    -.expected
      %publication
    ?.  ?=(%publication -.actual)  |
    ?&  =(publication.expected publication.value.actual)
        =(generation.expected generation.value.actual)
        =(stage.expected stage.value.actual)
        ?=(~ error.value.actual)
    ==
  ::
      %conflict
    ?.  ?=(%publication -.actual)  |
    ?&  =(publication.expected publication.value.actual)
        =(generation.expected generation.value.actual)
        =(%failed stage.value.actual)
        =(`%conflict error.value.actual)
    ==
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
=|  expectations=(map content-client-id [expected=content-client-expectation stages=(list publication-progress-stage)])
%+  verb  |
%-  agent:dbug
%-  dependency-observer
%-  agent:content
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
::
++  on-init  `this
++  on-save  !>(expectations)
++  on-load
  |=  old=vase
  `this(expectations !<(_expectations old))
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card:agent:gall _this)
  ?+    mark  (on-poke:def mark vase)
      %content-client-request
    ?>  =(src.bowl our.bowl)
    :_  this
    ~[(request:client bowl /settings !<(content-client-request vase))]
  ::
      %content-client-result
    =/  notice=content-client-notice  !<(content-client-notice vase)
    ?>  =(src.bowl our.bowl)
    ?>  ?=([%operation @ ~] reply-path.notice)
    =/  id=(unit @uv)  (slaw %uv i.t.reply-path.notice)
    ?~  id  (on-poke:def mark vase)
    =/  expected=(unit [expected=content-client-expectation stages=(list publication-progress-stage)])
      (~(get by expectations) u.id)
    ?~  expected  (on-poke:def mark vase)
    =?  expectations  ?=(%publication -.result.notice)
      =/  progress=publication-progress  value.result.notice
      ?>  ?:  ?=(%publication -.expected.u.expected)
            &(=(publication.progress publication.expected.u.expected) =(generation.progress generation.expected.u.expected))
          ?>  ?=(%conflict -.expected.u.expected)
          &(=(publication.progress publication.expected.u.expected) =(generation.progress generation.expected.u.expected))
      ?:  ?=(%failed stage.progress)
        ?>  ?=(%conflict -.expected.u.expected)
        expectations
      ?>  ?=(~ error.progress)
      ?:  ?=(?(%replicated %unpublished %deleted) stage.progress)
        expectations
      =/  prior=(list publication-progress-stage)  stages.u.expected
      ?>  ?-  stage.progress
            %accepted   ?=(~ prior)
            %committed  =(prior ~[%accepted])
            %handed-off  =(prior ~[%committed %accepted])
            *           |
          ==
      (~(put by expectations) u.id [expected.u.expected [stage.progress prior]])
    ?:  ?&  ?=(%publication -.result.notice)
            ?=(?(%accepted %committed %handed-off) stage.value.result.notice)
        ==
      `this
    ?>  (result-matches expected.u.expected result.notice)
    ?>  ?:  ?=(%conflict -.expected.u.expected)
          =(stages.u.expected ~[%accepted])
        ?.(?=(%publication -.result.notice) & =(stages.u.expected ~[%handed-off %committed %accepted]))
    =.  expectations  (~(del by expectations) u.id)
    :_  this
    :_  ~
    :*  %pass  /content-client-test-observer  %arvo  %d
        %flog  %text
        "{(trip dap.bowl)} {(spud reply-path.notice)} complete"
    ==
  ::
      %noun
    ?>  =(src.bowl our.bowl)
    =/  command=content-client-observer-command
      ;;(content-client-observer-command q.vase)
    =.  expectations
      (~(put by expectations) id.command [expected.command ~])
    =/  reply-path=path  /operation/(scot %uv id.command)
    [~[(request:client bowl reply-path command.command)] this]
  ==
::
++  on-peek   on-peek:def
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-agent
  |=  [=wire =sign:agent:gall]
  ?.  ?=([%fact *] sign)  (on-agent:def wire sign)
  ?.  =(%content-client-result p.cage.sign)  (on-agent:def wire sign)
  (on-poke %content-client-result !>(`content-client-notice`[wire !<(content-client-result q.cage.sign)]))
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
