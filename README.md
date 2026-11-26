# Kademlia for Urbit

This desk contains a Kademlia-style overlay for Urbit, including pure routing
libraries, three protocol agents, and an optional unified façade:

- `lib/feistel.hoon`: the supplied Feistel permutation over the complete
  128-bit Ames ship-ID and Kademlia node-ID domain.
- `sur/kademlia.hoon`: stable identity, routing, and lookup-state types.
- `lib/kademlia.hoon`: identity conversion, XOR distance, bucket selection,
  bounded routing-table updates, and a pure iterative node-lookup state
  machine. Its routing table is an adaptive 128-bit prefix tree whose leaves
  use most-recent-first lists with stored live and replacement counts.
- `sur/content-routing.hoon` and `lib/content-routing.hoon`: a separate pure
  layer for signed mutable pointers, content-provider announcements, and
  content verification without coupling Kademlia to an application data type.
- `sur/content-routing-agent.hoon`, `lib/content-routing-agent-logic.hoon`, and
  `app/content-routing.hoon`: the ordinary-Ames record transport, leased replica
  store, publication/query state machine, Jael-backed signatures, and Gall
  interface layered over node lookup.
- `sur/content-discovery.hoon`, `lib/content-discovery.hoon`,
  `sur/content-discovery-agent.hoon`, `lib/content-discovery-agent-logic.hoon`,
  and `app/content-discovery.hoon`: an open, signed hierarchical topic index
  whose catalog payloads can be resolved through the content-routing layer.
- `app/kademlia.hoon`: a headless Gall agent that runs iterative `FIND_NODE`
  lookups over ordinary Ames pokes, with its pure transitions in
  `lib/kademlia-agent-logic.hoon`.
- `lib/scheme-record-service.hoon`: the replica store, admission, and bounded
  publication/query scheduler embedded separately in both record agents.
  `lib/scheme-record.hoon` defines canonical keys and signed bodies, while
  `%kademlia` owns the scheme registry, routing overlays, and custom-verifier
  coordinator. Urbit convenience APIs use the same service as custom schemes.
- `sur/content-client.hoon`, `lib/content-client-helpers.hoon`, and
  `lib/content-client.hoon`: a client-agent wrapper which publishes typed
  casks through exact remote-scry pages, advertises them through content
  routing and optional names/topics, retrieves and verifies them, and exposes
  one typed callback API.
- `sur/bounded-poke.hoon` and `lib/bounded-poke.hoon`: the persistent,
  per-peer outbound-poke gate shared by all three protocol agents.
- `tests/lib/kademlia.hoon`: unit coverage for the core invariants.
- `tests/lib/content-routing.hoon`: unit coverage for content-routing records,
  validation, revision conflicts, and provider selection.
- `tests/lib/content-discovery.hoon` and the content-routing and discovery
  agent-logic and app tests: record selection, storage, operation, refresh,
  concurrency, callback, and Gall-interface coverage.
- `tests/lib/bounded-poke.hoon`: queue ordering, expiry, acknowledgement,
  cancellation, reset, and response-cap coverage.
- `tests/lib/content-client.hoon` and `tests/lib/content-client-helpers.hoon`:
  façade orchestration, callback, page-reuse, revision, and client-card tests.

## Discovery and data transport

For configuration, bootstrap ships, peers, announcements and replica inspection,
see the [administration dashboard](docs/dashboard.md). Its frontend lives in
`ui/` and uses local-only interfaces on the three existing agents.

Kademlia discovery and data retrieval are separate protocols. Iterative node
lookup and value-location lookup use ordinary Ames messages. A value lookup
returns signed content-routing records rather than application data. Those
records provide either explicit retrieval locators or a digest used for a
second provider lookup.

An exact `$spar:ames` is one supported locator. When it targets Gall, its path
includes the actual revision in `/g/x/<revision>/...`; callers must not assume
or synthesize that revision. Application-defined custom locators are also
supported.
The `%content-routing` agent transports those records over ordinary Ames pokes;
remote scry remains one possible final retrieval mechanism, not a requirement.

