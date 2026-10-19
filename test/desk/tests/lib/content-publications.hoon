/-  *content-publications
/+  pubs=content-publications, cr=content-routing, *test
|%
++  test-retirement-removes-only-obsolete-horizon
  =/  resource=publication-resource  [%provider 0v42]
  =/  other=publication-resource  [%provider 0v43]
  =/  entry=publication
    %*  .  *publication
      generation  2
      inventory  (silt ~[resource other])
      horizons  (malt ~[[resource `(unit @da)`[~ ~2100.1.1]] [other `(unit @da)`~]])
    ==
  =/  ledger=publication-ledger
    [0v2 (~(put by *(map publication-id publication)) 0v1 entry) ~ ~]
  =/  stale=publication-ledger
    (~(retired pubs [ledger now ~d1 1.024]) 0v1 1 resource)
  =/  cleaned=publication-ledger
    (~(retired pubs [ledger now ~d1 1.024]) 0v1 2 resource)
  =/  remaining=publication  (~(got by entries.cleaned) 0v1)
  ;:  weld
    (expect-eq !>(ledger) !>(stale))
    (expect !>(!(~(has by horizons.remaining) resource)))
    (expect !>((~(has by horizons.remaining) other)))
    (expect !>(!(~(has in inventory.remaining) resource)))
  ==
::
++  now  ~2026.10.9
++  initial  initial:pubs
++  plain  `publication-settings`[~ ~ ~]
++  named  `publication-settings`[~ `[%example /latest ~] `[/software %gmi 1]]
++  content-a  (digest-cask:cr [%noun 42])
++  content-b  (digest-cask:cr [%noun 43])
::
++  test-staging-does-not-publish-or-retain
  =/  staged=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =/  pub=publication  (~(got by entries.ledger.staged) 0v1)
  =/  committed=publication-change
    (~(commit pubs [ledger.staged now ~d1 1.024]) 0v1 1)
  =/  saved=publication  (~(got by entries.ledger.committed) 0v1)
  ;:  weld
    (expect-eq !>(`publication-change-result`[%accepted 0v1 1]) !>(result.staged))
    (expect !>(?=(~ values.ledger.staged)))
    (expect !>(?=(~ committed.pub)))
    (expect-eq !>(%reserving) !>(phase.pub))
    (expect-eq !>(%publishing) !>(phase.saved))
    (expect-eq !>(`content-a) !>(retained.saved))
    (expect-eq !>(3) !>(~(wyt in inventory.saved)))
  ==
::
++  test-update-releases-only-last-reference
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] plain)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  second=publication-change
    (~(stage pubs [ledger.first now ~d1 1.024]) ~ [%noun 42] plain)
  =.  second  (~(commit pubs [ledger.second now ~d1 1.024]) 0v2 1)
  =/  changed=publication-change
    (~(stage pubs [ledger.second now ~d1 1.024]) `0v1 [%noun 43] plain)
  =/  before=publication-value  (~(got by values.ledger.changed) content-a)
  =.  changed  (~(commit pubs [ledger.changed now ~d1 1.024]) 0v1 2)
  =/  after=publication-value  (~(got by values.ledger.changed) content-a)
  =/  removed=publication-change
    (~(remove pubs [ledger.changed now ~d1 1.024]) 0v2 %delete)
  ;:  weld
    (expect-eq !>(2) !>(~(wyt in references.before)))
    (expect-eq !>(1) !>(~(wyt in references.after)))
    (expect !>((~(has in references.after) 0v2)))
    (expect !>(?=(~ removed.changed)))
    (expect !>((~(has in removed.removed) content-a)))
    (expect !>(!(~(has by values.ledger.removed) content-a)))
    (expect !>((~(has by values.ledger.removed) content-b)))
    (expect !>(~(valid pubs [ledger.second now ~d1 1.024])))
    (expect !>(~(valid pubs [ledger.changed now ~d1 1.024])))
    (expect !>(~(valid pubs [ledger.removed now ~d1 1.024])))
  ==
::
++  test-conflict-preserves-committed-value-and-reservations
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  settings=publication-settings  [~ `[%example /other ~] `[/new %gmi 1]]
  =/  staged=publication-change
    (~(stage pubs [ledger.first now ~d1 1.024]) `0v1 [%noun 43] settings)
  =/  rejected=publication-change
    (~(reject pubs [ledger.staged now ~d1 1.024]) 0v1 2)
  =/  pub=publication  (~(got by entries.ledger.rejected) 0v1)
  =/  old=publication  (~(got by entries.ledger.first) 0v1)
  =/  rollback=(set publication-resource)
    (~(got by abandoned.ledger.rejected) [0v1 2])
  ;:  weld
    (expect-eq !>(values.ledger.first) !>(values.ledger.rejected))
    (expect-eq !>(committed.old) !>(committed.pub))
    (expect-eq !>(inventory.old) !>(inventory.pub))
    (expect !>(?=(~ pending.pub)))
    (expect !>((~(has in rollback) [%name %example /other])))
    (expect !>((~(has in rollback) [%topic /new])))
    (expect !>(!(~(has in rollback) [%name %example /latest])))
    (expect !>(!(~(has in rollback) [%topic /software])))
    (expect !>(~(valid pubs [ledger.rejected now ~d1 1.024])))
  ==
::
++  test-superseded-callbacks-cannot-commit-or-remove-new-work
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =/  second=publication-change
    (~(stage pubs [ledger.first now ~d1 1.024]) `0v1 [%noun 43] named)
  =/  stale=publication-change
    (~(commit pubs [ledger.second now ~d1 1.024]) 0v1 1)
  =/  rejected=publication-change
    (~(reject pubs [ledger.second now ~d1 1.024]) 0v1 1)
  =/  committed=publication-change
    (~(commit pubs [ledger.second now ~d1 1.024]) 0v1 2)
  =/  replayed=publication-ledger
    (~(retired pubs [ledger.committed now ~d1 1.024]) 0v1 1 [%provider content-b])
  ;:  weld
    (expect-eq !>(ledger.second) !>(ledger.stale))
    (expect-eq !>(ledger.second) !>(ledger.rejected))
    (expect-eq !>(ledger.committed) !>(replayed))
    (expect !>((~(has by abandoned.ledger.second) [0v1 1])))
    (expect !>(!(~(has by values.ledger.committed) content-a)))
    (expect !>((~(has by values.ledger.committed) content-b)))
  ==
::
++  test-delete-is-immediate-and-withdrawal-is-separate
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] plain)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  removed=publication-change
    (~(remove pubs [ledger.first now ~d1 1.024]) 0v1 %delete)
  =/  pub=publication  (~(got by entries.ledger.removed) 0v1)
  =/  premature=publication-ledger
    (~(replicated pubs [ledger.removed now ~d1 1.024]) 0v1 2)
  =/  cleaned=publication-ledger
    (~(retired pubs [ledger.removed now ~d1 1.024]) 0v1 2 [%provider content-a])
  =.  cleaned  (~(replicated pubs [cleaned now ~d1 1.024]) 0v1 2)
  =/  final=publication  (~(got by entries.cleaned) 0v1)
  ;:  weld
    (expect !>(?=(~ values.ledger.removed)))
    (expect-eq !>(%withdrawing) !>(phase.pub))
    (expect !>(?=(~ retained.pub)))
    (expect-eq !>(ledger.removed) !>(premature))
    (expect-eq !>(%deleted) !>(phase.final))
    (expect !>((~(has by entries.cleaned) 0v1)))
  ==
