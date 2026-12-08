# Groundwire introductions: implementation status

This integration is in progress. Evidence-bearing peer discovery and lookup
gating and the dependency-gated Groundwire record verifier are implemented and covered
by unit tests. The separate [Groundwire test suite](../test/groundwire/README.md)
also exercises a real sponsor/child bundle import inside a non-fake Aqua guest:
the production adapter and `%gw-btc` verify custody and install both identities
in Jael. A second single-guest test exercises the record-verifier agent: an
unknown publisher is introduced and its signed record accepted, then a changed
message is rejected. Recovery scenarios cover missing sponsor evidence,
caller timeout followed by late import and retry, refreshed custody histories
after rotation and breach, stale-bundle replay, and an absent `%gw-btc`.
The two-guest `groundwire-large-record-test` publishes and retrieves pointers
and catalogues over Ames using genuine sponsor/child evidence exceeding 64 KiB.
It then advances the sponsor's attestation and checks that the same signed
record bodies/revisions return with refreshed evidence, without duplicates.
Only the Bitcoin-client data source is a fixture. Actual
traffic to booted confidential comets remains outstanding (the large-record
test uses non-fake Azimuth ships as client and replica); these tests do not establish Bitcoin
consensus or SPV correctness.

## Agreed behaviour

- Keep the three network agents. Ship a separate, configurable Groundwire
  introduction adapter in this desk initially; allow it to move desks later.
- Introduction protocols are independent of record-verification schemes.
  Local overlay configuration can require adapters and attach evidence to seeds.
- Replace the discovery protocol and development state outright, without legacy
  protocol fallback or saved-state migrations.
- Advertise confidential peers only with usable evidence. Export evidence on
  demand rather than maintaining another persistent attestation cache.
- Unknown candidates wait for introduction while other lookup work continues.
  Introduction failures are not peer timeouts or evidence of fraud. Completed
  lookups are never reopened by late introduction results.
- Joining an introduction-enabled overlay permits redistribution of the needed
  evidence; merely importing a bundle does not enroll its target in routing.
- Import success must be followed by confirmation of Jael's current keys and
  routing dependencies. Readiness is not a network connectivity guarantee.
- Preserve newer identity state, handle breaches, and ignore superseded results.
  A child's sponsorship commits to the sponsor's ship, not its life or rift.
- Keep lookup result types unchanged; expose introduction problems in diagnostics.

## Implemented foundations

### Discovery codec

`sur/peer-introduction` and `lib/peer-introduction` define tagged opaque evidence,
peer references, and an evidence table. A peer can reference up to 20 distinct
protocols; identical complete evidence payloads are represented once.
The adapter must still check that evidence establishes the requested target.

On the wire, each payload is either `[%raw bytes]` or `[%jam value]`. Canonical
jammed evidence is decoded before encoding the complete response, allowing the
outer `jam` to share identical sponsor attestations and chain tails across
different bundles. No Groundwire-specific parser or second index table is
needed. The receiver re-jams each value to restore the adapter's original bytes.
The encoder checks that this reconstruction is byte-for-byte identical; opaque
or noncanonical evidence stays raw. This is compression, not authentication.
It never merges attestations merely because they name the same ship.
If exposing nested structures exceeds the wire's structural-work budget, the
encoder falls back to raw payloads rather than rejecting those peers for it.

Defaults are 20 peers, 1 MiB per evidence payload, 4 MiB per encoded response,
and 64 attestations per bundle. The generic decoder enforces byte bounds before
`cue`, including a structural preflight that rejects impossible atom lengths
and more than 10,000 encoded tokens, then shape, identifier, reference, and table
bounds. The 64-attestation
limit is enforced by the Groundwire adapter before import.
Encoding an oversized response returns null; its caller must select fewer peers.
Reconstructed payloads must still fit 1 MiB individually and 64 MiB in aggregate,
even when their shared wire representation is much smaller. Export-builder and
candidate-retention budgets continue to charge the uncompressed payload sizes.

### Serialized introduction queue

`lib/introduction-queue` is the pure state machine used by the adapter. Defaults:

