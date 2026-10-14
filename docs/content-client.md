# Content-client wrapper

`/lib/content-client` wraps a client Gall agent. It is **not another running
agent**: `%kademlia`, `%content-routing`, and `%content-discovery` remain shared
agents. The wrapper keeps publication accounting, casks, remote-scry pages,
and outstanding work in the consuming agent's state.

This is the remote-scry convenience API. Applications using custom transports
can use the shared agents directly.

## Integration

Import the wrapper and helpers, then wrap the normal ten-arm agent:

```hoon
/-  *content-client
/+  content=content-client, client=content-client-helpers
%-  agent:content
^-  agent:gall
|_  =bowl:gall
::  the normal ten agent arms
```

Emit requests from the inner agent using a caller-chosen wire:

```hoon
(request:client bowl /publish/example [%create [%noun 42] [~ ~ ~]])
(request:client bowl /fetch/example [%get [%content digest]])
```

The wrapper consumes these self-directed `%content-client-request` cards.
Results invoke the inner agent's `+on-agent` on the original wire as
`[%fact %content-client-result !>(result)]`. These are internal callbacks, not
Gall subscriptions. Use distinct wires to distinguish concurrent requests.

Publication requests produce several progress callbacks; get/search produce
one result. Settings requests produce no callbacks. Terminal notifications
release the caller-wire mapping before invoking the inner agent, so callbacks
can start further work safely.

Unrelated agent arms delegate to the inner agent. `/~/content-client` is
reserved for wrapper wires, callback paths, and scries. Save/load persists both
the inner saved vase and wrapper state. There is no worker agent.

## Requests

```hoon
$%  [%create value=(cask) options=publication-settings:pub]
    [%update publication=publication-id:pub value=(cask) options=publication-settings:pub]
    [%remove publication=publication-id:pub mode=?(%unpublish %delete)]
    [%get query=content-client-query]
    [%search topic=topic-path:cd]
    [%set-config value=content-client-config]
    [%set-verbosity level=?(%off %info %debug)]
==
```

`publication-id` is `@uv`, allocated by the wrapper and returned in the initial
acceptance callback. IDs are local to the consuming agent, not content IDs.
One publication contains one cask, optionally one mutable name and one topic
advertisement. Its options are:

```hoon
$:  lifetime=(unit @dr)
    name=(unit [namespace=@tas name=path lifetime=(unit @dr)])
    topic=(unit [topic=topic-path:cd format=@tas entries=@ud])
==
```

The outer lifetime controls provider and topic expiry. Omission uses the
configured default (one day); supplied durations must be positive, with no
maximum imposed here. Name lifetime is independent: omission means no signed
pointer expiry. Durations become fixed absolute expiries when the intent is
accepted. Shared-agent refresh does not extend those signed lifetimes.

Names use explicit namespaces and path values. The shared agents allocate
pointer, provider, and topic revisions automatically. Advanced callers can
still use explicit revision policies through the lower APIs.

Helpers provide `+create`, `+update`, `+remove`, `+get-content`, `+get-name`, and
`+search`. `+unnamed`, `+with-name`, and `+with-topic` construct options; build
the options tuple directly to combine a name and topic.

## Publication lifecycle

Create/update first reserve the name and topic slots with the two shared
agents. Only after both accept does the wrapper commit the new local cask and
page. A reservation conflict leaves the previous committed publication intact
and releases newly acquired slots. Shared ownership is `[app publication-id]`;
two publications cannot simultaneously own the same ship-local name or topic
slot. They can share the same immutable content.

Updating replaces the full specification, including options. Old content is
removed immediately when its last publication reference disappears. To retain
history, create a separate publication for the old content before updating.
The wrapper withdraws obsolete provider/name/topic records and publishes the
new ones. These network operations are asynchronous; this is atomic **local
accounting**, not an atomic transaction across remote replicas.

`%remove ... %unpublish` withdraws network records and releases slots while
retaining the local cask/page. `%remove ... %delete` also removes the local
reference immediately. Other publications referencing the cask keep it alive.
Deletion does not wait for network cleanup, nor erase other ships' copies.
An update can republish an unpublished/deleted publication; a deleted page is
never reused at its old immutable remote-scry address.

Each new intent advances a generation. Replies from superseded work cannot
commit content or clear newer bookkeeping. The old request receives a terminal
`%superseded` notification. Failed local handoffs retry with exponential backoff
(five seconds, capped at five minutes) on one timer. Once the shared agent
accepts a write, it owns persistent network retrying.

