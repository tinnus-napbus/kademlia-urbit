# Content routing layer

`%content-routing` is a signed record-discovery protocol layered above
Kademlia. It maps mutable names and immutable content digests to retrieval
information. It never transports application payloads: it returns signed
pointers and provider locators, after which the application performs the
actual fetch.

Typical resolution paths are:

```text
stable name -> signed pointer -> direct locator -> fetch
stable name -> signed pointer -> digest -> provider records -> locator -> fetch
digest -> provider records -> locator -> fetch
```

## Immutable content

A content digest is SHA-256 over `jam` of a complete `(cask)`:

```hoon
(shax (jam value))
```

Because a cask includes both mark and noun, the digest commits to the data and
its declared type. `+verify-cask` recomputes this commitment after retrieval.
The routing layer remains agnostic about the application's mold.

## Locators and targets

A locator tells an application how it may retrieve content:

```hoon
$%  [%scry spar=spar:ames]
    [%custom protocol=@tas address=*]
==
```

An `%scry` locator carries an exact Ames remote-scry address. When it targets a
Gall namespace, the path must include the actual Gall revision; discovery
cannot guess that revision. The routing layer otherwise treats the path as
opaque. `%custom` permits an application-defined protocol and opaque address.

A pointer target is either:

- `[%content digest]`, requiring a provider lookup; or
- `[%direct digest=(unit digest) locations]`, supplying locators immediately
  and optionally committing to the retrieved content; or
- `[%deleted ~]`, a higher-revision tombstone for the mutable name.

Locator presence is not proof that retrieval will succeed. Applications choose
supported protocols, try providers, enforce their own size/time limits, and
verify a supplied digest.

## Pointer records

