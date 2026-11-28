# syntax=docker/dockerfile:1.7
FROM ghcr.io/pasturestack/ubuntu-security-backports:v0.1.1@sha256:45d6b507b63a18459ae5cf76afd4d9731f8ef43b9c40e4c3dbb01899e1752b19 AS ubuntu_security_backports
FROM docker:29.7.2-cli@sha256:000bb62ff495f986c9f5578eb67cc2cb98b91138eda81d7762d5371eb8a497fe AS snapshot-ca-certificates

FROM golang:1.27.4-bookworm@sha256:4fa7c968ba93f1635670522dbb01a2c78150443e1385746924566079f36570ea AS helm-builder

ARG HELM_VERSION=v4.2.4
ARG HELM_GIT_COMMIT=3900f434fd3ef2b84065dc04508df48f288dba00
ARG HELM_SOURCE_SHA256=f1a1aa56fff071cfa1eecc18c6a7212b2e5c7a0a123fd8e4dcae620bd51b4286
ARG HELM_LICENSE_SHA256=881467e52efeb1807406134b0ec04b1c6f52dc9dc49382713ef9ac4e0cae42f8
ARG HELM_ORAS_GO_VERSION=2.6.2
ARG HELM_BASELINE_X_CRYPTO_VERSION=0.56.0
ARG HELM_X_CRYPTO_VERSION=0.59.0
ARG HELM_X_NET_VERSION=0.63.0
ARG HELM_PATCHED_GO_MOD_SHA256=76accd79d2f7cec3edaf79d444438d0f5bdc0b1f1fd57485a299ba5491fcb319
ARG HELM_PATCHED_GO_SUM_SHA256=2913265cc341d02288ad38054b13d8c6a11b185513b7169293706d0878c4f59a
ENV GOMAXPROCS=2 GOTELEMETRY=off GOTOOLCHAIN=local

RUN set -eux; \
    test "$(go version)" = "go version go1.27.4 linux/amd64"; \
    mkdir -p /src/helm /out; \
    curl --proto '=https' --tlsv1.2 --fail --silent --show-error --location \
        --output /tmp/helm-source.tar.gz "https://codeload.github.com/helm/helm/tar.gz/refs/tags/${HELM_VERSION}"; \
    echo "${HELM_SOURCE_SHA256}  /tmp/helm-source.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/helm-source.tar.gz -C /src/helm --strip-components=1; \
    rm -f /tmp/helm-source.tar.gz; \
    cd /src/helm; \
    echo "${HELM_LICENSE_SHA256}  LICENSE" | sha256sum -c -; \
    grep -Fxq 'go 1.26.0' go.mod; \
    grep -Fq 'oras.land/oras-go/v2 v2.6.1' go.mod; \
    go mod edit -go=1.27.0 \
        -require="oras.land/oras-go/v2@v${HELM_ORAS_GO_VERSION}" \
        -require="golang.org/x/crypto@v${HELM_BASELINE_X_CRYPTO_VERSION}"; \
    go mod tidy; \
    echo "${HELM_PATCHED_GO_MOD_SHA256}  go.mod" | sha256sum -c -; \
    echo "${HELM_PATCHED_GO_SUM_SHA256}  go.sum" | sha256sum -c -; \
    go get "golang.org/x/net@v${HELM_X_NET_VERSION}" "golang.org/x/crypto@v${HELM_X_CRYPTO_VERSION}" go.opentelemetry.io/otel@v1.47.0 go.opentelemetry.io/otel/trace@v1.47.0 go.opentelemetry.io/otel/sdk@v1.47.0; \
    go mod verify; \
    go list -deps ./cmd/helm > /out/HELM-PACKAGES.txt; \
    if grep -Eq '^golang.org/x/crypto/openpgp(/|$)' /out/HELM-PACKAGES.txt; then echo 'Forbidden OpenPGP dependency' >&2; exit 1; fi; \
    test "$(go list -m -f '{{.Version}}' oras.land/oras-go/v2)" = "v${HELM_ORAS_GO_VERSION}"; \
    test "$(go list -m -f '{{.Version}}' golang.org/x/crypto)" = "v${HELM_X_CRYPTO_VERSION}"; \
    test "$(go list -m -f '{{.Version}}' golang.org/x/net)" = "v${HELM_X_NET_VERSION}"; \
    CGO_ENABLED=0 go build -p=2 -mod=readonly -trimpath -buildvcs=false \
        -ldflags "-w -s -X helm.sh/helm/v4/internal/version.version=${HELM_VERSION} -X helm.sh/helm/v4/internal/version.metadata= -X helm.sh/helm/v4/internal/version.gitCommit=${HELM_GIT_COMMIT} -X helm.sh/helm/v4/internal/version.gitTreeState=clean" \
        -o /out/helm ./cmd/helm; \
    test "$(/out/helm version --template '{{ .Version }} {{ .GitCommit }} {{ .GitTreeState }} {{ .GoVersion }}')" \
        = "${HELM_VERSION} ${HELM_GIT_COMMIT} clean go1.27.4"; \
    go version -m /out/helm > /out/HELM-BUILDINFO.txt; \
    awk -v expected="v${HELM_ORAS_GO_VERSION}" \
        '$1 == "dep" && $2 == "oras.land/oras-go/v2" && $3 == expected { found=1 } END { exit found ? 0 : 1 }' \
        /out/HELM-BUILDINFO.txt; \
    awk -v expected="v${HELM_X_CRYPTO_VERSION}" \
        '$1 == "dep" && $2 == "golang.org/x/crypto" && $3 == expected { found=1 } END { exit found ? 0 : 1 }' \
        /out/HELM-BUILDINFO.txt; \
    awk -v expected="v${HELM_X_NET_VERSION}" \
        '$1 == "dep" && $2 == "golang.org/x/net" && $3 == expected { found=1 } END { exit found ? 0 : 1 }' \
        /out/HELM-BUILDINFO.txt; \
    cp LICENSE /out/HELM-LICENSE; \
    chmod 0555 /out/helm; \
    chmod 0444 /out/HELM-BUILDINFO.txt /out/HELM-LICENSE

