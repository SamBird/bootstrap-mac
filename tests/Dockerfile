FROM ubuntu:22.04

RUN apt-get update \
  && apt-get install -y --no-install-recommends bash ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /work
COPY . /work

# Make test scripts executable inside the container.
RUN chmod +x /work/install.sh /work/tests/test-local.sh /work/tests/stubs/*

CMD ["bash", "/work/tests/test-local.sh"]
