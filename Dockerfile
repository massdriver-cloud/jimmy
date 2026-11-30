# syntax=docker/dockerfile:1.7
FROM debian:bookworm-slim

ARG TARGETARCH
ARG MASS_VERSION=2.6.0
ARG MCP_SERVER_VERSION=0.2.1
ARG MISE_VERSION=2026.11.14
ARG CLAUDE_CODE_VERSION=2.1.332
ARG OPENCODE_VERSION=1.19.6
ARG OPENCODE_SHA256_ARM64=5b68c1f4c5e75b4134e664cc8f36d634d64208d4fcfe5bcf3b48bab699c2dbac
ARG OPENCODE_SHA256_AMD64=47734e08968b30cc22a0bffb6d9feeed76ad4aa743213a12122040392d09a057
ARG NODE_VERSION=24.22.3
ARG UV_VERSION=0.13.10
ARG GH_VERSION=2.106.0
ARG TOFU_VERSION=1.13.10
ARG AWSCLI_VERSION=2.42.5
ARG AWSCLI_SHA256_ARM64=57cb17bdd0327a5685a12d3255b7a3b223f639f566e934ef3d2fa4557bd71675
ARG AWSCLI_SHA256_AMD64=7694a5b0bdd31ddccdbe9c103849cfe1a2aa4b4768e803a50ae94610aa970800

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash bash-completion build-essential ca-certificates curl dnsutils fd-find git git-lfs gnupg \
      iproute2 iputils-ping jq less libcap2-bin locales make nano netcat-openbsd openssh-client openssl \
      procps python3 python3-venv ripgrep rsync tcpdump tini tmux traceroute tree unzip vim wget \
      xz-utils zip \
 && rm -rf /var/lib/apt/lists/* \
 && ln -s /usr/bin/fdfind /usr/local/bin/fd \
 # Agents run unprivileged; this is the one root-only troubleshooting tool they still get.
 && setcap cap_net_raw+eip /usr/bin/tcpdump \
 && sed -i 's/^# *en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen

RUN set -eu; \
    cd /tmp; \
    case "$TARGETARCH" in \
      amd64) gnu=x86_64; short=x64; oc_sum="$OPENCODE_SHA256_AMD64"; aws_sum="$AWSCLI_SHA256_AMD64" ;; \
      arm64) gnu=aarch64; short=arm64; oc_sum="$OPENCODE_SHA256_ARM64"; aws_sum="$AWSCLI_SHA256_ARM64" ;; \
      *) echo "unsupported $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    \
    mass="mass-${MASS_VERSION}-linux-${TARGETARCH}.tar.gz"; \
    curl -fsSLO "https://github.com/massdriver-cloud/mass/releases/download/${MASS_VERSION}/${mass}"; \
    curl -fsSL -o mass.sums "https://github.com/massdriver-cloud/mass/releases/download/${MASS_VERSION}/checksums.txt"; \
    grep " ${mass}\$" mass.sums | sha256sum -c -; \
    tar -xzf "$mass" -C /usr/local/bin mass; \
    \
    mcp="mcp-server_linux_${TARGETARCH}.tar.gz"; \
    curl -fsSLO "https://github.com/massdriver-cloud/mcp-server/releases/download/v${MCP_SERVER_VERSION}/${mcp}"; \
    curl -fsSL -o mcp.sums "https://github.com/massdriver-cloud/mcp-server/releases/download/v${MCP_SERVER_VERSION}/checksums.txt"; \
    grep " ${mcp}\$" mcp.sums | sha256sum -c -; \
    tar -xzf "$mcp" -C /usr/local/bin mcp-server; \
    \
    mise="mise-v${MISE_VERSION}-linux-${short}"; \
    curl -fsSLO "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/${mise}"; \
    curl -fsSL -o mise.sums "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/SHASUMS256.txt"; \
    grep "  \./${mise}\$\|  ${mise}\$" mise.sums | sed "s|\./||" | sha256sum -c -; \
    install -m 0755 "$mise" /usr/local/bin/mise; \
    \
    # OpenCode and the AWS CLI publish no checksum file; these digests were taken from the pinned release.
    oc="opencode-linux-${short}.tar.gz"; \
    curl -fsSLO "https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VERSION}/${oc}"; \
    echo "${oc_sum}  ${oc}" | sha256sum -c -; \
    tar -xzf "$oc" -C /usr/local/bin opencode; \
    \
    aws="awscli-exe-linux-${gnu}-${AWSCLI_VERSION}.zip"; \
    curl -fsSLO "https://awscli.amazonaws.com/${aws}"; \
    echo "${aws_sum}  ${aws}" | sha256sum -c -; \
    unzip -q "$aws"; \
    ./aws/install --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli; \
    \
    node="node-v${NODE_VERSION}-linux-${short}.tar.xz"; \
    curl -fsSLO "https://nodejs.org/dist/v${NODE_VERSION}/${node}"; \
    curl -fsSL -o node.sums "https://nodejs.org/dist/v${NODE_VERSION}/SHASUMS256.txt"; \
    grep "  ${node}\$" node.sums | sha256sum -c -; \
    tar -xJf "$node" -C /usr/local --strip-components=1 \
      --exclude='*/CHANGELOG.md' --exclude='*/README.md' --exclude='*/include/*' --exclude='*/share/doc/*'; \
    \
    uv="uv-${gnu}-unknown-linux-gnu.tar.gz"; \
    curl -fsSLO "https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/${uv}"; \
    curl -fsSLO "https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/${uv}.sha256"; \
    sha256sum -c "${uv}.sha256"; \
    tar -xzf "$uv" -C /usr/local/bin --strip-components=1; \
    \
    gh="gh_${GH_VERSION}_linux_${TARGETARCH}.tar.gz"; \
    curl -fsSLO "https://github.com/cli/cli/releases/download/v${GH_VERSION}/${gh}"; \
    curl -fsSL -o gh.sums "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_checksums.txt"; \
    grep "  ${gh}\$" gh.sums | sha256sum -c -; \
    tar -xzf "$gh" -C /usr/local --strip-components=1 --wildcards '*/bin/gh'; \
    \
    tofu="tofu_${TOFU_VERSION}_linux_${TARGETARCH}.tar.gz"; \
    curl -fsSLO "https://github.com/opentofu/opentofu/releases/download/v${TOFU_VERSION}/${tofu}"; \
    curl -fsSL -o tofu.sums "https://github.com/opentofu/opentofu/releases/download/v${TOFU_VERSION}/tofu_${TOFU_VERSION}_SHA256SUMS"; \
    grep "  ${tofu}\$" tofu.sums | sha256sum -c -; \
    tar -xzf "$tofu" -C /usr/local/bin tofu; \
    \
    rm -rf /tmp/* /tmp/.[!.]* /root/.npm

