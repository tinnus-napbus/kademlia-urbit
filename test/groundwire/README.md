# Groundwire integration fixtures

These are separate from the ordinary test desk and **not included in any
production build**. They require Groundwire's kernel and real Groundwire
verification libraries; the ordinary Urbit Aqua dependencies are not suitable.

## Current coverage

`lib/groundwire-chain-fixture` constructs a confidential sponsor and child under
the actual `%gw-btc` domain. Funding and custody transaction IDs are calculated
from their serialized transactions. Custody outputs contain real Taproot state
commitments, and the carried keys sign real scheme-record messages.
The root has its own fief rather than relying on an Azimuth ship being present
in Groundwire's public index; the child names that confidential root as sponsor.

The tests run Groundwire's actual `run-checks`, native bundle validation, and
Kademlia's signature validation. They assert:

- Both attestations verify when their sponsors are known.
- A missing sponsor is unresolved, not fraud.
- A changed commitment is rejected.
- Bundles have the required sponsor-first order and pass the introduction codec.
- Record signatures verify with the attested key; modified messages fail.

`groundwire-import-test` adds a single non-fake Aqua receiver. The test-only
`%bitcoin-client` serves these vectors through the normal Gall subscriptions.
The real `%gw-btc` imports the bundle requested by `%groundwire-introduction`.
The observer asserts that neither peer was initially known, both were installed,
and Jael holds the expected keys, sponsorship, and root fief. A real compact
filter matches both custody outputs, causing the verifier to fetch their block
and check for spends. There are no injected verdicts or peer-key udiffs.

This tests import composition, not a live Bitcoin chain. The transactions are
deterministic vectors, not mined transactions; consensus, proof of work, header
validation, and transaction-script validation remain outside this coverage.
Actual comet-to-comet networking remains a separate integration scenario.
Existing `ph/cc` fixtures cannot replace this import
test: they use a PKI oracle and a different identity domain.

`groundwire-verifier-test` starts a fresh non-fake receiver and sends a signed
scheme record through `%groundwire-verifier`'s normal Gall interface. Neither
the publisher nor its confidential sponsor is initially known. The observer
checks `%valid`, the installed Jael keys and sponsorship, then changes the
record's content target without changing its signature and checks `%invalid`.
Both replies must carry the expected request ID and generation. Watches are
acknowledged before requests are sent; no verifier verdicts are injected.

`groundwire-large-record-test` exercises the opt-in larger-message profile with
real evidence rather than padded dummy proofs. A confidential sponsor has 832
opened custody entries, each backed by a transaction and Taproot commitment.
Its child's signed record carries the sponsor-first contact bundle (over
65,536 bytes). Two non-fake Azimuth ships act as a client and a joined replica;
the confidential identities are publishers, not booted packet endpoints.
Both ships run the actual `%gw-btc`, introduction adapter, verifier, Kademlia,
content-routing and content-discovery agents.

The test publishes and retrieves both a pointer and a catalogue over Ames, then
advances the sponsor's key life and chain tip. It republishes the same signed
record bodies/revisions with refreshed sponsor evidence and requires each query
to return exactly one record with that new evidence. Guest-side Jael assertions
check that the sponsor advances while the child's keys and sponsorship remain
unchanged. Large nouns are constructed inside the guests, not sent as host
vases. The deliberately long history models a size boundary, not a typical
new comet; the entire scenario has a fifteen-minute deadline.

`groundwire-recovery-test` exercises the same real agents in a fresh guest:

- Reject a bundle missing its confidential sponsor, without installing the child.
- Hold Bitcoin header responses, let the introduction caller's three-second
  deadline expire, then release the responses. The underlying import can finish
  late, but must not send a second terminal reply to the expired caller.
- Retry with complete evidence and verify the record successfully.
- Advance both sponsor and publisher to life 2 with changed messaging keys,
  using extended, custody-verified histories; check the new Jael keys.
- Advance both to life 3 / rift 1 and verify again.
- Replay the old bundle with a current signature; verify successfully without
  rolling either peer's Jael state back.

`groundwire-unavailable-test` deliberately never starts `%gw-btc`. The real Gall
watch fails and the adapter reports `%busy`, rather than claiming bad evidence
or accepting the peer. Unit tests separately cover reconnecting that worker,
retrying, freeing an import slot after late completion, and ignoring the old
token while a new import is active.

The timeout scenario exercises the **caller's** deadline while the worker stays
alive. It does not wait for `%gw-btc`'s five-minute internal watchdog. Rotation
and breach tests validate import/Jael/signature recovery, not packet delivery
or restarting the confidential peer itself.

## Build and run the fixture tests

With sibling `groundwire` and `gw-urbit` checkouts matching the test ship:

```sh
make -C ../groundwire gw-btc
mkdir -p .groundwire-fixture
rsync -a --delete ../groundwire/dist-gw-btc/ .groundwire-fixture/gw-btc/
rsync -a --delete ../gw-urbit/pkg/base-dev/ .groundwire-fixture/base-dev/
rsync -aL --delete ../gw-urbit/pkg/arvo/ .groundwire-fixture/arvo/
patch -d .groundwire-fixture/base-dev -p1 < test/groundwire/solid-base-first.patch
mortar build -config mortar-groundwire-tests.yaml
mortar build -config mortar-groundwire-base.yaml
```

Mortar requires local sources within the project directory; the ignored staging
directory is a copy, not a symlink. Restage when either checkout changes. This
development manifest intentionally uses the local Groundwire work, including
its contact-bundle changes, rather than silently fetching a different release.

Mount a separate empty-bill desk, copy `dist-groundwire-tests` into it, and commit.
On the Groundwire test ship:

```hoon
-test /=gw-kad-tests=/tests
```

No agents need starting for these tests. In particular, do not install a fake
Bitcoin client into the host's live `%gw-btc` environment.

## Aqua import test

Mount and commit `dist-groundwire-base` as `%gw-aqua-base`, and
`dist-groundwire-tests` as `%gw-kad-tests`. Keep the latter's bill empty: the
thread starts the Bitcoin fixture and test agents **only inside the guest**.
Use the matching Groundwire `%aqua` on the host:

```hoon
|start %aqua
:aqua &pill +gw-kad-tests!pill/solid %gw-aqua-base %gw-kad-tests
-gw-kad-tests!groundwire-import-test
-gw-kad-tests!groundwire-verifier-test
-gw-kad-tests!groundwire-recovery-test
-gw-kad-tests!groundwire-unavailable-test
-gw-kad-tests!groundwire-large-record-test
```

The supplied pill-builder patch works around `larval-need-zuse` by loading the
base desk before secondary desks. It changes the staged test builder only,
not the host's base desk. Restaging removes it; apply it once after restaging.

The test has a four-minute overall deadline and a two-minute adapter deadline.
It uses the standard Aqua helpers and Dojo commands, with no host scry polling.
The success line is emitted only after guest-local assertions:

```text
groundwire import: two verified peers installed and routable
```

Here “routable” means Jael has the routing dependencies, not that a packet has
reached either comet. The two comet identities are not booted in this scenario.

The verifier thread uses the same deadlines and emits these assertion-backed
lines in order:

```text
groundwire verifier: unknown publisher accepted
groundwire verifier: altered message rejected
```

The recovery thread finishes at `groundwire recovery: verified stage 6`; the
unavailable-worker thread finishes at
`groundwire recovery: missing gw-btc unavailable`. Each thread has its own
fresh guest fleet and bounded overall deadline. Run them separately.
The large-record thread finishes at `groundwire large: 0v8 complete`.
