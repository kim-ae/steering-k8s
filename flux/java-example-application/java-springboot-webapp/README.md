#
./mvnw clean package && docker build . -t docker.io/kimae09/example-java-springboot-webapp:0.0.4-SNAPSHOT && docker push docker.io/kimae09/example-java-springboot-webapp:0.0.4-SNAPSHOT