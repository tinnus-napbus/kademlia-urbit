::  versioned local publication accounting for the content-client wrapper.
::  no network acceptance is inferred from a local transition.
/-  *content-publications
/+  cr=content-routing, cd=content-discovery
|_  [ledger=publication-ledger now=@da lifetime=@dr max-bytes=@ud]
::
++  initial
  ^-  publication-ledger
  [0v1 ~ ~ ~]
::
::  construct the resources a specification advertises, including its provider.
++  resources
  |=  spec=publication-spec
  ^-  (set publication-resource)
  =/  out=(set publication-resource)
    (~(put in *(set publication-resource)) [%provider content.spec])
  =?  out  ?=(^ name.settings.spec)
    (~(put in out) [%name namespace.u.name.settings.spec name.u.name.settings.spec])
  ?~  topic.settings.spec  out
  (~(put in out) [%topic topic.u.topic.settings.spec])
::
::  provider claims are shared; only names and topics need exclusive slots.
++  exclusive
  |=  items=(set publication-resource)
  ^-  (set publication-resource)
  %-  ~(rep in items)
  |=  [item=publication-resource out=(set publication-resource)]
  ?:  ?=(%provider -.item)  out
  (~(put in out) item)
::
++  committed-resources
  |=  pub=publication
  ^-  (set publication-resource)
  ?~  committed.pub  ~
  (resources u.committed.pub)
::
::  only newly requested slots may be released after reservation rollback.
++  provisional
  |=  pub=publication
  ^-  (set publication-resource)
  ?~  pending.pub  ~
  (~(dif in (exclusive (resources spec.u.pending.pub))) (committed-resources pub))
::
::  preserve rollback work even when a newer request supersedes its callback.
++  abandon
  |=  [id=publication-id pub=publication]
  ^-  publication-ledger
  =/  slots=(set publication-resource)  (provisional pub)
  ?~  slots  ledger
  ledger(abandoned (~(put by abandoned.ledger) [id generation.pub] slots))
::
++  valid-settings
  |=  settings=publication-settings
  ^-  ?
  ?&  ?~(lifetime.settings & (gth u.lifetime.settings 0))
      ?~  name.settings
        &
      ?&  !=(%$ namespace.u.name.settings)
          (name-valid:cr name.u.name.settings)
          ?~(lifetime.u.name.settings & (gth u.lifetime.u.name.settings 0))
      ==
      ?~  topic.settings
        &
      ?&  (topic-valid:cd topic.u.topic.settings)
          !=(%$ format.u.topic.settings)
      ==
  ==
::
::  stage a replacement without changing committed data or local references.
::  absence of an id creates a new publication; ids are never inferred by digest.
++  stage
  |=  [id=(unit publication-id) value=(cask) settings=publication-settings]
  ^-  publication-change
  ?.  &(!=(%$ p.value) (valid-settings settings) (gth lifetime 0))
    [[%rejected %invalid] ~ ledger]
  =/  encoded=@  (jam value)
  ?.  (lte (met 3 encoded) max-bytes)
    [[%rejected %too-large] ~ ledger]
  =/  old=(unit publication)
    ?~(id ~ (~(get by entries.ledger) u.id))
  ?:  &(?=(^ id) ?=(~ old))
    [[%rejected %unknown] ~ ledger]
  =/  chosen=publication-id
    ?^  id  u.id
    =/  candidate=publication-id  (max 1 (end 6 next.ledger))
    |-
    ?.  (~(has by entries.ledger) candidate)  candidate
    $(candidate (max 1 (end 6 +(candidate))))
  =?  next.ledger  ?=(~ id)  (max 1 (end 6 +(chosen)))
  =/  pub=publication
    ?~  old  [0 ~ ~ ~ %unpublished ~ ~ ~]
    u.old
  =.  ledger  (abandon chosen pub)
  =/  previous=publication-phase
    ?~(pending.pub phase.pub previous.u.pending.pub)
  =/  spec=publication-spec
    :*  (shax encoded)
        settings
        (add now ?~(lifetime.settings lifetime u.lifetime.settings))
        ?~  name.settings  ~
        ?~  lifetime.u.name.settings  ~
        `(add now u.lifetime.u.name.settings)
    ==
  =.  pub
    pub(generation +(generation.pub), pending `[spec value previous], phase %reserving)
  :*  [%accepted chosen generation.pub]
      ~
      ledger(entries (~(put by entries.ledger) chosen pub))
  ==