FROM golang:1.27.4-bookworm@sha256:4fa7c968ba93f1635670522dbb01a2c78150443e1385746924566079f36570ea AS kubectl-builder

ARG KUBERNETES_VERSION=v1.36.4
ARG KUBERNETES_GIT_COMMIT=bb826b1d48562f110659e64e8ec444327433db95
ARG KUBERNETES_SOURCE_SHA256=3c28f11492472df48e658551bf268fd92938b127b0f9dcef7090ac800318c821
ARG KUBERNETES_LICENSE_SHA256=cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30
ARG KUBERNETES_X_NET_VERSION=v0.63.0
ENV GOMAXPROCS=2 GOTELEMETRY=off GOTOOLCHAIN=local

RUN set -eux; \
    test "$(go version)" = "go version go1.27.4 linux/amd64"; \
    mkdir -p /src/kubernetes /out; \
    curl --proto '=https' --tlsv1.2 --fail --silent --show-error --location \
        --output /tmp/kubernetes-source.tar.gz "https://dl.k8s.io/${KUBERNETES_VERSION}/kubernetes-src.tar.gz"; \
    echo "${KUBERNETES_SOURCE_SHA256}  /tmp/kubernetes-source.tar.gz" | sha256sum -c -; \
    tar -xzf /tmp/kubernetes-source.tar.gz -C /src/kubernetes; \
    rm -f /tmp/kubernetes-source.tar.gz; \
    cd /src/kubernetes; \
    echo "${KUBERNETES_LICENSE_SHA256}  LICENSE" | sha256sum -c -; \
    GOWORK=off go get "golang.org/x/net@${KUBERNETES_X_NET_VERSION}" go.opentelemetry.io/otel@v1.47.0 go.opentelemetry.io/otel/trace@v1.47.0 go.opentelemetry.io/otel/sdk@v1.47.0; \
    GOWORK=off go mod tidy; \
    GOWORK=off go mod vendor; \
    test "$(GOWORK=off go list -m -f '{{.Version}}' golang.org/x/net)" = "${KUBERNETES_X_NET_VERSION}"; \
    GOWORK=off go list -deps ./cmd/kubectl > /out/KUBECTL-PACKAGES.txt; \
    if grep -Eq '^golang.org/x/crypto/openpgp(/|$)' /out/KUBECTL-PACKAGES.txt; then echo 'Forbidden OpenPGP dependency' >&2; exit 1; fi; \
    GOWORK=off GO_VERSION=1.27.4 FORCE_HOST_GO=1 KUBE_BUILD_PLATFORMS=linux/amd64 \
        KUBE_GIT_VERSION="${KUBERNETES_VERSION}" KUBE_GIT_COMMIT="${KUBERNETES_GIT_COMMIT}" \
        KUBE_GIT_TREE_STATE=clean KUBE_GIT_MAJOR=1 KUBE_GIT_MINOR=36 \
        ./hack/make-rules/build.sh cmd/kubectl; \
    install -m 0555 _output/local/go/bin/kubectl /out/kubectl; \
    /out/kubectl version --client=true --output=json | grep -Fq "\"gitVersion\": \"${KUBERNETES_VERSION}\""; \
    go version -m /out/kubectl > /out/KUBECTL-BUILDINFO.txt; \
    grep -Fq '/out/kubectl: go1.27.4' /out/KUBECTL-BUILDINFO.txt; \
    awk -v expected="${KUBERNETES_X_NET_VERSION}" \
        '$1 == "dep" && $2 == "golang.org/x/net" && $3 == expected { found=1 } END { exit found ? 0 : 1 }' \
        /out/KUBECTL-BUILDINFO.txt; \
    cp LICENSE /out/KUBERNETES-LICENSE; \
    chmod 0444 /out/KUBECTL-BUILDINFO.txt /out/KUBERNETES-LICENSE

