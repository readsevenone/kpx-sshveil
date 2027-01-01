# Security Policy

## Supported versions

Only the latest version receives security fixes.

## Reporting a vulnerability

**Do not open a public issue for a vulnerability.**

Use the repository's private vulnerability reporting feature (**Security > Report a vulnerability** on GitHub). If it is not available, open an issue that only asks for a private contact channel, without technical details.

Please include:

- The affected version or commit.
- Steps to reproduce, using test credentials only.
- The impact you expect.

Never send real passwords, `.kdbx` files, or unedited audit logs.

## Scope

In scope:

- A password or Master Password appearing in agent-visible output, files, or process arguments.
- Access to a locked or expired vault.
- Running `sudo` through the tool without owner approval.
- A command reaching a different host than the one requested.

Known limits, described in the [security model](README.md#security-model):

- Malicious code running as the same Windows user while a vault is unlocked.
- Other secrets printed by a remote command.
- Actions that the SSH account is already permitted to perform.
