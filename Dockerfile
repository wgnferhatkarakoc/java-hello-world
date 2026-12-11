FROM maven:3.9-eclipse-temurin-17-alpine AS build
WORKDIR /build

COPY pom.xml .
COPY src ./src

RUN mvn -B clean package -DskipTests=false && \
    rm -rf /root/.m2/repository/*

FROM eclipse-temurin:17-jre-alpine AS runtime

RUN echo "nameserver 8.8.8.8" > /etc/resolv.conf && \
    apk update && apk upgrade --no-cache && \
    addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app

COPY --from=build --chown=appuser:appgroup /build/target/java-hello-world-1.0.0.jar /app/app.jar

RUN chmod 550 /app/app.jar && chown -R appuser:appgroup /app

USER appuser

ENV JAVA_OPTS="-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -Djava.security.egd=file:/dev/./urandom"

ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.jar"]
