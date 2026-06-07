# profile-shortcut

Creates shell profile shortcuts: `cd` into a repo and run the command from that repo's README. Edits your profile directly on Windows (PowerShell), macOS, and Linux (bash, zsh, fish).

Install globally:

```bash
npx skills add lasaths/profile-shortcut -g -y
```

Local path (before publishing):

```bash
npx skills add ~/GitHub/profile-shortcut -g -y
```

After publishing, the skill may appear on [skills.sh](https://skills.sh/).

## Example

> Add a shortcut `build-api` for repo `MyApi`.

The agent resolves `MyApi` to `~/GitHub/MyApi` (or `%USERPROFILE%\GitHub\MyApi` on Windows), reads the README, edits your shell profile, reloads it, and tests the shortcut.

## License

MIT — see [LICENSE](LICENSE).
