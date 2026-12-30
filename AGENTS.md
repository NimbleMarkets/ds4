# Fork maintenance

`nm-shared` is maintained as a perpetual rebase on upstream `origin/main`
(`antirez/ds4`). The fork remote is `nm` (`NimbleMarkets/ds4`).

For upstream syncs, fetch upstream and rebase the fork commits onto
`origin/main`. Do not merge upstream into `nm-shared`. Preserve the fork's
shared-library, embedded Metal source, logging-hook, and ROCm changes, and
carry forward integration fixes when resolving conflicts. Keep a backup
branch before rewriting history and validate the resulting build.

If publishing a rebased branch is requested, use `--force-with-lease` rather
than an unconditional force push.

# macOS CI

GitHub's Macs are often unavailable, so the macOS CI job runs on
[NoMac](https://nomac.app/docs/ci), which bills per minute.

- `ci.yml` picks the Mac with `${{ vars.MACOS_RUNNER || 'macos-latest' }}`. Set
  the repository variable to `nomac` to use NoMac, or delete it to go back to
  GitHub. Use `nomac`, not `nomac-cache`.
- `release.yml` always names a GitHub runner. The same goes for any job that has
  a secret or a token that can write: the Apple signing keys must not be on
  another company's machines.
- Use Apple silicon Macs only, and don't sign releases on a personal Mac.
- The Mac job waits for the x86_64 CUDA build, so a commit that is broken
  everywhere doesn't use a Mac. Pushes to branches other than `nm-shared` and
  `test/nm-shared-rebased` skip it.
- Set `timeout-minutes` on every job, in both workflows.
- `release.yml` builds but doesn't run the tests. Tag a commit only after its CI
  has passed on `nm-shared`.
- Pull requests from outside need approval before CI runs. Read their changes to
  `.github/`, the `Makefile` and the tests before approving.
- Only a maintainer sets or deletes `MACOS_RUNNER`, buys credit or raises a
  limit. Agents do so only when a maintainer asks.
