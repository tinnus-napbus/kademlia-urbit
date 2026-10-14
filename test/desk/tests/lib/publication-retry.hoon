/-  *publication-retry
/+  retry=publication-retry, *test
|%
++  now  ~2026.10.9
++  intent  `publication-intent`[[%app 0v1] 1]
++  owners
  ^-  ownership-state
  [(~(put by *(map publication-owner @ud)) [%app 0v1] 1) ~ ~]
++  initial
  ^-  publication-retries
  (~(begin retry [now owners *publication-retries]) 0v1 ~ intent %slot /reply ~)
::
++  test-backoff-and-success
  =/  state=publication-retries
    (~(settle retry [now owners initial]) 0v1 |)
  =/  first=publication-retry  (~(got by jobs.state) 0v1)
  =/  duplicate=publication-retries
    (~(settle retry [(add now ~s1) owners state]) 0v1 |)
  =.  state  (~(begin retry [now owners state]) 0v2 `0v1 intent %slot /reply ~)
  =.  state  (~(settle retry [(add now ~s5) owners state]) 0v2 |)
  =/  second=publication-retry  (~(got by jobs.state) 0v2)
  =.  state  (~(begin retry [now owners state]) 0v3 `0v2 intent %slot /reply ~)
  =.  state  (~(settle retry [now owners state]) 0v3 &)
  ;:  weld
    (expect-eq !>(`(add now ~s5)) !>(due.first))
    (expect-eq !>(~s10) !>(delay.first))
    (expect-eq !>(first) !>((~(got by jobs.duplicate) 0v1)))
    (expect-eq !>(`(add now ~s15)) !>(due.second))
    (expect-eq !>(~s20) !>(delay.second))
    (expect !>(?=(~ jobs.state)))
  ==
::
++  test-backoff-capped
  =/  state=publication-retries  initial
  =/  job=publication-retry  (~(got by jobs.state) 0v1)
  =.  jobs.state  (~(put by jobs.state) 0v1 job(delay ~m5))
  =.  state  (~(settle retry [now owners state]) 0v1 |)
  =/  out=publication-retry  (~(got by jobs.state) 0v1)
  ;:  weld
    (expect-eq !>(~m5) !>(delay.out))
    (expect-eq !>(`(add now ~m5)) !>(due.out))
  ==
::
++  test-single-timer-and-stale-generation
  =/  state=publication-retries
    (~(settle retry [now owners initial]) 0v1 |)
  =^  first  state  ~(schedule retry [now owners state])
  =^  again  state  ~(schedule retry [now owners state])
  =/  ready=(list @uv)  ~(ready retry [(add now ~s5) owners state])
  =/  newer=ownership-state
    =/  ledger=ownership-state  owners
    ledger(epochs (~(put by epochs.ledger) [%app 0v1] 2))
  =^  cancelled  state  ~(schedule retry [now newer state])
  ;:  weld
    (expect-eq !>(1) !>((lent first)))
    (expect !>(?=(~ again)))
    (expect-eq !>(`(list @uv)`~[0v1]) !>(ready))
    (expect-eq !>(1) !>((lent cancelled)))
    (expect !>(?=(~ jobs.state)))
    (expect !>(?=(~ wake.state)))
  ==
::
++  test-expired-work-is-not-retried
  =/  state=publication-retries
    (~(begin retry [now owners *publication-retries]) 0v1 ~ intent %slot /reply `now)
  =.  state  (~(settle retry [now owners state]) 0v1 |)
  (expect !>(?=(~ jobs.state)))
--