- 32 distinct targets, including the active target;
- 256 waiting caller tokens across all targets;
- 64 MiB of retained evidence payloads, including replacement evidence;
- one active import; caller deadlines expire waiters without interrupting it.

Callers for the same target share work. One distinct replacement is retained;
success discards it, failure can try it. Generation tokens reject stale results.
An existing caller can offer replacement evidence without extending its deadline.
Admission checks the protocol tag, identifiers, deadlines, and byte budgets.
Full bundle decoding and shape validation happen once, when the import starts;
malformed queued bundles fail with `%invalid` without reaching `%gw-btc`, and
the adapter moves on to the next queued import.
Cancellation removes queued jobs with no waiters. An orphaned active import must
drain before another starts: `%gw-btc` does not expose cancellation. The
adapter drives caller deadlines, authenticates worker responses, and reports
terminal worker outcomes to this queue. The queue's suggested worker deadline
cannot cancel `%gw-btc`: that agent has its own per-attestation timeout. An
orphaned import therefore continues to occupy the slot until a terminal status
or reconciliation after a worker restart. The queue alone runs no timers.

### Groundwire adapter

`app/groundwire-introduction`, `app/groundwire-verifier`, and
`app/groundwire-bootstrap` are started by the production `desk.bill`. They do
not make an ordinary Urbit kernel Groundwire-compatible: the adapter still
requires Groundwire's `%gw-btc` contact-bundle/import interface and Jael.

The bootstrap agent subscribes to Clay's `%tire` dependency notifications and
checks running agents, rather than assuming Groundwire's desk is literally
named `%groundwire` (releases can run it from `%node`). On a compatible ship it
waits for `%gw-btc` to accept `/contact-import/v1`, then registers the verifier,
configures the introduction adapter and `%groundwire` requirement, installs the
Groundwire record budgets on all three network agents, and finally joins the
scheme. Commands advance on successful poke acknowledgements; failed commands
retry after 30 seconds. New registrations use two default bootstrap peers:

- `~bolhul-wacbel-winmyr-rabtul--tochus-lorfeb-finsut-daplyd`, with its life-1
  contact bundle captured on 2026-11-27 and direct fief `140.238.202.62:34540`.
- `~martem-bitbur-ralrem-falsyl--finreb-mishes-havsec-daplyd`, publicly published
  on-chain, with direct fief `152.67.112.214:34540`. No bundled attestation is
  installed for this peer: the local Groundwire index must know its publication.

Neither requires sponsor attestations. Seeds and available evidence are configured
before joining; only the local ship is excluded, retaining the other seed.
The evidence follows normal chain
verification; embedding it does not make the peer trusted without verification.
The seed still needs the compatible Groundwire interfaces and Kademlia deployed
and running to serve requests. Key or fief changes may require refreshed seed
evidence; the bootstrap bundle is not a live download from its web interface.

This is one-time initialization, not continuous enforcement. A pre-existing
`%groundwire` registration is left entirely alone, including operator-selected
verifiers and participation settings. Once initialization completes, temporary
dependency outages do not unregister the scheme or erase records. Normal
verification reports unavailability while dependencies are down. The helper
resumes an unfinished command sequence after reload, first reconnecting to the
worker. Its local-only `/x/status` scry exposes completion, probing, remaining
commands, and retry deadline. Ordinary ships without `%gw-btc` remain idle.

The local-only `%peer-introduction-request-1` command is:

```hoon
[recipient=@tas request=$%([%export id=@uv target=@p deadline=@da]
                          [%introduce id=@uv target=@p evidence=[protocol=@tas payload=@] deadline=@da]
                          [%cancel id=@uv])]
```

Subscribe **before** requesting, on `/peer-introduction/v1/<recipient>/<id>`.
Replies are `%peer-introduction-reply-1` facts containing `[id result]` as defined
in `sur/peer-introduction`. Unsubscribe when finished. Results are not retained;
cancel explicitly to detach an import waiter. `recipient` scopes request IDs
and subscriptions, not authorization between mutually trusted local apps.
Remote ships cannot poke, watch, or inspect this adapter.

