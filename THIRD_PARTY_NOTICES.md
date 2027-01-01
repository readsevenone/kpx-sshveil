# Third-Party Notices

The `kpx-sshveil` code and documentation are released under the [MIT License](LICENSE). The diagram files listed below also contain third-party components, which keep their own licenses.

## Where they are used

The SVG and HTML versions of these diagrams, in English and Indonesian:

- `docs/diagrams/architecture`
- `docs/diagrams/run-sequence`
- `docs/diagrams/sudo-approval`

They are documentation only. The tool itself (`lib\` and the `.cmd` files) does not use them.

## Components

| Component | Copyright | License |
|---|---|---|
| [Archify](https://github.com/tt-a1i/archify) viewer and templates | Copyright (c) 2026 tt-a1i (Archify), Copyright (c) 2025 Cocoon AI | [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0), with earlier portions under the MIT License |
| [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) font | Copyright 2020 The JetBrains Mono Project Authors | [SIL Open Font License 1.1](https://openfontlicense.org/) |
| [Excalifont](https://github.com/excalidraw/excalifont) font | Copyright 2024 Excalidraw | [SIL Open Font License 1.1](https://openfontlicense.org/) |

The full license texts and Archify's own notices are embedded in each of these files. Search for `archify-software-notices` or `SIL OPEN FONT LICENSE` in the file source. Keep them when you copy or change a diagram.

The SVG files were modified for this project: animation was added after they were exported from Archify.

## Programs that are not included

`kpx-sshveil` runs KeePassXC (`keepassxc-cli.exe`) and the OpenSSH client as separate programs. They are installed by the user, are not distributed with this project, and have their own licenses.
