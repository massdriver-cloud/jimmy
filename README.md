<p align="center">
  <img src=".github/banner.webp" alt="Jimmy's Massdriver Service: don't forget the M">
</p>

<p align="center">
  <img src=".github/jimmy.webp" alt="Jimmy, the Massdriver cyborg warthog" width="180">
</p>

<h1 align="center">jimmy</h1>

<p align="center">
  <strong>The base sandbox for Massdriver's AI agents.</strong><br>
  Claude Code, OpenCode, the <code>mass</code> CLI and the Massdriver MCP server, wired together and ready to run on ECS Fargate.
</p>

<p align="center">
  <a href="https://github.com/massdriver-cloud/jimmy/actions/workflows/build.yml"><img alt="build" src="https://github.com/massdriver-cloud/jimmy/actions/workflows/build.yml/badge.svg"></a>
  <img alt="arch" src="https://img.shields.io/badge/arch-amd64%20%7C%20arm64-4b2a8c">
  <img alt="debian" src="https://img.shields.io/badge/debian-bookworm--slim-a81d33?logo=debian&logoColor=white">
  <img alt="runs on" src="https://img.shields.io/badge/runs%20on-ECS%20Fargate-ff9900?logo=amazonecs&logoColor=white">
  <br>
  <img alt="Claude Code" src="https://img.shields.io/badge/Claude%20Code-2.1.332-d97757?logo=claude&logoColor=white">
  <img alt="OpenCode" src="https://img.shields.io/badge/OpenCode-1.19.6-111111">
  <img alt="mass" src="https://img.shields.io/badge/mass-2.6.0-00b7e8">
  <img alt="mcp-server" src="https://img.shields.io/badge/mcp--server-0.2.1-00b7e8">
  <img alt="mise" src="https://img.shields.io/badge/mise-2026.11.14-7c3aed">
  <br>
  <img alt="Node" src="https://img.shields.io/badge/node-24.22.3-5fa04e?logo=nodedotjs&logoColor=white">
  <img alt="uv" src="https://img.shields.io/badge/uv-0.13.10-de5fe9?logo=uv&logoColor=white">
  <img alt="OpenTofu" src="https://img.shields.io/badge/OpenTofu-1.13.10-ffda18?logo=opentofu&logoColor=black">
  <img alt="AWS CLI" src="https://img.shields.io/badge/aws--cli-2.42.5-232f3e?logo=amazonwebservices&logoColor=white">
  <img alt="gh" src="https://img.shields.io/badge/gh-2.106.0-181717?logo=github&logoColor=white">
</p>

---

