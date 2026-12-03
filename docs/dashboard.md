# Administration dashboard

The existing Kademlia desk includes a frontend at `/apps/kademlia/`. It talks
directly to the three protocol agents, with no additional management agent.

## Views and behavior

- **Overview:** selected-scheme routing counts, followed by explicitly shared
  service totals across all schemes.
- **Schemes:** verifier registration, participation, per-scheme bootstrap ships,
  pending verification across all schemes, shared verifier usage, and per-agent
  large-record opt-in budgets. Inventory inspection lives on the main pages.
- **Introductions:** protocol adapters, scheme requirements, bootstrap bundles,
  pending introductions, lookup failure reasons, and adapter queue configuration.
- **Peers:** live/replacement routing contacts for the selected scheme. Bootstrap
  configuration is under **Schemes**. Last-heard
  times and failure counts are observations, not online/offline guarantees.
- **Local announcements:** originating records, provider claims, names and
  topics for the selected scheme. Content bytes remain with publishing applications.
  One-shot generic publications do not create retained local origins.
- **Replicas:** selected-scheme leased metadata held for other publishers,
  with bounded record details.
- **Activity:** active operations, pending requests, retained results and
  per-peer delivery queues. This is not a historical event log.
- **Settings:** all settings exposed by existing configuration commands.
  Fixed routing parameters are inspection-only.

Overview, Peers, Local announcements and Replicas share a scheme selector. A
registered client-only scheme has no retained routing table. Activity shows
scheme columns and supports filtering active/pending pages. Delivery queues
are shared by peer across schemes. Completed Kademlia results do not retain
their scheme; the content agents' retained completed results cover only the
Urbit explicit-ID API, not callback-based scheme operations. These limitations
are displayed rather than inferred or silently attributed to the chosen scheme.

Settings affect all schemes and applications using the shared agents; bootstrap
ships are edited only under Schemes. Explicit per-scheme record budgets override
the default record-size limit. Leaving a scheme
removes its local routing table and replicas; unregistering its verifier keeps
approved replicas but prevents new verification. These controls require
confirmation. The built-in `%urbit` verifier cannot be replaced or unregistered.
Settings updates include the settings snapshot originally read;
the agent rejects them if another client changed settings meanwhile. Reload
and reapply edits instead of overwriting another client's changes.

The scheme view identifies the local ship when it is one of the joined Groundwire
default bootstrap peers. This is separate from its outgoing seed list: a bootstrap
ship does not need to connect to itself. Scheme rows expose `default-bootstraps`
(a list of ships). The legacy `default-bootstrap` field remains available for
older clients, including Gmi Browser, and identifies the original bootstrap ship.

Each setting shows its default and has an individual **Reset to default**
button. Reset changes only that field in the draft; use **Apply settings** to
save, or **Discard edits** to cancel. Defaults come from the running agent,
not a second copy in the frontend. Bootstrap ships defaults to an empty list.
If defaults cannot be loaded, editing still works but reset is unavailable.

The dashboard displays dates in your browser's local time zone (shown beside
each timestamp), grouped decimal counts, and decimal request IDs. Settings
accept whole numbers such as `10000` or `10,000`, and durations such as `30s`,
`5m`, `12h`, or `1d 6h`. Record-size limits are in bytes. Ship names and content
identifiers retain their canonical spelling. Hovering over a displayed value
shows its original representation; copy buttons copy that original value.
These presentation conversions do not change the JSON API or the concurrency
snapshot sent with configuration updates.

Overview and activity refresh every five seconds while visible and online.
Inventory views load on demand. Refresh requests do not overlap. Errors remain
visible, and each view has a manual refresh button.

## Admin interface

Each agent exposes local-only JSON scries under `/x/admin/v1/...` and a
JSON-converting mark `<agent>-admin-1`. HTTP scries use
`/~/scry/<agent>/admin/v1/<path>.json`, including the Gall return mark.
Remote ships cannot inspect or configure these interfaces.

Common paths are `summary`, `settings`, `defaults`, and
`{active,pending,completed,delivery}/<cursor>/<limit>`. Start map cursors with
`start`, then use the opaque `next` value. Positive limits are capped at 100.
Integers are JSON strings to preserve large identifiers without rounding.