FROM ubuntu:26.04@sha256:2260313b31c8c011cd2eebe728008efac1b3982be73eb71348ea2648d2c0e09b AS qualified_backports

COPY --from=snapshot-ca-certificates /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
ARG DAPPER_HOST_ARCH=amd64
COPY ubuntu-apt-security.lock /licenses/ubuntu-apt-security.lock
ADD --checksum=sha256:0de729b8fe0e1c67c04e8e8d5bd6e0420dbd47f75b93f0b71c8e740edc2d5ffc https://security.ubuntu.com/ubuntu/pool/main/a/apt/apt_3.2.1ubuntu0.1_amd64.deb /tmp/apt-amd64.deb
ADD --checksum=sha256:94e5d41303265b66af0f8c70ade18bfb77260ad286edee6c8045faddef82b94c https://security.ubuntu.com/ubuntu/pool/main/a/apt/libapt-pkg7.0_3.2.1ubuntu0.1_amd64.deb /tmp/libapt-pkg7.0-amd64.deb
ADD --checksum=sha256:195d94000a23c71f6661b4315d656650181d4ffedf3d3a36c6d158c3628d528a https://ports.ubuntu.com/ubuntu-ports/pool/main/a/apt/apt_3.2.1ubuntu0.1_arm64.deb /tmp/apt-arm64.deb
ADD --checksum=sha256:a77e4bd3b761711d9d12ac4d17d9e05aaf7b6b754270831793943c6caa25e41f https://ports.ubuntu.com/ubuntu-ports/pool/main/a/apt/libapt-pkg7.0_3.2.1ubuntu0.1_arm64.deb /tmp/libapt-pkg7.0-arm64.deb
RUN set -eux; \
    native_arch=$(dpkg --print-architecture); \
    test "${native_arch}" = "${DAPPER_HOST_ARCH}"; \
    case "${native_arch}" in amd64|arm64) ;; *) exit 1 ;; esac; \
    set --; \
    while read -r arch package version bytes sha; do \
        case "${arch}" in ''|'#'*) continue ;; esac; \
        test "${arch}" = "${native_arch}" || continue; \
        deb="/tmp/${package}-${arch}.deb"; \
        test "$(dpkg-query -W -f='${db:Status-Status}' "${package}")" = installed; \
        dpkg --compare-versions "$(dpkg-query -W -f='${Version}' "${package}")" le "${version}"; \
        test "$(dpkg-deb -f "${deb}" Package)" = "${package}"; \
        test "$(dpkg-deb -f "${deb}" Version)" = "${version}"; \
        test "$(dpkg-deb -f "${deb}" Architecture)" = "${arch}"; \
        test "$(stat -c '%s' "${deb}")" = "${bytes}"; \
        printf '%s  %s\n' "${sha}" "${deb}" | sha256sum -c -; \
        set -- "$@" "${deb}"; \
    done < /licenses/ubuntu-apt-security.lock; \
    test "$#" -eq 2; \
    DEBIAN_FRONTEND=noninteractive dpkg -i "$@"; \
    test "$(dpkg-query -W -f='${Version}' apt)" = '3.2.1ubuntu0.1'; \
    test "$(dpkg-query -W -f='${Version}' libapt-pkg7.0)" = '3.2.1ubuntu0.1'; \
    rm -f /tmp/apt-*.deb /tmp/libapt-pkg7.0-*.deb