Every agent in the [Massdriver AWS catalog](https://github.com/massdriver-catalogs/aws) (`ecs-agent`, `dev-workspace`, `lab-box` and whatever comes next) needs the same toolchain: a coding agent, a signed-in `mass`, the MCP server, a way to install languages on demand, and enough network tools to debug the cloud it lives in. Jimmy is that toolchain, built once, at `ghcr.io/massdriver-cloud/jimmy`, for amd64 and arm64.

The same image is both. Left alone it stays up as a sandbox for a person to shell into; run `agent` and it works a goal on its own. Anything else builds on it:

```dockerfile
FROM ghcr.io/massdriver-cloud/jimmy:0.1
COPY --chmod=0755 bot.sh /usr/local/bin/bot
CMD ["/usr/local/bin/bot"]
```

## What's inside

| | |
|---|---|
| **Agents** | `claude`, `opencode`, both pre-wired to the `massdriver` MCP server |
| **Massdriver** | `mass`, `mcp-server` |
| **Cloud and code** | `aws`, `tofu`, `gh`, `git`, `git-lfs` |
| **Languages** | `node`/`npx`, `python3`, `uv`/`uvx`, and anything else through `mise` |
| **Troubleshooting** | `curl`, `jq`, `dig`, `nc`, `ping`, `traceroute`, `ss`, `ip`, `tcpdump` (no root needed), `openssl` |
| **Shell** | `bash`, `tmux`, `vim`, `nano`, `rg`, `fd`, `rsync`, `tree`, `ps`, `top` |
| **Commands** | `agent`, a goal-driven Claude loop; `sandbox-shell`, a login shell from ECS Exec |
| **Agent instructions** | `/etc/claude-code/CLAUDE.md`, loaded by Claude as org-wide memory and by OpenCode as an instruction file |

Every binary is pinned and checked against its release's checksum. Auto-update is off for Claude Code and OpenCode, so a task runs the version it was built with.

## Run it

```sh
docker run --rm -it \
  -e MASSDRIVER_API_KEY -e MASSDRIVER_ORGANIZATION_ID \
  -e ANTHROPIC_API_KEY \
  ghcr.io/massdriver-cloud/jimmy bash -l
```

Inside, `claude mcp list` and `opencode mcp list` both show `massdriver` connected.

### As a sandbox

The default command keeps the task up. People get in through ECS Exec, which starts as root without the task's environment; `sandbox-shell` makes it a login shell as `agent` with everything set:

```sh
aws ecs execute-command --cluster $CLUSTER --task $TASK --container workspace \
  --interactive --command sandbox-shell
```

### As an agent

```sh
docker run -d \
  -e MASSDRIVER_API_KEY -e MASSDRIVER_ORGANIZATION_ID -e ANTHROPIC_API_KEY \
  -e AGENT_NAME=jimmy -e AGENT_GOAL='Keep every dev deploy green.' \
  ghcr.io/massdriver-cloud/jimmy agent
```

`agent` runs Claude on the goal, waits, and runs it again, until the task stops. Between runs it remembers in `~/NOTES.md`. In a sandbox, run it by hand to try a goal before giving it to an agent of its own.

| Variable | |
|---|---|
| `AGENT_GOAL` | What to work on. **Required** |
| `AGENT_NAME` | The agent's name, which should match its service account. Default `agent` |
| `AGENT_MODEL`, `AGENT_EFFORT` | Default `claude-opus-5-5` at `medium` |
| `AGENT_INTERVAL_SECONDS` | Wait between runs. Default `900` |
| `AGENT_BUDGET_USD` | Most a run may spend. Default `2` |
| `AGENT_MCP_CONFIG` | A Claude MCP config, as JSON, in place of the `massdriver` server alone |

## Configuration

| Variable | |
|---|---|
| `MASSDRIVER_API_KEY` | Service account key, for `mass` and the MCP server. **Required** |
| `MASSDRIVER_ORGANIZATION_ID` | The organization the key belongs to. **Required**: the MCP server won't start without it |
| `MASSDRIVER_URL` | API URL, for self-hosted Massdriver |
| `ANTHROPIC_API_KEY` | Claude and OpenCode credentials. Or use Bedrock below |
| `CLAUDE_CODE_USE_BEDROCK` | `1` to run Claude through Bedrock with the task's IAM role, and no key to store |
| `GH_TOKEN` / `GITHUB_TOKEN` | Signs in `gh` and git over HTTPS. Read when git asks, never written to disk |
| `SANDBOX_GIT_NAME`, `SANDBOX_GIT_EMAIL` | Commit author |
| `SANDBOX_MISE_TOOLS` | Tools to install at start, like `go@1.25 terraform@1.9` |
| `SANDBOX_REPO`, `SANDBOX_REPO_REF` | A repository to clone into `~/work`. Its `mise.toml` is trusted and installed |

## How it starts

```
tini ─▶ sandbox-init ─▶ your command (default: sleep infinity; agent for an agent)
```

`tini` passes ECS's `SIGTERM` on and reaps zombies. `sandbox-init` then:

1. Saves the task's Massdriver, Anthropic, GitHub, AWS and `SANDBOX_*` variables to `/run/sandbox/env` (mode `0600`). ECS Exec shells start without the task's environment; the login profile reads them back from there. `/run` never sits on a volume, so secrets end with the task.
2. Adds the `massdriver` MCP server to `~/.claude.json`, leaving any servers already there.
3. Sets up git: author, and a credential helper that reads `GH_TOKEN` at use.
4. Installs `SANDBOX_MISE_TOOLS`, clones `SANDBOX_REPO`, runs `mise install` in it.
5. `exec`s your command.

Nothing is installed under `/home`, so mounting a persistent volume there (as `dev-workspace` does) hides no tools.

## Layout

```
Dockerfile
rootfs/
├── etc/
│   ├── claude-code/CLAUDE.md      instructions every agent gets
│   ├── opencode/opencode.json     MCP server and instructions for OpenCode
│   └── profile.d/sandbox.sh       task environment and mise for login shells
└── usr/local/bin/
    ├── sandbox-init               entrypoint
    ├── sandbox-shell              ECS Exec login shell
    └── agent                      goal loop
```

## Upgrading a tool

Versions are `ARG`s at the top of the `Dockerfile`. Bump one, and for OpenCode and the AWS CLI update the per-arch `*_SHA256_*` too: neither publishes a checksum file. CI builds both architectures and checks that both agents connect to the MCP server.

```sh
gh release view -R anomalyco/opencode --json tagName,assets \
  -q '.tagName, (.assets[] | select(.name | test("linux-(x64|arm64).tar.gz$")) | .name + " " + .digest)'
```

## Releasing

Every push to `main` publishes `main` and `sha-<commit>`. A tag `v1.2.3` publishes `1.2.3` and `1.2`. Pin a version, not `main`.

## Security

- Runs as `agent` (uid 10001), with no `sudo`. `tcpdump` gets `cap_net_raw` and nothing else does.
- Agents here run without permission prompts. The boundary is what's around the container: the Massdriver service account's groups, the task's IAM role, and the security group's egress.
- Give each agent its own service account, so the Massdriver audit log says which one did what.
