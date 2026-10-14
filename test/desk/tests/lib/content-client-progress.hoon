/-  *content-client
/+  progress=content-client-progress, engine=content-client-engine, *test
|%
++  fixture
  ^-  content-client-state
  =/  state=content-client-state  initial:engine
  =/  id=@ud  1
  =/  statuses=(list ?(%queued %sent %accepted %done %conflict %failed %expired))
    ~[%queued %sent %accepted %done %conflict %failed %expired]
  |-
  ?:  =(id 22)  state
  =/  publication=@uv  +((mod id 3))
  =.  entries.ledger.state
    (~(put by entries.ledger.state) publication %*(. *publication:pub generation `@ud`publication, retained [~ `digest`publication]))
  =.  sessions.state
    (~(put by sessions.state) publication [`@ud`publication ~ %apply | `%invalid])
  =/  task=publication-task
    %*  .  *publication-task
      publication  publication
      generation  id
      status  (snag (mod id 7) statuses)
      call  [%control [%reserve (silt ~[`publication-resource:pub`[%name %example /example]])]]
      error  `%invalid
      due  `~2026.10.14
    ==
  $(id +(id), state state(tasks (~(put by tasks.state) id task)))
::
++  test-selected-matches-bulk
  =/  state  fixture
  =/  full  (snapshot:progress state)
  %-  zing
  %+  turn  ~[0v1 0v2 0v3 0v99]
  |=  id=@uv
  =/  expected=(map @uv publication-detail)
    =/  entry  (~(get by full) id)
    ?~  entry  ~
    (~(put by *(map @uv publication-detail)) id u.entry)
  (expect-eq !>(expected) !>((selected:progress state (silt ~[id]))))
::
++  test-read-state-matches-bulk
  =/  state  fixture
  =/  full  (snapshot:progress state)
  =/  paths=(list path)
    :~  /~/content-client/v1/publications
        /~/content-client/v1/publication/0v1
        /~/content-client/v1/publication/0v2
        /~/content-client/v1/publication/0v99
        /~/content-client/v1/publication/bad
        /~/content-client/v1/publication/0v1/extra
        /~/content-client/v2/publications
    ==
  %-  zing
  %+  turn  paths
  |=  pax=path
  (expect-eq !>((read:progress pax full)) !>((read-state:progress pax state)))
::
++  test-selected-subset-and-empty
  =/  state  fixture
  =/  full  (snapshot:progress state)
  ;:  weld
    (expect-eq !>((~(del by full) 0v2)) !>((selected:progress state (silt ~[0v1 0v3 0v99]))))
    (expect-eq !>(`(map @uv publication-detail)`~) !>((selected:progress state ~)))
    (expect-eq !>(`(map @uv publication-detail)`~) !>((selected:progress initial:engine (silt ~[0v1]))))
  ==
::
++  test-mixed-and-individual-subscriptions
  =/  before  fixture
  =/  entry=publication:pub  (~(got by entries.ledger.before) 0v1)
  =/  after=content-client-state
    before(entries.ledger (~(put by entries.ledger.before) 0v1 entry(phase %deleted)))
  =/  bowl=bowl:gall  *bowl:gall
  =.  our.bowl  ~zod
  =.  sup.bowl
    %-  ~(gas by *bitt:gall)
    :~  [~[/a] ~zod /~/content-client/v1/publication/0v1]
        [~[/b] ~zod /~/content-client/v1/publication/0v1]
        [~[/c] ~zod /~/content-client/v1/publication/0v2]
        [~[/d] ~zod /~/content-client/v1/publication/0v99]
        [~[/e] ~nec /~/content-client/v1/publications]
        [~[/f] ~zod /~/content-client/v2/publications]
    ==
  =/  individual  (changes:progress before after bowl)
  ?>  ?=(^ individual)
  =/  mixed
    (changes:progress before after bowl(sup (~(put by sup.bowl) ~[/all] [~zod /~/content-client/v1/publications])))
  =/  single=(unit content-client-progress)
    (read:progress /~/content-client/v1/publication/0v1 (snapshot:progress after))
  =/  card=card:agent:gall  i.individual
  ?>  ?=([%give %fact * * *] card)
  =/  aggregate=?
    %+  lien  mixed
    |=  item=card:agent:gall
    ?.  ?=([%give %fact * * *] item)  |
    ?&  =(paths.p.item ~[/~/content-client/v1/publications])
        =(%content-client-progress-1 p.cage.p.item)
        =(q.q.cage.p.item [%publications (snapshot:progress after)])
    ==
  ;:  weld
    (expect-eq !>(1) !>((lent `(list card:agent:gall)`individual)))
    (expect-eq !>(`(list path)`~[/~/content-client/v1/publication/0v1]) !>(paths.p.card))
    (expect-eq !>(`mark`%content-client-progress-1) !>(p.cage.p.card))
    (expect-eq !>((need single)) !>(!<(content-client-progress q.cage.p.card)))
    (expect-eq !>(2) !>((lent mixed)))
    (expect !>((lien mixed |=(card=card:agent:gall =(card i.individual)))))
    (expect !>(aggregate))
    (expect-eq !>(`(list card:agent:gall)`~) !>((changes:progress after after(verbosity %debug) bowl)))
  ==
--
