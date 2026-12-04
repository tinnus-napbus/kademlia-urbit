# Content-client wrapper

`/lib/content-client` wraps a consuming Gall agent. It is not a fourth running
agent: `%kademlia`, `%content-routing`, and `%content-discovery` remain shared
agents on the Kademlia desk. Content and its remote-scry pages belong to the
wrapped application.

The unbundled interface is **version 1**. Development deployments are reset,
not migrated from earlier experimental interfaces.

## Integration

Wrap a normal ten-arm agent with `agent:content-client`. Emit a request card
using `request-1:content-client-helpers`:

```hoon
(request-1:client bowl /publish/example [%put [%noun 42] ~])
(request-1:client bowl /fetch/example [%get [%content digest]])
```

These are self-directed `%content-client-request-1` cards, intercepted by the
wrapper. Results invoke the inner agent's `+on-agent` on the original wire:

```hoon
[%fact %content-client-result-1 !>(result)]
```

Use distinct wires to distinguish concurrent operations. This is an internal
callback interface, not a Gall subscription. The wrapper allocates request
IDs; applications do not supply publication IDs.

The wrapper subscribes to Clay's `%tire` dependency status. The Kademlia desk
must be live before non-settings requests can start. Agent-level failures use
ordinary nack handling. Save/load preserves current outstanding work and does
not replay metadata mutations.

## Requests

The mold is `content-client-request-1` in `/sur/content-client`:

| Request | Purpose |
| --- | --- |
| `[%put value=(cask) lifetime=(unit @dr)]` | Keep a local cask, publish a remote-scry page, and claim provider availability. |
| `[%remove content=digest]` | Delete local content immediately and release this app's provider claim. |
| `[%set-name namespace=@tas name=path policy=write-policy expires=(unit @da) target=target]` | Write a mutable name independently of local content. |
| `[%delete-name namespace=@tas name=path policy=write-policy]` | Tombstone a mutable name. |
| `[%read-name namespace=@tas name=path]` | Read this ship's authoritative name head. |
| `[%set-topic topic=topic-path policy=write-policy catalog=catalog-reference lifetime=(unit @dr)]` | Advertise a catalog independently of local content and names. |
| `[%delete-topic topic=topic-path policy=write-policy]` | Withdraw this ship's catalog advertisement. |
| `[%read-topic topic=topic-path]` | Read this ship's authoritative topic head. |
| `[%get query=content-client-query]` | Retrieve by digest or resolve a name and retrieve its content. |
| `[%resolve-name publisher=@p namespace=@tas name=path]` | Resolve a remote mutable name without fetching its content; returns `%resolved` with the current target. |
| `[%search topic=topic-path]` | Discover catalogs and child topics. |
| `[%set-config value=content-client-config]` | Configure this wrapper instance only. |
| `[%set-verbosity level=?(%off %info %debug)]` | Set wrapper verbosity. |

A query is either `[%content digest]` or
`[%name publisher=@p namespace=@tas name=path]`.
Digests are hashes of jammed casks, including the mark.

### Explicit schemes

Existing requests use `%urbit`. Publication, metadata, retrieval and search can
instead select a scheme explicitly:

```hoon
[%scheme %groundwire [%put [%gmi 'hello'] ~]]
[%scheme %groundwire [%set-name %gemtext /index [%cas 0] ~ [%content digest]]]
[%scheme %groundwire [%read-topic /gemtext]]
[%scheme %groundwire [%remove digest]]
[%scheme %groundwire [%get [%content digest]]]
[%scheme %groundwire [%get [%name ~nec %gemtext /index]]]
[%scheme %groundwire [%search /gemtext]]
```

The inner request may be put/remove, set/delete/read-name,
set/delete/read-topic, get, resolve-name, or search. `%urbit` explicitly selects the original API;
`%groundwire` uses the scheme metadata service. Other schemes return
`%unsupported-scheme`. Failed Groundwire operations never fall back to Urbit.
Name resolution and provider discovery stay in the requested scheme. An
already retained cask can satisfy a digest request regardless of its advertising
scheme: the digest identifies the same immutable bytes. Remote retrieval still
supports only `%scry` locators and checks the received cask's size and digest.
Provider scry hosts must match the provider's ship identity.

For a known digest and retrieval hints, use
`[%get [%direct digest locations]]` (also inside `%scheme`). The wrapper tries
the first supported scry locator and validates the returned cask's size and
digest. If it fails or times out, it discovers providers for the **same digest
in the same scheme**, excluding the failed locator. It does not resolve a
mutable name again. Without a supported hint, it proceeds directly to provider
discovery.

Provider discovery streams authenticated announcements for both schemes. The
wrapper starts fetching from the first usable provider while other directory
responses are still pending. It fetches from one locator at a time, trying a
queued alternative after an empty response, timeout, oversized cask, or digest
mismatch. A verified digest completes the request immediately and cancels
remaining record discovery. Mutable-name resolution still waits for the
complete result before choosing a revision; this is not first-response name
resolution.

