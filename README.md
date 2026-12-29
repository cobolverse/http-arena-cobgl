# http-arena-cobgl

An entry for the [HTTP Arena](https://http-arena.com) December Hackathon, built with
**cobgl**, whose C target turns the COBOL into one C file for gcc. Private until the hackathon's results are out.

The server is an HTCPCP ([RFC 2324](https://www.rfc-editor.org/rfc/rfc2324)) coffee pot on
port 8080, written in COBOL: [`pot.cbl`](pot.cbl). Every cobolverse entry carries the same
`pot.cbl`, so the compilers race on equal code.

## Status

Builds and passes every hackathon check (437 of 437 locally), and answers 2,010 recorded
requests byte for byte as GnuCOBOL does. The C target came in
[cobolverse/cobgl#3](https://github.com/cobolverse/cobgl/pull/3); the Dockerfile pins a commit of cobgl's main.

## How it works

- One fixed-format COBOL source, no `ALLOCATE`, no `ADDRESS OF`, no intrinsic functions, so
  every compiler in cobolverse can aim at it.
- The system calls are static `CALL`s of C library functions: `socket`, `setsockopt`,
  `bind`, `listen`, `epoll_create1`, `epoll_ctl`, `epoll_wait`, `accept4`, `recv`, `send`,
  `close`, `fork`, `sched_getaffinity`, `sched_setaffinity`.
- One process per CPU in the affinity mask, each pinned to one CPU of the mask, with its own
  `SO_REUSEPORT` listener and level-triggered epoll loop. Keep-alive and pipelining; a
  request split over reads is kept until the rest arrives.
- Departures from the defaults: each listener sets `SO_REUSEADDR`, `SO_REUSEPORT`,
  `TCP_NODELAY` and `TCP_DEFER_ACCEPT` (1 second), backlog 65535; up to four connections are
  accepted per listener event, and each new connection is read and answered at once, then
  added to epoll; a socket epoll reports as errored or hung up is closed without a read.
- Every answer is computed for its request: the pot from the target (`/pot-N` or one of the
  RFC's 23 coffee schemes), `Accept-Additions` with q weights in thousandths, a stable
  insertion sort, and the `Safe` header. The 406 menu is joined for each answer.

## Checks

`.github/workflows/ci.yml` runs on every push:

1. builds the GnuCOBOL 3.2 reference (`reference/Dockerfile`) and runs the hackathon's own
   validator (`tests/htcpcp.py`, vendored from HttpArena) against it;
2. builds this entry (`Dockerfile`) and runs the same validator;
3. sends both pots the same 2,010 requests (`tests/record.py`, some pipelined) and diffs the
   answers byte for byte;
4. does the same with split, pipelined, odd and broken requests (`tests/edge.py`);
5. times both with wrk for 10 seconds (`tests/bench.sh`), a rough comparison on a shared
   4-CPU runner, shown in the run's summary;
6. on a manual run, publishes the image to `ghcr.io/cobolverse/pot-cobgl`.

Locally: `tests/check.sh Dockerfile pot-entry entry.txt` (needs Docker and Python 3).

## Submitting

Submitted as a compiled image (`FROM` the published one, pinned by digest). The hackathon takes a folder `frameworks/<name>/` in a pull request to
[http-arena/HttpArena](https://github.com/http-arena/HttpArena) with this `Dockerfile`,
`pot.cbl` and [`meta.json`](meta.json), before 2026-12-31 18:00 UTC. A pull request is
public; to keep the code private until the results, the rules allow a Dockerfile that is one
`FROM` line naming a public image pinned by digest, with the source made public by
2027-01-01.
