FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LC_ALL=C

# Retry failed package downloads
RUN printf 'Acquire::Retries "5";\nAcquire::http::Timeout "60";\nAcquire::https::Timeout "60";\n' \
    > /etc/apt/apt.conf.d/80-retries

# Install core experimental dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    clang-18 \
    libclang-rt-18-dev \
    ca-certificates \
    git \
    wget \
    unzip \
    time \
    bc \
    util-linux \
    && ln -sf /usr/bin/clang-18 /usr/local/bin/clang \
    && rm -rf /var/lib/apt/lists/*

# Install statistical analysis dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-pandas \
    python3-numpy \
    python3-matplotlib \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY . /app/

RUN chmod +x scripts/*.sh

CMD ["/bin/bash"]
