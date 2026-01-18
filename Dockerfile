# Jenkins CI image with the tools your pipeline needs:
# - docker CLI (+buildx/compose) to build/push images via host docker socket
# - kubectl to deploy to Kubernetes (EKS)
# - AWS CLI v2 + aws-iam-authenticator for EKS auth
# - envsubst (gettext-base) for templating Kubernetes YAML
# - git-lfs for repos using Git Large File Storage
# - terraform (temporary; later you can move to its own container)

FROM jenkins/jenkins:lts

USER root

# Base dependencies (install once; keep image small)
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    unzip \
    gnupg \
    lsb-release \
    tar \
    gettext-base \
  && rm -rf /var/lib/apt/lists/*

##############################################
# Terraform (HashiCorp APT repo)
##############################################
RUN set -eux; \
  CODENAME="$(. /etc/os-release && echo "${VERSION_CODENAME}")"; \
  curl -fsSL https://apt.releases.hashicorp.com/gpg \
    | gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg; \
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com ${CODENAME} main" \
    > /etc/apt/sources.list.d/hashicorp.list; \
  apt-get update; \
  apt-get install -y --no-install-recommends terraform; \
  rm -rf /var/lib/apt/lists/*

##############################################
# Docker CLI (client only) + plugins
##############################################
RUN curl -fsSL https://download.docker.com/linux/debian/gpg \
    | gpg --dearmor -o /usr/share/keyrings/docker.gpg \
  && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker.gpg] https://download.docker.com/linux/debian $(lsb_release -cs) stable" \
    > /etc/apt/sources.list.d/docker.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends \
      docker-ce-cli \
      docker-buildx-plugin \
      docker-compose-plugin \
  && rm -rf /var/lib/apt/lists/*

##############################################
# kubectl (pinned version for reproducibility)
##############################################
ARG KUBECTL_VERSION=v1.29.6
RUN curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
  && chmod +x /usr/local/bin/kubectl

##############################################
# aws-iam-authenticator (pinned)
##############################################
ARG AWS_IAM_AUTH_VERSION=v0.6.11
RUN curl -fsSLo /usr/local/bin/aws-iam-authenticator \
    "https://github.com/kubernetes-sigs/aws-iam-authenticator/releases/download/${AWS_IAM_AUTH_VERSION}/aws-iam-authenticator_${AWS_IAM_AUTH_VERSION#v}_linux_amd64" \
  && chmod +x /usr/local/bin/aws-iam-authenticator

##############################################
# AWS CLI v2
##############################################
RUN curl -fsS "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip \
  && unzip -q /tmp/awscliv2.zip -d /tmp \
  && /tmp/aws/install \
  && rm -rf /tmp/aws /tmp/awscliv2.zip

##############################################
# Git LFS (pinned)
##############################################
ARG GIT_LFS_VERSION=3.6.1
RUN curl -fsSL \
    "https://github.com/git-lfs/git-lfs/releases/download/v${GIT_LFS_VERSION}/git-lfs-linux-amd64-v${GIT_LFS_VERSION}.tar.gz" \
    -o /tmp/git-lfs.tar.gz \
  && tar -xzf /tmp/git-lfs.tar.gz -C /tmp \
  && mv "/tmp/git-lfs-${GIT_LFS_VERSION}/git-lfs" /usr/local/bin/git-lfs \
  && chmod +x /usr/local/bin/git-lfs \
  && rm -rf /tmp/git-lfs* \
  && git lfs install --system

##############################################
# Allow Jenkins user to access host Docker socket
##############################################
RUN groupadd -f docker && usermod -aG docker jenkins

USER jenkins
