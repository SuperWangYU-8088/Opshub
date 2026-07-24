FROM eclipse-temurin:8-jre-jammy

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl ca-certificates tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 10001 opshub \
    && useradd --system --uid 10001 --gid opshub --home-dir /app --shell /usr/sbin/nologin opshub

WORKDIR /app
COPY artifacts/opshub.jar /app/opshub.jar

RUN mkdir -p /data/uploadPath /data/logs \
    && chown -R opshub:opshub /app /data/uploadPath /data/logs

USER opshub
EXPOSE 5010

ENTRYPOINT ["sh", "-c", "exec java ${JAVA_OPTS} -jar /app/opshub.jar --server.address=0.0.0.0 --swagger.enabled=false --spring.devtools.restart.enabled=false"]
