# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `THIRD_PARTY_NOTICES.md`, which lists the licenses of the components inside the diagrams.

## [0.1.1] - 2027-01-01

### Added

- Indonesian README (`README.id.md`).
- Animated architecture, command sequence, and `sudo` approval diagrams in both READMEs (`docs/diagrams`). They stay still when the system is set to reduce motion.
- Step-by-step user guide with pictures for beginners, in English and Indonesian (`docs/user-guide.md`, `docs/user-guide.id.md`), and a rewritten quick start with an animated setup diagram.
- New logo and banner at the top of both READMEs, replacing the unlock window screenshot.

### Fixed

- `ssh-bridge.cmd` now returns its intended exit codes: `2` for a locked session or an invalid target, and `3` for denied `sudo`. These cases returned `1` before.

## [0.1.0] - 2027-01-01

### Added

- `status`, `list`, `run`, and `sudo` commands for AI agents through `ssh-bridge.cmd`.
- Automatic detection of every `.kdbx` database in `vault\`.
- Unlock window with vault selection and status, and one active vault at a time.
- `<vault>:<host-name>` targets, mandatory when several databases exist.
- Owner approval for `sudo`, per host and per session.
- Time-limited sessions encrypted with Windows DPAPI, and `lock.cmd` to end them immediately.
- Redaction of the current SSH password and Master Password in command output.
- Local audit log.
- Agent rules in `AGENT.md` and project documentation.

### Security

- A `sudo` approval is rejected if the session is locked or switched while the prompt is open.
- Databases and local configuration are excluded from Git.
