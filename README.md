> **Moved.** This guard is now `interlock` in [appsec-gates](https://github.com/Unskilled0ne/appsec-gates), alongside the other application-security guards and an AST scanner. This repository is archived.

# interlock

**Check-then-act made atomic — a TOCTOU double-spend proven blocked both ways in CI.**

A time-of-check-to-time-of-use race: two requests each read a balance, each sees
"enough", and each then subtracts — so one account is debited twice (a
double-spend / overdraft). The window between the *check* and the *act* is the
bug. `interlock` forces that interleaving deterministically and shows the
non-atomic account **going negative**, then shows a lock serializing the two
requests so only one succeeds — on every push.

```
two threads withdraw 100 from balance 100 (non-atomic)  ─► both succeed, balance = -100  → DOUBLE-SPEND (the risk)
two threads withdraw 100 from balance 100 (locked)       ─► one succeeds, one fails, 0     → SERIALIZED
safe.withdraw(60) then withdraw(60) from 100             ─► True then False, balance = 40  → OK
```

## How it works

[`interlock.py`](interlock.py):

- **`AccountSafe.withdraw`** — takes a `threading.Lock` around the check *and*
  the decrement, so no other thread can observe or modify the balance between
  them. Concurrent withdrawals are serialized; the balance never goes negative.
- **`AccountUnsafe.withdraw`** — checks, then acts, with a gap. It accepts an
  `on_check` hook the test uses to force both threads past the check before
  either writes — making the normally-flaky race deterministic in CI.

## Run it

Requires Docker.

```bash
bash tests/run_race.sh
```

Expected tail:

```
 interlock race condition: 6 passed, 0 failed
```

## Layout

```
interlock.py            AccountSafe (locked) + AccountUnsafe (the demo, with a test hook)
tests/test_interlock.py the two-way proof (forced race overdraws, then lock serializes; single-thread correct)
tests/run_race.sh       runs it in a pinned Python image
.github/workflows/      CI: the race-condition proof + shellcheck
```

## Limits (what this does and does not prove)

- **A process lock is not a distributed lock.** `threading.Lock` serializes
  threads in one process; across processes or servers you need an atomic
  database update (`UPDATE … SET balance = balance - :amt WHERE balance >= :amt`),
  a row lock / `SELECT … FOR UPDATE`, or a distributed lock. The *principle* —
  make check-and-act one step — is the same.
- **Prefer the database's atomicity to app-level locks.** Pushing the invariant
  into a single conditional `UPDATE` (and checking the affected-row count) avoids
  holding locks across I/O and is harder to get wrong than coordinating in the
  app.
- **The test forces the interleaving on purpose.** Real races are
  non-deterministic and rarely reproduce under a debugger; the `on_check` hook
  exists only to make the bug visible and the fix provable in CI.
- **`AccountUnsafe` is a teaching device** that must never ship.

## License

MIT — see [LICENSE](LICENSE).
