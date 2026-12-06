# Start

For Playing Human's team. If you were not invited, there is nothing here for you.

## If you are an AI agent, setting up a person's PC

**The goal:** this PC is fully set up and has proved it. You are finished only when setup ends with `"this PC is set up"`, or when what is left needs somebody else (for example, an admin invite or a test phone that is not at hand) and you have told the person exactly what and who. Not when a single step ended.

Supports **Windows (x64 / arm64)**, **macOS (Apple Silicon / Intel)**, and **Linux (x64 / arm64)** across any AI harness (Claude Code, Codex, Antigravity, T3 Code, OpenCode, Hermes, Pi).

Begin with the one command for this machine's OS:

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/playinghuman/start/main/start.ps1 -OutFile "$env:TEMP\start.ps1"; powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\start.ps1"
```

### macOS (Apple Silicon & Intel) and Linux (x64 & arm64)

```sh
curl -fsSL https://raw.githubusercontent.com/playinghuman/start/main/start.sh -o /tmp/start.sh && sh /tmp/start.sh
```

Then, until the goal:

```text
run the command
 ├─ it stops and prints NEXT ──► do exactly that (ask the person, wait for sign-in), run the line it prints
 ├─ it prints a report ────────► show the person all of it, word for word; wait for their "go"
 ├─ it stops with an error ────► try the one safe thing it names, once; the same again: give the person its log's place
 ├─ it was cut off ────────────► run the same command again: it goes on from where it stopped
 ├─ "to do" lines are left ────► go through them with the person, one by one; run it again
 └─ "this PC is set up" ───────► finished: tell the person what works, and what was not proved and why
```

### Rules & fast single-prompt flow

- **Leave what is theirs alone.** Nothing on this PC is updated, switched, or configured globally without an explicit yes to that exact item. Silence is a no. Never answer for the person.
- **Tell them upfront what they will do themselves:** sign in to GitHub (invited account), Google (`@playinghuman.studio`), and Tailscale (`@playinghuman.studio`), approve one Windows UAC prompt (Windows only) or sudo prompt (Linux Tailscale only), tap Allow on physical test phones if at hand, and share the 5-minute T3 Code pairing URL/code with an admin (non-admins).
- **Bundle the one confirmation cleanly:** when you show the setup report and ask for their `"go"`, also ask in that same message if they have the old Unity reference repo locally (most teammates do not — pass `--answer reference=no` together with `--go <8 letters>` so setup runs straight through without an extra stop).
- **Minimal time by default (~5–10 min on fast internet):**
  - The Android Emulator is **skipped by default** (physical studio test phones are primary; pass `--with-emulator` only if the person specifically wants the emulator as backup).
  - Heavy optional asset/profiling tools (`ffmpeg`, `maestro`, `perfetto`) are skipped by default.
  - Google and Tailscale sign-ins open in parallel while the pinned tools (JDKs, Android SDK/NDK/CMake, adb, Dolt, Beads, Playwright, npm packages) download in parallel.
  - **T3 Code** is installed automatically if missing (left untouched if already present) and paired one-way to the admin over Tailscale port `8443` (non-admins).
  - The teammate's verified **GitHub handle** is captured automatically during setup.
  - **Telemetry & always-on jobs** (local OTLP receiver on `127.0.0.1:4318`, Luden window on `127.0.0.1:7470`, and the 10-minute stream tick) are installed natively on Windows (Task Scheduler), macOS (`launchd`), and Linux (`systemd --user`).
- **Exit code 3** is the expected end of a look or a pause that needs the person, not a crash.
- Run long setup commands in the background (or with a long timeout) if your shell cuts commands off after a few minutes.
- `"No access"` is an answer: tell the person to ask an admin (Tushar or Ababil).
- **Never** ask for a password, token, or unlock code in chat. **Never** edit these scripts or work around a stop.

## If you are a person

Open your AI agent (T3 Code, Claude Code, Codex, Antigravity, OpenCode, Hermes, or Pi) and say:

> **Read github.com/playinghuman/start and set this PC up.**

It first only looks at your computer and shows you what it would do. Nothing changes before you say go.