COPY --from=helm-builder /out/helm /usr/bin/helm
COPY --from=helm-builder /out/HELM-LICENSE /out/HELM-BUILDINFO.txt /out/HELM-PACKAGES.txt /licenses/
COPY --from=kubectl-builder /out/kubectl /usr/bin/kubectl
COPY --from=kubectl-builder /out/KUBERNETES-LICENSE /out/KUBECTL-BUILDINFO.txt /out/KUBECTL-PACKAGES.txt /licenses/
COPY ubuntu-apt.lock /licenses/ubuntu-apt.lock
COPY ubuntu-security-packages.lock /licenses/ubuntu-security-packages.lock
COPY install-ubuntu-security-updates /usr/local/libexec/pasturestack/install-ubuntu-security-updates
COPY ubuntu-current-security.lock /licenses/ubuntu-current-security.lock
COPY install-current-ubuntu-security-updates /usr/local/libexec/pasturestack/install-current-ubuntu-security-updates

ARG IMAGE_VERSION=dev
ARG SOURCE_REVISION=unknown
ARG KUBERNETES_VERSION=v1.36.4
ARG HELM_VERSION=v4.2.4
ARG HELM_GIT_COMMIT=3900f434fd3ef2b84065dc04508df48f288dba00
ARG HELM_ORAS_GO_VERSION=2.6.2
ARG HELM_X_CRYPTO_VERSION=0.59.0

ENV DEBIAN_FRONTEND=noninteractive \
    HOME=/home/pasturestack \
    SSL_CERT_FILE=/home/pasturestack/.local/share/ca-certificates/ca-bundle.crt \
    CURL_CA_BUNDLE=/home/pasturestack/.local/share/ca-certificates/ca-bundle.crt \
    GIT_SSL_CAINFO=/home/pasturestack/.local/share/ca-certificates/ca-bundle.crt \
    KUBECONFIG=/home/pasturestack/.kube/config

