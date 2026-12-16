FROM debian:bookworm
MAINTAINER Petr Bartunek <petr.bartunek@firma.seznam.cz>

# Dependencies
RUN dpkg --add-architecture i386 && \
    apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y net-tools \
        curl wget less procps file tar bzip2 gzip unzip bsdmainutils iproute2 dnsutils python3 util-linux default-mysql-client \
        ca-certificates binutils bc jq tmux netcat-openbsd cpio xz-utils distro-info pigz uuid-runtime \
        lib32gcc-s1 lib32stdc++6 libsdl2-2.0-0:i386 && \
    apt-get clean && apt-get auto-clean && rm -rf /var/lib/apt/lists/*

# User (nginx needs traversal access to the shared home directory)
RUN groupadd -r linuxGSM && adduser --disabled-password --gecos "" --ingroup linuxGSM csserver && chmod o+x /home/csserver
WORKDIR /home/csserver
USER csserver

# Installation
COPY --chown=csserver:linuxGSM install.sh /home/csserver/install.sh
RUN ./install.sh

# Configuration
COPY --chown=csserver:linuxGSM cstrike /home/csserver/serverfiles/cstrike
# Keep the private ID salt outside nginx's FastDL root (cstrike).
COPY --chown=csserver:linuxGSM reunion.cfg /home/csserver/serverfiles/reunion.cfg
COPY --chown=csserver:linuxGSM configure.sh /home/csserver/configure.sh
COPY --chown=csserver:linuxGSM generate-maplists.sh /home/csserver/generate-maplists.sh
ARG REUNION_SALT
RUN ./configure.sh

# Entrypoint
COPY --chown=csserver:linuxGSM entrypoint.sh /home/csserver/entrypoint.sh
ENTRYPOINT ./entrypoint.sh
EXPOSE 27015/udp

# Default settings
ENV SV_PASSWORD TralalaTrololo
ENV GG_ENABLED 0