The three protocol agents are installed together. Applications can use the
`content-client` wrapper for the simple end-to-end API, keeping casks and remote
scry pages in their own agent and resolving content marks from their own desk.
The lower APIs remain available when an application needs custom transport,
record policy, or raw routing control. Content-routing and content-discovery
call `%kademlia` internally, so an application need not orchestrate their node
lookups. Overlay seeds and timing remain node-level configuration on
`%kademlia`.

See [`docs/content-client.md`](docs/content-client.md) for the façade API and the
publication, retrieval, name-resolution, topic-search, callback, and remote-
scry flows.

## Content routing

Content routing is layered above the generic node lookup.  A mutable application
name derives a 128-bit pointer key from its namespace, canonical publisher
identity (`[%urbit ship]` for the built-in scheme), and an
ordinary Hoon `path`.  A valid signed pointer selects either a `%direct` list of
retrieval locators or a `%content` digest whose current providers must be found
under a second derived Kademlia key:

```text
stable name -> signed pointer -> direct locator -> fetch
stable name -> signed pointer -> digest -> provider lookup -> locator -> fetch
```

A content digest is SHA-256 of `jam` over the complete `(cask)`, so both its mark
and noun are committed.  After retrieval, `+verify-cask` checks the result
without interpreting application data. Locators may be exact remote-scry
`$spar:ames` values or application-defined `%custom` addresses.
Routing records never embed content themselves.

Pointers have monotonically increasing revisions and optional expiry; a
`%deleted` target tombstones a mutable name. Provider announcements have
revisions and mandatory expiry; a higher `%withdraw` revision suppresses that
ship's older claim for one digest. Signature checking is
supplied to the pure library as a gate; access to Urbit identity keys remains an
agent responsibility.  Different signed bodies from one identity at the same
greatest revision are treated as equivocation.  A pointer conflict fails the
selection, while a conflicting provider is excluded without hiding other valid
providers. Provider selection authenticates and groups announcements in one
pass, then sorts only the unique provider identities for deterministic output.

The library implements the pure part of an iterative node lookup. `+start-lookup`
seeds a lookup from the routing table. Each call to `+dispatch` marks up to the
configured `alpha` closest unasked candidates as in-flight and returns their
IDs. The agent is responsible for turning those IDs into ordinary Ames
requests, correlating replies, and scheduling Behn timeouts.

On a valid response, the agent passes the responder and the returned IDs to
`+receive`. This marks the request successful, admits at most the first `k`
returned IDs to the lookup, and records the responder as a verified routing
contact. `+timeout` marks an in-flight request failed and applies the normal
routing failure and replacement policy. Responses and timeouts for candidates
which are not in-flight are no-ops, so late or duplicate events are safe.

The agent repeats dispatch and event handling until `+lookup-complete` is true,
then reads `+lookup-result`. The result is up to `k` closest successful node
IDs. Indirectly mentioned candidates remain local to the lookup and do not enter
the routing table until they answer successfully. The lookup retains all valid
discovered candidates so failed close peers can be replaced by farther ones,
while its active frontier is always the closest `k` nonfailed candidates.
Initial routing contacts are produced in exact XOR-distance order by traversing
the routing prefix tree, sorting only each bounded leaf roster. This avoids
collecting and globally sorting the entire routing table.
Lookup responses likewise deduplicate and sort fresh candidates once before a
linear merge. Dispatch, status settlement, completion, result construction,
and invariant validation traverse the ordered shortlist without intermediate
filter lists or repeated per-candidate status searches.
Incoming node queries walk matching XOR-prefix branches first and stop after
`k` live contacts, instead of collecting and globally sorting the routing table.

## Peer-discovery agent

The `%kademlia` agent implements the first ordinary-Ames protocol milestone.
Peers exchange typed `%kademlia-message-3` pokes containing scheme-scoped, versioned
`%find-node` requests and `%nodes` responses.  Each outbound peer request has a
unique request ID, a configurable Behn timeout (five minutes by default), and
an expected sender identity. Successful responses and poke nacks cancel their
timers; timeout wakes consume the timer normally. Late, duplicate, unsolicited,
and wrong-sender responses are ignored.

