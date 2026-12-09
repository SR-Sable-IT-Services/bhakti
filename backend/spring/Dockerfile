# Build:  docker build -t bhakti-spring backend/spring
# Run:    see docker-compose.yml (PostgreSQL + this service)
FROM eclipse-temurin:17-jdk AS build
WORKDIR /src
COPY gradlew settings.gradle.kts build.gradle.kts ./
COPY gradle gradle
RUN ./gradlew --no-daemon -q dependencies > /dev/null 2>&1 || true
COPY src src
RUN ./gradlew --no-daemon -q bootJar -x test && cp build/libs/*[0-9].jar /app.jar

FROM eclipse-temurin:17-jre
RUN useradd --system --uid 10001 bhakti
USER bhakti
COPY --from=build /app.jar /app.jar
# Settings come from properties (relaxed env names work too); the container must listen on all interfaces.
ENV SERVER_ADDRESS=0.0.0.0 SERVER_PORT=8787
EXPOSE 8787
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s CMD \
  bash -c 'exec 3<>/dev/tcp/127.0.0.1/${SERVER_PORT} && printf "GET /healthz HTTP/1.0\r\n\r\n" >&3 && head -1 <&3 | grep -q 200'
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "/app.jar"]
