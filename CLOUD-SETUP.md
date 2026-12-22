# Work on dart_node from your phone

All three services use the same Ubuntu setup as the devcontainer. The installer
uses the versions in [toolchain.env](.devcontainer/toolchain.env).

- **Claude Code.** Open Code on your phone and select
  `MelbourneDeveloper/dart_node` in a cloud environment with network access.
  The SessionStart hook installs the toolchain.
- **Google Antigravity.** Connect the repo as a GitHub resource in a Remote
  project. Antigravity runs the installer when it creates the environment.
- **Codex.** Connect the repo in Codex Cloud and use
  `bash .devcontainer/setup.sh` as the environment setup command.

Use `make setup` to restore workspace dependencies and `make test-tier1` to
run the core package tests.