# /home is often a persistent volume that hides anything installed under it,
# so Claude Code goes onto the PATH outside it.
RUN HOME=/opt/claude bash -c 'curl -fsSL https://claude.ai/install.sh | bash -s "$0"' "$CLAUDE_CODE_VERSION" \
 && install -m 0755 "$(readlink -f /opt/claude/.local/bin/claude)" /usr/local/bin/claude \
 && rm -rf /opt/claude

RUN git config --system init.defaultBranch main \
 && git config --system safe.directory '*' \
 && useradd --create-home --uid 10001 --shell /bin/bash agent \
 && install -d -o agent -g agent -m 0700 /run/sandbox

COPY --chmod=u=rwX,go=rX rootfs/etc/ /etc/
COPY --chmod=0755 rootfs/usr/local/bin/ /usr/local/bin/
RUN printf '\n. /etc/profile.d/sandbox.sh\n' >>/etc/bash.bashrc \
 && mass version && mcp-server --help >/dev/null 2>&1; \
    for t in mise claude opencode aws node npx uv gh tofu; do "$t" --version >/dev/null || { echo "$t is broken" >&2; exit 1; }; done

ENV LANG=en_US.UTF-8 \
    PATH=/home/agent/.local/bin:/home/agent/.local/share/mise/shims:$PATH \
    DISABLE_AUTOUPDATER=1 \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
    OPENCODE_DISABLE_AUTOUPDATE=1 \
    OPENCODE_CONFIG=/etc/opencode/opencode.json \
    NPM_CONFIG_UPDATE_NOTIFIER=false \
    MISE_YES=1

USER 10001:10001
WORKDIR /home/agent

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/sandbox-init"]
CMD ["sleep", "infinity"]
