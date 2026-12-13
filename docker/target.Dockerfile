FROM ubuntu:24.04

RUN apt-get update && apt-get install -y --no-install-recommends openssh-server python3 ca-certificates && rm -rf /var/lib/apt/lists/*
RUN printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d && chmod +x /usr/sbin/policy-rc.d
RUN mkdir -p /run/sshd
COPY docker/start-sshd.sh /usr/local/bin/start-sshd
RUN chmod +x /usr/local/bin/start-sshd
EXPOSE 22 80
ENTRYPOINT ["/usr/local/bin/start-sshd"]
