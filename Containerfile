FROM debian:latest

ENV LANG=C.UTF-8

RUN apt-get -y update && \
    apt-get -y install \
        vim \
        wget \
        jq \
        dialog \
        bat \
        && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app/data

COPY ./map_data ./map_data
COPY ./end-credits.sh ./end-credits.sh
COPY ./game-rc ./game-rc
COPY ./error-rc ./error-rc
COPY ./game.sh ./game.sh

ENTRYPOINT [ "/bin/bash", "/app/data/game.sh" ]