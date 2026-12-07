# Kademlia layer

`%kademlia` is the peer-discovery and iterative node-lookup layer. It maintains
a bounded routing table, maps Urbit ships into a 128-bit XOR metric, and finds
the live nodes nearest an arbitrary 128-bit target. It knows nothing about
content, topics, or application records; higher layers use its results to pick
the peers that should store or answer for a key.

## Identity and distance

Every routable `@p`, including 128-bit comets, is mapped bijectively to a
128-bit node ID by a Feistel permutation. The reverse mapping is deterministic,
so contacts store only their canonical node ID. The Feistel round count and
tweak are protocol parameters: the tweak domain-separates this identity scheme,
and changing either parameter creates a different overlay.

Distance is XOR:

```hoon
(con a b)
```

Smaller XOR values are nearer. The metric is symmetric and gives every target
a deterministic ordering of nodes without implying geographic or network
proximity.

## Routing table

The table is a prefix tree over the 128-bit node-ID space. A leaf bucket stores:

```hoon
[ refreshed=@da
  live=[count=@ud items=(list contact)]
  replacements=[count=@ud items=(list contact)]
]
```

Contacts are `[id seen fails]`. Both rosters are ordered newest observation
first; ties prefer fewer failures and then the lower node ID. Counts are cached
and checked as structural invariants.

The live roster holds up to `k` directly verified contacts. The replacement
roster holds up to `replacement-k` verified candidates that can be promoted
when live contacts fail. A node learned indirectly from another peer does not
enter either roster merely because it was mentioned; it becomes a routing
contact only after answering a direct request.

### Splitting

The table begins as one bucket covering the entire ID space. When a successful
new contact reaches a full bucket:

- if the bucket's range contains the local node, it splits on the next
  most-significant ID bit and insertion is retried;
- otherwise the live roster remains unchanged and the contact enters the
  replacement roster.

Only the branch containing the local node can continue splitting. The sibling
at each split remains a leaf. This is standard Kademlia's asymmetric capacity:
the table has fine resolution near the local identity without allocating 128
full buckets in advance. Splits are permanent; underfull siblings are not
merged.

Splitting partitions both rosters in one traversal, preserves their ordering,
and promotes replacements if either child gains spare live capacity.

### Successes and failures

A successful direct interaction resets a contact to zero failures and moves it
to the front according to the current observation time. An existing live
contact is updated without scanning the replacement roster.

A failed request increments the live contact's failure count. Below the
configured threshold it stays live, reordered by the roster comparator. At the
threshold it is evicted; the newest replacement in that bucket is promoted if
one exists. Failures never merge the prefix tree.

## Iterative lookup

A lookup contains a target, a cached in-flight count, and a nearest-first list
of candidates. Candidate states are `%unasked`, `%in-flight`, `%succeeded`, or
`%failed`.

The lookup proceeds as follows:

1. Seed candidates from the routing table in exact XOR-distance order.
2. Dispatch up to `alpha` closest unasked candidates in the active frontier.
3. Send each a `%find-node` Ames request.
4. On `%nodes`, mark the responder successful, record it as a routing contact,
   validate the returned IDs, and merge at most `k` fresh IDs into the ordered
   candidate list.
5. On timeout or poke nack, mark the candidate failed and apply routing-table
   failure policy.
6. Repeat until no request is in flight and no unasked candidate remains in the
   closest nonfailed `k`-candidate frontier.

The result contains up to `k` closest successful nodes. The lookup may retain
more than `k` candidates so farther nodes can replace failed close nodes, but
dispatch and completion consider only the active frontier. Late, duplicate,
wrong-sender, and unsolicited responses do not change the lookup.

Initial candidates are produced by nearest-first traversal of the bucket tree,
sorting only bounded leaf rosters. Incoming `%find-node` requests use the same
prefix-aware traversal and stop after `k` contacts instead of sorting the whole
table.

## Ames protocol and bounds

Peers exchange:

```hoon
[%find-node version scheme joined id target]
[%nodes version scheme id count packed]
```

These use `%kademlia-message-3` and version `%kademlia-v3`; older peer messages
are not supported. `joined` says whether the requester participates in the
requested overlay. Client-only requesters are not admitted as routing peers.
Unjoined or unknown overlays do not answer peer-discovery requests. A response
must match both the expected sender and scheme before its payload is decoded.

The packed atom is a jammed page:

```hoon
[peers=(list [id=@ux introductions=(list @ud)])
 evidence=(list [protocol=@tas payload=$%([%raw bytes=@] [%jam value=*])])]
```

