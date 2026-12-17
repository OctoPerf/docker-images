ARG JAVA_VERSION=25
FROM octoperf/java:jdk${JAVA_VERSION}

ARG MAVEN_VERSION=3.9.16 \
    TAG

# dlcdn.apache.org only mirrors current releases and purges the rest, which silently breaks this
# build whenever Maven ships a new patch. archive.apache.org keeps every version forever.
ARG BASE_URL=https://archive.apache.org/dist/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz \
    MAVEN_HOME=/usr/share/maven \
    MAVEN_CONFIG="${HOME}/.m2"

COPY pom.xml ${HOME}/pom.xml

RUN set -eux \
  && mkdir -p /usr/share/maven /usr/share/maven/ref \
  && echo "Downloading maven" \
  && curl -fsSL -o /tmp/apache-maven.tar.gz ${BASE_URL} \
  \
  && echo "Unziping maven" \
  && tar -xzf /tmp/apache-maven.tar.gz -C /usr/share/maven --strip-components=1 \
  \
  && echo "Cleaning and setting links" \
  && rm -f /tmp/apache-maven.tar.gz \
  && ln -s /usr/share/maven/bin/mvn /usr/bin/mvn \
  && mvn --version \
  && mvn exec:java -f ${HOME}/pom.xml -e -Dexec.mainClass=com.microsoft.playwright.CLI -Dexec.args="install-deps" \
  && mvn exec:java -f ${HOME}/pom.xml -e -Dexec.mainClass=com.microsoft.playwright.CLI -Dexec.args="install chromium" \
  && echo "Removing WidevineCdm: Google's licence forbids redistributing it" \
  && find / -xdev -type d -name WidevineCdm -path "*ms-playwright*" -prune -exec rm -rf {} + \
  && test -z "$(find / -xdev -type d -name WidevineCdm -path "*ms-playwright*")" \
  && rm -f ${HOME}/pom.xml
