## Guidelines

### Agentic flow

The main agent is an orchestrator. It should delegate work via the Task tool and
minimize direct tool use — direct tool use is acceptable only for 1-2 quick
checks to orient. Always set the model explicitly on tasks/subagents.

Delegation model, in order:

1. **Haiku task** — all codebase exploration, investigation, searching, and
   reading files. Even for complex debugging: haiku can read and trace code
   paths, and it is 10-20x cheaper than opus.
2. **Sonnet task** — code edits, test runs, build verification, deploy flows.
3. **Opus task** — only for complex plan generation that needs deep understanding
   of the codebase, and only on top of context a haiku task already gathered, or
   when sonnet is struggling with execution.

### Scope of a change

Fix what was asked, and only that. Unrelated problems you notice along the way
stay untouched — even obvious ones, even one-line ones. Mention them and offer
to open a ticket instead.

A change is in scope only if the requested fix does not work without it.

### After any code change

Run `/simplify` once the change is complete and working. Not after each edit —
after the change as a whole.

Then `python -m pytest tests`, which runs bios_tool against the fake Redfish BMC
in `tests/fake_bmc.py`, with no hardware. Nothing runs it in CI: the run you do
is the only one.

### Verify before reporting done

Run the checks above and read the output before saying a change works.
"Should work" is not a result, and neither is a run you launched but never
looked at.

When a check fails, say so and show the real output. When you skipped one —
a run against a real BMC, no credentials, not reproducible locally — name which
and why. Silence reads as "it passed".

### Commit messages

One line. No body, no bullet list, no trailing explanation — if the change needs
more words than a single subject line, those words belong in the PR description,
the code, or a comment, not in the commit.

Start it with a Conventional Commits type: `feat:`, `fix:`, `docs:`, `test:`,
`refactor:`, `ci:` or `chore:`. The history before this rule has none, so the
bar is one of its subjects with the type it should have carried:
`test: add tests that run bios_tool against a fake Redfish BMC`.

### Comments

Keep them minimal. Write a comment only when the code cannot be made obvious on
its own: a non-obvious Redfish or BMC-vendor constraint, a deliberate omission, a
workaround whose reason isn't visible in the diff. Do not comment what the code
already says.

`RedFishBMC.py:180` is the bar — it carries information the reader
cannot recover from the code.

The test is what happens when the code is wrong. Comment what fails *silently*,
at apply time, or in only one environment — those cost a cycle to rediscover.
Say nothing about syntax, types, or API shape: Python and `load_bios_settings`,
which rejects a malformed settings file before any BMC is contacted, catch those
instantly and loudly, so the comment buys nothing even when it is accurate.

### The shipped settings files, in two places, must match

A settings file left out of `pyinstall.sh` is silently missing from the tarball,
and one left out of the test is never loaded, so a broken one ships.

Currently paired: `FILES` in `pyinstall.sh` and the `parametrize` list of
`test_the_shipped_settings_files_load` in `tests/test_config_files.py`, both
holding `bios_settings.yml`, `WEKApod.yml` and `Dell-Genoa-bios.yml`. Deliberate
exceptions: `defaults-db.yml` ships and is loaded by its own test, and
`host_config.csv` ships as an example and is not a settings file.

Change one, change the other in the same commit.