Expiry stops advertising, not local retention. It does not free name/topic
ownership automatically. Use remove to relinquish a publication. Expired
signed records can finish withdrawal cleanup; permanent names need an explicit
newer tombstone. Provider claims from other publications/apps are preserved.

## Progress and completion

Publication notifications have this result shape:

```hoon
[%publication publication=@uv generation=@ud stage=publication-progress-stage
  error=(unit content-client-failure)]
```

Typical order is `%accepted`, `%committed`, `%handed-off`, then a terminal
`%replicated`, `%unpublished`, or `%deleted`. Failures can instead end with
`%failed`, `%expired`, or `%superseded`. Requests rejected before acceptance
return `[%failed reason]` without allocating a publication.

- `%accepted`: the wrapper has recorded the versioned intent and generated ID.
- `%committed`: reservations succeeded and the local change is applied.
- `%handed-off`: every required write/withdrawal was accepted by its shared agent.
- `%replicated`: every required record has at least one remote acceptance;
  accepting only on the local ship does not count.
- `%unpublished` / `%deleted`: the corresponding removal has finished cleanup.

Committed does not mean globally visible. Replicated is an acknowledgement
threshold, not a guarantee that every replica has converged. The wrapper stops
notifying that request after its terminal stage; a later natural expiry is not
a subscription event. Inspect the stored absolute expiries when displaying
current availability.

## Retrieval and topics

A get query is `[%content digest]` or
`[%name publisher=@p namespace=@tas name=path]`. A cask is `[mark noun]`; its
digest covers the jammed complete cask, including the mark. Published pages
belong to the consuming agent, so Gall resolves their marks from that agent's
desk, not the Kademlia desk.

Get uses an already retained local publication when possible. Otherwise it
resolves the name if necessary, discovers providers, retrieves an exact
remote-scry page, and verifies the cask's digest and size. **It does not cache
retrieved casks.** Apps may retain returned values themselves, or create a new
publication to preserve and advertise them. There is no separate pin API.

The topic option advertises the publication's cask as a catalogue, with its
format and entry count. Discovery stores the advertisement and parent edges,
not the catalogue contents. Search returns selected catalogue announcements
and child topics; fetching catalogues and interpreting entries remains the
application's responsibility.

## Diagnostics, installation, and tests

### Local interface compatibility

The wrapper subscribes to Clay’s `%tire` desk-status feed on initialization
and reload. Until its initial snapshot arrives, dependency availability is
unknown and requests fail with `%dependency-unavailable`. A missing, `%held`,
or `%dead` `%kademlia` desk is unavailable; `%live` enables requests again.
Configuration remains available regardless of desk status. This guards new
requests before publication state changes; it does not cancel existing work.
Agent-level failures use ordinary nack handling.

The current publication interface uses `%publication-control-1` and
`%publication-ownership-1` for reservations, `%publication-routing-1` and
`%publication-discovery-1` for owned writes, and `%content-routing-reply-1`
and `%content-discovery-result-1` for replies. The numbered write marks only
accept `%owned` commands. The ordinary command marks remain available for
the lower-level API. Managed query replies also use the numbered reply marks.
These versions are independent of signed record revisions and wire-protocol
versions. Breaking interface changes require new marks. There is no capability
negotiation or automatic fallback: install matching shared agents and clients.
An unsupported publication mark produces an ordinary nack and follows the
publication handoff retry policy; it is not classified as a terminal version
error. The original callback stays attached during retry. A persistent mismatch
therefore requires correcting the installed interface, not waiting for fallback.

Local scries under `/x/~/content-client` include `/settings`, `/verbosity`,
`/publications` (the publication-entry map), `/publication/<uv-id>`,
`/page/<digest>`, and `/content/<digest>`. Append the return mark when making an
external Gall scry. Publication entries expose committed/pending intent,
generation, phase, retained content, and outstanding record inventory.

### Live publication diagnostics

Subscribe to the **wrapped application**, not a shared Kademlia agent:

- `/~/content-client/v1/publications`: all publication summaries.
- `/~/content-client/v1/publication/0v3`: one publication's summary.

These local-ship-only subscriptions immediately return a snapshot with mark
`%content-client-progress-1`, then emit facts only when the requested view
changes. The first `~` is a literal path segment reserving the wrapper namespace.
Unrelated subscriptions still belong to the inner application. Unknown versions
or malformed paths are rejected. Watching an unknown publication returns `~`
and will report it if it is subsequently created.