A pointer gives a publisher-scoped mutable name a current target. The Urbit
convenience API exposes this body (the canonical wire envelope is described
under [scheme-aware records](#scheme-aware-records)):

```hoon
$:  namespace=@tas
    name=path
    key=key
    publisher=node-id
    revision=@ud
    expires=(unit @da)
    target=target
==
```

Its 128-bit Kademlia key is derived from the canonical publisher identity,
namespace, and name `path`. For the built-in scheme, `ship` is obtained by
inverting the convenience API's publisher node ID:

```hoon
(end 7 (shax (jam [%kad-scheme-pointer-key-v1 [%urbit ship] namespace name])))
```

Including the publisher means two identities can use the same namespace and
name without collision. Names such as `/releases/latest` are already composed
of path segments and need no opaque noun encoding in paths or JSON APIs. The
name is included in the signed record; callers who know it derive the same key.
Pointer expiry is optional, allowing either permanent or time-bounded mutable
names.

A mutable name must contain between one and sixteen path segments. Every segment
must be nonempty and no more than 64 bytes. Publishers and readers must supply
the same canonical path; invalid names are rejected before Kademlia key
derivation.

Pointers are signed over a domain-separated digest. Selection authenticates
the expected namespace, key, publisher, freshness, and signature. The greatest
revision wins. Different bodies signed by that publisher at the greatest
revision produce `%conflict`; no target is selected.
`%deleted` wins by the same revision rule. It makes the name resolve as absent,
without affecting any immutable digest previously reached through that name. A
still higher `%content` or `%direct` revision may restore the name.

## Provider records

A provider announces retrieval locations for immutable content:

```hoon
$:  content=digest
    provider=node-id
    revision=@ud
    expires=@da
    status=$%([%serve locations=(list locator)] [%withdraw ~])
==
```

`%serve` carries a nonempty locator list. `%withdraw` is a tombstone saying
only that this signer no longer provides this digest.

The provider lookup key is:

```hoon
(end 7 (shax (jam [%kad-scheme-provider-key-v1 %urbit content])))
```

Provider expiry is mandatory because availability is temporary. Selection
keeps the greatest fresh revision independently for each provider. If one
provider signs different bodies at its greatest revision, that provider is
reported as conflicting and excluded; other valid providers remain usable.
The greatest `%withdraw` revision suppresses older `%serve` records and is not
returned as a usable provider. A still higher `%serve` revision restores the
provider. Withdrawals retain mandatory expiry, normally matching the
withdrawn record's expiry, so obsolete claims and their tombstones can both be
forgotten after the same hard deadline.

The publisher of a pointer and the providers of its target need not be the
same identities. This separates naming authority from hosting and supports
replication.

## Signatures and admission

Built-in Urbit signatures contain an Ames key life and signature value. The
convenience API exposes node IDs, but signs the canonical scheme-record body
with `[%urbit ship]` as publisher. Replicas obtain that ship's public key for
the stated life and verify the `%kad-scheme-record-sign-v1` domain-separated
digest. Custom schemes provide their own verifier and proof format.

Before admission, the agent checks context, bit widths, expiry, encoded byte
size, signature, revision policy, per-key provider limits, and store capacity.
Network records are authenticated once during admission. Final selection only
rechecks time-dependent expiry and revision/conflict rules.

## Publication flow

Applications publish with `%publish-pointer`, `%publish-provider`, or
`%withdraw-provider`. The agent:

1. validates and signs the local record;
2. stores it as an origin for refresh;
3. asks `%kademlia` for nodes nearest the derived record key;
4. sends bounded `%store` requests under a fair global scheduler; and
5. reports accepted, rejected, and timed-out replicas.

Publication completes after every selected replica is accounted for. Origins
are refreshed every 12 hours by default, in bounded batches. Replicas use
one-day local leases in addition to signed record expiry.

## Query flow

`%find-pointer` derives the name key; `%find-providers` derives the content key.
Both overlap the Kademlia node lookup with `%query` requests to up to three
peers that have already answered discovery. Once discovery finishes, they query
the final nearby peers without repeating attempted requests. Unanswered early
requests outside that final set are cancelled; responses already received may
finish verification. Responses are authenticated, deduplicated, and accumulated
before pointer or provider selection.

Early requests share the ordinary concurrency, verification, and memory limits.
They add at most three peer queries beyond the final replica set. Final query
completion still waits for discovery and the remaining requests; verified
provider streaming may deliver usable locators earlier. Publications continue
to wait for final discovery before selecting replicas.

Streaming provider queries first offer eligible provider announcements already
held in the local replica store. They must match the scheme and digest, remain
within both signed expiry and the local lease, and be outside quarantine.
Only non-conflicting newest serving records are offered. Their existing
authentication and fingerprints are reused, with normal result-memory limits
and deduplication against subsequent network responses.

These local hints do not complete discovery or replace network queries. The
content-client wrapper can fetch immediately, continue with network-discovered
alternatives if a hint fails, and cancel discovery after a digest-verified
success. Ordinary non-streaming queries and mutable-pointer resolution retain
their existing completion semantics.

Operations share the scheme service's bounded scheduler. By default each operation has
three concurrent requests and the agent permits twelve globally, preventing a
single query from monopolizing the Ames request budget.

The result includes selected records plus responder and timeout sets. Query
completion does not fetch content and does not assert that a returned locator
is currently reachable.

Applications which only need exact remote-scry publication and verified cask
retrieval can use the optional `content-client` agent wrapper instead. It owns the
page, coordinates these publication and query callbacks, and returns the final
typed value. Direct use of `%content-routing` remains appropriate for custom
locators and transports.

## Ames protocol and resource limits

Peers exchange `%content-routing-message` pokes containing
`[%scheme-v1 %content-routing-v2 message]`, with these inner messages:

```hoon
[%store id=@uv scheme=@tas key=@ux payload=@]
[%stored id=@uv status]
[%query id=@uv expected]
[%records id=@uv count=@ud payload=@]
```

Records travel as jammed atoms. Receivers validate request metadata and sender
before decoding, check atom size before `cue`, and bound record count and total
response bytes. Malformed matching responses fail their pending request;
unsolicited, late, duplicate, and wrong-sender responses are discarded without
payload work.

Defaults include 20 replicas, three requests per operation, twelve globally, a
five-minute timeout, 64 KiB per record, 64 provider identities per content key,
and 10,000 replica keys. Responses contain at most 64 records and 256 KiB. The
store caches its key count and filters expired records on reads and stores.
Capacity pressure and registry updates trigger a full prune. If the store is
still full, new keys are rejected with `%capacity`; existing keys can renew.

## Gall API

Local commands are `%publish-pointer`, `%publish-provider`,
`%withdraw-provider`, `%find-pointer`, `%find-providers`, `%observe`, `%forget`,
`%set-config`, `%set-verbosity`, and `%reset`.

Peer messages use the `%scheme-v1` envelope with version `%content-routing-v2`.
Keys and signatures use the canonical scheme-record domains. Old unwrapped
peer messages are not accepted by the message mold. All participating development peers must upgrade
and republish; old signatures cannot be converted into new signatures.

Applications associate a 64-bit operation ID with `[recipient reply-path]` by
using `%observe` before starting the operation. Completion targets that
callback directly with a typed `%content-routing-result`. The reply path is
application correlation data, not Gall's effect wire. Results can also be read
under `%gx` at `/operation/<id>`, `/records/<key>`, `/pointer/<key>`, and
`/providers/<digest>`, appending `/noun` as the requested mark. Configuration
and delivery state are exposed at `/settings`, `/verbosity`, and `/delivery`.
The delivery summary reports current tracked peers, active per-peer poke gates,
queued responses, queued requests, cumulative queue expirations, and the
`overflow-dropped` counter. At most 32 live peer-triggered responses are queued
per peer in this agent, in addition to one active poke; expired responses are
pruned before excess responses are silently discarded. The requesting peer
then observes its normal timeout. Locally initiated requests have no count cap
and expire at the same configured request deadline.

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

A rejected local Kademlia lookup completes the operation with
`[%failed %dependency-failed]`, rather than leaving it running. This is returned
through `%content-routing-result` for explicit operation IDs, or as a failed
`%content-routing-reply-1` for managed `%request` calls. Successful poke ACKs only
confirm acceptance; the agent still waits for the lookup result. Duplicate
failures and failures received after the lookup phase are ignored.

## Local metadata and provider claims

The version-one local interface uses `%content-routing-local-1` and
`%content-routing-local-reply-1`. Mutable names belong to the ship, not a
particular app. Any local app can read a name, compare-and-set its revision,
or explicitly overwrite it. The shared agent allocates revisions and commits
the signed pointer locally before reporting the later replication result.
A stale comparison returns `%revision-conflict` without changing the name.
There are no publication reservations or ownership transfers.

Provider claims are scoped to the calling app. Multiple apps can advertise the
same digest; removing one app's claim preserves the others. Their locators
are aggregated into the ship's signed provider record. Claims and metadata
are independent: removing content does not delete names pointing to it.

A write performs one network attempt after local commit. A replication failure
does not roll back the local record or trigger the former mutation retry loop.
Normal origin refresh, signed expiry, and bounded peer delivery still apply.
See [the client API](content-client.md) for request and callback shapes.
These development state changes require a reset, not a migration.

## Relationship to topic discovery

`%content-discovery` catalog records contain a content digest but not the
catalog bytes. An application browses a topic, filters catalog formats and
publishers, then asks content routing for providers of the chosen digest. A
catalog may itself contain digests for independently routed resources.

This composition preserves referential transparency where desired while still
supporting mutable names through pointer records.

The `content-client` wrapper exposes content publication through `%put`
and retrieval through `%get`; see [`docs/content-client.md`](content-client.md).

## Scheme-aware records

Each record agent embeds one `scheme-record-service` for replica storage,
admission, publication/query scheduling, and peer-request deadlines. Both the
versioned generic API and the Urbit convenience APIs use that service,
including periodic origin renewal. There is no parallel legacy replica store
or peer-request scheduler, and no additional agent. The two record agents
retain separate stores and capacity budgets from each other.

`lib/content-record-adapter.hoon` preserves the convenience APIs' operation
results and node-ID fields while converting wire publisher identities to
`[%urbit ship]`. Pointer views now retain the original name path, because the
canonical signature covers that path rather than only its derived key.
The wrapper's commands and result variants are unchanged. A truncated generic
query is reported as a failed convenience operation, not silently treated as
an exhaustive result. Replica inspection exposes the Urbit view of the new
store; custom-scheme replicas remain available through scheme scries.

The convenience APIs still own persistent origins, revision counters, local
claims and metadata heads. The generic API below is one-shot and does not
automatically retain or renew an origin.

### Scheme-aware client API

#### Local Groundwire metadata convenience API

Local agents can send `%scheme-metadata-command-1` to `%content-routing`
(names and provider claims) or `%content-discovery` (topics):

```hoon
[reply-path=path request=[scheme=@tas action]]
```

The actions are `%read-name`, `%write-name`, `%claim`, `%release`,
`%read-topic`, and `%write-topic`, defined in
[`sur/scheme-metadata.hoon`](../desk/sur/scheme-metadata.hoon). For example:

```hoon
[/named [%groundwire [%write-name %gemtext /index
  [%set [%cas 0] ~ [%content 0v42]]]]]
```

This endpoint currently supports `%groundwire`. The existing `%urbit`
convenience API remains its sole local revision authority; sending `%urbit`
to this endpoint returns `%unsupported`, rather than creating a second ledger.
Other schemes continue to use the explicit signed-record API below.
The content-client wrapper uses this endpoint for explicit
`[%scheme %groundwire ...]` publication and metadata requests. Scheme-qualified
retrieval and search use the explicit signed-record API below. The browser's
automatic scheme selection is not yet wired up.

The calling agent is determined from Gall, not a caller-supplied owner field.
Provider claims are aggregated across local agents within each scheme. Names,
topics, claims, and revisions are isolated between schemes. Registration is
required; neither unavailable signing nor replication failure switches schemes.

For writes, the agent reads its current contact bundle from a running `%gw-btc`,
signs the record bodies with its Jael key, and checks the configured record,
body/evidence, and aggregate pending-byte budgets before committing metadata.
An unsuccessful export/signing operation leaves the metadata unchanged.
Reads and compare-and-set conflicts do not require signing.

Replies use `%scheme-metadata-reply-1` and preserve `reply-path`:

- `%name` / `%topic`: the current local head, or null.
- `%revision-conflict`: the current revision.
- `%failed`: invalid, unsupported, unavailable, busy, or too-large.
- `%committed`: the locally allocated revision, before remote replication.
- `%replication`: the revision and a list of `[key result]` values using the
  scheme-record result type. This reports failed or timed-out replication too;
  it is not itself a claim that remote replication succeeded.

The driver retains bodies, not old attestation bundles. Bounded refresh batches
sign with current keys and freshly exported evidence, without incrementing
revisions. A single timer covers refresh, provider-claim expiry, and outstanding
replication deadlines. Signing failures during expiry retry no sooner than one
minute later. Task state is bounded to 64 records, and retained origin bodies
to 256 MiB. Local-only `/x/metadata/v1` exposes the ledger and outstanding work.

Provider-claim expiry uses a deadline-ordered index with one entry per provider
aggregate that still has claims. Claim changes update that entry; scheduling
after replication replies does not rescan all providers or claims. Earliest
deadline lookup and index updates take expected logarithmic time, and expiry
visits only the due portion of the index. Providers with no remaining claims
retain their revision history but have no expiry entry. Saved-state versions
`%1` and `%2` migrate to `%3` by rebuilding this derived index once.

#### Explicit signed-record API

Send `%scheme-record-command-1` locally to `%content-routing` (pointers/providers)
or `%content-discovery` (catalogs/edges):

```hoon
[recipient=@tas reply-path=path [%publish value=record]]
[recipient=@tas reply-path=path [%find expected=expectation]]
```

`record` is the signed envelope from `sur/scheme-record.hoon`; the publisher
supplies its proof. A verifier never constructs records or chooses routing keys.
The built-in Urbit proof can be generated with `+sign:urbit-record-crypto` over
`+message:scheme-record`. Custom publishers supply scheme-specific evidence.

The query expectations are:

```hoon
[%pointer publisher=[scheme=@tas identifier=@] namespace=@tas name=path]
[%providers scheme=@tas content=@uvI]
[%topic scheme=@tas topic=path]
```

The agent authenticates a publication before looking up replicas with
`%find-scheme-for`. Both operations use the scheme's routing overlay; a
client-only participant is not added as a local replica. Registration is
required, but joining the overlay is not required for these client operations.

The recipient receives one `%scheme-record-reply-1` poke:

```hoon
[reply-path [%failed reason]]
[reply-path [%done accepted rejected timed-out records truncated]]
```

For publication, `accepted` is the set of ships that acknowledged storing the
record. For queries it is the set of ships that returned structurally valid
record batches; an individual record can still fail verification, so a ship can
also appear in `rejected`. The rejection map records the latest failure per
ship. An empty result or zero accepting replicas is not proof of availability.

Query records are authenticated, matched against the full query context, and
checked for expiry again at completion. Selection keeps the highest revision
per logical identity, coalesces identical bodies, and preserves conflicting
bodies at that revision. Callers must not silently choose between conflicts or
discard a newer withdrawal in favour of an older advertisement. `truncated`
indicates that the configured result-record bound prevented retaining all valid
records; it is not an exhaustive result.

There are at most 64 active scheme operations per content agent. All requests
use the scheme service's configured global concurrency budget and shared
per-peer delivery queues. Per-operation concurrency and replication settings
also apply. Verification uses the shared bounded admission service. Each
responding peer's records are verified sequentially, and exact already-admitted
records are not verified again within that operation.

Reload replaces the registry subscription and waits for a fresh snapshot before
accepting new scheme work. Reissuing an existing watch alone does not guarantee
that Gall will deliver a new snapshot after suspension.

The generic service has no polling or retained completed-result map. The
convenience APIs retain explicit-ID results until `%forget`; these are local
result accounting, not a second replica store or scheduler. Peer responses must match
the request ID, sender, operation kind, deadline, and saved continuity before
being decoded. Lookup nacks, delivery nacks, deadlines, and breaches terminate
the affected work; late replies cannot recreate completed operations. Internal
tokens remain monotonic, while wire IDs wrap within 64 bits and skip live IDs.

This low-level publication call is **one-shot replication**, not a persistent
origin or automatic renewal API. Repeat it before replica leases expire to keep
records available. Tombstones are ordinary signed record bodies; a topic
hierarchy requires publishing its catalog and edge records separately.

The wire envelope is `[%scheme-v1 version message]`, where `version` is
`%content-routing-v2` or `%content-discovery-v2`. The inner messages are:

```hoon
[%store id=@uv scheme=@tas key=@ux payload=@]
[%stored id=@uv status]
[%query id=@uv expected]
[%records id=@uv count=@ud payload=@]
```

Store payloads are jammed `scheme-record` envelopes; query responses contain a
jammed list of them. Query expectations specify a full pointer identity/name,
provider digest, or topic. Routing agents accept pointer/provider records;
discovery agents accept catalog/edge records. Request IDs are bounded to 64 bits,
keys to 128 bits, and responses to 262,144 encoded bytes. Responses use the same
bounded per-peer queues as existing traffic.

`lib/scheme-record-service.hoon` embeds admission and leased replica storage in
both agents. It watches the local registry, requires joined membership to store
or serve replicas, and fails closed before the first registry snapshot or after
subscription loss. Leaving a scheme removes its replicas; removing or replacing
its verifier does not remove already-approved data. Both the built-in Urbit
scheme and custom schemes use this store and share its replica-key capacity.

Local diagnostic scries are `/schemes/v1/summary/noun` and
`/schemes/v1/<scheme>/<0x-key>/noun`. The latter returns live leased entries.
The key scry is diagnostic: it includes quarantined records that are retained
locally but withheld from network queries. General replica browsing presents
the built-in Urbit records through their typed inspection adapters.

### Reverification of stored replicas

A local verifier or operator can poke either record agent with
`%scheme-recheck-1`:

```hoon
[%example [%all ~] %normal]
[%example [%publisher 42] %quarantine]
```

The first field is the scheme. Scope is either every publisher in that scheme
or one scheme-defined publisher identifier. `%normal` leaves records available
while checking; `%quarantine` immediately hides the selected existing records
from network queries. This is local maintenance, not a network-wide revocation
or a request to delete publishers' origins. Remote callers are rejected.

Each agent permits one sweep, one outstanding proof, and at most 16 scan steps
per event. Scanning yields through the shared timer after one second; proof
replies advance the sweep immediately. A sweep has a one-hour deadline. The
cursor retains keys and at most one key's bounded record fingerprints, not a
copy of the store. At most 64 unresolved quarantine scopes are retained.

An explicit invalid verdict removes only the exact record version examined.
Success neither renews its lease nor changes its signed expiry. Unavailable,
busy, expired, and timed-out checks preserve stored records and any quarantine.
Verifier replacement, unregistering, leaving, or registry unavailability
interrupts the sweep; stale results cannot modify a renewed record or apply
under a different verifier generation. Restart the sweep explicitly after
recovery. A successful retry, including in normal mode, releases quarantine;
new admissions approved after quarantine can also be served.

Starting a sweep retires matching outstanding store admissions as unavailable,
so their late approvals cannot restore records removed by the sweep. Verification
still uses the shared coordinator's in-flight proof deduplication. If changing
verification policy, re-register the verifier first to advance its generation
and invalidate work issued under the previous policy.

Scry `/schemes/v1/recheck/noun` for `[active last-summary quarantine]`. Progress
counts examined, valid, invalid, unavailable, and skipped records. Only the last
summary is retained. Sweeps and quarantine persist across agent reloads; a
fresh registry snapshot is required before continuing. A busy or invalid
maintenance request nacks rather than starting another job.

`lib/scheme-admission.hoon` accepts the scheme-aware envelopes from
`sur/scheme-record.hoon`. Its caller provides an expected pointer identity/name,
provider digest, topic, or replica key and record family. Lookup validation uses
the complete name, digest, or topic rather than relying on the truncated routing
key. Size, structure, context, signed expiry, and local scheme availability are
checked before authentication. Replica admission requires joined membership;
client-only lookups and local origins do not.

For `%urbit`, admission invokes a synchronous verifier supplied by the agent.
For custom schemes it returns a `%verify` effect with a fresh token, deadline,
and canonical verification input. The embedded Gall adapter sends that as a
`%scheme-verification-request-1` to `%kademlia`, authenticates the returned callback,
and passes its token and result to `+finish`. Tests exercise this round-trip
through the coordinator's request and subscription-reply handling.

Pending admission stores the original record, not data supplied by a verifier's
reply. Completion rechecks expiry, deadline, and scheme availability before
emitting `%approved` or `%rejected`. The adapter also checks the requesting peer's
saved Jael rift before storing or replying; stale or unknown continuity discards
the completion. `%unavailable`, `%invalid`, and `%busy` remain
distinct. Nothing in this library deletes an existing approved replica: deciding
whether to replace stored data remains the storage layer's job.

Default local limits are 64 pending records, eight per scheme, 65,536 encoded bytes
per record, and a 30-second verification deadline capped by the caller's deadline.
The coordinator's shared limits still apply across callers. There is no outage
queue. Duplicate active caller tokens are ignored rather than completing or
replacing the original request. Internal verification tokens are not reused, and
finished pending records and indexes are removed. `+wake` supplies one earliest
deadline for a shared timer. Call `+reconcile` on wakes and every registry change:
in particular, observing a leave retires pending replica admissions before a
subsequent rejoin. Verifier replacement preserves pending work while the
coordinator redispatches it.

`+measure` jams each envelope once for its encoded size and fingerprint. Its
result is an internal value, never a trusted peer-supplied size or fingerprint.
Record-signing hashes remain separate because they commit to the body, not the
envelope containing its proof.

Both live record agents now share `lib/urbit-record-crypto.hoon` for signing and
verification. It supports `cric` suites 1 and 2 and both Jael public-key response
shapes. Missing keys and locally unsupported suites return `%unavailable`;
invalid proofs return `%invalid`. Fake life-one keys are synthesized only on a
fake ship. Network admission preserves distinct unavailable results; local
origin validation uses a boolean adapter. The scheme-aware `%urbit` identifier is the ship itself, not its
Feistel-derived routing node ID.

## Source map

- [`desk/sur/content-routing.hoon`](../desk/sur/content-routing.hoon): digests,
  locators, pointers, providers, and selections.
- [`desk/lib/content-routing.hoon`](../desk/lib/content-routing.hoon): key and
  digest derivation, validation, signatures, and conflict selection.
- [`desk/sur/content-routing-agent.hoon`](../desk/sur/content-routing-agent.hoon):
  commands, peer protocol, operations, limits, and state.
- [`desk/lib/content-routing-agent-logic.hoon`](../desk/lib/content-routing-agent-logic.hoon):
  origins, claims, revisions, refresh, and convenience-operation accounting.
- [`desk/lib/scheme-admission.hoon`](../desk/lib/scheme-admission.hoon):
  bounded asynchronous admission for scheme-aware records.
- [`desk/lib/scheme-record-service.hoon`](../desk/lib/scheme-record-service.hoon):
  replica storage, publication/query scheduling, peer requests, registry
  watching, reverification, and verifier callbacks.
- [`desk/lib/urbit-record-crypto.hoon`](../desk/lib/urbit-record-crypto.hoon):
  shared built-in Jael/`cric` signing and verification.
- [`desk/sur/bounded-poke.hoon`](../desk/sur/bounded-poke.hoon) and
  [`desk/lib/bounded-poke.hoon`](../desk/lib/bounded-poke.hoon): shared
  persistent per-peer delivery gating, expiry, and response limits.
- [`desk/app/content-routing.hoon`](../desk/app/content-routing.hoon): Gall,
  Kademlia callbacks, Ames, Behn, Jael, scries, and logging.
