# Content discovery

`%content-discovery` is a signed, decentralized topic index built on
`%kademlia` and designed to compose with `%content-routing`. It answers
questions such as:

> Which publishers advertise catalogs at `/software/urbit/hoon`, and which
> immediate subtopics exist below `/software/urbit`?

It does not define catalog schemas or transfer catalog payloads. Discovery
returns authenticated metadata containing content digests. Applications fetch
those digests through content routing and interpret the bytes according to the
advertised catalog format.

The three layers have separate jobs:

1. `%kademlia` finds nodes near a 128-bit key.
2. `%content-discovery` finds signed topic records stored near that key.
3. `%content-routing` finds providers or exact locators for immutable content.

## Topics and keys

A topic is a nonempty list of `%tas` segments. For example,
`~[%software %urbit %hoon]` is displayed as `/software/urbit/hoon`. A topic is
limited to eight segments and 64 bytes per segment.

Every exact topic derives the same 128-bit Kademlia key on every node in a
scheme. The Urbit convenience API uses:

```hoon
(end 7 (shax (jam [%kad-scheme-topic-key-v1 %urbit topic])))
```

The domain tag separates topic keys from other hashes in the system; the scheme
tag separates overlays. Custom schemes substitute their own tag for `%urbit`.

## Catalog records and formats

The Urbit convenience API's catalog body contains:

```hoon
$:  topic=topic-path
    key=key
    publisher=node-id
    revision=@ud
    expires=@da
    withdrawn=?
    catalog=[format=@tas digest=digest entries=@ud]
==
```

- `topic` is the exact advertised path.
- `key` must equal the key derived from that path.
- `publisher` is the canonical 128-bit identity of the signer.
- `revision` orders this publisher's versions.
- `expires` limits the lifetime of the claim.
- `withdrawn` suppresses this identity when this is its newest revision.
- `format` tells an application how to decode the catalog payload.
- `digest` content-addresses the payload.
- `entries` is publisher-supplied informational metadata.

Discovery treats the payload as opaque. `%package-index-v1` and
`%documentation-feed-v2` can coexist at one topic even though discovery knows
nothing about either schema. A client filters for supported formats, retrieves
the digest from any provider, verifies it, and applies its format-specific
decoder.

Formats should normally be application-specific and versioned. An incompatible
encoding or semantic change should get a new tag. `entries` is only a hint:
the application must validate the decoded payload and any metadata it relies
on.

## Publishers and decentralization