Canonical jammed evidence uses `%jam`, letting the response's outer `jam` share
identical subtrees (such as sponsor attestations) across otherwise distinct
bundles. `%raw` preserves arbitrary or noncanonical bytes. Receivers restore
the original evidence atoms before handing them to adapters. Sharing does not
imply trust or alter evidence contents.

Each reference indexes the shared evidence table from zero. At most 20 peers
and 20 distinct protocols per peer are accepted. IDs must fit 128 bits, evidence
payloads 1 MiB after reconstruction, expanded evidence 64 MiB in aggregate, and
the complete encoded page 4 MiB. Size and structural checks
precede `cue`; shape, count, uniqueness, and reference checks precede adapter work.
Unused or duplicate evidence entries are rejected. Ordinary peers have no
evidence references. Request IDs and caller lookup IDs are limited to 64 bits.
Outbound requests remember their lookup, expected peer, send time, and Behn
deadline. Response metadata is matched before payload decoding.

Scheme-local introduction requirements control on-demand export and candidate
readiness. A failed required export omits that peer; an introduction failure
does not penalize routing liveness. See [Groundwire introductions](groundwire-introductions.md).
There are at most 16 outstanding response deliveries globally, including active
pokes and queued responses, bounding encoded payloads to 64 MiB. Request delivery
admission is unchanged. Overflow drops the response; the requester may time out.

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

## Bucket refresh

Each leaf records when a lookup was last begun in its range. One global Behn
timer scans all joined overlays, finds the oldest overdue leaf, derives a random target inside its prefix,
and starts a maintenance lookup. Completion advances to the next overdue leaf;
when none is due, the next timer is set to the earliest future deadline.

This avoids one timer per bucket or scheme. No refresh wake is needed when no
overlay is joined. Changing bootstrap seeds marks an empty joined table due,
so an immediate wake actually initiates discovery. Ordinary lookups also touch their target
bucket, and split children inherit their parent's timestamp.

## Gall API

Local `%kademlia-command` operations include:

- `%set-seeds` for bootstrap ships;
- `%set-request-timeout` and `%set-refresh-interval`;
- `%find` with a caller-supplied lookup ID;
- `%find-for`, which allocates an ID and delivers a typed callback;
- `%find-scheme [scheme id target]` and `%find-scheme-for
  [scheme target recipient reply-path]`, the explicit-overlay counterparts;
- `%find-scheme-progress-for [scheme target recipient reply-path]`, an opt-in
  early-peer callback followed by the ordinary final result;
- `%forget`, `%set-verbosity`, and `%reset`.

`%find-for` stores `[recipient reply-path]` against the lookup ID. Completion
uses the exact completed ID for one callback-map lookup, then pokes the target
application with `%kademlia-result`. The reply path is application correlation
data rather than Gall's effect wire. Existing `%find` and `%find-for` select
`%urbit`. IDs, pending requests, callbacks, and bounded delivery queues are
shared across schemes; caller-supplied IDs must therefore be unique globally,
not merely within a scheme. Completion removes the lookup's scheme context.

The progress variant sends `%kademlia-progress-1` notices with the same
`[reply-path [target contacts]]` shape as the final result. Only peers which
have answered successfully are included, with at most three distinct peers
reported over the lookup's lifetime. Progress contacts are provisional, not
necessarily members of the final closest set. Existing callback commands do
not emit progress notices.

Diagnostics are exposed under `%gx` at `/summary`, `/settings`, `/table`,
`/seeds`, `/verbosity`, `/delivery`, and `/lookup/<id>`, with `/noun` appended
as the output mark when scrying through Gall. `/delivery` reports current
tracked peers, active per-peer poke gates, queued responses, queued requests,
and cumulative queue expirations. Its `overflow-dropped` field counts responses
discarded after the per-peer queue reaches its limit of 32. The cap excludes
the one active poke and is local to `%kademlia`; each higher-layer agent has an
independent gate. Overflow is silent, so the requesting peer eventually sees
its ordinary request timeout. Locally initiated request queues are limited by
that same expiry rather than by count.

## Configuration and invariants

The pure library configuration is:

```hoon
[k replacement-k alpha rounds tweak]
```

The production agent uses `[20 20 3 12 %kademlia-urbit-v1]`: 20 live contacts,
20 replacements, three parallel requests, 12 Feistel rounds, and the named
identity-domain tweak. It evicts a live contact on its third failed request.
Validation checks 128-bit identities, roster counts and capacity, uniqueness,
ordering, live/replacement disjointness, contact prefix membership, legal
prefix-tree topology, candidate ordering and uniqueness, and agreement between
the cached and actual in-flight count.

