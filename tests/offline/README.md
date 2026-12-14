# Offline server tests

Install [Lune](https://github.com/lune-org/lune/releases) (tested with 0.11.2).
Extract the executable for your platform, put it on your PATH and check
`lune --version`. Run the following commands from the repository root.

## Baseline

```sh
lune run tests/offline/run.luau
```

Checks server type and player statistics on the original server code.
Each case gets a fresh server. A failed assertion prints the case name
and error, and the suite exits with a nonzero status.

## Deck Builder status

```sh
lune run tests/offline/InventoryTests.luau
```

Run this suite only with the Deck Builder status feature applied. It will
fail on the original empty inventory handlers. It checks player setup,
opening and closing the builder, and isolation between players and states.

## Add a case

Add a named function to the table in `run.luau`. Call `server.start()` to
initialize the real Datahandlers module. Join a player with
`local player = server.join("Ash")`, then call a registered handler, for
example `assert(server.invoke("GetPlayerLevelFromName", player, "Missing") == 1)`.
Use `server.fire` for events. Join before startup to simulate an existing player.

FakeServer uses Lune instances, synchronous signals, in-memory player records
and a minimal Config. It calls handlers directly. Use Roblox Studio for
replication, UI, networking, timing and other engine behavior.
