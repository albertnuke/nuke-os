# Nuke System Monitor

What the computer is doing, from `/proc`:

- **Overview**: processor (all and each core, with the last minute as a graph),
  memory, file cache and swap.
- **Processes**: sort by name, user, number, processor or memory; search by
  name, command or number. Processor is the share of the whole computer;
  memory is what the process does not share with others.
- **Network**: received and sent, in total and for each connection.
- **Disks**: reading and writing, and how full each mounted disk is.

**End process** asks first, then sends SIGTERM. If the process is still there
after three seconds, the window offers to stop it by force (SIGKILL). Only the
user's own processes can be ended, unless the program runs as root. Signals go
through a pidfd after the start time is checked, so a process number that was
reused cannot hit another process.

Figures are read once a second, the process list every two seconds and only
while it is shown. The program makes no network requests and stores nothing.

Qt 6 Quick on the design kit (`applications/nuke-ui`). Built by
`build/scripts/blfs/98-apps.sh`. MIT.

## Development

Build as `applications/weather/README.md` shows; `-D
NUKE_SYSTEM_MONITOR_TESTS=ON` adds `tst_procfs` and `tst_processes`. `--view
overview|processes|network|disks` opens a page, `--window-size <W>x<H>` sets
the size. Try End process only on a process started for it, best in a PID
namespace of its own:

    unshare --user --map-current-user --pid --fork --mount-proc sh -c 'sleep 999 & nuke-system-monitor'