Evidence uses `%groundwire-1` and a jammed `%contact-bundle-1` bundle. The adapter
checks byte size, target, identifier widths, duplicate ships, and attestation
count before submitting to `%gw-btc`, which remains responsible for actual
cryptographic and chain verification. Public exports return `%ordinary`.

Worker status arrives through Gall's subscription to `%gw-btc`, not a poke
claiming to be a worker reply. A complete import starts a ten-second readiness
grace period: Jael updates trigger checks, with one deadline timer as a fallback.
The current target and sponsor chain must have current-life keys and reach a
galaxy or an explicit fief. Cycles, absent keys, or missing dependencies are not
ready. Newer Jael state is used rather than comparing against stale bundle keys.

Reload reconnects to the worker and reconciles the active token against its
snapshot. Lost subscriptions retry after 30 seconds. Stale status tokens are
ignored outside restart reconciliation. `/x/status` exposes connection, bounded
queue usage, active token, and readiness deadline (append `/noun` for x-scries).

Unit tests cover these transitions with Jael scries mocked. The single-guest
Groundwire Aqua test additionally covers successful sponsor-first import and
real Jael readiness. Failure/recovery and multi-ship traffic remain outstanding.

### Scheme policy and adapter coordinator

`lib/peer-introduction-policy` holds a separate local policy: protocol tags map
to adapter agents, each scheme can require a set of introduction protocols, and
each scheme can retain bootstrap evidence indexed by ship and protocol. Its
commands are `%adapter`, `%require`, and `%seed` (see the corresponding `sur`).
Removing an adapter preserves requirements and seed evidence. Planning then
fails with `%unsupported`; it never silently falls back to another overlay.
Changing this policy does not change record-verifier generations or approvals.

Configured seed evidence is a fallback: evidence supplied with a discovery
response takes precedence. Duplicate protocol entries are rejected. Policy
permits at most 20 protocols per requirement/seed and 64 MiB of seed payloads,
with the existing 1 MiB limit on each payload. These are local resource bounds.

`lib/peer-introduction-coordinator` turns those plans into authenticated Gall
watches and adapter requests. If evidence is missing it first asks the adapter
to export an already-known peer; an ordinary public peer needs no import, while
an exported confidential bundle proceeds through import/readiness confirmation.
All required protocols must complete. Adapter absence or refusal fails the
request, without changing routing-contact failure counts.

The coordinator has a separate limit of 32 pending requests and 64 MiB of
retained evidence. Deadlines are capped at five minutes. Caller tokens are
scoped by recipient, while internal worker tokens and phase-specific wires
isolate late, cross-adapter, and cross-protocol responses. Duplicate live caller
tokens are rejected rather than emitting an ambiguous second completion.
Policy edits cancel outstanding work; idempotent edits leave it alone.
Cancellation releases watches and detaches import waiters, not the underlying
Groundwire importer. Reload renews the timer without resending imports, and
development reset preserves the worker counter.

At the coordinator-library boundary, completion is a `%peer-introduction-result-1` fact on
`/introductions/v1/<recipient>/<token>`, without a retained result cache. A host
agent must accept that local watch before calling the coordinator, install its
live availability gate, and route the generated wires and deadline wakes back
to it. `%kademlia` now consumes its own coordinator completions internally;
these are not an additional public completion subscription on that agent.

### Live lookup gating

`%kademlia` accepts local-only `%peer-introduction-policy-1` commands. For example:

```hoon
:kademlia &peer-introduction-policy-1 [%adapter %groundwire-1 [~ %groundwire-introduction]]
:kademlia &peer-introduction-policy-1 [%require %urbit (silt ~[%groundwire-1])]
```

The second command's `protocols` field is a **set**, not a list. A seed command
is `[%seed scheme ship evidence]`, where evidence is a unit map of protocol
tags to packed bundles. Such entries supplement the ordinary scheme bootstrap
ships when a lookup starts; removing their evidence does not erase separately
configured ordinary bootstrap ships. The adapter must be running.

Requirements apply to initial routing contacts, both kinds of bootstrap seed,
and every subsequently learned candidate. Pending introductions do not consume
network alpha slots, so other ready candidates in the frontier can proceed.
An introduction failure excludes the candidate from that lookup without
incrementing routing-contact failures. It does not create a routing contact.
Completion cancels outstanding introduction waiters; late results cannot reopen
the lookup. All existing lookup commands and result molds remain unchanged.

