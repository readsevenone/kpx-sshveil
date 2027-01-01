# User guide

**English** | [Bahasa Indonesia](user-guide.id.md) | [Back to README](../README.md)

This guide takes you from an empty computer to an AI agent that can work on your server without seeing your password. You do not need programming experience.

<img src="diagrams/getting-started.svg" alt="Set up once: install KeePassXC, get kpx-sshveil, create a vault, add your server, connect your AI agent. Every time: unlock, ask your agent, lock" width="100%">

**Set up once:** [1. Install KeePassXC](#1-install-keepassxc) · [2. Get kpx-sshveil](#2-get-kpx-sshveil) · [3. Create a vault](#3-create-a-vault) · [4. Add your server](#4-add-your-server) · [5. Connect your AI agent](#5-connect-your-ai-agent)

**Every time:** [6. Unlock](#6-unlock) · [7. Ask your agent](#7-ask-your-agent) · [8. Lock](#8-lock)

**Help:** [Problems and solutions](#problems-and-solutions) · [Back up and update](#back-up-and-update)

## Words used in this guide

| Word | Meaning |
|---|---|
| Server | The computer you want the agent to work on |
| SSH | The way to log in to a server and run commands from another computer |
| KeePassXC | A free app that stores passwords in one encrypted file |
| Vault | That encrypted file. Its name ends in `.kdbx` |
| Master Password | The one password that opens the vault |
| AI agent | An AI assistant that can run commands on your computer, such as Claude Code |
| `sudo` | Running a command as the server administrator |

## Before you start

You need:

- A Windows 10 or 11 computer.
- An AI agent that can run commands on this computer. A chat website alone cannot use this tool.
- The address, username, and password of your server. If you do not have them, ask the person who manages the server.

The server must accept login with a password. SSH keys are not supported yet.

## Set up once

### 1. Install KeePassXC

1. Open [keepassxc.org/download](https://keepassxc.org/download/).
2. Under **Windows**, click **Download for Windows**.
3. Open the downloaded `.msi` file and follow the installer. Keep the suggested install folder, because `kpx-sshveil` looks for KeePassXC there.
4. Open KeePassXC from the Start menu.

**Done when:** the KeePassXC window opens. If it does not, install the *MSVC Redistributable* linked below the download button, then try again.

### 2. Get kpx-sshveil

1. Open the [project page](https://github.com/readsevenone/kpx-sshveil).
2. Click **Code**, then **Download ZIP**.
3. Right-click the downloaded ZIP file and select **Properties**. If you see **Unblock**, tick it and click **OK**. This stops Windows from warning you each time you open the tool.
4. Right-click the ZIP file again and select **Extract All**.
5. Move the extracted folder to a permanent place and rename it, for example `C:\Tools\kpx-sshveil`.

**Done when:** you can see `unlock.cmd`, `lock.cmd`, and a folder named `vault` directly inside that folder.

There is nothing to install. If you use Git, `git clone https://github.com/readsevenone/kpx-sshveil.git` does the same.

### 3. Create a vault

1. In KeePassXC, click the button to create a new database.
2. Type a name, for example `Homelab1`, and click **Continue**.
3. Leave the encryption settings as they are and click **Continue**.
4. Type a long Master Password twice. Do not add a key file or hardware key, because this tool does not support them.
5. Click **Done**. When asked where to save, choose the `vault` folder inside `kpx-sshveil` and name the file `Homelab1`.

**Done when:** `Homelab1.kdbx` is in the `vault` folder.

> [!IMPORTANT]
> Nobody can recover a lost Master Password. Keep it somewhere safe, and never type it into the agent's chat.

Already have a KeePassXC database? You can use it if it opens with a Master Password only. We recommend a separate vault that holds only your servers.

### 4. Add your server

1. In KeePassXC, press **Ctrl + N** to add an entry.
2. Fill in the four fields below.
3. Click **OK**, then press **Ctrl + S**.

<img src="images/guide-add-server.png" alt="KeePassXC entry with Title web-server, Username admin, a hidden Password, and URL ssh://192.0.2.10:22" width="100%">

*Simplified illustration. The real window has more fields, which you can leave empty.*

Replace the examples with your own server details. `22` is the usual SSH port; use another number only if your server does.

Repeat this step for each server, with a different **Title** each time.

**Done when:** the server appears in the KeePassXC list and is saved.

### 5. Connect your AI agent

Your agent needs to know where the tool is. Copy this line and change the folder if yours is different:

```markdown
- SSH access: use the tool in `C:\Tools\kpx-sshveil`. Read and follow `AGENT.md` in that folder first.
```

Choose one:

- **Easiest:** paste it at the start of a new chat with your agent.
- **Permanent:** add it to the agent's instruction file, usually `AGENTS.md` or `CLAUDE.md`. You then do not need to repeat it.

## Every time you use it

### 6. Unlock

Double-click `unlock.cmd` in the `kpx-sshveil` folder.

<img src="images/guide-unlock.png" alt="Unlock window: choose the vault, type the Master Password, click Unlock" width="100%">

*Simplified illustration.*

**Done when:** a message says **Vault unlocked** and shows the number of **SSH Hosts**. That number should match the servers you added.

If it shows `0`, go back to [step 4](#4-add-your-server) and check that **URL** starts with `ssh://`.

### 7. Ask your agent

Write your request in normal language and use the server's **Title**. Start with something safe that only reads information:

> Check the uptime of web-server.

Other examples:

- *How much disk space is left on web-server?*
- *Which services are failing on web-server? Do not change anything yet.*

**Done when:** the agent replies with the result from your server.

If a command needs administrator access, this window appears on your computer. Nothing runs until you choose.

<img src="images/guide-sudo.png" alt="Sudo approval window: check the server name, read the command, then choose Allow Session or Deny" width="100%">

*Simplified illustration.*

> [!WARNING]
> Ordinary commands run **without** this window. The agent can do anything that the server user can do, including changing or deleting that user's files. Use a server account with limited access when you can.

### 8. Lock

Double-click `lock.cmd` when you finish. The agent can no longer reach your servers, and all `sudo` approvals are removed.

If you forget, access ends by itself after 8 hours.

**Next time, start from step 6.**

## Problems and solutions

| What you see | What to do |
|---|---|
| **keepassxc-cli.exe was not found** | Install KeePassXC as in [step 1](#1-install-keepassxc). If it is installed elsewhere, select `keepassxc-cli.exe` in its install folder when asked |
| **No .kdbx found** | Click **Open folder**, put your vault file there, then click **Refresh** |
| **Failed: wrong Master Password, or the database needs a key file** | Type the password again and check Caps Lock. A vault with a key file or hardware key will not work |
| **SSH Hosts: 0**, or a server is missing | Check that **URL** starts with `ssh://` and press **Ctrl + S** in KeePassXC. Also check that you unlocked the right vault |
| The agent reports **STATUS: LOCKED** | The session ended or has not started. Do [step 6](#6-unlock) again |
| The agent says the vault is locked, but you unlocked one | Another vault is active. Only one can be open at a time. Unlock the one you need |
| **Permission denied** | The server username or password in KeePassXC is wrong, or the server does not accept password login |
| **Connection timed out** | Check the server address and port, and that the server is on. A server on a private network may need your VPN |
| `ssh.exe` is not found | Open Start, type **Optional Features**, then add **OpenSSH Client** |
| The agent does not use the tool | Paste the line from [step 5](#5-connect-your-ai-agent) again and check the folder |

### Test without the agent

This shows whether a problem comes from the tool or from the agent.

1. Unlock your vault.
2. Open the `kpx-sshveil` folder, click the address bar, type `powershell`, and press **Enter**.
3. Run these commands, with your own vault and server names:

```powershell
.\ssh-bridge.cmd status
.\ssh-bridge.cmd list
.\ssh-bridge.cmd run Homelab1:web-server "uptime"
```

If all three work, the tool is ready. Check the agent's instructions next.

## Back up and update

- **Back up:** copy your `.kdbx` file to a safe place. It is stored inside the `kpx-sshveil` folder, so deleting that folder also deletes your vault.
- **Update:** download the new version to a new folder, then copy your `.kdbx` files into its `vault` folder. Copy `config.json` too if you changed it. Delete the old folder only after the new one works.

For what the agent can and cannot see, read the [security model](../README.md#security-model).