::
::  remove one publication's reference; only the last removal deletes the cask.
++  detach
  |=  [id=publication-id content=(unit digest)]
  ^-  [(set digest) publication-ledger]
  ?~  content  [~ ledger]
  =/  found=(unit publication-value)  (~(get by values.ledger) u.content)
  ?~  found  [~ ledger]
  =/  entry=publication-value  u.found
  =.  references.entry  (~(del in references.entry) id)
  ?^  references.entry
    [~ ledger(values (~(put by values.ledger) u.content entry))]
  :_  ledger(values (~(del by values.ledger) u.content))
  (~(put in *(set digest)) u.content)
::
::  called only after both shared agents grant the reservations.
::  old data is removed now, not after network withdrawal finishes.
++  commit
  |=  [id=publication-id generation=@ud]
  ^-  publication-change
  =/  found=(unit publication)  (~(get by entries.ledger) id)
  ?~  found  [[%rejected %unknown] ~ ledger]
  =/  pub=publication  u.found
  ?.  &(=(generation generation.pub) ?=(^ pending.pub))
    [[%rejected %stale] ~ ledger]
  =/  pending=pending-publication  u.pending.pub
  =/  pub=publication  pub
  =/  content=digest  content.spec.pending
  =^  removed  ledger
    ?:  =(`content retained.pub)  [~ ledger]
    (detach id retained.pub)
  =/  entry=publication-value
    (~(gut by values.ledger) [content [value.pending ~]])
  ::  immutable identity is checked even on the local deduplication path.
  ?>  =(value.entry value.pending)
  =.  references.entry  (~(put in references.entry) id)
  =.  values.ledger  (~(put by values.ledger) content entry)
  =/  horizons=(map publication-resource (unit @da))
    =/  items=(set publication-resource)  (resources spec.pending)
    =/  out=(map publication-resource (unit @da))  horizons.pub
    |-
    ?~  items  out
    =.  out  $(items l.items)
    =/  expires=(unit @da)
      ?:(?=(%name -.n.items) name-expires.spec.pending `expires.spec.pending)
    =/  old=(unit (unit @da))  (~(get by out) n.items)
    =?  expires  ?=(^ old)
      ?~  u.old  ~
      ?~  expires  ~
      `(max u.expires u.u.old)
    $(items r.items, out (~(put by out) n.items expires))
  =.  pub
    %=  pub
      committed  `spec.pending
      pending  ~
      retained  `content
      phase  %publishing
      removal  ~
      inventory  (~(uni in inventory.pub) (resources spec.pending))
      horizons  horizons
    ==
  [[%accepted id generation] removed ledger(entries (~(put by entries.ledger) id pub))]
::
::  a rejected reservation leaves the old publication and its data untouched.
++  reject
  |=  [id=publication-id generation=@ud]
  ^-  publication-change
  =/  found=(unit publication)  (~(get by entries.ledger) id)
  ?~  found  [[%rejected %unknown] ~ ledger]
  =/  pub=publication  u.found
  ?.  &(=(generation generation.pub) ?=(^ pending.pub))
    [[%rejected %stale] ~ ledger]
  =.  ledger  (abandon id pub)
  =/  previous=publication-phase  previous.u.pending.pub
  =/  pub=publication  pub
  =.  pub
    %=  pub
      pending  ~
      phase
        ?:  &(?=(~ committed.pub) ?=(~ retained.pub) ?=(~ removal.pub))
          %conflict
        previous
    ==
  [[%rejected %conflict] ~ ledger(entries (~(put by entries.ledger) id pub))]
::
::  preserve a deletion tombstone for the local id; never reuse publication ids.
++  remove
  |=  [id=publication-id mode=publication-removal]
  ^-  publication-change
  =/  found=(unit publication)  (~(get by entries.ledger) id)
  ?~  found  [[%rejected %unknown] ~ ledger]
  =/  pub=publication  u.found
  =.  ledger  (abandon id pub)
  =^  removed  ledger
    ?:  =(%unpublish mode)  [~ ledger]
    (detach id retained.pub)
  =.  pub
    %=  pub
      generation  +(generation.pub)
      committed  ~
      pending  ~
      retained  ?:(=(%delete mode) ~ retained.pub)
      phase  ?~(inventory.pub ?:(=(%delete mode) %deleted %unpublished) %withdrawing)
      removal  `mode
    ==
  [[%accepted id generation.pub] removed ledger(entries (~(put by entries.ledger) id pub))]
