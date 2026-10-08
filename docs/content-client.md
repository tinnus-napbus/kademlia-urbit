# Content-client client wrapper

`/lib/content-client` wraps a client Gall agent. It is **not a fourth running
agent**. The ship still runs the shared `%kademlia`, `%content-routing`, and
`%content-discovery` agents. The wrapper owns its content, remote-scry pages,
publication metadata, and in-flight work inside the consuming agent's state.

This is the remote-scry convenience API. Applications using custom transports
can continue to use the three shared agents directly.

## Integration

Import the wrapper and request helpers, then wrap your ten-arm agent:

```hoon
/-  *content-client
/+  content=content-client, client=content-client-helpers
%-  agent:content
^-  agent:gall
|_  =bowl:gall
::  the normal ten agent arms
```

Inside an arm, emit a request card:

```hoon
(request:client bowl /fetch/example [%get [%content digest]])
```

The card targets the wrapped agent itself with `%content-client-request`. The
wrapper consumes it before it reaches Gall. The caller chooses the wire; there
is no caller-allocated operation ID and no separate observe/start sequence.

Completion invokes the inner agent's `+on-agent` on that original wire:

```hoon
[%fact %content-client-result !>(result)]
```

Here `result` is `content-client-result`, not a notice containing another path.
There is one completion per operation. The wrapper releases its internal
operation bookkeeping before invoking the client, so the client can start new
work from that callback. A client should use distinct wires when it needs to
distinguish concurrent requests. Settings requests do not produce completions.

The wrapper delegates unrelated pokes, scries, watches, leaves, agent signs,
Arvo signs, and failures to the inner agent. It reserves `/~/content-client`
for its own wires and callback paths. Its save noun contains both the inner
agent's saved vase and the wrapper's state. This development version requires
fresh installation; it does not import old standalone-agent state.

Internally there is only one wrapped agent: the client. The engine is an
ordinary library door over `[state bowl]`, with transitions for requests,
routing/discovery replies, delivery acknowledgements, and Arvo signs. Each
transition returns effects and updated plain state. A completion is an explicit
`[%complete id result]` effect, consumed by the wrapper rather than sent as an
internal poke. The wrapper removes the corresponding caller wire before
invoking the client's callback.

There is no worker agent, internal observe/forget protocol, or retained
completed-result map. Requests go directly to the shared agents' atomic APIs;
revision allocation remains there. Save/load persists the engine state and
caller-wire mapping alongside the client's saved vase. This refactor changes
the development save format, so reinstall existing wrapped agents with fresh
state when upgrading from the previous implementation.

## Requests

```hoon
$%  [%put value=(cask) options=publication-options lifetime=(unit @dr)]
    [%pin content=digest lifetime=(unit @dr)]
    [%unpin content=digest]
    [%delete-name namespace=@tas name=path]
    [%get query=content-client-query]
    [%search topic=topic-path]
    [%set-config value=content-client-config]
    [%set-verbosity level=?(%off %info %debug)]
==
```

A get query is `[%content digest]` or
`[%name publisher=@p namespace=@tas name=path]`.

### Publish

A cask is `[mark noun]`. Its content ID is SHA-256 of the jammed complete cask,
so identity includes its mark. A repeated put reuses the existing local page.
The page belongs to the **consuming agent**, and Gall resolves its mark from
that agent's desk. For example, a browser can publish `%gmi` without installing
that mark on the Kademlia desk.

A put creates a local remote-scry page, claims a provider announcement, and
optionally publishes a mutable pointer and a topic catalog advertisement. The
locator includes the consuming agent, exact remote-scry revision, and the
reserved content-client spur. Completion waits for all requested publications;
the result includes their individual reports. No accepting replica produces
a typed failure.

The wrapper caches retrieved casks and verifies their digest and size before
returning them. It currently supports scry locators, not arbitrary custom
transport adapters.

### Names and revisions

Namespaces are explicit; the wrapper does not silently prefix them with an app
name. Named publication options are:

```hoon
[namespace=@tas name=path revision=name-revision-policy lifetime=(unit @dr)]

$%  [%auto ~]
    [%set value=@ud]
    [%cas expected=@ud value=@ud]
==
```

The shared content-routing agent allocates pointer revisions per
`[namespace name]`. Consequently two wrappers on the same ship cannot
independently allocate the same automatic revision. Auto increments the
high-water mark. Set must exceed it. CAS additionally requires it to equal
the expected value. A mismatch returns `%revision-conflict`; failed network
publication can leave a harmless revision gap. The advanced, explicit
lower-layer publication API remains available.

A named pointer's lifetime is independent of provider lifetime. `~` means no
signed pointer expiry; a positive duration becomes an absolute signed expiry.
`%delete-name` publishes a new pointer tombstone under an allocated revision.
It does not delete the referenced immutable content.

### Provider claims, pinning, and expiry

Put and pin lifetimes use the configured default when omitted. The default
is one day; a supplied duration must be positive. No maximum is imposed here.
Pin retrieves or reuses a cached cask, publishes a local page, and claims the
local app as a provider. Unpin releases a pin-only app claim; content also
originated by a local put remains advertised. It does not erase retained casks.

Provider identity is ship-wide, while storage is app-local. The shared
content-routing agent therefore aggregates claims by `[digest app]`. Its
provider record contains the union of active locators and uses a shared
monotonic provider revision. Releasing one app's claim preserves the others.
Only releasing the final claim creates a provider tombstone. Tombstone
expiry covers the longest outstanding signed announcement tracked for that
digest.

These are cooperative local APIs: the recipient/app name is supplied by the
caller, not a security boundary between mutually hostile agents on one ship.

The aggregate expires at the earliest claim expiry. A single shared timer
removes expired claims and republishes the remaining union. This prevents an
expired app locator from remaining advertised alongside a longer-lived one.
Existing replica leases and origin refresh still apply; a long signed
lifetime is not a guarantee that an offline ship's announcement remains on
every replica.

### Topics

Publication options can attach a topic, catalog format, entry count, and
revision. The catalog is the cask being published. The discovery layer stores
the advertisement and parent edges, not the catalog's contents. Search returns
the selected catalog announcements and child topics; retrieving catalogs and
interpreting their entries remains the application's job.

## Diagnostics and packaging

Wrapper-local Gall scries are under `/x/~/content-client`, including
`/settings`, `/publications`, and `/content/<digest>`. Append the return mark
when constructing a Gall external scry. `%publications` is a diagnostic read,
not a network query or a standalone poke operation.

Include `lib/content-client.hoon`, `lib/content-client-engine.hoon`,
`lib/content-client-helpers.hoon`, their imported surfaces/libraries, and the
content-routing reply and discovery result marks on the client desk. Include
the client's content marks there as well. The engine is private implementation
code, not an agent to put in a desk bill.

The lower layers now also expose atomic request-with-callback commands for
wrapper use. These allocate lower operation IDs centrally and discard managed
completed results after notification. Advanced callers can still use the
existing explicit-ID commands.

## Tests

`tests/lib/content-client.hoon` covers wrapper callbacks, duplicate replies,
failures, namespaced scries, and saved state. Engine and client-constructor
tests live beside it; `content-claims` tests cover shared claims and revision
policies.

`content-client-network-test` runs wrapped test clients on two Aqua ships.
It exercises publication, pinning, name resolution, topic search, and unpinning
through the shared protocol agents. The client wrapper lives on the separate
test desk; there is no standalone content-client agent in the guest bill.