Policy is inspectable at `/x/introductions/v1`. A lookup's approval/waiting/failure
maps are at `/x/lookup/<id>/introductions` (append `/noun` in Gall x-scries).
Diagnostics follow the lookup-result lifetime: `%forget` deletes them, and
callback-owned/maintenance lookups clean them up automatically. Reload clears
saved approvals and rechecks unused candidates, since a suspended agent can
miss Jael breach notifications. A received breach also invalidates approvals.

The live protocol is `%kademlia-message-3` / `%kademlia-v3`, replacing the old
bare-ID encoding without fallback. Response sender, request ID, and scheme are
matched before decoding. Validated evidence is retained only for this lookup,
then passed to the introduction coordinator when its candidate reaches the
frontier. Missing evidence still uses configured seeds or adapter-local knowledge.

Candidate evidence has a separate 4 MiB / 400-peer limit per lookup and 64 MiB
global payload limit. A newly advertised peer whose evidence cannot fit is
omitted, not dispatched without introduction. Existing evidence is not replaced
by repeated advertisements. Evidence is released on submission to the bounded
coordinator or lookup completion; this is not a persistent bundle cache.

### Discovery response export builder

`lib/peer-discovery-export` and its Gall-facing
`lib/peer-discovery-export-agent` adapter now implement bounded asynchronous
construction of evidence-bearing response candidates. Kademlia's request,
adapter-sign, timer, reload, reset, and policy-change handlers now drive them.

The builder walks at most 20 nearest candidates, exporting each through all
adapters required by the local scheme policy. An ordinary peer needs no proof;
any failed required export omits that peer entirely. Every export step gets a
new token, and Gall replies must match the token, adapter, and protocol.
Exports use a distinct adapter subscription namespace from imports, preventing
identical independently allocated IDs from accepting each other's replies.

Limits are 16 simultaneous response builders and 4 MiB of retained evidence
payloads per builder (64 MiB total). The final wire encoder additionally
enforces the 4 MiB encoded-response limit, including metadata, shrinking the
candidate prefix by halves if necessary. A partial
peer's evidence is reclaimed if another required protocol fails. Retransmission
of the same pending request cannot allocate another builder.

One earliest-deadline timer serves the builders. Expiry releases unfinished
watches and returns only fully exported peers. Reset or policy replacement
releases watches and drops unfinished responses; it preserves the token
counter. Reload renews the timer without resending exports. Completed bundles
are returned to the host, not kept in a persistent cache. The host checks
current overlay membership before sending. The shared delivery gate limits
response payloads to 16 MiB per peer and 128 MiB per agent, including active,
irrevocable Gall pokes. It also retains at most 32 queued responses per peer.
Overflow drops the response, leaving the requester to time out. User-initiated
request deliveries retain their existing admission rules and are not charged
against response budgets.

### Separate record budgets

`%kademlia`, `%content-routing`, and `%content-discovery` accept a local-only
`%scheme-record-budget-1` poke:

```hoon
[scheme=@tas value=(unit [body-bytes=@ud evidence-bytes=@ud record-bytes=@ud response-bytes=@ud])]
```

The scheme must already be registered. A null value removes the override.
`%urbit` keeps its existing limits and cannot be overridden through this API.
Policies are local and configured on each agent, not advertised as
network-wide limits. They can be inspected at `/x/schemes/v1/budgets` in the
agent's `on-peek` namespace (append `/noun` when doing a Gall x-scry).
Configure all three agents: `%kademlia` owns the shared custom-verification
coordinator and also needs permission to accept evidence larger than 64 KiB.
The dashboard's Schemes page exposes an independent editor for each agent.
The mark also accepts JSON with `scheme` and `value`; byte values are decimal
strings and `value: null` removes an override.

Unconfigured schemes retain 64 KiB per record and 256 KiB per response, subject
to the existing local record limit. Explicit overrides check the encoded body
and evidence independently, plus the complete encoded record. Wire-size checks
still precede decoding. The Groundwire profile in `lib/record-budget` allows:

