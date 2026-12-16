# The heals-healer-agents image: the healer (heals-dev/app, at the commit
# heal_agents/mix.exs pins and mix.lock locks) with the Phase 3 agents added.
# The default heals-healer image, built in heals-dev/app, carries none of
# them. Built from this repository's root:
#
#   docker build -t heals/healer-agents:dev .
#
# Everything else is as in heals-dev/app's deploy/healer/Dockerfile: the same
# release (bin/healer), entrypoint, heals CLI, runtime config and ports.

# Build: elixir:1.20.5-otp-28 (Debian 13, Erlang/OTP 28.5.0.10, OpenSSL 3.5),
# the image heals-dev/app pins.
# Docker's official images, from the AWS mirror (same digests, no Docker Hub pull limits).
FROM public.ecr.aws/docker/library/elixir@sha256:f24f6348953c1e7d2df22cf33c8290f1471c759fa081d2f8f7d21e7556d8e396 AS build
ENV MIX_ENV=prod LANG=C.UTF-8
RUN mix local.hex --force && mix local.rebar --force
WORKDIR /src
COPY agent_kit/mix.exs agent_kit/mix.lock /src/agent_kit/
COPY heal_agents/mix.exs heal_agents/mix.lock /src/heal_agents/
COPY heal_agents/config /src/heal_agents/config
WORKDIR /src/heal_agents
# The healer comes from heals-dev/app at the locked commit (deps/healer).
RUN mix deps.get --only prod --check-locked
RUN mix deps.compile
COPY agent_kit/lib /src/agent_kit/lib
COPY heal_agents/lib /src/heal_agents/lib
# The heals CLI, from the same app commit: OTP and Elixir only, no deps at
# run time. HEALS_VERSION, the release tag, is its version.
ARG HEALS_VERSION=""
RUN cd deps/healer/apps/heals_cli && HEALS_VERSION="$HEALS_VERSION" mix escript.build
RUN mix compile --warnings-as-errors && mix release healer \
    # No cookie in the image, nor on any command line (the healer's
    # rel/env.sh.eex and release steps).
 && test ! -e _build/prod/rel/healer/releases/COOKIE \
 && install -m 0755 deps/healer/apps/heals_cli/heals _build/prod/rel/healer/bin/heals.escript \
 && cp "$(elixir -e 'IO.write(:code.root_dir())')/bin/no_dot_erlang.boot" _build/prod/rel/healer/bin/ \
 && cd _build/prod/rel/healer/erts-* \
 && rm bin/erlc bin/dialyzer bin/typer bin/ct_run bin/yielding_c_fun \
 && strip --strip-unneeded bin/beam.smp \
 && mv /src/heal_agents/_build/prod/rel/healer /src/rel \
 && mkdir -p /src/deploy && cp /src/heal_agents/deps/healer/deploy/healer/entrypoint.sh /src/heal_agents/deps/healer/deploy/healer/heals.sh /src/deploy/

# Run: as heals-dev/app's healer image.
FROM public.ecr.aws/docker/library/debian@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0
RUN apt-get update \
 && apt-get install -y --no-install-recommends libssl3t64 libncursesw6 libstdc++6 ca-certificates openssl \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd --system --gid 10001 heals \
 && useradd --system --uid 10001 --gid heals --home-dir /app --no-create-home --shell /usr/sbin/nologin heals \
 && mkdir -p /run/heals && chown heals:heals /run/heals && chmod 0700 /run/heals
ENV LANG=C.UTF-8 \
    HOME=/app \
    RELEASE_TMP=/run/heals
WORKDIR /app
COPY --from=build --chown=root:root /src/rel /app
COPY --from=build --chown=root:root --chmod=0755 /src/deploy/entrypoint.sh /app/bin/entrypoint.sh
COPY --from=build --chown=root:root --chmod=0755 /src/deploy/heals.sh /usr/local/bin/heals
USER 10001:10001
EXPOSE 7443 7480 7490
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
  CMD ["/app/bin/healer", "rpc", "Healer.Release.health()"]
ENTRYPOINT ["/app/bin/entrypoint.sh"]
CMD ["start"]