## Interface access control

All three production agents put `peer-agent` outside their `verb` and `dbug`
wrappers. Remote ships may poke only `%kademlia-message-3`,
`%content-routing-message`, or `%content-discovery-message`, respectively.
Commands, local metadata operations, debug controls, inspection scries, and
all watches (including `/verb/events` and `/verb/events-plus`) are local-only.
Reload kicks previously accepted remote subscriptions without disturbing local
subscribers. Local applications remain trusted to use the configuration APIs.

Peer protocol access is intentionally public. Responses must match the pending
request and its authenticated sender ship; content responses also match the
expected response kind. Signed records are authenticated independently of the
peer that relays them. A remote peer cannot impersonate a local lookup callback:
the metadata agents require the local ship as sender. Local applications are
trusted; callbacks do not require a specific sending agent.
Gall delivers acknowledgements on the originating request's wire; Arvo delivers
timer and remote-scry responses through system callbacks, not public pokes.

These rules do not make published content private or introduce per-app
authorization for local administrative commands.

## Scheme registry and verification coordinator

The scheme registry and custom-verifier coordinator are implemented in
`%kademlia`. Scheme-specific peer discovery and record admission are live.
Both `%scheme-record-command-1` and the existing Urbit convenience APIs use
`%find-scheme-for` and the scheme-aware record transport. The wrapper keeps its
existing caller-facing commands; `content-record-adapter` converts its typed
record views to and from canonical `%urbit` envelopes. Origin renewal uses the
same path as initial publication.

Joining/leaving controls routing and replica participation. Leaving removes
the scheme's replicas; verifier unregistration alone does not. The old peer
message branches are no longer accepted. This development cutover requires resetting and
republishing existing records, not migrating old signed bodies.

Local applications can send `%scheme-registry-command-1`:

```hoon
[%register scheme=@tas verifier=@tas]
[%unregister scheme=@tas]
[%set-seeds scheme=@tas seeds=(set @p)]
[%join scheme=@tas]
[%leave scheme=@tas]
```

Registration and replacement preserve seeds and participation settings.
`%unregister` removes the verifier binding, not the registry entry. `%urbit`
is reserved for built-in Jael verification. Its seeds stay synchronized with
the existing `%kademlia-command %set-seeds` interface.

Watch `/schemes/v1` for `%scheme-registry-1` facts, including an initial snapshot,
or scry `/schemes/v1` with return mark `%scheme-registry-1`. Each snapshot contains
`[revision registry]`. Snapshot revisions change on routing configuration edits
too; verifier generations change only when a verifier is registered or removed.
These surfaces are local-only.

Custom verification requests use `%scheme-verification-request-1`:

```hoon
[ recipient=@tas
  token=@uv
  deadline=@da
  input=[publisher=[scheme=@tas identifier=@] message=@uvI evidence=*]
]
```

The recipient gets `%scheme-verification-result-1` with `[token result]`, where
the result is `%valid`, `%invalid`, `%unavailable`, or `%busy`. A positive verdict
only authenticates the supplied digest: callers still check record structure,
query context, expiry, and admission policy. Built-in Urbit verification does
not use this external-verifier endpoint.

The coordinator opens a watch on the configured verifier at
`/scheme/verify/v1/[id]/[generation]`, then pokes it with
`%scheme-verifier-request-1` carrying `[id generation deadline input]`. The
verifier responds on that watch with a `%scheme-verifier-result-1` fact carrying
`[id generation verdict]`. Verdicts are `%valid`, `%invalid`, or `%unavailable`.
Accept the watch before receiving the poke, without waiting for a request to
exist. Direct result pokes to `%kademlia` are not accepted.

Replies are bound to the outgoing Gall subscription and registration generation.
Replacement closes old watches and redispatches pending requests without
extending their deadlines. Completion closes the watch. A single Behn wake
covers pending deadlines, and pending requests survive agent reloads.

The defaults are 64 pending proofs globally, eight per scheme, 256 waiting
callers, and a 30-second timeout capped by the caller deadline. Identical proofs
share verification work. A stopped or missing verifier is checked through
Gall before dispatch; nacks, kicks, and timeouts also produce `%unavailable`,
not `%invalid`. There is no outage queue. Diagnostics are available through the
local `/schemes/v1/verification` scry with return mark `%noun`.

### Scheme routing

`lib/scheme-routing.hoon` implements the routing-state portion independently of
Gall and is used by the live lookup engine. The engine keeps a synchronized
registry snapshot for its pure transitions; the coordinator remains authoritative.