The fact is either `[%publications values=(map @uv publication-detail)]` or
`[%publication id=@uv value=(unit publication-detail)]`. Matching scries use
`/x/~/content-client/v1/publications` and
`/x/~/content-client/v1/publication/0v3`; append `/content-client-progress-1`
when constructing an external Gall scry.

Each summary includes generation, ledger phase, retained and pending digests,
the current reserve/apply/rollback workflow and failure, and a map of unfinished
tasks. It never includes the content cask. Each task identifies the shared agent,
generation, resources, role, error, signed expiry, and absolute retry time:

- `%queued`: waiting for dispatch/retry at `retry-at`.
- `%awaiting-local`: sent, awaiting the shared agent's application-level reply.
- `%awaiting-replication`: accepted by that agent, awaiting its completion result.
- `%conflict`: an ownership conflict.
- `%failed`: another terminal failure, with its precise reason in `error` (for
  example `%revision-conflict`, `%invalid`, or `%superseded`).
- `%expired`: the task reached its expiry.

Failed tasks retain their reasons after the completion callback and across
reloads, until a newer publication generation replaces them. They are not
retried or converted into expiry failures by the timer. Ordinary poke nacks
and `%dependency-failed` still use the existing retry policy.

Roles distinguish reservation (`%reserve`), publication (`%publish`), withdrawal
(`%retire`), its prerequisite reservation (`%retire-reserve`), and reservation
cleanup (`%release`). Empty reservation resource sets establish an ownership
epoch; they do not indicate missing diagnostics. Completed tasks are omitted.
Older-generation cleanup remains visible until finished, including after local
deletion. These are derived views, not a second persistent workflow or a timer
poll. They do not claim which remote peer is outstanding, or promise a completion
time. Existing operation progress callbacks are unchanged.

Individual watches and scries summarize only the requested publications.
Change notifications share one old/new projection across distinct requested
IDs; if an aggregate subscriber exists, individual subscribers reuse the full
snapshots instead. Tasks are still scanned because they are keyed by task ID,
but unrelated task summaries are not constructed. No persistent index is kept.

Package the wrapper, engine, publication driver, ledger, helpers, and imported
surfaces/libraries on the client desk, together with reply/ownership marks and
the application's content marks. None of these libraries goes in the bill.
Include `lib/content-client-progress.hoon` and
`mar/content-client/progress-1.hoon` for the diagnostic interface.

The progress mark also grows to JSON for Eyre subscriptions. It returns
`{type: "publications", publications: [...]}`; each entry contains `id`,
`generation`, `phase`, `workflow`, `error`, and `tasks`. IDs and generations
are strings to avoid JavaScript integer precision loss. Tasks include `app`,
`role`, `stage`, resource `{kind, label}` entries, `error`, `retryAt`, and
`expires`. Optional fields are JSON null; dates retain their Urbit `@da`
representation. A single-publication watch uses the same envelope with zero
or one entry. The noun interface is unchanged.

This is a breaking development API/save-format change: `%put`, `%pin`,
`%unpin`, and `%delete-name` are removed. Reinstall wrapped development agents
with fresh state; no old save migration is provided. The sibling gmi-browser
and Aqua wrapper client use this publication API; rebuild their dependency
bundles and guest pill when upgrading.

Unit coverage is in `tests/lib/content-client*`, `content-publications`, and
the shared-agent ownership/retry tests. It covers progress callbacks,
reentrancy, restart replay, generation fencing, reference-counted deletion,
reservation rollback, owned name/topic withdrawals, expiry, and remote-only
replication thresholds. `content-client-network-test` uses two fake ships to
exercise create, get, explicit retention via create, update, search, unpublish,
and delete, checking progress inside the guest without host scry polling.

`content-client-progress-test` exercises actual Gall `%watch-as` delivery on
two fake ships. Two independent subscriber agents watch the same aggregate
path and validate the immediate snapshot and publication updates. Subscriber B
leaves; a source-side barrier verifies that only A remains, and B checks that
its fact count stays unchanged. A test-only outer wrapper redirects provider
withdrawals to a rejecting local poke endpoint, producing real Gall nacks.
A observes the queued withdrawal and absolute retry time after local deletion.
The source is idled/revived with `|rein` to exercise Gall save/load, then B
rejoins and observes the pending withdrawal. Removing the fault lets the normal
retry timer finish; both subscribers must receive deletion progress. The
test has a five-minute overall timeout, no host scry polling, and no sleeps
for synchronization. No production agent has a fault-injection interface.

After rebuilding the Aqua test desk and solid pill, run:

```hoon
-kademlia-mortar!content-client-progress-test
```