Each retrieval retains at most 64 provider heads and 16 queued locators, with
a 64 KiB queued-locator budget and at most 16 fetch attempts. Discovery and
individual fetches each use the configured request timeout. Superseded,
conflicting, withdrawn, or expired queued announcements are skipped. A fetch
already in flight may finish, but its bytes must match the requested digest.
Late callbacks and timers cannot complete a newer attempt. Discovery failure
does not discard a fetch already underway.

The lower-level opt-in command is
`[%stream-providers scheme content]` in `%scheme-record-command-1`. Verified
announcements arrive as `%scheme-provider-update-1` with
`[reply-path provider=provider-body]`, without proof bundles. A final
`%scheme-record-reply-1` terminates the stream (its record list is empty).
`[%cancel-stream ~]` with the same recipient and reply path retires its pending
requests and verification jobs without another completion reply. An already
running Kademlia lookup may finish independently; its late result is ignored.
Ordinary `%find` and the existing complete-result provider APIs are unchanged.

A named pointer can target `[%direct [~ digest] locations]` to avoid a separate
provider lookup on successful retrieval. After `%put` commits, a local `%get`
for its digest returns the retained page's locator in `source`, without a
network request. Use that actual locator rather than reconstructing its path:
repeated puts may reuse a previously published page. Continue announcing
providers so digest links and fallback retrieval remain available. A name's
`%direct` target without a digest is still rejected as `%unverifiable-direct`.

Groundwire get results use the ordinary `%get` result. Groundwire searches return:

```hoon
[%search-scheme scheme topic records conflicts responders timed-out]
```

`records` contains active, conflict-free catalog and child-edge scheme records;
`conflicts` contains competing bodies at the newest revision of a logical
identity. Both retain their scheme-qualified publisher identities and opaque
verification evidence. Withdrawn and expired records are not active results.
Applications can follow catalog digests using get in the same scheme, or browse
child paths explicitly. Searches do not recursively retrieve catalogs or children.
The lower agents authenticate records; the wrapper selects revisions and checks
context and current expiry without verifying signatures twice. Truncated replies
fail closed, since missing records could conceal a revision conflict.

Name/topic heads and revisions belong to the selected scheme. One local page
can support provider claims in both schemes. Removing a claim deletes the page
immediately only when no other locally retained scheme claim uses it. Expired
advertising deadlines do not themselves delete local content. Failed puts keep
the local page, as ordinary puts do, so callers can retry or remove it.

Commit notifications keep the ordinary `%put`, `%removed`, and `%committed`
shapes. Groundwire replication completion is
`[%replication-scheme scheme revision results]`, where `results` is a list of
`[key result:scheme-record-service]`. Inspect each result for acceptance,
rejection, or timeout; a replication notification alone is not success.
Unavailable dependencies and unsupported schemes are reported as failures.

`write-policy` is `[%cas expected=@ud]` or `[%overwrite ~]`.
Use read-name/read-topic to obtain the current revision, then CAS to avoid
overwriting intervening edits. Revision zero denotes an absent head. The
shared metadata authority allocates revisions across all applications on the
ship. A conflict returns `[%revision-conflict current=@ud]`; it does not
silently retry or overwrite.

Names and topics are ship-wide metadata, not exclusively owned by one app.
Provider claims, by contrast, are app-scoped: removing one app's content does
not release another app's claim.

## Independent operations

Content, names, and topic advertisements are not bundled into a publication.
A typical application:

1. Puts a cask and receives its digest.
2. Writes a name targeting `[%content digest]`, if wanted.
3. Advertises a catalog under a topic, if wanted.

Each operation has its own result. Removing content does not delete names or
topics that reference it; deleting a name does not delete content. Applications
choose their own retention and cleanup policy.

Put/remove operations for the same digest are serialized locally until the
shared agent reports a commit or nack. Replication need not finish before the
next local operation starts.

## Results and success

`content-client-result-1` contains:

- `[%put content=digest revision=@ud]`
- `[%removed content=digest revision=@ud]`
- `[%committed revision=@ud]`
- `[%name value=(unit name-head)]`
- `[%topic value=(unit topic-head)]`
- `[%revision-conflict current=@ud]`
- `[%replication-routing revision=@ud value=operation-result]`
- `[%replication-discovery revision=@ud value=discovery-result]`
- `[%get value=[content=digest value=(cask) source=(unit locator)]]`
- `[%resolved value=target]`
- `[%search value=[value=browse-result]]`
- `[%failed reason=content-client-failure]`

A local commit means the shared agent accepted the mutation and recorded its
revision. It does **not** mean another ship has stored it. A later replication
result on the same wire reports remote acceptance, rejection, or timeout.
An ordinary Gall poke acknowledgement alone is not a metadata commit.