::
++  test-unpublish-retains-content-without-retaining-name
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  removed=publication-change
    (~(remove pubs [ledger.first now ~d1 1.024]) 0v1 %unpublish)
  =/  pub=publication  (~(got by entries.ledger.removed) 0v1)
  ;:  weld
    (expect-eq !>(values.ledger.first) !>(values.ledger.removed))
    (expect !>(?=(~ removed.removed)))
    (expect !>(?=(~ committed.pub)))
    (expect-eq !>(`content-a) !>(retained.pub))
    (expect-eq !>(3) !>(~(wyt in inventory.pub)))
  ==
::
++  test-independent-expiry-and-defaults
  =/  staged=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] [~ `[%example /name `~h1] ~])
  =/  pub=publication  (~(got by entries.ledger.staged) 0v1)
  =/  spec=publication-spec  spec:(need pending.pub)
  ;:  weld
    (expect-eq !>((add now ~d1)) !>(expires.spec))
    (expect-eq !>(`(add now ~h1)) !>(name-expires.spec))
  ==
::
++  test-rejected-requests-do-not-change-ledger
  =/  unknown=publication-change
    (~(stage pubs [initial now ~d1 1.024]) `0v7 [%noun 42] plain)
  =/  invalid=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] [`~s0 ~ ~])
  =/  oversized=publication-change
    (~(stage pubs [initial now ~d1 1]) ~ [%noun 42] plain)
  ;:  weld
    (expect-eq !>(initial) !>(ledger.unknown))
    (expect-eq !>(initial) !>(ledger.invalid))
    (expect-eq !>(initial) !>(ledger.oversized))
    (expect-eq !>(`publication-change-result`[%rejected %unknown]) !>(result.unknown))
    (expect-eq !>(`publication-change-result`[%rejected %invalid]) !>(result.invalid))
    (expect-eq !>(`publication-change-result`[%rejected %too-large]) !>(result.oversized))
  ==
