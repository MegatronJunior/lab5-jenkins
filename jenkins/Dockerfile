FROM sonarsource/sonar-scanner-cli:12.1 AS scanner
FROM jenkins/jenkins:lts-jdk21

USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-venv git openssh-client curl unzip ca-certificates && rm -rf /var/lib/apt/lists/*
RUN python3 -m venv /opt/ansible && /opt/ansible/bin/pip install --no-cache-dir 'ansible-core==2.19.15'
COPY --from=scanner /opt/sonar-scanner /opt/sonar-scanner
RUN chmod -R a+rX /opt/sonar-scanner && git config --system --add safe.directory /run/lab5/source
ARG ALLURE_VERSION=2.38.1
RUN curl -fsSL --retry 3 "https://github.com/allure-framework/allure2/releases/download/${ALLURE_VERSION}/allure-${ALLURE_VERSION}.zip" -o /tmp/allure.zip && unzip -q /tmp/allure.zip -d /opt && mv "/opt/allure-${ALLURE_VERSION}" /opt/allure && rm /tmp/allure.zip && chmod +x /opt/allure/bin/allure
ENV PATH="/opt/ansible/bin:/opt/sonar-scanner/bin:/opt/allure/bin:${PATH}" \
    SONAR_USER_HOME=/var/jenkins_home/.sonar
USER jenkins
RUN jenkins-plugin-cli --plugins workflow-aggregator pipeline-build-step credentials-binding ssh-credentials plain-credentials junit timestamper allure-jenkins-plugin:2.35.2
COPY jenkins/init.groovy /usr/share/jenkins/ref/init.groovy.d/10-lab5.groovy
COPY jenkins/Jenkinsfile.build jenkins/Jenkinsfile.deploy /opt/lab5/