Caller lookup IDs and peer request IDs are limited to 64 bits. Caller-supplied
conflicts or oversized IDs nack the local command. Internally allocated IDs
wrap within 64 bits and skip entries still owned by active state; oversized
remote IDs are dropped without a protocol response.

`%nodes` responses carry a count and a bounded jammed page of up to 20 peer IDs
with references into a shared introduction-evidence table. The decoder checks
the 4 MiB encoded limit and structural bounds before `cue`, then validates IDs,
protocols, references, and counts. Required introductions gate candidate dispatch.
Malformed responses immediately fail a matching request; malformed unsolicited
responses are ignored. See [Groundwire introductions](docs/groundwire-introductions.md)
for configuration, separate evidence budgets, and remaining integration work.

Local `%kademlia-command` pokes can replace bootstrap ships, set the request
timeout with `%set-request-timeout`, set the positive per-bucket refresh
interval with `%set-refresh-interval`, start a caller-ID'd lookup, and forget a
completed result. `%set-verbosity` selects `%off`, `%info`, or `%debug`
application logging and persists independently from the generic `verb` wrapper.
`%find-for` is the internal callback form: it allocates a
lookup ID and pokes a typed `%kademlia-result` notice to the requesting local
agent when lookup completes. Lookup transitions return the exact completed ID,
so callback delivery performs one map lookup rather than scanning every
registered callback after each response or timeout. Commands are accepted only
from the local ship. Read-only
diagnostics are available through `/summary`, `/settings`, `/table`, `/seeds`,
`/delivery`, `/verbosity`, and `/lookup/<id>` Gall scries using the `%noun`
output mark. For example:

```hoon
.^(* %gx /=kademlia=/summary/noun)
.^(* %gx /=kademlia=/lookup/0v1/noun)
.^(* %gx /=kademlia=/delivery/noun)
```

See [`docs/kademlia.md`](docs/kademlia.md) for the complete identity model,
routing-table and bucket policy, iterative lookup state machine, refresh
scheduler, peer protocol, Gall API, and invariants.

## Content-record transport agent

The separate `%content-routing` agent keeps Kademlia itself agnostic about
application data. Local `%content-routing-command` pokes publish signed pointer
or provider records, start pointer/provider queries, forget completed operation
results, update transport limits, or set its independent persistent verbosity
with `[%set-verbosity ?(%off %info %debug)]`. The current level is available at
`/verbosity` through a `%noun` Gall scry. The agent asks `%kademlia` for the closest
nodes through its callback API, then sends versioned `%content-routing-message`
store/query RPCs to at most three peers per operation and twelve peers across
the agent. The scheme service shares that global budget among active operations.
Each RPC has a five-minute Behn timeout. Publication
completes only after every selected replica has been accounted for as accepted,
rejected, or timed out.

Remote protocol pokes pass through a persistent per-peer delivery gate. The
`/delivery` Gall scry reports tracked peers, active gates, queued responses,
queued requests, and cumulative queue expirations. Its `overflow-dropped`
counter records responses rejected after a peer already has 32 live responses
queued. Expired responses are pruned before enforcing the cap. Responses are
promoted ahead of requests, and both queues use the configured request timeout.
The cap is per remote peer, separately within each protocol agent, and excludes
the one currently active poke. An overflowed response is silently discarded;
the requester observes its normal request timeout. Locally initiated requests
have no count cap because they are already bounded by application concurrency,
but they expire from the delivery queue at the same deadline.

Content operation IDs and transport request IDs follow the same 64-bit local
conflict, internal allocation, and remote rejection rules as Kademlia IDs.
Pointer lookup keys are limited to 128 bits and provider-query content digests
to 256 bits before hashing or replica-map access. Oversized local query inputs
nack, while oversized remote queries are silently dropped.
`%store` and `%records` carry jammed atoms rather than structurally unbounded
record nouns. Receivers check atom size before `cue`; the wire protocol permits
at most 64 KiB per record, 64 records, and 256 KiB for an entire response.
Malformed stores are dropped, while a malformed response immediately fails its
matching pending request.
Response packing finds the longest byte-bounded record prefix by binary search,
requiring at most logarithmically many whole-prefix encodings.
Response IDs, kinds, and senders are matched against pending state before any
response payload is decoded. Unsolicited, late, duplicate, and wrong-sender
responses are therefore dropped without decode work.
Logic transitions explicitly return the operation-completion events produced by
each scheduler pass. The agent uses those events for direct callback-map lookups
instead of comparing and scanning the complete retained-result map after every
response or timeout.