::
::  outstanding old records survive supersession until their withdrawal is known.
++  retirements
  |=  id=publication-id
  ^-  (set publication-resource)
  =/  found=(unit publication)  (~(get by entries.ledger) id)
  ?~  found  ~
  (~(dif in inventory.u.found) (committed-resources u.found))
::
++  retired
  |=  [id=publication-id generation=@ud resource=publication-resource]
  ^-  publication-ledger
  =/  found=(unit publication)  (~(get by entries.ledger) id)
  ?~  found  ledger
  =/  pub=publication  u.found
  ?.  =(generation generation.pub)  ledger
  ?:  (~(has in (committed-resources pub)) resource)  ledger
  =.  inventory.pub  (~(del in inventory.pub) resource)
  =.  horizons.pub  (~(del by horizons.pub) resource)
  ledger(entries (~(put by entries.ledger) id pub))
::
::  acceptance from other ships is a separate transport observation.
++  replicated
  |=  [id=publication-id generation=@ud]
  ^-  publication-ledger
  =/  found=(unit publication)  (~(get by entries.ledger) id)
  ?~  found  ledger
  =/  pub=publication  u.found
  ?.  =(generation generation.pub)  ledger
  ?^  pending.pub  ledger
  ?.  ?=(?(%publishing %withdrawing) phase.pub)  ledger
  ?.  ?=(~ (retirements id))  ledger
  =/  pub=publication  pub
  =.  phase.pub
    ?~  removal.pub  %published
    ?:(=(%delete u.removal.pub) %deleted %unpublished)
  ledger(entries (~(put by entries.ledger) id pub))
::
::  an acknowledgement removes only its exact generation's rollback work.
++  released
  |=  [id=publication-id generation=@ud resource=publication-resource]
  ^-  publication-ledger
  =/  slots=(set publication-resource)
    (~(del in (~(gut by abandoned.ledger) [[id generation] ~])) resource)
  %=  ledger
    abandoned
      ?~  slots  (~(del by abandoned.ledger) [id generation])
      (~(put by abandoned.ledger) [id generation] slots)
  ==
::
::  diagnostic cross-check: every retained cask has exactly its owning ids.
++  valid
  ^-  ?
  =/  entries=(map publication-id publication)  entries.ledger
  =/  expected=(map digest (set publication-id))  ~
  =/  checked=(unit (map digest (set publication-id)))
    |-
    ?~  entries  `expected
    =/  id=publication-id  p.n.entries
    =/  pub=publication  q.n.entries
    ?.  &((gth id 0) (lte (met 0 id) 64) (gth generation.pub 0))  ~
    ?:  &(?=(^ committed.pub) !=(retained.pub `content.u.committed.pub))  ~
    ?:  ?&  ?=(^ pending.pub)
            !=(content.spec.u.pending.pub (digest-cask:cr value.u.pending.pub))
        ==
      ~
    =?  expected  ?=(^ retained.pub)
      =/  owners=(set publication-id)
        (~(put in (~(gut by expected) [u.retained.pub ~])) id)
      (~(put by expected) u.retained.pub owners)
    =/  left=(unit (map digest (set publication-id)))  $(entries l.entries)
    ?~  left  ~
    $(entries r.entries, expected u.left)
  ?~  checked  |
  =/  actual=(map digest (set publication-id))
    %-  ~(run by values.ledger)
    |=(entry=publication-value references.entry)
  ?.  =(u.checked actual)  |
  =/  values=(map digest publication-value)  values.ledger
  |-
  ?~  values  &
  ?&  ?=(^ references.q.n.values)
      =(p.n.values (digest-cask:cr value.q.n.values))
      $(values l.values)
      $(values r.values)
  ==
--
