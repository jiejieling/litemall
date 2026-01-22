# FROM openjdk:8-jre
FROM openjdk:8u252-jre-slim-buster
COPY application.yml application.yml
COPY litemall.jar litemall.jar
ENTRYPOINT ["java","-Djava.security.egd=file:/dev/./urandom","-jar","litemall.jar"]