Local publication views use the local 128-bit node ID. They are converted to
canonical `%urbit` records whose publisher identity is the ship, and signed
using the ship's current Jael Ames key. Receiving replicas obtain the public key
for the stated life from Jael and verify the domain-separated record digest.
Replica leases last
24 hours; locally originated records are republished every 12 hours. Defaults
also limit records to 64 KiB, provider identities to 64 per content key, and
the replica store to 10,000 keys. Reads and ordinary stores filter expired leases
under the accessed key. Capacity pressure and registry changes trigger a full
prune; new keys are rejected if the store remains full. The scheme service owns
the replica map and cached key count, as well as all peer requests and deadlines.
The local API retains origins, revisions, claims, and operation/result/callback accounting;
there is no parallel legacy replica store or request scheduler.
Origin refreshes collect active publication keys once per batch and persist a
queue of keys. At most eight origins are started per wake; an unfinished sweep
continues on a short follow-up wake. This bounds both event size and per-event
work without installing one timer per origin.

Operation results are exposed at `/operation/<id>`. Stored records can be read
at `/records/<key>`, pointer records at `/pointer/<key>`, and provider records at
`/providers/<digest>`, all under the agent's `%gx` namespace with `%noun` output.
The transport returns records and locators only—it does not fetch final content.

See [`docs/content-routing.md`](docs/content-routing.md) for the complete naming
model, pointer and provider semantics, publication and query flows, signature
and conflict policy, transport bounds, and application integration guidance.

## Topic discovery

`%content-discovery` provides application-independent browsing above content
routing. A topic is a nonempty list of up to eight `%tas` segments, with at
most 64 bytes per segment. Each exact path derives its own 128-bit Kademlia key.
Applications publish only an opaque catalog reference:

```hoon
[format=%my-catalog-v1 digest=<content-digest> entries=42]
```

The catalog body is not interpreted by discovery. Its digest can be resolved
and fetched through `%content-routing`, preserving referential transparency for
the catalog payload while allowing its contents to use any application mold.

Advertising `/software/urbit/hoon` publishes one signed catalog record at that
exact path and signed edges at `/software` and `/software/urbit`. No global
empty-root record is created. An exact browse returns the current catalog from
each publisher plus the immediate child names and the authenticated publishers
supporting each child. Catalogs are ordered by publisher and children
lexicographically. The greatest revision wins per publisher and topic; distinct
records at the same greatest revision are reported as conflicts.

The local command API is `%advertise`, `%withdraw`, `%browse`, `%observe`, `%forget`,
`%set-config`, `%set-verbosity`, and `%reset`. Publication is a batch operation:
its single external ID completes only after the catalog and every generated
edge have each completed bounded Kademlia replication. Peer responses are
bounded to 64 records per key, with an additional default limit of eight
records from one publisher under a key. Records use Jael-backed Ames-key
signatures, leases, periodic refresh, bounded wire atoms, request timeouts, and
the same scheduler implementation as content routing, with an independent
per-agent concurrency budget and replica store.

See [`docs/content-discovery.md`](docs/content-discovery.md) for the complete
data model, publisher and format semantics, publication and browsing flows,
selection rules, API, resource limits, and application integration guidance.

## Routing buckets

A routing table starts as one empty leaf created by `+empty-table`. Leaves
partition the 128-bit node-ID space by most-significant-bit prefixes. When a
newly verified contact reaches a full leaf whose range contains the local node,
that leaf splits and its contacts are redistributed by the next prefix bit.
Splitting repeats down the local node's branch when necessary.