::
++  test-same-digest-update-does-not-delete-or-duplicate-reference
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  changed=publication-change
    (~(stage pubs [ledger.first now ~d1 1.024]) `0v1 [%noun 42] plain)
  =.  changed  (~(commit pubs [ledger.changed now ~d1 1.024]) 0v1 2)
  =/  entry=publication-value  (~(got by values.ledger.changed) content-a)
  =/  retired=(set publication-resource)
    (~(retirements pubs [ledger.changed now ~d1 1.024]) 0v1)
  ;:  weld
    (expect !>(?=(~ removed.changed)))
    (expect-eq !>(1) !>(~(wyt in references.entry)))
    (expect-eq !>(2) !>(~(wyt in retired)))
    (expect !>((~(has in retired) [%name %example /latest])))
    (expect !>((~(has in retired) [%topic /software])))
    (expect !>(!(~(has in retired) [%provider content-a])))
  ==
::
++  test-republish-fences-old-withdrawal-completion
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  removed=publication-change
    (~(remove pubs [ledger.first now ~d1 1.024]) 0v1 %delete)
  =/  republished=publication-change
    (~(stage pubs [ledger.removed now ~d1 1.024]) `0v1 [%noun 42] named)
  =.  republished  (~(commit pubs [ledger.republished now ~d1 1.024]) 0v1 3)
  =/  replayed=publication-ledger
    (~(retired pubs [ledger.republished now ~d1 1.024]) 0v1 2 [%provider content-a])
  =/  stale=publication-ledger
    (~(replicated pubs [replayed now ~d1 1.024]) 0v1 2)
  =/  protected=publication-ledger
    (~(retired pubs [replayed now ~d1 1.024]) 0v1 3 [%provider content-a])
  ;:  weld
    (expect !>((~(has in removed.removed) content-a)))
    (expect-eq !>(ledger.republished) !>(replayed))
    (expect-eq !>(ledger.republished) !>(stale))
    (expect-eq !>(ledger.republished) !>(protected))
  ==
::
++  test-rollback-release-is-generation-specific
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =/  second=publication-change
    (~(stage pubs [ledger.first now ~d1 1.024]) `0v1 [%noun 43] named)
  =/  rejected=publication-change
    (~(reject pubs [ledger.second now ~d1 1.024]) 0v1 2)
  =/  released=publication-ledger
    (~(released pubs [ledger.rejected now ~d1 1.024]) 0v1 1 [%name %example /latest])
  =.  released
    (~(released pubs [released now ~d1 1.024]) 0v1 1 [%topic /software])
  ;:  weld
    (expect !>(!(~(has by abandoned.released) [0v1 1])))
    (expect !>((~(has by abandoned.released) [0v1 2])))
    (expect-eq !>(entries.ledger.rejected) !>(entries.released))
  ==
::
++  test-expired-publication-is-still-retained-and-owned
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  late=@da  (add now ~d2)
  =/  same=publication-change
    (~(stage pubs [ledger.first late ~d1 1.024]) `0v1 [%noun 43] named)
  =/  rejected=publication-change
    (~(reject pubs [ledger.same late ~d1 1.024]) 0v1 2)
  =/  pub=publication  (~(got by entries.ledger.rejected) 0v1)
  ;:  weld
    (expect-eq !>(values.ledger.first) !>(values.ledger.rejected))
    (expect-eq !>(3) !>(~(wyt in inventory.pub)))
    (expect !>((lth expires:(need committed.pub) late)))
  ==
::
++  test-reference-validation-detects-dangling-and-wrong-content
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] plain)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  dangling=publication-ledger  ledger.first(values ~)
  =/  wrong=publication-ledger
    ledger.first(values (~(put by values.ledger.first) content-a [[%noun 43] (silt ~[0v1])]))
  =/  extra=publication-ledger
    ledger.first(values (~(put by values.ledger.first) content-a [[%noun 42] (silt ~[0v1 0v2])]))
  ;:  weld
    (expect !>(~(valid pubs [ledger.first now ~d1 1.024])))
    (expect !>(!~(valid pubs [dangling now ~d1 1.024])))
    (expect !>(!~(valid pubs [wrong now ~d1 1.024])))
    (expect !>(!~(valid pubs [extra now ~d1 1.024])))
  ==
::
++  test-update-does-not-keep-implicit-history
  =/  first=publication-change
    (~(stage pubs [initial now ~d1 1.024]) ~ [%noun 42] named)
  =.  first  (~(commit pubs [ledger.first now ~d1 1.024]) 0v1 1)
  =/  changed=publication-change
    (~(stage pubs [ledger.first now ~d1 1.024]) `0v1 [%noun 43] named)
  =/  premature=publication-ledger
    (~(replicated pubs [ledger.changed now ~d1 1.024]) 0v1 2)
  =/  committed=publication-change
    (~(commit pubs [ledger.changed now ~d1 1.024]) 0v1 2)
  ;:  weld
    (expect-eq !>(ledger.changed) !>(premature))
    (expect !>((~(has in removed.committed) content-a)))
    (expect !>(!(~(has by values.ledger.committed) content-a)))
    (expect !>((~(has by values.ledger.committed) content-b)))
    (expect !>(~(valid pubs [ledger.committed now ~d1 1.024])))
  ==
--
