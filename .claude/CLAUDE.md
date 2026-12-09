## Guidelines

### Agentic flow

The main agent orchestrates. Delegate when the work is independent, parallel,
or would flood context with file dumps; do it directly when it is a handful of
tool calls or a lookup whose target you already know. Set the model explicitly.

1. **Haiku** — locating: broad searches, "where is X / who calls Y". Ask for
   file:line pointers and excerpts, not conclusions.
2. **Sonnet** — well-specified edits, test runs, build/deploy loops. The brief
   names the files, the intended change, and the command that proves it.
3. **Opus** — diagnosing non-obvious bugs (one BMC vendor's Redfish behaving
   unlike the others — Supermicro ETags, Dell BIOS jobs, iDRAC apply times —
   and BMC sessions left open), plans, and reviewing subagent output before
   reporting done. Skip the subagent if the main agent is already Opus.

Escalate a tier when a result is uncertain or contradicts the code; don't
retry on the same tier.

### Assumptions

When a request has a conventional reading, take it and state the assumption in
one line. Ask only when the answer changes what you'd build, or the step is hard
to reverse. Never pick silently between readings that lead to different code.

### Scope of a change

Fix what was asked, and only that. Unrelated problems you notice along the way
stay untouched — even obvious ones, even one-line ones. Mention them and offer
to open a ticket instead.

A change is in scope only if the requested fix does not work without it.

### After any code change

Once the change works, run `/simplify` on it as a whole — not after each edit.
Skip it for docs-only and one-line changes.

Then loop until a full pass finds nothing:

1. Comment audit: each comment you added explains *why* or is a required doc
   comment; delete any that restates *what*.
2. Test what you touched: `python -m pytest tests`.
3. Re-read your diff against these rules and fix.

#### In this repo

`python -m pytest tests` runs bios_tool against the fake Redfish BMC in
`tests/fake_bmc.py`, with no hardware, in under a second. Nothing runs it in CI:
the run you do is the only one.

### Verify before reporting done

Run the checks above and read the output before saying a change works.
"Should work" is not a result, and neither is a run you launched but never
looked at.

When a check fails, say so and show the real output. When you skipped one —
a run against a real BMC, no credentials, not reproducible locally — name which
and why. Silence reads as "it passed".

### Commit messages

One line, starting with a Conventional Commits type — `feat:`, `fix:`, `docs:`,
`test:`, `refactor:`, `ci:`, `chore:`, with a scope where the repo uses them
(`fix(api):`) — and short enough that GitHub shows it whole: about 72 characters.
Past that, GitHub cuts the subject and wraps the rest into the body, so a
one-line commit reads as two. No body, no bullet list, no trailing explanation —
if the change needs more words than a single subject line, those words belong in
the PR description, the code, or a comment, not in the commit. Trailers a tool
requires (`Change-Id`, `Signed-off-by`, `Co-Authored-By`) are not a body.

A PR title is the subject a squash merge keeps: it follows the same rule.

The history before this rule has none, so the bar is one of its subjects with the
type it should have carried: `test: add tests that run bios_tool against a fake Redfish BMC`.

### Comments

Keep them minimal. Write a comment only when the code cannot be made obvious on
its own: a non-obvious Redfish or BMC-vendor constraint, a deliberate omission, a
workaround whose reason isn't visible in the diff. Do not comment what the code
already says.

The Supermicro comment in `RedFishBMC.change_settings` is the bar — it carries
information the reader cannot recover from the code.

The test is what happens when the code is wrong. Comment what fails *silently*,
at apply time, or in only one environment — those cost a cycle to rediscover.
Say nothing about syntax, types, or API shape: Python and `load_bios_settings`,
which rejects a malformed settings file before any BMC is contacted, catch those
instantly and loudly, so the comment buys nothing even when it is accurate.

### Python

- **Errors.** Catch the narrowest exception that can actually occur. No bare
  `except:`, no `except Exception: pass`. Re-raise with `raise NewError(...) from err`
  so the cause survives.
- **Resources.** Files, sockets, sessions and locks are opened with `with`. Every
  network call has an explicit timeout — `requests` has no default one.
- **Subprocess.** `subprocess.run([...], check=True)` with an argument list. Never
  `shell=True` with interpolated input.
- **Mutable defaults.** Never `def f(items=[])` — default to `None` and create
  inside.
- **Hidden inputs.** Read env and config once at the entry point and pass values
  in; no `os.environ` deep in logic. Same for time and randomness in code under
  test.
- **Types.** Annotate public functions.
- **Dependencies.** Prefer the stdlib. New packages go in `requirements.txt`
  (runtime) or `requirements-dev.txt` (tests), pinned the way the existing ones are.
- **Tests.** pytest, hermetic: fixtures over setup/teardown, `tmp_path` and
  `monkeypatch` instead of real home dirs and env. A flaky test is a bug — fix the
  wait condition, don't add a sleep.
- **Check:** `python -m pytest tests`.

### The shipped settings files, in two places, must match

A settings file left out of `pyinstall.sh` is silently missing from the tarball,
and one left out of the test is never loaded, so a broken one ships.

Currently paired: `FILES` in `pyinstall.sh` and the `parametrize` list of
`test_the_shipped_settings_files_load` in `tests/test_config_files.py`, both
holding `bios_settings.yml`, `WEKApod.yml` and `Dell-Genoa-bios.yml`. Deliberate
exceptions: `defaults-db.yml` ships and is loaded by its own test, and
`host_config.csv` ships as an example and is not a settings file.

Change one, change the other in the same commit.
