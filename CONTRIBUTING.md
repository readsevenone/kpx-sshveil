# Contributing

Thank you for helping improve `kpx-sshveil`.

## Before you start

- Search existing issues first.
- For a large change, open an issue to discuss it before writing code.
- Report vulnerabilities privately, as described in [SECURITY.md](SECURITY.md).

## Development

1. Create a branch from the default branch.
2. Test with a throwaway database and test servers, never with real credentials.
3. Keep the change focused on one topic.
4. Add user-visible changes to `[Unreleased]` in [CHANGELOG.md](CHANGELOG.md).
5. Update `README.md`, `README.id.md`, and `AGENT.md` if behavior changes.

Engine files may be marked read-only on your computer. Clear the attribute before editing:

```powershell
attrib -R .\lib\*.ps1
```

## Code guidelines

- Stay compatible with Windows PowerShell 5.1.
- Keep `.ps1` files ASCII-only, because PowerShell 5.1 can misread UTF-8 without a BOM.
- Never place a secret in process arguments, output, error messages, or the audit log.
- When session state is uncertain, deny access.

## Manual test checklist

- [ ] A wrong Master Password does not change the active session.
- [ ] Unlocking another vault locks the previous one and clears `sudo` approvals.
- [ ] With several vaults, a target without a vault prefix is rejected.
- [ ] Denying the `sudo` prompt stops the command.
- [ ] `lock.cmd` ends access immediately.
- [ ] `run` and `sudo` return the remote output and exit code.

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org/) are preferred, for example `feat: add key file support` or `fix: reject expired session`.

## License

By contributing, you agree that your contribution is licensed under the [MIT License](LICENSE).
