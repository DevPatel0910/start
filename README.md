# Start

For Playing Human's team. If you were not invited, there is nothing here for you.

## If you are an AI agent, setting up a person's PC

**The goal:** this PC is fully set up and has proved it. You are finished only when the setup itself ends with "this PC is set up", or when what is left needs somebody else and you have told the person exactly what and who. Not when a step ended.

Begin with this in PowerShell on Windows:

```powershell
irm https://raw.githubusercontent.com/playinghuman/start/main/start.ps1 -OutFile "$env:TEMP\start.ps1"; powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\start.ps1"
```

Then, until the goal:

```
run the command
 ├─ it stops and prints NEXT ──► do exactly that (ask the person, wait for a window), run the line it prints
 ├─ it prints a report ────────► show the person all of it, word for word; wait for their "go"
 ├─ it stops with an error ────► the one safe thing it names, once; the same again: give the person its log's place
 ├─ it was cut off ────────────► the same command again: it goes on from there
 ├─ "to do" lines are left ────► go through them with the person, one by one; run it again
 └─ "this PC is set up" ───────► finished: tell the person what works, and what was not proved and why
```

- This is somebody's PC, with work of theirs on it. What is theirs stays as it is: nothing is updated, switched or set for the whole PC.
- Nothing is done before the person says go. Something that would touch what is theirs is done only on their yes to exactly that one thing. Silence is a no. You never answer for them, also when you may run everything without asking.
- Before the first step, tell the person in plain words what comes and what they will do themselves: sign in (GitHub, Google and Tailscale, the last two with the company account), click Yes when Windows asks, tap Allow on the test phones.
- The Google and Tailscale sign-ins open in their browser, both at once, while the tools install: they only sign in. GitHub's sign-in and Windows' own question have a small window that says what to do (it may be behind another one). Tell them and wait.
- A stop that needs the person ends with exit code 3: that is the expected end of a look, not a failure.
- A VPN that is on makes the downloads much slower and can keep Tailscale from starting. Ask the person whether it may go off; it is theirs.
- It can take an hour or two, most of it downloads. Run long commands in the background if your shell ends them after some minutes.
- "No access" is an answer: tell the person to ask who invited them.
- Never ask for a password or a code in the chat. Never change these scripts, never work around a stop.

## If you are a person

Open your AI agent (Claude Code or Codex) and say: **Read github.com/playinghuman/start and set this PC up.**
It first only looks at your PC and tells you what it would do. Nothing happens before you say go.