| Agent | Additional paths |
| --- | --- |
| kademlia | `peers/<offset>/<limit>` (bucket pages; `start` means zero) |
| kademlia | `schemes/<cursor>/<limit>`, `verification/<cursor>/<limit>` |
| kademlia | `scheme/<scheme>/peers/<offset>/<limit>` |
| kademlia | `scheme/<scheme>/summary` |
| kademlia | `verification-usage` (shared retained bytes, limit and job count) |
| all | `scheme/<scheme>/budget` (explicit record profile, or null) |
| routing/discovery | `scheme/<scheme>/replicas/<cursor>/<limit>` |
| content-routing | `scheme/<scheme>/{origins,names,claims}/<cursor>/<limit>` |
| content-routing | `scheme/<scheme>/claims/<digest>/<cursor>/<limit>` |
| content-discovery | `scheme/<scheme>/{origins,topics}/<cursor>/<limit>` |
| content-routing | `{origins,replicas,names,claims}/<cursor>/<limit>` |
| content-discovery | `{origins,replicas,topics}/<cursor>/<limit>` |
| routing/discovery | `records/<key>/<offset>/<limit>` |
| content-routing | `claims/<digest>/<cursor>/<limit>` |
| all | `deliveries/<ship>/<offset>/<limit>` |

Pages are live rather than transactional snapshots. Concurrent changes can
move or remove entries; refresh starts over. A final map page may return a
cursor whose next page is empty. The UI requests 50 map entries or ten buckets.
Previews omit signatures and custom locator payloads, show at most eight
locators, and limit paths to sixteen segments of 128 bytes each. Delivery
previews omit poke payloads. These are metadata counts, not disk usage.

Configuration pokes contain `{ "expected": <settings>, "value": <settings> }`.
Both objects are complete snapshots, not patches. Existing validation applies;
a rejected update rolls back the event.