Read, resolve-name, get, search, and rejected operations have one terminal result. Settings
requests have no result. A failed put claim leaves its local content available;
a failed release does not restore immediately deleted local content.

## Retrieval and lifetime

Get returns an already retained local cask when available. Otherwise it queries
content routing, selects a remote-scry provider, retrieves the cask, and checks
its encoded size and digest. It does not cache downloaded content. To retain
and advertise a retrieved cask, issue a separate put.

Only remote-scry retrieval is supported by this convenience wrapper. Custom
transport applications can use the lower shared-agent APIs directly.

The default configuration is:

```hoon
[request-timeout=~s30 publication-lifetime=~d1 max-content-bytes=8.388.608]
```

A missing put/topic lifetime uses that default. Supplied durations must be
positive; the wrapper imposes no maximum lifetime. Name expiry is an absolute
`(unit @da)`: null means no signed expiry. Network replica leases are separate
from signed expiry, and refresh does not extend the signed expiry.

### Advertising expiry is not local deletion

A put's lifetime controls this app's provider claim, not how long its cask or
remote-scry page is retained. For example, ``[%put value `~h1]`` has this lifecycle:

1. The wrapper retains the cask and publishes a page. Content routing advertises
   that page until the claim's absolute expiry.
2. At expiry, provider selection no longer accepts that announcement. Content
   routing expires the claim and updates the ship's aggregate advertisement;
   other apps' live claims for the same digest remain independent.
3. The wrapper still retains the cask and page. A local `%get` by digest still
   succeeds, and a peer that already knows the exact page locator can still
   retrieve it. Expiry is not an access-revocation mechanism.
4. Another `%put` of the same cask, even after expiry, renews the claim with a
   deadline measured from the new request. It reuses the existing page locator;
   the shared agent allocates a newer provider revision. Renewal still requires
   successful claim handling and network replication—it is not automatic.
5. `%remove` deletes the retained cask and tombstones/culls its page immediately,
   even while claim release is pending or fails. Repeat `%remove` to retry a
   failed release. Publishing again after removal creates a fresh page locator.

The inventory's `expires` field records the deadline requested by the latest
put; an expired entry is still locally retained, not necessarily advertised.
There is no wrapper timer that garbage-collects these entries. Apps should issue
`%remove` when they no longer want to retain and serve them. Removing a local
copy cannot erase copies already retrieved by peers.

Names and topics are separate from the local cask. Neither provider expiry nor
`%remove` deletes a name or topic advertisement; use `%delete-name` and
`%delete-topic` for those. A name may therefore remain resolvable while fetching
its target fails because no live provider is discoverable.

## Paths and marks

The wrapper reserves `/~/content-client` for internal wires and callbacks.
Current payload-free local scries are:

- `/x/~/content-client/v1/inventory`: retained digests with expiry and page locator.
- `/x/~/content-client/v1/operations`: outstanding metadata operations.

Append `/noun` when addressing these through a Gall `%gx` scry.
These are snapshots, not subscription paths. The wrapper does not publish a
progress feed: it delegates watches and leaves to the inner agent. Applications
can forward the per-request callbacks on their own subscription paths (as GMI
Browser does on `/events`). The former publication-progress mark and feed have
been removed.
Published pages use a versioned `/~/content-client/v1/content/...` spur;
use the returned locator rather than assembling an Ames path manually.

The wrapper talks to shared metadata agents using
`%content-routing-local-1` / `%content-routing-local-reply-1` and
`%content-discovery-local-1` / `%content-discovery-local-reply-1`.
The network protocols and their signed-record domains have independent version
numbers; resetting the wrapper interface to v1 does not change those.

## Access control

Wrapper inspection scries are local-only. Callback pokes must come from the
local ship, including callbacks delegated to the inner app. Local applications
are trusted; callbacks do not require a specific sending agent.
Published remote-scry pages remain intentionally public; they are served from
Gall's published namespace, not from the private inspection scries.

The wrapper does not impose a policy on the inner app's own poke, watch, or
scry interfaces. The app must authorize these itself, especially any handler
that turns an incoming request into a wrapper command. Likewise, putting
additional debug wrappers outside an application requires protecting those
outer entry points. Applications on the same ship are trusted by the shared
agents' local administrative interfaces.

## Scheme-aware transport

The wrapper's Urbit publication, lookup and topic APIs use the shared agents'
scheme-aware record service. Applications do not need to change their wrapper
commands. The shared agents still allocate revisions, retain claims and origins,
and renew publications. Canonical wire identities are `[%urbit ship]`; local
typed record views retain node IDs and now include the original pointer name.
This development cutover changes keys and signed bodies: reset old deployment
state and republish rather than attempting to reuse old signatures.
