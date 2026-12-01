# Start

For Playing Human's team. If you were not invited, there is nothing here for you.

## If you are an AI agent, setting up a person's PC

Run this in PowerShell on Windows, and do what it says. Run it again whenever it stopped; it goes on from there.

```powershell
irm https://raw.githubusercontent.com/playinghuman/start/main/start.ps1 -OutFile "$env:TEMP\start.ps1"; powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\start.ps1"
```

- It installs Git and the GitHub CLI if they are missing, signs the person in to GitHub, asks where the team's repository is or should go, and fetches it there. That repository's own setup does the rest.
- When it stops, it prints what to ask the person and the exact command to run next.
- The person only signs in and answers Windows' install questions. Tell them in plain words what is asked and why.
- You decide nothing and skip nothing. "No access" is an answer: tell the person to ask who invited them.
- Never ask for a password or a code in the chat.

## If you are a person

Open your AI agent (Claude Code or Codex) and say: **Read github.com/playinghuman/start and set this PC up.**