The publisher identifies who made the claim. The Urbit convenience API exposes
node IDs; canonical wire records carry `[%urbit ship]` identities and are signed
with the publisher ship's current Ames key. Replicas obtain the stated life and
public key from Jael and verify the canonical record-body digest. Custom schemes
use their registered verifier instead; see the
[scheme-aware API](content-routing.md#scheme-aware-client-api).

Authentication proves authorship and integrity, not trustworthiness.
Applications may show everyone, use allowlists, merge catalogs, rank
publishers, require agreement, or let users select publishers.

No aggregator is required. Independent identities can publish under the same
topic:

```text
/software/urbit/hoon
  ~nec  -> %package-index-v1, revision 7, digest A
  ~bud  -> %package-index-v1, revision 3, digest B
  ~wes  -> %documentation-v1, revision 2, digest C
```

Revisions are scoped to a publisher and record identity. One publisher's
revision 7 does not supersede another's revision 3. The publisher also need not
host the bytes: content routing may find replicas operated by other providers.
Authorship is separate from storage and transport.

## Automatic parent edges

Kademlia supports exact-key lookup and cannot infer children from a parent key.
An advertisement therefore creates a signed edge at every nonempty strict
prefix. Advertising `/software/urbit/hoon` creates:

```text
/software               -> child %urbit, source /software/urbit/hoon
/software/urbit         -> child %hoon,  source /software/urbit/hoon
/software/urbit/hoon    -> catalog record
```

There is no global empty-root edge; an application must know at least a
relevant first segment.

An edge contains its parent, immediate child, full source topic, publisher,
revision, expiry, withdrawal flag, and catalog reference. The source keeps independently
advertised descendants distinct: one publisher can advertise both
`/software/urbit/hoon` and `/software/urbit/runtime`. Edge and catalog bodies
are distinguished by their `%edge` and `%catalog` tags inside the common
`%kad-scheme-record-sign-v1` signing domain.

## Advertisement flow

The local command is:

```hoon
[%advertise id topic format catalog entries revision expires]
```

The agent validates the request, constructs and signs the leaf and all edges,
stores them as local origins, and replicates each record to nodes nearest its
topic key. Advertisement is a batch operation: its public ID completes only
after every generated record finishes its bounded replication attempts. The
result reports accepted, rejected, and timed-out peers per record.

Origins are periodically republished while valid. The default refresh interval
is 12 hours, processed in bounded batches rather than one timer per record.

## Browse flow

The local command is:

```hoon
[%browse id topic]
```

The agent derives the topic key, finds nearby Kademlia contacts, and sends
ordinary Ames `%query` requests with a `%topic` expectation. It size-checks, context-checks,
cryptographically verifies, and deduplicates returned records before selection.

Browsing is exact. Browsing `/software/urbit` returns catalogs published
exactly there plus authenticated immediate children stored as edges there. It
does not recursively crawl descendants; an application descends by browsing a
returned child path.

The result contains:

```hoon
$:  topic=topic-path
    selection=[catalogs=(list catalog-record)
               children=(list [name=@tas supporters=(set node-id)])
               conflicts=(set record-identity)]
    responders=(set node-id)
    timed-out=(set node-id)
==
```

A child's supporters are authenticated publishers whose selected edges claim
that child. This is evidence of signed claims, not a global vote or trust score.

## Revisions and conflicts

Selection is independent for each identity:

- a catalog identity is `[%catalog publisher]`;
- an edge identity is `[%edge publisher source]`.

Expired records are ignored and the greatest revision wins. If different
records exist at the greatest revision, that identity is reported as a
conflict and contributes neither a selected catalog nor child. This represents
one publisher signing incompatible versions of the same logical record.
Different publishers advertising different catalogs is normal, not a conflict.

### Withdrawing a topic

`[%withdraw id topic]` publishes a higher-revision withdrawal for the local
publisher's catalog and every ancestor edge that its advertisement created.
The managed-request form is `[%request recipient reply-path [%withdraw topic]]`;
the agent allocates the operation ID. Both return `%advertised`, with one
publication result per withdrawn identity. Withdrawing a topic that has no
local origin succeeds with an empty result list.

Withdrawals participate in revision/conflict selection, but selected withdrawals
contribute neither a catalog nor a child supporter. They do not remove another
publisher's records or an independently advertised sibling. A later live
revision can advertise the topic again.

The publisher remembers the longest signed lifetime it has issued for each
topic. A withdrawal expires no earlier than that horizon (or one lease interval
from now, whichever is later). Replica withdrawals use that signed expiry as
their retention deadline, not the ordinary shorter lease. Otherwise an older,
still-valid announcement could reappear after the withdrawal's lease expired.
Capacity limits and partial/offline replicas still mean this is best-effort
network withdrawal, not global deletion.

## Storage and limits

The embedded scheme service is the sole replica store and peer-request
scheduler for both custom schemes and the Urbit convenience API. Origins,
revision heads, and convenience-operation results remain local API accounting,
not a parallel replica store. Its replica-key capacity is shared across schemes
within this agent, independently of content routing's capacity.

Peers retain accepted records as leased replicas. Signed expiry limits the
claim; the local lease controls retention without refresh. Reads and stores
filter expired entries under the accessed key. Capacity pressure and registry
updates trigger a complete prune. If capacity is still exhausted, new keys are
rejected; existing keys can renew. Withdrawals retain their signed expiry even
when it exceeds the ordinary replica lease.

Defaults are 20 replicas, three requests per operation, 12 globally, a
five-minute timeout, one-day leases, 12-hour refresh, eight refreshes per batch,
64 KiB per record, 64 records per key, eight records per publisher per key, and
10,000 replica keys.

Discovery is intentionally not an unbounded database query. A very populous
topic may not expose every publisher in one response. Large deployments may
need narrower topic partitions, application pagination or secondary indexes,
or a future selection protocol.

## Gall API

The local commands are `%advertise`, `%withdraw`, `%browse`, `%observe`, `%forget`,
`%set-config`, `%set-verbosity`, and `%reset`.

An application allocates a 64-bit operation ID, sends `%observe` with its app
and reply path before starting `%advertise` or `%browse`. On completion,
`%content-discovery` pokes it with `%content-discovery-result-1`. The reply path
is application data, not Gall's effect wire. Completed results remain readable
until `%forget` removes them. Results and stored records can also be read under
`%gx` at `/operation/<id>` and `/records/<key>`, appending `/noun` as the
requested mark. Configuration and delivery state are exposed at `/settings`,
`/verbosity`, and `/delivery`. The delivery summary reports current tracked
peers, active per-peer poke gates, queued responses, queued requests, cumulative
queue expirations, and the `overflow-dropped` counter. At most 32 live
peer-triggered responses are queued per peer in this agent, in addition to one
active poke. Excess responses are silently discarded, leaving the requester to
time out. Locally initiated requests remain count-unbounded and expire at the
same configured request deadline.

The agent subscribes to Jael public-key notifications on initialization and
reload. A continuity breach clears that peer's active delivery gate and both
local queues, cancels its queue timer, and fails its outstanding requests through
the normal completion path. This includes acknowledged pokes still awaiting a
protocol response. Other peers are unaffected; delivery IDs are not reused, so
late acknowledgements cannot release a new gate. Ordinary key updates do not
clear queues. This does not revoke historical signed records.

Delivery entries and pending protocol requests each retain their observed
Jael rift. Before resuming on reload, the agent reads current rifts using Jael's
unit-returning `%ryft` scry and clears work whose continuity changed while the
agent was suspended. Unchanged work is preserved; unknown saved or current
rifts are treated conservatively as unsafe to resume. Acknowledged requests
keep their own rift even after their delivery gate disappears. There is no
separate persistent peer-history map: rifts disappear with their work.

A rejected local Kademlia lookup completes the public operation with
`[%failed %dependency-failed]`. For an advertisement containing several tasks,
the first failed lookup reports failure once; already-started sibling tasks
drain without sending further callbacks. Partial publication is possible and
is not rolled back. Successful ACKs do not complete an operation, and duplicate
or stale lookup failures are ignored.

The peer protocol uses `%store`, `%stored`, `%query`, and `%records` inside
`[%scheme-v1 %content-discovery-v2 message]` over Ames. Packed payloads have
explicit atom-size and record-count bounds. Ordinary topic APIs and origin
renewal use this same scheme service with `%urbit` identities. Topic keys and
signatures use the canonical scheme-record domains; the adapter preserves the
existing local topic result types. Old unwrapped peer messages are no longer
accepted by the message mold.
Development deployments must reset discovery state, update participating peers
together, and republish. Expired local origins are not refreshed.

## Local topic metadata

The local version-one interface uses `%content-discovery-local-1` and
`%content-discovery-local-reply-1`. A topic advertisement is ship-wide
metadata: local apps can read it, compare-and-set its revision, or explicitly
overwrite it. The shared agent allocates revisions. A stale comparison returns
`%revision-conflict` without changing the advertisement.

Local commit and remote replication are separate callbacks. The replication
result describes one network attempt, not a guarantee of permanent availability.
There are no app/publication reservations, receipts, or mutation retry loops.
Ordinary signed expiry, origin refresh, and bounded delivery remain in effect.
Deleting a topic advertisement does not remove its catalog content or provider
claims. See [the client API](content-client.md) for the independent operations.

## Retrieving a catalog

A browse returns references, not bytes. For a supported record, an application:

1. applies its publisher and format policy;
2. asks `%content-routing` for providers of the digest;
3. retrieves through a compatible locator or application transport;
4. verifies the complete content digest; and
5. decodes and validates the advertised format.

A catalog can contain further content digests, producing a compact index of
independently replicated immutable resources. Content-routing pointers can be
used where an application wants mutable names instead.

The optional `content-client` client-agent wrapper exposes browsing as `%search` and can
publish a cask and its provider record with `%put`, then independently advertise
its catalog with `%set-topic`. It returns browse records without interpreting or
recursively fetching catalog bodies. See
[`docs/content-client.md`](content-client.md).

## Tests and source map

Stored catalog and edge replicas support the same local `%scheme-recheck-1`
maintenance poke and `/schemes/v1/recheck/noun` diagnostics as content routing.
See [stored-record reverification](content-routing.md#reverification-of-stored-replicas)
for publisher scopes, quarantine, limits, and outage handling. Send a separate
request to each agent when a scheme's policy changes across both record families.

`/ted/content-client-network-test` exercises the wrapper's publication,
discovery, and retrieval flow. `/ted/content-discovery-network-test` covers
the lower-level discovery protocol.

Implementation files:

- [`desk/sur/content-discovery.hoon`](../desk/sur/content-discovery.hoon): data
  model.
- [`desk/lib/content-discovery.hoon`](../desk/lib/content-discovery.hoon): keys,
  validation, edge generation, signatures, and selection.
- [`desk/sur/content-discovery-agent.hoon`](../desk/sur/content-discovery-agent.hoon):
  protocol, commands, operations, configuration, and state.
- [`desk/lib/content-discovery-agent-logic.hoon`](../desk/lib/content-discovery-agent-logic.hoon):
  origins, topic heads, refresh, advertisement batches, and result accounting.
- [`desk/lib/scheme-record-service.hoon`](../desk/lib/scheme-record-service.hoon):
  shared implementation of replica storage, publication/query scheduling,
  peer requests, and reverification, embedded separately in each record agent.
- [`desk/sur/bounded-poke.hoon`](../desk/sur/bounded-poke.hoon) and
  [`desk/lib/bounded-poke.hoon`](../desk/lib/bounded-poke.hoon): shared
  persistent per-peer delivery gating, expiry, and response limits.
- [`desk/app/content-discovery.hoon`](../desk/app/content-discovery.hoon): Gall,
  Ames, Behn, Jael, callbacks, and logging.