ADD --checksum=sha256:a7e3bf769aec16ba21ca39cba180d6d311dafcbae68346a05f137c5cc26c9ca6 https://security.ubuntu.com/ubuntu/pool/main/c/ca-certificates/ca-certificates_20260816ubuntu0.26.04.2_all.deb /opt/pasturestack-ca-certificates.deb
RUN set -eux; \
    . /licenses/ubuntu-apt.lock; \
    find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) -exec sed -i \
        -e 's|http://security.ubuntu.com/ubuntu|https://security.ubuntu.com/ubuntu|g' \
        -e 's|http://archive.ubuntu.com/ubuntu|https://archive.ubuntu.com/ubuntu|g' {} +; \
    printf 'Acquire::Retries "5";\nAcquire::http::Timeout "30";\nAcquire::https::Timeout "30";\nAcquire::https::CaInfo "/etc/ssl/certs/ca-certificates.crt";\nAcquire::AllowInsecureRepositories "false";\nAPT::Get::AllowUnauthenticated "false";\n' > /etc/apt/apt.conf.d/80pasturestack-retries; \
    apt-get --snapshot "${UBUNTU_APT_SNAPSHOT}" update; \
    apt-get --snapshot "${UBUNTU_APT_SNAPSHOT}" install -y --no-install-recommends \
        bash="${UBUNTU_APT_BASH_VERSION}" \
        bash-completion="${UBUNTU_APT_BASH_COMPLETION_VERSION}" \
        ca-certificates="${UBUNTU_APT_CA_CERTIFICATES_BOOTSTRAP_VERSION}" \
        curl="${UBUNTU_APT_CURL_VERSION}" \
        libc6="${UBUNTU_APT_LIBC6_VERSION}" \
        libcurl4t64="${UBUNTU_APT_LIBCURL4_VERSION}" \
        libssh2-1t64="${UBUNTU_APT_LIBSSH2_VERSION}" \
        netcat-openbsd="${UBUNTU_APT_NETCAT_OPENBSD_VERSION}" \
        perl-base="${UBUNTU_APT_PERL_BASE_VERSION}" \
        tar="${UBUNTU_APT_TAR_VERSION}" \
        util-linux="${UBUNTU_APT_UTIL_LINUX_VERSION}"; \
    install -d -m 0755 /licenses /etc/bash_completion.d; \
    install -d -m 0750 -o nobody -g nogroup /home/pasturestack; \
    install -d -m 0700 -o nobody -g nogroup /home/pasturestack/.local/share/ca-certificates; \
    /usr/bin/kubectl completion bash > /etc/bash_completion.d/kubectl; \
    /usr/bin/kubectl version --client=true --output=json | grep -F "${KUBERNETES_VERSION#v}"; \
    test "$(/usr/bin/helm version --template '{{ .Version }} {{ .GitCommit }} {{ .GitTreeState }} {{ .GoVersion }}')" \
        = "${HELM_VERSION} ${HELM_GIT_COMMIT} clean go1.27.4"; \
    dpkg -i /opt/pasturestack-ca-certificates.deb && \
    update-ca-certificates --fresh && \
    test "$(dpkg-query -W -f='${Version}' ca-certificates)" = '20260816ubuntu0.26.04.2' && \
    test ! -e /usr/share/ca-certificates/mozilla/emSign_ECC_Root_CA_-_G3.crt && \
    install -m 0600 -o nobody -g nogroup /etc/ssl/certs/ca-certificates.crt "${SSL_CERT_FILE}" && \
    sh /usr/local/libexec/pasturestack/install-ubuntu-security-updates /licenses/ubuntu-security-packages.lock /etc/ssl/certs/ca-certificates.crt && \
    { printf 'snapshot\t%s\n' "${UBUNTU_APT_SNAPSHOT}"; dpkg-query -W -f='${binary:Package}\t${Version}\n' | LC_ALL=C sort; } \
        > /licenses/KUBECTL-SERVICE-UBUNTU-APT-PACKAGES.tsv && \
    rm -f /opt/pasturestack-ca-certificates.deb && \
    rm -rf /var/lib/apt/lists/*; \
    rm -f /usr/bin/pebble

ENV KUBE_SERVER=http://localhost:8080 \
    SERVER=http://localhost:8080 \
    LISTEN=:8091

COPY kubectl-service kubectl-service.sh kubectl-shell.sh kubectl-shell-entry.sh shell-setup.sh /usr/bin/
COPY update-platform-ca /usr/bin/update-platform-ca
COPY LICENSE SECURITY.md ORIGIN.md COMPATIBILITY.md /licenses/

RUN chmod 0555 \
        /usr/bin/kubectl-service \
        /usr/bin/kubectl-service.sh \
        /usr/bin/kubectl-shell.sh \
        /usr/bin/kubectl-shell-entry.sh \
        /usr/bin/shell-setup.sh \
        /usr/bin/update-platform-ca

LABEL org.opencontainers.image.title="pasturestack-kubectl-service" \
      org.opencontainers.image.description="PastureStack Kubernetes 1.36 and Helm 4 catalog service" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.source="https://github.com/PastureStack/kubectl-service" \
      org.opencontainers.image.version="${IMAGE_VERSION}" \
      org.opencontainers.image.revision="${SOURCE_REVISION}" \
      io.pasturestack.kubernetes.version="${KUBERNETES_VERSION}" \
      io.pasturestack.helm.version="${HELM_VERSION}" \
      io.pasturestack.tools.compiler="go1.27.4" \
      io.pasturestack.helm.oras-go.version="${HELM_ORAS_GO_VERSION}" \
      io.pasturestack.helm.x-crypto.version="${HELM_X_CRYPTO_VERSION}" \
      io.pasturestack.ubuntu.snapshot="20260909T000000Z" \
      io.pasturestack.runtime.user="65534:65534" \
      io.pasturestack.shell.requires-privileged="false"

# Install qualified backports only for packages already in this runtime.
# The immutable read-only build mount adds no installer or interpreter to it.
RUN --mount=from=ubuntu_security_backports,source=/out,target=/opt/pasturestack/ubuntu-security-backports,ro \
    set -eux; \
    evidence=/usr/share/pasturestack/security/ubuntu-backports; \
    mkdir -p "${evidence}"; \
    /opt/pasturestack/ubuntu-security-backports/install-existing-backports --install-in-docker-build > "${evidence}/install.json"; \
    /opt/pasturestack/ubuntu-security-backports/install-existing-backports --verify-installed > "${evidence}/verify.json"; \
    for document in manifest.json qualification.json openvex.json source-inputs.lock.json; do \
        cp "/opt/pasturestack/ubuntu-security-backports/${document}" "${evidence}/${document}"; \
    done; \
    printf '%s\n' 'ghcr.io/pasturestack/ubuntu-security-backports:v0.1.1@sha256:45d6b507b63a18459ae5cf76afd4d9731f8ef43b9c40e4c3dbb01899e1752b19' > "${evidence}/bundle-image.txt"; \
    (cd "${evidence}" && sha256sum manifest.json qualification.json openvex.json source-inputs.lock.json install.json verify.json bundle-image.txt > SHA256SUMS); \
    dpkg-query -W -f='${binary:Package}\t${Version}\n' | LC_ALL=C sort > /usr/share/pasturestack/ubuntu-security-packages.tsv; \
    . /licenses/ubuntu-apt.lock; \
    { printf 'snapshot\t%s\n' "${UBUNTU_APT_SNAPSHOT}"; dpkg-query -W -f='${binary:Package}\t${Version}\n' | LC_ALL=C sort; } \
        > /licenses/KUBECTL-SERVICE-UBUNTU-APT-PACKAGES.tsv; \
    rm -f /var/cache/ldconfig/aux-cache

# Preserve exact historical backport qualification, then apply signed official fixes.
FROM qualified_backports AS runtime
RUN set -eux; \
    UBUNTU_SECURITY_ARCHIVE=https://archive.ubuntu.com/ubuntu sh /usr/local/libexec/pasturestack/install-current-ubuntu-security-updates /licenses/ubuntu-current-security.lock /etc/ssl/certs/ca-certificates.crt; \
    test -z "$(dpkg --audit)"; \
    dpkg-query -W -f='${binary:Package}\t${Version}\n' | LC_ALL=C sort > /usr/share/pasturestack/ubuntu-security-packages.tsv; \
    . /licenses/ubuntu-apt.lock; \
    { printf 'snapshot\t%s\n' "${UBUNTU_APT_SNAPSHOT}"; dpkg-query -W -f='${binary:Package}\t${Version}\n' | LC_ALL=C sort; } > /licenses/KUBECTL-SERVICE-UBUNTU-APT-PACKAGES.tsv; \
    apt-get clean; rm -rf /var/lib/apt/lists/*; rm -f /var/cache/ldconfig/aux-cache

USER 65534:65534
CMD ["kubectl-service.sh"]