| Component | Maximum bytes |
| --- | ---: |
| Body | 65,536 |
| Evidence, including signature/envelope allowance | 1,052,672 |
| Complete record | 1,122,304 |
| Response batch | 4,194,304 |

Changing policy does not erase previously authenticated replicas. It governs
new admissions and outgoing response sizing. Record signatures cover the body,
not the evidence, so fresh evidence need not change the revision or signature.

### Aggregate resource budgets

The dashboard Settings page exposes these defaults, with individual reset
buttons. Changes are local, not a network-wide protocol negotiation.

| Budget | Default | Scope |
| --- | ---: | --- |
| `response-peer-bytes` | 16 MiB | Queued plus active responses to one peer |
| `response-total-bytes` | 128 MiB | All response deliveries in one agent |
| `pending-bytes` | 64 MiB | Unverified data/local publication payloads in each record agent |
| `lookup-bytes` | 16 MiB | Authenticated records collected by one lookup |
| `results-bytes` | 128 MiB | Authenticated records in all active lookups in one record agent |
| `replica-bytes` | 256 MiB | Replicas in each record agent |
| `verification-bytes` | 32 MiB | Shared custom-verifier inputs in `%kademlia` |

These are encoded-data accounting budgets, not a promise of exact runtime heap
usage. Map entries, cells, transport buffers, temporary decoding and verifier
state have additional overhead. The coordinator's existing 64-job and
8-per-scheme caps still apply.

Authenticated results, replicas, and coordinator inputs canonicalize identical
atoms of at least 4 KiB. Each pool charges a shared atom once, plus a compact
encoded structural charge per owner. Exact atom equality determines sharing;
distinct signatures do not prevent the embedded contact bundle from sharing.
Pools release references as owners finish, expire, are replaced or are removed.
Sharing does not cross agents or the separate replica/result pools.

Pending response batches retain a decoded remainder between verification
replies, with measured sizes, fingerprints, and sharing-aware memory charges.
The encoded payload is discarded; each callback consumes the head rather than
decoding the full batch and walking to a cursor. Identical large atoms share
within each batch, and each consumed record releases its batch charge before
entering verification admission. The decoded remainder must fit the pending-data
budget even when its wire encoding is much smaller. The entire batch is checked before any
proof is dispatched: at most 64 records, the configured wire limit (up to
4 MiB), and at most 64 MiB summed individual-record encodings. Encoded scanning
and decoded structural traversal are each limited to 100,000 visits/tokens;
shared subtrees are not recursively expanded. Completion, timeout, cancellation,
and breach remove the remainder together with its pending request.

Content-routing and content-discovery save version `%3` state. Loading `%1`
converts only the unconsumed tails of encoded response batches. Existing proof
jobs, request IDs, timers, deliveries, replicas, and metadata remain intact.
Already admitted batches are grandfathered during conversion if the new
decoded accounting exceeds the configured pending-data budget; subsequent
admissions still enforce that budget while the old work drains.
Loading either `%1` or `%2` also builds the provider-claim expiry index once,
preserving expired claims for normal expiry processing and retaining revision
history. No reset is required.

Pending-data or verification capacity returns `busy`. A lookup reaching its
authenticated result budget completes with its collected records and
`truncated=%.y`; it does not silently report a complete result. Replica pressure
first prunes expired/ineligible entries, then rejects with `capacity` if there
is still insufficient space. Unrelated live replicas are not evicted.

Lowering a budget does not discard admitted work. Replica replacement may
proceed without growing existing usage even when already above a lowered cap.
New work is subject to the new limits. There is no automatic capacity-retry
queue. Active response charges survive logical timeout and development reset:
Gall still owns those pokes. Acknowledgement or a continuity breach releases
them; locally queued expiry/cancellation releases only the queued charge.

Overview summaries expose pending, result and replica usage and outbound byte
drops. The Schemes page exposes shared verifier usage. These projections omit
record bodies and evidence payloads.

### Record-publisher verification

`app/groundwire-verifier` implements the ordinary `%scheme-verifier-request-1`
interface for scheme `%groundwire`. The default desk starts it and performs
the dependency-gated initialization described above. For manual configuration
or a pre-existing registration, the corresponding commands are:

