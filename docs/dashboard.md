# Administration dashboard

The existing Kademlia desk includes a frontend at `/apps/kademlia/`. It talks
directly to the three protocol agents, with no additional management agent.

## Views and behavior

- **Overview:** routing/storage counts, current work and refresh scheduling.
- **Peers:** bootstrap ships and live/replacement routing contacts. Last-heard
  times and failure counts are observations, not online/offline guarantees.
- **Local announcements:** originating records, provider claims, names and
  topics. Content bytes remain with publishing applications.
- **Replicas:** leased metadata held for other publishers, with record details.
- **Activity:** active operations, pending requests, retained results and
  per-peer delivery queues. This is not a historical event log.
- **Settings:** all settings exposed by existing configuration commands.
  Fixed routing parameters are inspection-only.

Settings affect all applications using the shared agents. There are no
destructive controls. Updates include the settings snapshot originally read;
the agent rejects them if another client changed settings meanwhile. Reload
and reapply edits instead of overwriting another client's changes.

Overview and activity refresh every five seconds while visible and online.
Inventory views load on demand. Refresh requests do not overlap. Errors remain
visible, and each view has a manual refresh button.

## Admin interface

Each agent exposes local-only JSON scries under `/x/admin/v1/...` and a
JSON-converting mark `<agent>-admin-1`. HTTP scries use
`/~/scry/<agent>/admin/v1/<path>.json`, including the Gall return mark.
Remote ships cannot inspect or configure these interfaces.

Common paths are `summary`, `settings`, and
`{active,pending,completed,delivery}/<cursor>/<limit>`. Start map cursors with
`start`, then use the opaque `next` value. Positive limits are capped at 100.
Integers are JSON strings to preserve large identifiers without rounding.

| Agent | Additional paths |
| --- | --- |
| kademlia | `peers/<offset>/<limit>` (bucket pages; `start` means zero) |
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
