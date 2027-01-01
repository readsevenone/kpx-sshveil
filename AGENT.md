# AGENT INSTRUCTIONS — kpx-sshveil (`ssh-bridge`)

This directory provides credential-isolated SSH execution backed by **KeePassXC**. Passwords remain inside KeePassXC and must never enter LLM context.

Let `<BRIDGE_DIR>` be the absolute path to this directory.

## 1. CLI Commands
Invoke `<BRIDGE_DIR>\ssh-bridge.cmd` (or `<BRIDGE_DIR>\lib\ssh-bridge.ps1` directly from PowerShell when passing complex shell metacharacters like `;`, `&`, `|`, `$`):

```powershell
# 1. Check session state first
& "<BRIDGE_DIR>\ssh-bridge.cmd" status

# 2. List available SSH hosts (returns Vault, Name, Host, Port, Username, EntryPath — no secrets)
& "<BRIDGE_DIR>\ssh-bridge.cmd" list

# 3. Run standard SSH command (Linux, Proxmox, Docker, MikroTik RouterOS)
& "<BRIDGE_DIR>\lib\ssh-bridge.ps1" run <vault>:<host-name> '<remote-command>'

# 4. Run privileged command via sudo (POSIX/Linux hosts; triggers one-time owner popup per host/session)
& "<BRIDGE_DIR>\lib\ssh-bridge.ps1" sudo <vault>:<host-name> '<remote-command>'
```

*(From `cmd.exe` or `bash`, call `"<BRIDGE_DIR>\ssh-bridge.cmd" run <vault>:<host-name> "<remote-command>"`).*

## 2. Required Workflow
1. Always run `status` first if session state is unknown.
2. If `status` returns `STATUS: LOCKED`, **stop immediately** and ask the owner to run `unlock.cmd`. Do not attempt workarounds.
3. Only one vault is unlocked at a time; `status` shows which. Always target hosts as `<vault>:<host-name>` (mandatory when several vaults exist). If the vault you need is locked, stop and ask the owner to unlock it. Never substitute a same-named host from another vault.
4. Follow any confirmation rules in your own agent profile before executing state-changing or destructive commands.

## 3. Strict Security Boundaries
- **NEVER** read, list, copy, or inspect `<BRIDGE_DIR>\vault`, any `*.kdbx` file, `%LOCALAPPDATA%\kpx-sshveil`, or Registry keys under `HKCU:\Software\kpx-sshveil`.
- **NEVER** invoke `keepassxc-cli` directly or run `unlock.cmd` / `lock.cmd` on behalf of the owner.
- **NEVER** modify, overwrite, or change file attributes of any script or document inside `<BRIDGE_DIR>`.
- Avoid remote commands designed to dump raw secrets (e.g., printing plaintext password files or private keys). If a secret appears in command output, do not echo or store it, and advise the owner to rotate it.