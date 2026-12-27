# pot.cbl -> cobgl's C target (static C calls) -> gcc -> one binary
FROM debian:trixie-slim AS build
RUN apt-get update \
 && apt-get install -y --no-install-recommends nodejs gcc libc6-dev git ca-certificates \
 && rm -rf /var/lib/apt/lists/*
ARG COBGL_REV=22dcf88135a5f94eafb8b2ee8315a4867a33b90b
RUN git clone -q https://github.com/cobolverse/cobgl /cobgl \
 && git -C /cobgl checkout -q $COBGL_REV
WORKDIR /src
COPY pot.cbl .
RUN node /cobgl/bin/cobgl.mjs -t c pot.cbl -o pot.c \
 && gcc -O3 -march=x86-64-v3 -Wall -Wextra -Werror -o pot pot.c

FROM debian:trixie-slim
COPY --from=build /src/pot /pot
EXPOSE 8080
CMD ["/pot"]
