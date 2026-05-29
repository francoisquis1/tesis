FROM jenkins/jenkins:lts

USER root

RUN apt-get update && apt-get install -y \
    docker.io \
    git \
    curl \
    php \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Instalar SonarScanner CLI
RUN curl -sL https://binaries.sonarsource.com/Distribution/sonar-scanner-cli/sonar-scanner-cli-5.0.1.3006-linux.zip \
    -o /tmp/sonar-scanner.zip \
    && unzip /tmp/sonar-scanner.zip -d /opt \
    && ln -s /opt/sonar-scanner-5.0.1.3006-linux/bin/sonar-scanner /usr/local/bin/sonar-scanner \
    && rm /tmp/sonar-scanner.zip

RUN groupmod -g 999 docker || true && \
    usermod -aG docker jenkins

USER jenkins

RUN jenkins-plugin-cli --plugins \
    gitea \
    workflow-aggregator \
    git \
    docker-workflow \
    configuration-as-code \
    job-dsl \
    blueocean \
    warnings-ng \
    build-monitor-plugin \
    sonar \
    plain-credentials

COPY casc.yml /var/jenkins_home/casc.yml

ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"