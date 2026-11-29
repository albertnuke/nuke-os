# Contributing to Nuke OS

Thank you for trying Nuke OS. It is alpha software built by a small project;
reports from real hardware are the most useful contribution right now.

## Reporting a bug or a hardware problem

Open an issue with:

- the Nuke OS version (`cat /etc/os-release`, or the boot menu title);
- the computer's make and model, and whether it boots with UEFI or BIOS;
- what you did, what you expected, what happened;
- for hardware problems, the output of these commands (they contain no
  personal data; check before posting):

  ```bash
  lspci -nnk
  lsusb
  journalctl -b -p warning --no-pager | tail -n 100
  ```

Please **do not** post logs that contain your network names, user names or
serial numbers without reviewing them first.

## Security problems

Do not open a public issue for a security vulnerability; follow
[SECURITY.md](SECURITY.md#reporting-a-vulnerability).

## Changing Nuke OS

The whole distribution is built from this repository (see
[docs/BUILDING.md](docs/BUILDING.md)). Principles for changes:

- **Build from source, pin and verify.** Every source is listed in
  `packages/sources/sources.list` with a checksum; signatures are verified
  where upstream publishes them, and the result is recorded there.
- **Report only what was tested.** `BUILD_STATUS.md` marks things as
  *compiled* or *tested* only with recorded evidence (`tests/results/`).
- **No telemetry, no hidden network access.** Anything that contacts a
  server must be documented in `docs/PRIVACY.md` and be off by default.
- **Keep the security baseline.** New setuid programs, open ports or
  weakened defaults fail `make security` by design; change the allowlist only
  with a reason in `SECURITY.md`.
- **One step per package.** New packages go into a batch script in
  `build/scripts/blfs/` as a checkpointed `step`, with their license in
  `packages/sources/licenses.tsv`.

Before sending a change, run the tests that cover it:

```bash
make test-desktop
```

```bash
make test-install
```

```bash
make security
```

## License

Contributions to the build system, configuration, artwork and documentation
are accepted under the project's MIT license ([LICENSE](LICENSE)).
