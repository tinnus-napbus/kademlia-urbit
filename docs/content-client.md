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
| `[%search topic=topic-path]` | Discover catalogs and child topics. |
| `[%set-config value=content-client-config]` | Configure this wrapper instance only. |
| `[%set-verbosity level=?(%off %info %debug)]` | Set wrapper verbosity. |

A query is either `[%content digest]` or
`[%name publisher=@p namespace=@tas name=path]`.
Digests are hashes of jammed casks, including the mark.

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
- `[%search value=[value=browse-result]]`
- `[%failed reason=content-client-failure]`

A local commit means the shared agent accepted the mutation and recorded its
revision. It does **not** mean another ship has stored it. A later replication
result on the same wire reports remote acceptance, rejection, or timeout.
An ordinary Gall poke acknowledgement alone is not a metadata commit.

Read, get, search, and rejected operations have one terminal result. Settings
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