Each leaf records when a lookup was last started in its range. One global Behn
wake scans the prefix tree and refreshes stale leaves serially, using Gall
entropy to choose a target within each stale prefix. Completion of one
maintenance lookup starts the next overdue leaf; when none remain, the agent
schedules its sole wake for the earliest future deadline. Ordinary lookups also
refresh their target leaf, and split children inherit the parent's timestamp.
Installing seeds into an empty table advances the wake so initial bootstrap
does not wait for the default one-hour interval.
Leaf metadata and live contacts are enumerated with accumulator-based prefix
tree traversals, remaining linear even when splitting produces a deeply skewed
tree.

A full leaf outside the local node's range does not split. New verified contacts
enter its bounded replacement roster and may be promoted after live contacts
fail. Splits are permanent: underfull siblings are not merged. XOR distance is
still used to order lookup candidates; the prefix tree only controls routing
table capacity and coverage.

## Remote-scry constraint

Remote scry is read-only. Gall `+on-peek` is a pure namespace lookup and cannot
mutate the publisher's state or learn the requester's identity. It therefore
serves only as a possible final read after ordinary Ames discovery has supplied
an exact locator. Kademlia record `STORE` and `FIND_RECORDS` are ordinary Ames
messages handled by `%content-routing`; custom retrieval protocols remain
independent of the routing layer.

## Identity domain

Node IDs, lookup keys, and routable Ames identities are 128 bits. This includes
comets, so the Feistel PRP is a bijection over the complete identity domain:
every routable `@p` maps to one node ID and every 128-bit node ID maps back to
one `@p`. `+valid-node` rejects atoms wider than 128 bits. The protocol tweak
and round count are consensus parameters; changing either creates a different
overlay.

`contact.id` is the canonical contact identity. Contacts do not also store a
ship, since that would duplicate information and permit inconsistent pairs.
Decode the node ID with `+node-to-ship` when addressing an Ames peer.

## Building the desk