Scheme controls instead use `%scheme-admin-1`, with the registry revision as
`expected`. See [scheme dashboard interfaces](kademlia.md#scheme-dashboard)
for command fields, preview bounds, and filtered replica pagination. The
legacy unqualified inventory paths project `%urbit` records. The dashboard uses
scheme-qualified paths for every inventory. Scheme filtering scans bounded map
pages: a page can be empty and still carry a `next` cursor. Follow that cursor
until it is null rather than treating an empty page as the end of the inventory.

## Resource budgets

Settings includes per-peer and per-agent response byte caps. Both include active
Gall pokes as well as queued responses; locally initiated requests are exempt.
The record agents additionally expose pending-data, per-lookup, aggregate
result, and replica byte budgets. `%kademlia` exposes its shared custom-verifier
input budget. Overview includes current byte usage and byte-related response
drops. These are encoded-data accounting limits, not exact heap measurements.
See [defaults and capacity behavior](groundwire-introductions.md#aggregate-resource-budgets).

Under a custom scheme, each agent has an independent large-record profile
editor. Until **Apply opt-in** succeeds, ordinary limits still apply; the
displayed proposed profile does not itself enable larger messages. Configure
all three agents to admit, verify, and replicate larger records. **Use ordinary
limits** removes the override without purging existing authenticated replicas.
These controls use the local `%scheme-record-budget-1` mark with
`{"scheme":"example","value":{...}}`, or `value: null` to remove it.
Unlike the full settings snapshot updates, these are explicit per-scheme
replacements, not compare-and-set operations.

## Introduction configuration and diagnostics

Policy belongs to `%kademlia`, independently of verifier registration.
`%peer-introduction-admin-1` accepts these JSON actions with the policy revision:

```json
{"expected":"1","action":"adapter","protocol":"groundwire-1","agent":"groundwire-introduction"}
{"expected":"2","action":"require","scheme":"groundwire","protocols":["groundwire-1"]}
{"expected":"3","action":"seed","scheme":"groundwire","ship":"~wet","evidence":{"groundwire-1":"0w..."}}
```

`agent: null` removes an adapter; empty `protocols` clears requirements.
`evidence: null` removes a scheme/ship's bootstrap evidence. Non-null evidence
replaces **all** its protocol bundles. Values are jammed nouns encoded as `@uw`,
matching Groundwire's text bundle export; `0w...` above is only a placeholder.
Also add the ship under Schemes: evidence does not change the bootstrap ship list.
Policy changes cancel outstanding introductions and clear cached approvals.

JSON scries on `%kademlia` under `/x/admin/v1/introductions/`:

- `summary`: policy revision, counts, configured evidence bytes.
- `{adapters,requirements,pending,failures}/<cursor>/<limit>`.
- `seeds/<scheme>/<cursor>/<limit>`: ships, protocol tags, and byte counts only.

Failure pages show retained lookup gates, with at most 20 failed peers per lookup.
They disappear with lookup state; there is no new unbounded event history.
Diagnostics never return bundle payloads or signatures.

The `%groundwire-introduction` agent exposes local-only admin `summary`,
`settings`, `defaults`, and `pending/<cursor>/<limit>` scries. The dashboard can
inspect a renamed adapter implementing this interface. Summary includes worker
connectivity, queue usage, per-reason failed-caller counts, the last caller
failure, and the latest matching worker status (reason text capped at 128 bytes).

`%groundwire-introduction-admin-1` accepts full `expected` and `value` settings
snapshots. Defaults are 32 targets, 256 waiters, 64 MiB retained evidence
(including replacement bundles), and a five-minute caller timeout. Valid ranges
are 1–10,000 targets, 1–100,000 waiters, 1 byte–1 GiB, and 1 second–1 day.
Timeout caps **new caller deadlines**, not `%gw-btc`'s watchdog. Lowering limits
does not evict existing work, cancel an import, or shorten existing deadlines;
new admissions are refused until capacity is available. Per-field resets and
normal number/duration rendering work as for other settings forms.

## Build and deploy

Run `npm ci`, `npm test` and `npm run build` in `ui/`. Assets are written to
`ui/dist`. For development, `SHIP_URL` selects the ship for `npm run dev`.
Assemble the production desk using `mortar.yaml` as usual.

Upload `ui/dist` using your usual Urbit glob workflow, replace the
`glob-ames` in `desk/desk.docket-0` with the host and glob hash, then rebuild
and commit the desk. The checked-in glob is hosted by the development ~zod.
Install matching
backends first: old agents do not expose these admin interfaces. Building and
testing do not deploy agents or upload assets automatically.

Tests and Aqua fixtures remain separate from production. Admin Hoon tests live
in `test/desk/tests/{app,lib}`; frontend tests live in `ui/src`.
After building, `node e2e/introductions.mjs` in `ui/` runs an offline browser
smoke test with mocked inspection responses. It does not change ship settings.
`node e2e/scopes.mjs` checks scheme switching, client-only overlays, filtered
pagination, inventory request paths and activity scope labels without a ship.

## Live dashboard integration tests

`ui/e2e/admin.mjs` drives Chromium against an installed development desk. It
uses actual Eyre authentication, browser pokes, JSON mark conversion and agent
scries. It changes every settings field, verifies read-back and page reload,
checks backend validation and atomic rejection, and tests conflicting edits
from two tabs for each agent. Agent-unavailable responses are simulated at
the HTTP boundary (404), followed by recovery against the real agent; the test
does not stop or reset agents. Browser exceptions fail the suite.

From `ui/`, install dependencies and Chromium (`npm ci` and
`npx playwright install chromium`), then:

```sh
npm run build
export SHIP_URL=http://localhost:8080
read -rs -p 'Development ship +code: ' SHIP_CODE; echo
export SHIP_CODE
ALLOW_CONFIG_CHANGES=yes UI_DIST=dist npm run test:e2e
unset SHIP_CODE
```

`UI_DIST=dist` serves the candidate assets inside the test browser while keeping
all backend traffic live. Omit it to test the installed glob. `CHROMIUM_PATH`
can select an existing Chromium executable.

Use an idle development ship with the matching desk installed. These tests
temporarily change shared settings; do not run them against
production or concurrently with another configuration editor. They restore the
original settings in `finally`, including after an assertion failure. Process
termination or an unavailable ship can prevent restoration; a failed cleanup
is a test failure and should be investigated before further use. Configuration
side effects, such as scheduled refreshes, are not transactionally rolled back.

`node e2e/schemes.mjs` uses the same environment variables to exercise live
registration, participation, bootstrap editing, and replica inspection. It
uses the dedicated `%dashboard-test` registry entry, leaving and unregistering
it on success. The entry and seeds remain in the registry; a failed or
interrupted run may also leave it joined or registered. Use only a development
ship and inspect that entry after a failure. This browser test does not prove
verifier correctness; the custom-scheme Aqua test covers actual verification
and replication.
