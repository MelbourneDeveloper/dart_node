FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

COPY setup.sh toolchain.env /tmp/dart-node/
RUN bash /tmp/dart-node/setup.sh --system-only \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/home/vscode/.pub-cache/bin:${PATH}"
USER vscode
RUN bash /tmp/dart-node/setup.sh --user-only
USER root
RUN rm -rf /tmp/dart-node
