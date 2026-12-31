ARG RUST_VERSION

FROM rust:${RUST_VERSION:?}-slim-trixie AS build

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install --no-install-recommends -y gcc-mingw-w64-x86-64 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
COPY . .
RUN cargo build --locked --release

FROM scratch

COPY --from=build /workspace/target/x86_64-pc-windows-gnu/release/ZwiftLauncher.exe /
