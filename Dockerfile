ARG POSTGRES_IMAGE=docker.io/library/postgres:18-alpine@sha256:9a8afca54e7861fd90fab5fdf4c42477a6b1cb7d293595148e674e0a3181de15
FROM ${POSTGRES_IMAGE} AS builder
ARG PGVECTOR_VERSION=0.8.6
RUN apk add --no-cache build-base clang21 llvm21-dev git
RUN git clone --depth 1 --branch v${PGVECTOR_VERSION} https://github.com/pgvector/pgvector.git /tmp/pgvector \
    && make -C /tmp/pgvector OPTFLAGS="" \
    && make -C /tmp/pgvector install DESTDIR=/out

FROM ${POSTGRES_IMAGE}
COPY --from=builder /out/ /
