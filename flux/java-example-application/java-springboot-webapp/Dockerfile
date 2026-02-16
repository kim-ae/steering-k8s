FROM openjdk:21-slim
WORKDIR /app
EXPOSE 8080
EXPOSE 9090

COPY target/*.jar /app/application.jar

ENTRYPOINT ["java","-jar","/app/application.jar"]