The library holds a separate table for each joined scheme. Bootstrap ships remain
in the registry rather than being duplicated in routing state. Reconcile routing
state after each registry change before using the other arms. Leaving drops that
table; verifier replacement or removal preserves it. A registered, unjoined
scheme can start a client-only lookup using its seeds, without retaining a table
or serving peer-discovery requests.

Each lookup captures its scheme and membership epoch. Responses from another
scheme are ignored. Responses and timeouts from before a leave/rejoin can settle
their original lookup but cannot modify the new table. A client-only requester's
incoming query does not admit it as a routing contact. The transport caller must
still authenticate the sender and match the pending request ID.

The refresh scan selects the oldest due bucket and earliest future deadline
across all joined tables, allowing one global refresh scheduler. This layer does
not own delivery queues, counters, timers, or callbacks: those remain agent-wide.
Inspect a joined table locally at `/schemes/v1/<scheme>/table/noun`. The convenience
`/table` and the dashboard's original Peers page continue to show `%urbit`.
The dashboard's Schemes page selects any registered scheme. Tests cover isolation, membership changes, stale responses,
client-only operation, scoped seeds, and global refresh selection.

## Source map

- [`desk/sur/kademlia.hoon`](../desk/sur/kademlia.hoon): pure routing types.
- [`desk/lib/kademlia.hoon`](../desk/lib/kademlia.hoon): identity conversion,
  buckets, nearest traversal, lookup transitions, and invariants.
- [`desk/sur/kademlia-agent.hoon`](../desk/sur/kademlia-agent.hoon): Gall
  commands, peer messages, callbacks, and persistent state.
- [`desk/lib/kademlia-agent-logic.hoon`](../desk/lib/kademlia-agent-logic.hoon):
  request scheduling, completions, and refresh policy.
- [`desk/sur/bounded-poke.hoon`](../desk/sur/bounded-poke.hoon) and
  [`desk/lib/bounded-poke.hoon`](../desk/lib/bounded-poke.hoon): shared
  persistent per-peer delivery gating, queue expiry, and response limits.
- [`desk/app/kademlia.hoon`](../desk/app/kademlia.hoon): Ames, Behn, Gall,
  diagnostics, and logging.
- [`desk/lib/scheme-coordinator.hoon`](../desk/lib/scheme-coordinator.hoon):
  local registry snapshots, verifier subscriptions, callbacks, and deadlines.
- [`desk/lib/scheme-routing.hoon`](../desk/lib/scheme-routing.hoon):
  scheme-scoped tables, lookup membership epochs, and global refresh selection.
- [`desk/lib/peer-agent.hoon`](../desk/lib/peer-agent.hoon): outer access
  boundary shared by all three production agents.

## Scheme dashboard

The **Schemes** page exposes verifier registration/replacement, participation,
per-scheme bootstrap ships, routing buckets, pending verification, and routing
and discovery replicas. Registration does not join an overlay. Leaving removes
the local table and replicas; unregistering only disables new verification and
retains approved records. Both actions require confirmation in the UI. The
built-in `%urbit` verifier cannot be replaced or unregistered.

All new endpoints remain local-only:

- Kademlia `/admin/v1/schemes/<cursor>/<limit>/json`: registry rows and the
  revision used to guard configuration edits.
- Kademlia `/admin/v1/scheme/<scheme>/peers/<offset>/<limit>/json`: bucket pages.
- Kademlia `/admin/v1/verification/<cursor>/<limit>/json`: pending verifier jobs,
  generations, deadlines, and waiter counts. This is not a history of verdicts.
- Either record agent `/admin/v1/scheme/<scheme>/replicas/<cursor>/<limit>/json`:
  leased record previews, including expiry and quarantine status.

Map pages use opaque cursors, starting at `start`; bucket pages use offsets.
Limits are capped at 100. Replica pages scan a bounded batch across the shared
map, then filter by scheme, so an empty page can still have a next cursor.
Proofs and custom payloads are omitted. Publisher previews retain at most 64
bytes and include their original byte length; paths use the existing bounded
admin preview. Expired records may remain visible until pruning.

The `%scheme-admin-1` JSON command accepts `expected` (the registry revision as
a decimal string), `scheme`, and `action`. Actions are `register` (with
`verifier`), `unregister`, `join`, `leave`, and `set-seeds` (with a ship-string
array). Stale revisions nack instead of overwriting a newer registry edit.
These controls configure only the local ship, not the network's scheme policy.
