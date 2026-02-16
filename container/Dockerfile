ARG BUILD_IMAGE_TAG=17-al2023-jdk
ARG RUN_IMAGE_TAG=17-jre-alpine
FROM amazoncorretto:${BUILD_IMAGE_TAG} AS build

# /bin/sh -c "uname -a && echo $0 && yum install zsh -y && yum install findutils -y"
RUN uname -a &&\
    echo $0 &&\
    yum install zsh -y &&\
    yum install findutils -y

SHELL ["zsh", "-c"]

RUN echo $0

# mkdir -p /app && cd /app
WORKDIR /app

# cp -r docker-demo .
COPY docker-demo .

RUN ./gradlew build -x test

FROM eclipse-temurin:${RUN_IMAGE_TAG}

ENV SPRING_PROFILES_ACTIVE="prod"

WORKDIR /app

RUN mkdir /app/config && apk add curl && mkdir /app/host-volume

COPY --from=build /app/build/libs/*SNAPSHOT.jar /app/app.jar

ENV MY_PROPERTY="Set in the dockerfile"
ENV SPRING_APPLICATION_NAME="i-should-be-overriden"

# Create a new user and group
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app/host-volume

# Change ownership of the application directory
RUN chown -R appuser:appgroup /app

# Switch to the new user
USER appuser
EXPOSE 8080/tcp
EXPOSE 9090/tcp

# java -jar /app/app.jar --spring.config.location=/app/config/
ENTRYPOINT ["java", "-jar", "/app/app.jar"]

CMD ["--spring.config.location=/app/config/"]