Install [Mortar](https://github.com/tinnus-napbus/mortar), then assemble the
complete desk from the local sources and pinned `%base-dev` dependencies:

```sh
mortar build
```

The assembled desk is written to `dist/`.  Dependency revisions are pinned in
`mortar.yaml`; update the pin deliberately rather than building against a
moving Urbit branch. This is the production desk: it contains no tests, observers,
Aqua helpers, or frontend.

Tests live in `test/desk/`; guest observer agents and their types live in
`aqua-test/`. Build the separate host test desk with:

```sh
mortar build --config mortar-tests.yaml
```

Mount `dist-tests/` as `%kademlia-mortar` to retain the test commands below.
Its empty `desk.bill` prevents installing production agents a second time.
Run unit tests with `-test /=kademlia-mortar=/tests`.

The metadata-growth tests run thousands of deterministic transitions without
creating additional ships or waiting for timers:

- Agent tests perform 1,024 lookups/queries per scenario, checking explicit
  result retention, `%forget`, managed callback cleanup, duplicate completion,
  and save/load behavior.
- Metadata tests perform 4,096 name/topic updates and deletions, and distinguish
  the single current head from history retained for 1,024 distinct identities.
- Provider-claim tests check repeated publication/withdrawal and simulated
  expiry: live claims disappear, but per-digest revisions and horizons remain.
- `tests/lib/content-client-growth.hoon` exercises 4,096 requests through the
  wrapper: put/get/remove, metadata writes and reads, conflicts, nacks, remote
  retrieval success/timeouts/digest failures, and queued writes. It checks all
  wrapper bookkeeping maps, exact callback outcomes/counts, page-locator reuse,
  no retrieval caching, reload without resending, and ignored late replies.
  The test client retains only its last callback and a count. Shared-agent
  replies and remote-scry results are supplied by the fixture; this does not
  measure Gall's published-page storage or replace network integration tests.
- Scheme-service tests check 256 successive revision replacements without
  record accumulation, reclamation of 64 expired keys with exact cached counts,
  and provider/topic tombstones retained past lease expiry until signed expiry.
- Failure-cleanup tests cover timeouts, negative delivery acknowledgements,
  malformed/rejected responses, late replies, and stale verification results.
  Agent tests exercise reloads and breaches with both queued and acknowledged
  requests; logical completion does not prematurely release Gall delivery gates.

`-kademlia-mortar!content-page-lifecycle-test` checks actual Gall published pages
with two Aqua guests. It verifies retention across reload, removal of page data
on `%remove`, and republishing at a new locator while the old page stays culled.
The guest observer inspects Gall's namespace once after each causal completion;
there are no host-side Aqua scries or polling timers. Culled-path high-water
metadata is intentionally retained and is not treated as leaked content.

These characterize current retention policy; they do not introduce pruning or
measure runtime heap usage. Library replica tests use a permissive signature
verifier to isolate bookkeeping, not to test cryptographic authentication.

Resource-accounting stress tests also run in the ordinary `/tests` suite, without
virtual ships or wall-clock waits. They cover 256 shared-atom ownership changes,
128 replica replacements with capacity rejection and pruning, 32 verifier
lifecycle rounds, 24 rounds of concurrent lookups, and 64 outbound-queue rounds.
The test-only `resource-accounting-oracle` reconstructs charges from retained
nouns rather than trusting production counters or receipts. Tests check shared
reference counts, per-operation and global byte totals, and cleanup after
completion, expiry, duplicate/late replies, verifier replacement, and reset.
Both record-agent tests also exercise actual save/load with retained evidence,
then invalidate it and verify that its charge is released. These test accounting
correctness, not actual runtime heap consumption.

When switching from the old layout, replace existing output/mount contents
rather than overlaying them: old `dist/` directories contain test files.

### Checking dependency completeness

Build into empty directories when auditing manifests. A successful incremental
build or commit can be misleading if the output directory or mounted desk still
contains dependencies from an older assembly.

```sh
audit=$(mktemp -d)
for manifest in mortar.yaml mortar-tests.yaml mortar-pill.yaml mortar-aqua-test.yaml mortar-aqua-base.yaml; do
  mortar build --config "$manifest" --output "$audit/${manifest%.yaml}" || exit 1
done
```

For each assembly, use a disposable, uninstalled desk on the test ship. Replace
its mounted contents entirely (preserving the mount's `.urb` metadata), commit,
and compile its agents and marks with `test-build`. Do not overlay files onto a
previously populated desk. Also compile the wrapper library explicitly where
included: compiling the shared agents does not exercise every wrapper dependency.

Check the test desk's Aqua threads and run its `/tests` suite.
Only `mortar-tests.yaml` includes the host-side Aqua dependencies.
For the Aqua base, check the five agents in `desk.bill` and `gen/pill/solid`.
Compilation checks dependency closure; executing the Aqua tests remains a
separate check of network behaviour.

### Aqua assemblies

For Aqua, also assemble the runtime-only desk that will be installed in the
virtual ships:

```sh
mortar build --config mortar-tests.yaml
mortar build --config mortar-pill.yaml
mortar build --config mortar-aqua-base.yaml
mortar build --config mortar-aqua-test.yaml
```

Mount `dist-tests/` as `%kademlia-mortar`, `dist-pill/` as `%kademlia`,
`dist-aqua-base/` as `%kademlia-aqua-base`, and `dist-aqua-test/` as
`%kademlia-test`. The Aqua base is a complete Arvo source desk with a minimal
`/desk/bill`; it omits unrelated background agents whose timers otherwise
dominate a network test. The test-only desk contains the completion observer,
while `%kademlia` contains only the production agents.

The Aqua integration coverage is split so each run boots only the fleet it
needs.  `kademlia-network-test` creates three virtual ships and verifies
iterative discovery over the strict route `~bud -> ~dev -> ~wes`:

```hoon
:aqua &pill +pill/solid %kademlia-aqua-base %kademlia %kademlia-test
-kademlia-mortar!kademlia-network-test
```

`content-routing-network-test` creates two ships, publishes a signed mutable
pointer and provider record from `~wes`, then has `~bud` resolve the pointer's
content digest and use it to discover the provider locator:

```hoon
-kademlia-mortar!content-routing-network-test
```

`content-failure-network-test` exercises an unavailable provider with two fake
ships. After establishing a replicated provider announcement, it pauses that
provider using Aqua's built-in event controls and starts two distinct
publications. Guest-local assertions check one outstanding delivery and one
queued request, then check that both survive a Kiln stop/revive of Kademlia.
It waits for both publications' exact local-only replication results and checks
that timed-out queued requests are removed while the already handed-off Gall
poke remains accounted for. Retrieval from the paused provider must report
`%request-timeout`. After unpausing, fresh retrieval and publication must work.
The test uses ordinary Ames/Behn helpers, callback barriers, and a five-minute
whole-test timeout; there is no timer-based scry polling. Queue probes also
check the one-active-per-peer and 32-response-per-peer bounds (this is not a
response-queue saturation test).

```hoon
-kademlia-mortar!content-failure-network-test
```

`content-delivery-reload-test` extends reload coverage to `%content-routing`
and `%content-discovery`. It stops only the receiving content agent, keeping
Kademlia available so two publications reach the store phase. A guest observer
uses the existing `/verb/events-plus` feed to identify dispatch and reload,
then checks the actual saved state locally: two pending stores and callbacks,
one outstanding Gall delivery, and one queued store. Reload must preserve the
complete state without replaying deliveries. After timeout, both callers must
receive one-local-acceptance/one-remote-timeout results and disposable operation
state must be empty. After reviving the receiver, the observer waits for the
old delivery gate to drain before starting another publication's logical
deadline. The thread waits for the observer to acknowledge arming before
reviving the receiver, then requests a fresh drain check after revival. This
also catches acknowledgements arriving during the revival handshake without
losing an early completion notification. Publishing again exercises late
responses, queue recovery, and successful two-peer replication. This uses no
production test hooks, host Aqua scries, or polling timers.

```hoon
-kademlia-mortar!content-delivery-reload-test
```

Rebuild the guest test desk and solid pill when changing its observer. The
thread is also runnable from a scratch test desk containing the same assembly.

`content-identity-network-test` uses two **non-fake** ships provisioned by
Aqua's simulated Azimuth. It starts the standard Azimuth and Ethereum-watcher
agents in the minimal guest base, and checks:

- A replicated provider record is signed with the publisher's real life-1 key,
  with Jael reporting rift 0 and fake mode disabled.
- A continuity breach advances the peer to life 2/rift 1. Rebooting the same
  identity without respawning it permits fresh publication and verification.
- Relabelling a life-2 signature as life 1 produces an explicit `%invalid`
  rejection through the real content-routing protocol.

**Fixture prerequisite:** the pinned Arvo `aqua-azimuth` key generator hashes
only 32 bits, discarding the key life placed above those bits. Different lives
therefore produce identical keys. Apply `test/fixtures/aqua-key-lives.patch`
to the mounted **host desk supplying `%aqua`** (normally `%base`), then commit
that desk so Aqua recompiles. For example, from that mounted desk:

```sh
git apply /path/to/kademlia-urbit/test/fixtures/aqua-key-lives.patch
```

The patch derives deterministic keys from a 256-bit hash of `[ship life]`.
Start a fresh test fleet afterward; do not restore snapshots made with the old
generator. This is a test-fixture correction, not a Kademlia protocol change.
The observer explicitly checks that lives 1 and 2 have different public keys.

```hoon
-kademlia-mortar!content-identity-network-test
```

Run its additional delivery-recovery scenario with:

```hoon
-kademlia-mortar!content-identity-network-test %delivery
```

To test a missed breach while the surviving agent is suspended:

```hoon
-kademlia-mortar!content-identity-network-test %reload
```

This variant suspends the surviving `%content-routing` agent before Jael
observes the breach. On resumption, it must clear the old delivery using its
persisted rift and a current Jael scry, before fresh replication begins.
The `%reload` scenario passed on 2026-10-27, including the immediate empty-gate
assertion and subsequent replication in both directions.

That scenario blocks two stores before the breach and checks the exact timeout
callbacks: the queued store expires, while the handed-off Gall poke remains
accounted for. After the breach, it requires fresh two-peer replication and
zero outstanding/queued deliveries. It deliberately does not reset the
surviving ship's agents or queues to make recovery pass.

Current verification (2026-10-26): both signature verification and `%delivery`
recovery pass with the corrected fixture. The three network agents subscribe
to Jael on initialization and reload. A breach clears the peer's active gate
and both queues, cancels its queue timer, and fails outstanding requests through
normal completion handling. The recovery scenario confirms two-peer replication
after the reboot and no remaining deliveries on the surviving ship. Ordinary
key updates do not clear queues, and delivery IDs remain monotonic so stale
acknowledgements cannot release new gates.

The test has a ten-minute overall timeout and one-minute publication waits.
Application synchronization uses
guest callbacks and one-shot local assertions. The standard `breach-and-hear`
helper itself polls Jael while waiting for simulated Azimuth propagation.
This covers the key change accompanying a breach, **not rotation without a
breach**: the pinned Aqua API exposes `%spawn` and `%breach`, but no public
rotation-only action. It does not assert that a breach revokes historical
signed records; record signatures identify a key life, not a rift.

On the current development zod it is staged as
`-kad-audit!content-failure-network-test`. Verification passed in approximately
44 seconds, including the deliberately elapsed 30-second lookup deadline and
5-second retrieval deadline. The existing content-client network scenario also
passed with the updated observer.

Pill-build compatibility note: the installed generator failed with
`larval-need-zuse` when it submitted secondary-desk files before the base files.
For verification, a scratch `%kad-audit` copy of `lib/pill` changed the initial
`+solid` file-loading order from `(snoc (turn dez tail) bas)` to
`[bas (turn dez tail)]`. Its `gen/pill/solid` built the same three-desk solid
pill. This does not change the production agents or the standard Aqua helpers.

`content-scheme-network-test` exercises custom-scheme routing and discovery with
a client-only `~bud` and a joined replica `~wes`. A test-only verifier handles
the real Gall watch/request/result protocol. The thread checks remote
publication, exact-record retrieval, missing names/topics, explicit invalid
verdicts, unavailable verifiers, preservation of approved replicas during an
outage, and successful publication after verifier re-registration. A final
phase generates approximately 73 KiB padded proofs inside the guests and enables the larger
record profile on all three agents, then checks remote publication and exact
retrieval for both record families. Every query
must include a response from `~wes`; local-only success cannot pass. The whole
thread is limited to five minutes. Its deliberately forgeable proof scheme and
observer are included only in test builds, never in the production desk.

```hoon
-kademlia-mortar!content-scheme-network-test
```

`content-discovery-network-test` advertises a three-segment topic from `~wes`,
then browses every level from `~bud`, checking the automatically generated
parent edges and the exact leaf catalog without host-side polling:

```hoon
-kademlia-mortar!content-discovery-network-test
```

`content-client-network-test` exercises two wrapped clients on a separate test
desk. It independently publishes content, sets a mutable name, and advertises
a topic; checks remote retrieval and discovery; changes and deletes metadata;
and withdraws each ship's provider claim. It verifies that retrieval does not
cache content. Suspending and reviving the dependency desk checks real Clay
availability notifications and recovery. The observer validates local-commit
callbacks before replication results, requiring two acceptances.

```hoon
-kademlia-mortar!content-client-network-test
```

`content-client-multi-client-test` runs two wrapped apps on `~wes` and a reader
on `~bud`. It tests shared-name/topic compare-and-set conflicts and explicit
overwrite, including stale deletes. Both apps publish the same content;
withdrawing one preserves the other's exact remote-scry locator. Metadata
withdrawal leaves content accessible until the final provider claim is removed.
All assertions run inside guests and signal completion without host scry polling.

```hoon
-kademlia-mortar!content-client-multi-client-test
```

The v1 wrapper reports local commits and later replication results through
per-request callbacks. It does not expose the former publication-progress
subscription feed; applications can forward callbacks on their own event feeds.

The Aqua pill includes both secondary desks. Virtual ships therefore boot with
the production agents and test observer already installed; the threads do not
modify `%base` or copy source files into the ships.