```hoon
:kademlia &scheme-registry-command-1 [%register %groundwire %groundwire-verifier]
:kademlia &scheme-registry-command-1 [%join %groundwire]
:kademlia &peer-introduction-policy-1 [%require %groundwire (silt ~[%groundwire-1])]
```

For manual setup, also configure the introduction adapter and record budgets
described above. Automatic setup supplies the default seed described above;
manual installations can configure their own scheme bootstrap ships and bundles.
The publisher
identity is `[%groundwire ship]`, using the ship itself, not its Feistel node ID.
The existing scheme-record message hash covers the scheme and complete body.

Evidence is:

```hoon
[%groundwire-1 signature=[life=@ud value=@] bundle=(unit @)]
```

The bundle is a jammed `%contact-bundle-1` for the publisher. Its existing 1 MiB /
64-attestation bounds apply. Life is limited to 32 bits and signature bytes to
4 KiB; the complete envelope must also fit the configured record budget. A null
bundle asks the introduction adapter to use its local knowledge. It is suitable
for an ordinary publisher, but does not make an unknown confidential publisher
discoverable by itself.

The verifier validates the envelope, introduces the publisher through the same
bounded coordinator used by discovery, and only after readiness reads Jael's
key for the signature's life. Verification uses `cric` and supports both current
suites, without synthesizing fake keys. Imported publishers are not enrolled in
routing tables. The signature is checked against the requested message hash.

Malformed evidence or a bad signature returns `%invalid`. Missing keys,
unsupported local crypto suites, unavailable adapters, unresolved/rejected
introductions, and deadlines return `%unavailable`. In particular, an import
failure is not treated as proof that an otherwise signed record is fraudulent.
This uses existing historical-key semantics; it does not automatically revoke
old signatures on a continuity breach.

There are at most 32 pending verification requests, with coordinator deadlines
capped at five minutes. Bundles are owned by the coordinator while waiting, not
duplicated in verifier request state. Results are facts on
`/scheme/verify/v1/<id>/<generation>`; callers must watch before requesting.
Completions remove pending state, and stale worker replies cannot reopen it.
Reload renews deadlines without resending imports. Pokes, watches, and the
`/x/status` scry are local-only.

The adapter can be renamed without replacing this agent:

```hoon
:groundwire-verifier &groundwire-verifier-config-1 %my-introduction-agent
```

Changing it cancels in-flight work with `%unavailable`, rather than invalidating
records. Repeating the same configuration leaves work intact.

### Signing and evidence refresh

`lib/groundwire-record` provides:

- `+parse`: bounded envelope and bundle-target checks, not authentication.
- `+sign [our now body bundle]`: sign a local `%groundwire` body with Jael's
  current key; returns a unit record and refuses to impersonate another publisher.
- `+refresh [record bundle]`: replace the bundle while preserving body, signature,
  record key, and revision; returns null for malformed or wrong-target evidence.
- `+verify [our now input]`: check the signature using Jael **after** successful
  introduction. The verifier agent enforces that ordering.

To refresh, obtain a current export through the introduction adapter, call
`+refresh`, and republish through the usual record API. This is explicit, not a
background renewal loop. A changed bundle changes the record fingerprint, so it
is authenticated again. For an identical body, the replica service replaces
the old evidence with the newly authenticated record; it does not require a
revision bump or retain it as a conflicting body. Independent replicas may
temporarily carry different valid proofs. There is no claim that opaque bundles
have a globally comparable age, nor automatic ranking of sponsor-chain versions.

## Remaining integration

1. Extend the passing single-guest import and record-verifier scenarios to
   actual comet traffic.
2. Extend recovery coverage from single-guest import/verification to actual
   peer networking during rotation, breaches, and outages. The current timeout
   test covers the caller deadline, not `%gw-btc`'s internal five-minute watchdog.

The new library tests and existing regression suites run on a separate `%kad-tests`
desk on ~wet. Production agents have not been reset or switched to a new discovery
protocol.
The Groundwire fixture tests and Aqua import thread run separately from
`%gw-kad-tests`; the host's real Bitcoin-client agent is never replaced.
