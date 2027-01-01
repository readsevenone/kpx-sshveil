<div align="center">

<img src="docs/images/logo.png" alt="kpx-sshveil" width="440">

**SSH access for AI agents, powered by KeePassXC. Your passwords stay hidden.**

**English** | [Bahasa Indonesia](README.id.md)

[![License: MIT](https://img.shields.io/badge/license-MIT-3ddc91?style=flat-square&labelColor=0b241c)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/platform-Windows-3ddc91?style=flat-square&labelColor=0b241c)
![PowerShell 5.1](https://img.shields.io/badge/PowerShell-5.1-3ddc91?style=flat-square&labelColor=0b241c)
[![Version: 0.1.1](https://img.shields.io/badge/version-0.1.1-3ddc91?style=flat-square&labelColor=0b241c)](CHANGELOG.md)

[Quick start](#quick-start) · [User guide](docs/user-guide.md) · [Usage](#usage) · [Security model](#security-model) · [FAQ](#faq) · [Changelog](CHANGELOG.md)

<img src="docs/images/hero.png" alt="Banner: the agent sends a command to ssh-bridge, which gets the password from KeePassXC, runs the command on the server over OpenSSH, and returns only the output" width="100%">

</div>

---

AI coding agents are good at operating servers, but handing them an SSH password puts that password in a chat log. `kpx-sshveil` sits in between: the agent asks for a command to be run on a named host, the tool fetches the credential from your KeePassXC database, and the agent receives only the command output.

## Features

- **Passwords stay out of the chat.** Credentials go from KeePassXC to OpenSSH without passing through the agent's commands or output.
- **Works with any agent that can run a shell command**, such as Claude Code, OpenCode, and OpenBot.
- **Multiple vaults, one active at a time.** Every `.kdbx` in `vault\` is detected automatically. Unlocking one locks the other.
- **You approve `sudo`.** A desktop prompt appears the first time an agent requests `sudo` on each host in a session.
- **Sessions expire.** Access ends after 8 hours by default, or immediately with `lock.cmd`.
- **Output redaction and a local audit log** of the commands that were run.
- **Portable.** No installer, service, or extra runtime. Move the folder and it keeps working.

## Requirements

| Requirement | Notes |
|---|---|
| Windows with Windows PowerShell 5.1 | Linux and macOS are not supported yet |
| [KeePassXC](https://keepassxc.org/) | Provides `keepassxc-cli.exe` |
| OpenSSH client | Windows optional feature |
| SSH servers with password login | SSH key authentication is not supported yet |

## Quick start

New to this? The [user guide](docs/user-guide.md) explains every step with pictures, a word list, and solutions to common problems.

<img src="docs/diagrams/getting-started.svg" alt="Set up once: install KeePassXC, get kpx-sshveil, create a vault, add your server, connect your AI agent. Every time: unlock, ask your agent, lock" width="100%">

### Set up once

**1. Install KeePassXC.** Download the Windows installer from [keepassxc.org/download](https://keepassxc.org/download/) and run it.

**2. Get kpx-sshveil.** Click **Code > Download ZIP** on this page and extract it to a permanent folder, such as `C:\Tools\kpx-sshveil`. Or use Git:

```powershell
git clone https://github.com/readsevenone/kpx-sshveil.git C:\Tools\kpx-sshveil
```

**3. Create a vault.** In KeePassXC, create a new database protected by a Master Password only. Save it in the `vault\` folder of kpx-sshveil, for example as `Homelab1.kdbx`.

**4. Add your server.** Press **Ctrl+N**, fill in these fields, click **OK**, then press **Ctrl+S**. Add one entry per server.

| Field | Example |
|---|---|
| Title | `web-server` |
| Username | `admin` |
| Password | *your SSH password* |
| URL | `ssh://192.0.2.10:22` |

Only entries with an SSH URL (or a plain `host:port`) are visible to agents. Entries with `http`, `https`, or no URL are ignored.

**5. Connect your AI agent.** Add this line to the agent's `AGENTS.md` or `CLAUDE.md`, or paste it at the start of a chat. Use your own folder:

```markdown
- SSH access: use the tool in `C:\Tools\kpx-sshveil`. Read and follow `AGENT.md` in that folder first.
```

### Every time you use it

**6. Unlock.** Double-click `unlock.cmd`, select the vault, and enter its Master Password.

**7. Ask your agent.** For example: *"Check the uptime of web-server."* If a command needs `sudo`, a window asks for your approval first.

**8. Lock.** Double-click `lock.cmd` when you finish. Otherwise access ends after 8 hours.

## How it works

The agent only talks to `ssh-bridge.cmd`. The tool reads the password from the active vault, hands it to OpenSSH, and redacts known passwords before returning the output.

<img src="docs/diagrams/architecture.svg" alt="Architecture: the agent sends commands to ssh-bridge.cmd, which checks the session, gets the password through keepassxc-cli, and runs the command with OpenSSH" width="100%">

### Running a command

<img src="docs/diagrams/run-sequence.svg" alt="Sequence: the owner unlocks a vault, then the agent runs a command and receives redacted output" width="100%">

### Checks and `sudo` approval

Every command passes the session and target checks. The first `sudo` on each host also needs your approval.

<img src="docs/diagrams/sudo-approval.svg" alt="Workflow: session check, target check, sudo approval, second session check, then the SSH command. A failed check stops the command" width="100%">

For the interactive versions, clone the project and open the `.html` files in `docs\diagrams` with a browser. Select **Live** to play the animation.

## Usage

### For you

| Action | How |
|---|---|
| Start or switch a session | Double-click `unlock.cmd` |
| End the session and revoke `sudo` approvals | Double-click `lock.cmd` |

### For agents

```powershell
.\ssh-bridge.cmd status
.\ssh-bridge.cmd list
.\ssh-bridge.cmd run  Homelab1:web-server "uptime"
.\ssh-bridge.cmd sudo Homelab1:web-server "ufw status"
```

| Command | Result |
|---|---|
| `status` | Session state and active vault. Exit code `0` when unlocked, `1` when locked |
| `list` | Vault, name, host, port, username, and entry path. Never passwords |
| `run` | Runs a command and returns its output and exit code |
| `sudo` | Same as `run`, as root, after your approval. Linux hosts only |

Targets are written as `<vault>:<host-name>`. The vault prefix is mandatory when `vault\` contains more than one database, so a command cannot reach a same-named host in the wrong environment.

Commands are non-interactive and time out after 5 minutes. Full agent rules are in [AGENT.md](AGENT.md).

## Configuration

`config.json` is created on first use. See [config.example.json](config.example.json).

| Setting | Default | Description |
|---|---|---|
| `keepassxcCliPath` | `auto` | Path to `keepassxc-cli.exe`, or `auto` to search common locations |
| `sessionHours` | `8` | How long a vault stays unlocked |
| `sshConnectTimeoutSeconds` | `10` | SSH connection timeout |

## Security model

**Kept from the agent in normal use**

- The Master Password, SSH passwords, and `sudo` passwords.
- Vault entries without an SSH URL, and every vault that is not active.

**Visible to the agent, and therefore to its model provider**

- Host names, IP addresses, ports, and usernames.
- Everything a remote command prints. Redaction covers the current SSH password and Master Password, **not** other secrets such as those in an `.env` file.

**Know the limits**

- This tool reduces accidental exposure. It is **not a sandbox**. While a vault is unlocked, a malicious process running as your Windows user could recover the session.
- `run` is not filtered. An agent can do anything the SSH user can do without `sudo`.
- A `sudo` approval covers all later `sudo` commands on that host until the session ends.
- New SSH host keys are trusted on first connection. Changed keys are rejected.
- The audit log stores command text, so never put secrets in a command.

Use a low-privilege SSH account, a different Master Password for each vault, and lock the session when you finish. To report a vulnerability, see [SECURITY.md](SECURITY.md).

<details>
<summary><strong>Where data is stored</strong></summary>

| Data | Location |
|---|---|
| Databases | `vault\` (ignored by Git) |
| Encrypted session, known hosts, audit log | `%LOCALAPPDATA%\kpx-sshveil` |
| Additional session entropy | `HKCU:\Software\kpx-sshveil` |

The session is encrypted with Windows DPAPI for the current Windows user.

</details>

## Project structure

```text
kpx-sshveil\
├── lib\                  PowerShell engine
├── vault\                Your .kdbx files (ignored by Git)
├── docs\user-guide.md    Step-by-step guide with pictures
├── docs\images\          Documentation images
├── docs\diagrams\        Diagrams: SVG, interactive HTML, and JSON source
├── AGENT.md              Rules for AI agents
├── config.example.json   Configuration template
├── ssh-bridge.cmd        Command-line entry point for agents
├── unlock.cmd            Start or switch a session
└── lock.cmd              End the session
```

## FAQ

<details>
<summary><strong>The agent reports <code>STATUS: LOCKED</code></strong></summary>

The session has not started, has expired, or was locked. Run `unlock.cmd`.
</details>

<details>
<summary><strong>My server does not appear in the list</strong></summary>

Check that the entry has an SSH URL, that the database was saved with **Ctrl+S**, and that the correct vault is active.
</details>

<details>
<summary><strong>Unlock fails although the password is correct</strong></summary>

Databases that also need a key file or hardware key are not supported.
</details>

<details>
<summary><strong>Can two vaults be active together?</strong></summary>

No. This is deliberate: an agent working in one environment cannot reach another.
</details>

## Roadmap

- [ ] Automated tests
- [ ] SSH key authentication
- [ ] Linux and macOS support

## Contributing

Issues and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first.

## License

Released under the [MIT License](LICENSE). You are free to use, change, and share it, as long as you keep the license notice.

Some diagrams in `docs\diagrams` contain components from Archify and two fonts, which keep their own licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

`kpx-sshveil` is an independent project. It is not affiliated with or endorsed by the KeePassXC team.
