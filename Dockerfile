# Stage 1: Install cross compilers for DE10-Nano (Cyclone V / Cortex-A9) and amd64 builds of lithogen
# turfmastrand is a pure Python 3.9 script (turfmastrandpy) and is not compiled here.
FROM debian:bookworm-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc-arm-linux-gnueabihf \
    libc6-dev-armhf-cross \
    ca-certificates \
    autoconf \
    automake \
    libtool \
    pkg-config \
    make \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . .

# Stage 2a: Compile lithogen for DE10-Nano (Cyclone V / Cortex-A9)
FROM builder AS mister-builder

RUN cd lithogen && \
# Force full static linking through Libtool (-all-static)
    autoreconf -fi && \
    ./configure \
        --host=arm-linux-gnueabihf \
        --disable-shared \
        --enable-static \
        CFLAGS="-O2 -march=armv7-a -mcpu=cortex-a9 -mfpu=neon -mfloat-abi=hard" && \
    make -j"$(nproc)" LDFLAGS="-all-static"

# Stage 2b: Compile lithogen for amd64
FROM builder AS amd64-builder

RUN cd lithogen && \
    autoreconf -fi && \
    ./configure \
        --disable-shared \
        --enable-static \
        CFLAGS="-O2 -march=x86-64" && \
    make -j"$(nproc)" LDFLAGS="-all-static"

# Stage 3a: Export only the compiled binaries
FROM scratch AS mister-export
COPY --from=mister-builder /src/lithogen/lithogen /lithogen

# Stage 3b: Export only the compiled binaries
FROM scratch AS amd64-export
COPY --from=amd64-builder /src/lithogen/lithogen /lithogen
